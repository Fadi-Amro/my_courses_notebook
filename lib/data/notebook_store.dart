import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import '../models.dart';
import 'sample_notebook.dart';

/// The only part of the app that reads or writes the local Hive box.
class NotebookStore extends ChangeNotifier {
  NotebookStore(this._box);

  final Box<String> _box;
  Notebook? _current;
  Notebook? get current => _current;
  Notebook get notebook => _current!;
  static const _activeKey = 'active-profile';

  // Profiles are for local demonstrations. There are no passwords in Phase 1.
  String _key(String email) => 'notebook:${email.trim().toLowerCase()}';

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

  Future<void> register(String name, String email) async {
    final normalized = email.trim().toLowerCase();
    if (_box.containsKey(_key(normalized))) {
      throw const FormatException('A local profile already uses this email.');
    }
    await _open(Notebook(name: name.trim(), email: normalized));
  }

  Future<void> signIn(String email) async {
    final raw = _box.get(_key(email));
    if (raw == null) {
      throw const FormatException('No local profile found. Create one first.');
    }
    final book = Notebook.fromJson(jsonDecode(raw));
    await _box.put(_activeKey, book.email);
    _current = book;
    notifyListeners();
  }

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

  Future<void> deleteCourse(String id) => _change((book) {
    return book.copyWith(
      courses: book.courses.where((c) => c.id != id).toList(),
      entries: book.entries.where((e) => e.courseId != id).toList(),
    );
  });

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

  Future<void> deleteEntry(String id) => _change((book) {
    return book.copyWith(
      entries: book.entries.where((e) => e.id != id).toList(),
    );
  });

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
