import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import '../models.dart';
import 'sample_notebook.dart';

/// UI contract. Production uses SupabaseNotebookStore; the factory below
/// keeps the original local implementation available to Phase 1 tests.
abstract class NotebookStore extends ChangeNotifier {
  NotebookStore.base();
  factory NotebookStore(Box<String> box) = LocalNotebookStore;

  bool get isCloud => false;
  bool get loading => false;
  String? get loadError => null;
  Notebook? get current;
  Notebook get notebook => current!;
  Future<void> restore();
  Future<void> register(String name, String email, [String password = '']);
  Future<void> signIn(String email, [String password = '']);
  Future<void> signOut();
  Future<void> refresh() async {}
  Future<void> saveCourse(Course course);
  Future<void> deleteCourse(String id);
  Future<void> saveEntry(NotebookEntry entry);
  Future<void> deleteEntry(String id);
  Future<void> toggleBookmark(String id);
  Future<Uint8List> loadImage(String path) =>
      Future.error(StateError('No remote image in the local store.'));
  String? takeNotice() => null;
}

/// Retained for local tests, not used by the production startup.
class LocalNotebookStore extends NotebookStore {
  LocalNotebookStore(this._box) : super.base();

  final Box<String> _box;
  Notebook? _current;
  @override
  Notebook? get current => _current;
  @override
  Notebook get notebook => _current!;
  static const _activeKey = 'active-profile';

  // Profiles are for local demonstrations. There are no passwords in Phase 1.
  String _key(String email) => 'notebook:${email.trim().toLowerCase()}';

  @override
  Future<void> restore() async {
    if (!_box.containsKey(_activeKey)) {
      await _open(sampleNotebook(DateTime.now()));
      return;
    }
    final email = _box.get(_activeKey)!;
    if (email.isNotEmpty) await signIn(email);
  }

  Future<void> _open(Notebook book) async {
    await _box.putAll({
      _key(book.email): jsonEncode(book.toJson()),
      _activeKey: book.email,
    });
    _current = book;
    notifyListeners();
  }

  @override
  Future<void> register(String name, String email, [String password = '']) async {
    final normalized = email.trim().toLowerCase();
    if (_box.containsKey(_key(normalized))) {
      throw const FormatException('A local profile already uses this email.');
    }
    await _open(Notebook(name: name.trim(), email: normalized));
  }

  @override
  Future<void> signIn(String email, [String password = '']) async {
    final raw = _box.get(_key(email));
    if (raw == null) {
      throw const FormatException('No local profile found. Create one first.');
    }
    final book = Notebook.fromJson(jsonDecode(raw));
    await _box.put(_activeKey, book.email);
    _current = book;
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    await _pending;
    await _box.put(_activeKey, '');
    _current = null;
    notifyListeners();
  }

  // Recompute each change after the previous write, even for rapid taps.
  // Notify the UI only after the new snapshot has been saved successfully.
  Future<void> _pending = Future.value();

  Future<void> _change(Notebook Function(Notebook) apply) {
    final owner = notebook.email;
    final write = _pending.then((_) async {
      if (_current?.email != owner) return;
      final updated = apply(notebook);
      await _box.put(_key(owner), jsonEncode(updated.toJson()));
      _current = updated;
      notifyListeners();
    });
    // One failed write must not block later saves. The caller handles its error.
    _pending = write.catchError((Object _) {});
    return write;
  }

  @override
  Future<void> saveCourse(Course course) => _change((book) {
    final courses = [...book.courses];
    final index = courses.indexWhere((c) => c.id == course.id);
    if (index < 0) {
      courses.add(course);
    } else {
      courses[index] = course;
    }
    return book.copyWith(courses: courses);
  });

  @override
  Future<void> deleteCourse(String id) => _change((book) {
    return book.copyWith(
      courses: book.courses.where((c) => c.id != id).toList(),
      entries: book.entries.where((e) => e.courseId != id).toList(),
    );
  });

  @override
  Future<void> saveEntry(NotebookEntry entry) => _change((book) {
    if (book.course(entry.courseId) == null) {
      throw StateError('The course no longer exists.');
    }
    final entries = [...book.entries];
    final index = entries.indexWhere((e) => e.id == entry.id);
    if (index < 0) {
      entries.add(entry);
    } else {
      entries[index] = entry;
    }
    return book.copyWith(entries: entries);
  });

  @override
  Future<void> deleteEntry(String id) => _change((book) {
    return book.copyWith(
      entries: book.entries.where((e) => e.id != id).toList(),
    );
  });

  @override
  Future<void> toggleBookmark(String id) => _change((book) {
    return book.copyWith(
      entries: [
        for (final entry in book.entries)
          if (entry.id == id) entry.toggleBookmark() else entry,
      ],
    );
  });
}

class NotebookScope extends InheritedNotifier<NotebookStore> {
  const NotebookScope({
    super.key,
    required NotebookStore store,
    required super.child,
  }) : super(notifier: store);

  static NotebookStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NotebookScope>()!.notifier!;
}
