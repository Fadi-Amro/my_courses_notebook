import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';
import 'notebook_store.dart';

/// Remote source of truth. The in-memory notebook is only a UI snapshot.
class SupabaseNotebookStore extends NotebookStore {
  SupabaseNotebookStore(this.client) : super.base();

  final SupabaseClient client;
  Notebook? _current;
  String? _owner;
  bool _loading = false;
  String? _loadError;
  String? _notice;
  bool _disposed = false;
  int _generation = 0;
  Future<void> _sessionWork = Future.value();
  Future<void> _pending = Future.value();
  StreamSubscription<AuthState>? _auth;

  @override
  bool get isCloud => true;
  @override
  Notebook? get current => _current;
  @override
  bool get loading => _loading;
  @override
  String? get loadError => _loadError;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  Future<void> restore() async {
    _auth ??= client.auth.onAuthStateChange.listen(
      (_) { unawaited(_syncSession(client.auth.currentUser)); },
      onError: (Object error, StackTrace stack) {
        // Token-refresh/network failures must not crash the app.
        if (client.auth.currentUser == null) {
          unawaited(_syncSession(null));
        }
      },
    );
    await _syncSession(client.auth.currentUser);
  }

  Future<void> _syncSession(User? user, {bool force = false}) {
    if (_disposed || (!force && _owner == user?.id)) return _sessionWork;
    _owner = user?.id;
    final generation = ++_generation;
    _current = null;
    _loadError = null;
    _notice = null;
    _loading = user != null;
    _notify();
    _sessionWork = user == null ? Future.value() : _open(user, generation);
    return _sessionWork;
  }

  bool _active(String owner, int generation) =>
      !_disposed && _owner == owner && _generation == generation &&
      client.auth.currentUser?.id == owner;

  Future<Notebook> _fetch(User user) async {
    // RLS is enforced by PostgreSQL. Explicit owner filters also make
    // the intended scope visible in the code. Page to avoid the API row limit.
    final courses = <Course>[];
    final entries = <NotebookEntry>[];
    const size = 200;
    for (var start = 0; ; start += size) {
      final rows = await client.from('courses').select().eq('user_id', user.id)
          .order('name').order('id').range(start, start + size - 1);
      courses.addAll(rows.map(Course.fromJson));
      if (rows.length < size) break;
    }
    for (var start = 0; ; start += size) {
      final rows = await client.from('entries').select().eq('user_id', user.id)
          .order('created_at', ascending: false).order('id').range(start, start + size - 1);
      entries.addAll(rows.map(NotebookEntry.fromJson));
      if (rows.length < size) break;
    }
    final email = user.email ?? '';
    final displayName = user.userMetadata?['name'];
    final knownCourses = courses.map((c) => c.id).toSet();
    return Notebook(
      name: displayName is String && displayName.trim().isNotEmpty
          ? displayName : email,
      email: email,
      courses: courses,
      // A different device may create/delete courses during the two queries.
      entries: entries.where((e) => knownCourses.contains(e.courseId)).toList(),
    );
  }

  Future<void> _open(User user, int generation) async {
    try {
      final result = await _fetch(user);
      if (_active(user.id, generation)) _current = result;
    } catch (_) {
      if (_active(user.id, generation)) {
        _loadError = 'Could not load your notebook. Check your internet connection and try again.';
      }
    } finally {
      if (_active(user.id, generation)) {
        _loading = false;
        _notify();
      }
    }
  }

  @override
  Future<void> register(String name, String email, [String password = '']) async {
    final response = await client.auth.signUp(
      email: email.trim().toLowerCase(), password: password,
      data: {'name': name.trim()},
      emailRedirectTo: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? 'edu.ppu.mycoursesnotebook://login-callback' : null,
    );
    if (response.session == null) {
      throw const FormatException('Check your email to confirm your account, then log in.');
    }
    await _syncSession(client.auth.currentUser);
  }

