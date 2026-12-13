import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:my_courses_notebook/data/notebook_store.dart';
import 'package:my_courses_notebook/data/sample_notebook.dart';
import 'package:my_courses_notebook/models.dart';

void main() {
  final now = DateTime(2026, 12, 29, 15, 30);
  final demo = sampleNotebook(now);

  test(
    'Search matches either the title or content, ignoring case and outer spaces',
    () {
      expect(demo.findEntries(query: '  statefulWIDGET ').single.id, 'state');
      expect(demo.findEntries(query: 'TIME QUANTUM').single.id, 'scheduling');
      expect(demo.findEntries(query: '    '), hasLength(demo.entries.length));
      expect(demo.findEntries(query: 'unrelated search'), isEmpty);
    },
  );

  test('Course, type, bookmark and text filters intersect', () {
    final found = demo.findEntries(
      courseId: 'mobile',
      type: EntryType.lecture,
      bookmarked: true,
      query: 'counter',
    );
    expect(found.single.id, 'state');
    expect(
      demo.findEntries(
        courseId: 'os',
        type: EntryType.lecture,
        bookmarked: true,
      ),
      isEmpty,
    );
    expect(demo.entries.map((e) => e.type).toSet(), EntryType.values.toSet());
  });

  test(
    'The calendar includes any dated entry, sorted by day across courses and years',
    () {
      final extra = NotebookEntry(
        id: 'extra',
        courseId: 'os',
        title: 'New announcement',
        content: 'Sample',
        type: EntryType.announcement,
        createdAt: now,
        eventDate: DateTime(2027, 1, 1),
      );
      final book = demo.copyWith(entries: [extra, ...demo.entries.reversed]);
      final dates = book.findEntries(datedOnly: true);
      expect(dates.map((e) => e.id), ['design', 'extra', 'project', 'lab']);
      expect(dates.first.eventDate, DateTime(2026, 12, 31));
      expect(dates.last.eventDate, DateTime(2027, 1, 7));
    },
  );

  group('On-device storage', () {
    late Directory directory;
    late NotebookStore store;
    Future<NotebookStore> open() async {
      final result = NotebookStore(await Hive.openBox<String>('test_notebook'));
      await result.restore();
      return result;
    }

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('notebook_test');
      Hive.init(directory.path);
      store = await open();
    });

    tearDown(() async {
      store.dispose();
      await Hive.close();
      await directory.delete(recursive: true);
    });

    test(
      'Adding, editing, reading, deleting and restarting keep the right data',
      () async {
        const course = Course(
          id: 'a',
          name: 'New course',
          code: 'A01',
          instructor: '',
          description: 'Computer science',
          color: 4,
          icon: 1,
        );
        await store.saveCourse(course);
        await store.saveCourse(
          Course.fromJson({...course.toJson(), 'name': 'New name'}),
        );
        expect(store.notebook.courses, hasLength(5));
        final entry = NotebookEntry(
          id: 'b',
          courseId: 'a',
          title: 'Initial',
          content: 'درس',
          type: EntryType.general,
          createdAt: now,
          eventDate: DateTime(2027, 1, 3),
          imageBase64: 'AAEC',
        );
        await store.saveEntry(entry);
        await store.saveEntry(
          NotebookEntry.fromJson({...entry.toJson(), 'title': 'Edited'}),
        );
        await store.toggleBookmark('b');
        store.dispose();
        await Hive.close();
        store = await open();

        expect(store.notebook.course('a')!.name, 'New name');
        final saved = store.notebook.entry('b')!;
        expect(saved.title, 'Edited');
        expect(saved.content, 'درس');
        expect(saved.isBookmarked, isTrue);
        expect(saved.eventDate, entry.eventDate);
        expect(saved.createdAt, entry.createdAt);
        expect(saved.imageBase64, entry.imageBase64);
        expect(store.notebook.findEntries(courseId: 'a'), hasLength(1));
        await store.deleteEntry('b');
        expect(store.notebook.entry('b'), isNull);
        expect(store.notebook.course('a'), isNotNull);
        await store.deleteCourse('a');
        expect(store.notebook.course('a'), isNull);
      },
    );

    test(
      'Course deletion removes only its entries and refuses orphan entries',
      () async {
        final related = store.notebook.entry('state')!;
        await store.deleteCourse('mobile');
        expect(store.notebook.findEntries(courseId: 'mobile'), isEmpty);
        expect(store.notebook.entries, hasLength(7));
        expect(store.notebook.entry('scheduling'), isNotNull);
        await expectLater(store.saveEntry(related), throwsStateError);
        await store.toggleBookmark('scheduling');
        expect(store.notebook.entry('scheduling')!.isBookmarked, isTrue);
      },
    );

    test(
      'Logout persists and profiles retain separate course collections',
      () async {
        await store.signOut();
        store.dispose();
        await Hive.close();
        store = await open();
        expect(store.current, isNull);
        await store.register('Sample', ' Student@Example.com ');
        expect(store.notebook.entries, isEmpty);
        expect(store.notebook.courses, isEmpty);
        await store.saveCourse(demo.course('os')!);
        await store.signOut();
        await expectLater(
          store.register('Again', 'student@example.com'),
          throwsFormatException,
        );
        await expectLater(
          store.signIn('unknown@example.com'),
          throwsFormatException,
        );
        await store.signIn(demoEmail);
        expect(store.notebook.courses, hasLength(4));
        expect(store.notebook.entries, hasLength(10));
        await store.signOut();
        await store.signIn('student@example.com');
        expect(store.notebook.courses.single.id, 'os');
        expect(store.notebook.entries, isEmpty);
      },
    );

    test('Rapid bookmark changes are serialized', () async {
      await Future.wait([
        store.toggleBookmark('state'),
        store.toggleBookmark('state'),
        store.toggleBookmark('schedule'),
      ]);
      expect(store.notebook.entry('state')!.isBookmarked, isTrue);
      expect(store.notebook.entry('schedule')!.isBookmarked, isTrue);
    });
  });
}