  @override
  Future<void> signIn(String email, [String password = '']) async {
    await client.auth.signInWithPassword(email: email.trim().toLowerCase(), password: password);
    await _syncSession(client.auth.currentUser);
  }

  @override
  Future<void> signOut() async {
    await _pending;
    await client.auth.signOut();
    await _syncSession(null);
  }

  @override
  Future<void> refresh() async {
    if (_current == null) {
      await _syncSession(client.auth.currentUser, force: true);
      return;
    }
    await _change((owner, generation) async {
      final user = client.auth.currentUser!;
      final result = await _fetch(user);
      _check(owner, generation);
      _current = result;
      _notify();
    });
  }

  void _check(String owner, int generation) {
    if (!_active(owner, generation) || _current == null) {
      throw StateError('Your session changed. Please log in again.');
    }
  }

  // Serialize changes to preserve rapid bookmark toggles and avoid races.
  Future<void> _change(Future<void> Function(String, int) action) {
    final owner = _owner;
    final generation = _generation;
    if (owner == null) return Future.error(StateError('Please log in.'));
    final work = _pending.then((_) async {
      _check(owner, generation);
      await action(owner, generation);
    });
    _pending = work.catchError((Object _) {});
    return work;
  }

  @override
  Future<void> saveCourse(Course course) => _change((owner, generation) async {
    final json = {...course.toJson(), 'user_id': owner};
    final Map<String, dynamic> row;
    if (notebook.course(course.id) == null) {
      row = await client.from('courses').insert(json).select().single();
    } else {
      row = await client.from('courses').update(json).eq('id', course.id)
          .eq('user_id', owner).select().single();
    }
    _check(owner, generation);
    final saved = Course.fromJson(row);
    final courses = [...notebook.courses];
    final index = courses.indexWhere((c) => c.id == saved.id);
    if (index < 0) { courses.add(saved); } else { courses[index] = saved; }
    _current = notebook.copyWith(courses: courses);
    _notify();
  });

  @override
  Future<void> deleteCourse(String id) => _change((owner, generation) async {
    // Obtain attachment paths from the server, including other-device edits.
    final paths = <String>[];
    const size = 200;
    for (var start = 0; ; start += size) {
      final rows = await client.from('entries').select('id,image_path')
          .eq('course_id', id).eq('user_id', owner).order('id')
          .range(start, start + size - 1);
      paths.addAll(rows.map((r) => r['image_path']).whereType<String>());
      if (rows.length < size) break;
    }
    _check(owner, generation);
    await client.from('courses').delete().eq('id', id).eq('user_id', owner).select('id').single();
    _check(owner, generation);
    _current = notebook.copyWith(
      courses: notebook.courses.where((c) => c.id != id).toList(),
      entries: notebook.entries.where((e) => e.courseId != id).toList(),
    );
    _notify();
    await _cleanup(paths, owner, generation);
  });

  // Only these formats are allowed by our private bucket policy.
  String _mime(Uint8List bytes) {
    if (bytes.length >= 3 && bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255) return 'image/jpeg';
    if (bytes.length >= 8 && bytes[0] == 137 && bytes[1] == 80 && bytes[2] == 78 && bytes[3] == 71) return 'image/png';
    if (bytes.length >= 12 && ascii.decode(bytes.sublist(0, 4), allowInvalid: true) == 'RIFF' &&
        ascii.decode(bytes.sublist(8, 12), allowInvalid: true) == 'WEBP') {
      return 'image/webp';
    }
    throw const FormatException('Choose a JPG, PNG or WebP image.');
  }

  @override
  Future<void> saveEntry(NotebookEntry entry) => _change((owner, generation) async {
    if (notebook.course(entry.courseId) == null) throw StateError('The course no longer exists.');
    final existing = notebook.entry(entry.id);
    // Read the current image path before replacement; a separate device may have edited it.
    final previous = existing == null ? null : await client.from('entries')
        .select('image_path').eq('id', entry.id).eq('user_id', owner).single();
    final oldPath = previous?['image_path'] as String?;
    String? path = entry.imagePath;
    String? uploaded;
    if (entry.imageBase64 != null) {
      final bytes = base64Decode(entry.imageBase64!);
      if (bytes.length > 2097152) throw const FormatException('Image must be at most 2 MB.');
      final mime = _mime(bytes);
      final extension = mime == 'image/jpeg' ? 'jpg' : mime.split('/').last;
      uploaded = '$owner/${entry.id}/${newId()}.$extension';
      _check(owner, generation);
      await client.storage.from('entry-images').uploadBinary(uploaded, bytes,
          fileOptions: FileOptions(contentType: mime, upsert: false));
      path = uploaded;
    } else if (path == existing?.imagePath && path != null) {
      // Keep the current server attachment when only text was edited.
      path = oldPath;
    }
    final Map<String, dynamic> row;
    try {
      _check(owner, generation);
      final json = entry.toDatabaseJson(owner, path);
      if (existing == null) {
        row = await client.from('entries').insert(json).select().single();
      } else {
        row = await client.from('entries').update(json).eq('id', entry.id)
            .eq('user_id', owner).select().single();
      }
    } catch (_) {
      // A timeout can occur after a commit. Remove the new object only if
      // the server confirms that the row does not reference it.
      if (uploaded != null && _active(owner, generation)) {
        try {
          final check = await client.from('entries').select('image_path')
              .eq('id', entry.id).eq('user_id', owner).maybeSingle();
          if (check?['image_path'] != uploaded) await _cleanup([uploaded], owner, generation);
        } catch (_) { /* Preserve potentially referenced files. */ }
      }
      rethrow;
    }
    _check(owner, generation);
    _replaceEntry(NotebookEntry.fromJson(row));
    if (oldPath != null && oldPath != path) await _cleanup([oldPath], owner, generation);
  });

  void _replaceEntry(NotebookEntry saved) {
    final entries = [...notebook.entries];
    final index = entries.indexWhere((e) => e.id == saved.id);
    if (index < 0) { entries.add(saved); } else { entries[index] = saved; }
    _current = notebook.copyWith(entries: entries);
    _notify();
  }

  @override
  Future<void> deleteEntry(String id) => _change((owner, generation) async {
    final row = await client.from('entries').delete().eq('id', id)
        .eq('user_id', owner).select('image_path').single();
    _check(owner, generation);
    _current = notebook.copyWith(entries: notebook.entries.where((e) => e.id != id).toList());
    _notify();
    final path = row['image_path'] as String?;
    if (path != null) await _cleanup([path], owner, generation);
  });

  @override
  Future<void> toggleBookmark(String id) => _change((owner, generation) async {
    final entry = notebook.entry(id);
    if (entry == null) throw StateError('The entry no longer exists.');
    final row = await client.from('entries').update({'is_bookmarked': !entry.isBookmarked})
        .eq('id', id).eq('user_id', owner).select().single();
    _check(owner, generation);
    _replaceEntry(NotebookEntry.fromJson(row));
  });

  @override
  Future<Uint8List> loadImage(String path) async {
    final owner = _owner;
    final generation = _generation;
    if (owner == null || !path.startsWith('$owner/')) throw StateError('Not authorized.');
    _check(owner, generation);
    final bytes = await client.storage.from('entry-images').download(path);
    _check(owner, generation);
    return bytes;
  }

  Future<void> _cleanup(List<String> paths, String owner, int generation) async {
    if (paths.isEmpty || !_active(owner, generation)) return;
    try {
      for (var start = 0; start < paths.length; start += 100) {
        if (!_active(owner, generation)) return;
        await client.storage.from('entry-images').remove(paths.skip(start).take(100).toList());
      }
    } catch (_) {
      if (_active(owner, generation)) {
        _notice = 'Changes saved, but an old image could not be removed from storage.';
      }
    }
  }

  @override
  String? takeNotice() {
    final notice = _notice;
    _notice = null;
    return notice;
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    unawaited(_auth?.cancel());
    super.dispose();
  }
}
