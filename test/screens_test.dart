import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_courses_notebook/models.dart';
import 'package:my_courses_notebook/ui/entry_widgets.dart';

import 'support.dart';

void main() {
  testWidgets(
    'Search, combined filters, bookmark changes and calendar navigation',
    (tester) async {
      final store = await launchNotebook(tester);
      expect(find.text('My Courses'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'time quantum');
      await tester.pumpAndSettle();
      expect(find.text('Round-robin scheduling'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Clear search'));
      await tapVisible(tester, find.text('Mobile App Development'));
      await tapVisible(tester, find.text('Any status'));
      await tapVisible(tester, find.text('Bookmarked'));
      await tapVisible(tester, find.text('All types'));
      await tapVisible(tester, find.text('Lecture note').last);
      expect(byId('entry-state'), findsOneWidget);
      expect(byId('entry-project'), findsNothing);
      await tapVisible(tester, byId('bookmark-state'));
      expect(find.text('No matching entries'), findsOneWidget);
      expect(store.notebook.entry('state')!.isBookmarked, isFalse);
      await tapVisible(tester, find.text('Bookmarked'));
      await tapVisible(tester, find.text('Unbookmarked'));
      expect(byId('entry-state'), findsOneWidget);
      expect(byId('entry-project'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Bookmarks'));
      expect(byId('entry-state'), findsNothing);
      expect(byId('entry-project'), findsOneWidget);
      await tapVisible(tester, find.text('Dates'));
      final rows = tester.widgetList<EntryTile>(find.byType(EntryTile));
      expect(rows.map((row) => row.entry.id), ['design', 'project', 'lab']);
      await tapVisible(tester, byId('entry-design'));
      expect(find.text('Entry details'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Delete entry'));
      await tapVisible(tester, find.text('Cancel'));
      expect(store.notebook.entry('design'), isNotNull);
      await tapVisible(tester, find.byTooltip('Delete entry'));
      await tapVisible(tester, find.text('Delete'));
      expect(store.notebook.entry('design'), isNull);
      expect(find.text('Important Dates'), findsOneWidget);
    },
  );

  testWidgets(
    'Validate and edit courses and entries, choose a date, confirm cascade',
    (tester) async {
      final store = await launchNotebook(tester, height: 940);
      await tapVisible(tester, find.text('Add course'));
      await tapVisible(tester, find.text('Create course'));
      expect(find.text('Enter a course name.'), findsOneWidget);
      expect(find.text('Enter a course code.'), findsOneWidget);
      await tester.enterText(byId('course-name'), 'Algorithms');
      await tester.enterText(byId('course-code'), 'CS 101');
      await tapVisible(tester, find.byTooltip('Sky'));
      await tapVisible(tester, find.byTooltip('Math'));
      await tapVisible(tester, find.text('Create course'));
      final course = store.notebook.courses.last;
      expect(course.name, 'Algorithms');
      expect(course.color, 4);
      expect(course.icon, 7);
      await tapVisible(tester, find.text('Algorithms'));
      await tapVisible(tester, find.byTooltip('Edit course'));
      await tester.enterText(byId('course-name'), 'Sorting');
      await tapVisible(tester, find.text('Save changes'));
      expect(store.notebook.course(course.id)!.name, 'Sorting');
      expect(find.text('No entries yet'), findsOneWidget);

      await tapVisible(tester, find.text('Add entry'));
      await tapVisible(tester, find.text('Lecture note').first);
      await tapVisible(tester, find.text('Important date').last);
      await tapVisible(tester, find.text('Save entry'));
      expect(find.text('Enter a title.'), findsOneWidget);
      expect(find.text('Enter the content.'), findsOneWidget);
      expect(find.text('Choose an event date for this entry.'), findsOneWidget);
      await tester.enterText(byId('entry-title'), 'Presentation');
      await tester.enterText(byId('entry-content'), 'Show quicksort.');
      await tapVisible(tester, find.text('Choose date'));
      await tapVisible(tester, find.text('OK'));
      await tapVisible(tester, find.text('Bookmark entry'));
      await tapVisible(tester, find.text('Save entry'));
      final added = store.notebook.findEntries(courseId: course.id).single;
      expect(added.type, EntryType.date);
      expect(added.eventDate, dayOnly(DateTime.now()));
      expect(added.isBookmarked, isTrue);
      await tapVisible(tester, find.text('Presentation'));
      await tapVisible(tester, find.byTooltip('Edit entry'));
      await tester.enterText(byId('entry-content'), 'Explain the pivot.');
      await tapVisible(tester, find.text('Save changes'));
      final updated = store.notebook.entry(added.id)!;
      expect(updated.content, 'Explain the pivot.');
      expect(updated.createdAt, added.createdAt);
      expect(updated.eventDate, added.eventDate);
      expect(updated.isBookmarked, isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byTooltip('Delete course'));
      await tapVisible(tester, find.text('Delete'));
      expect(store.notebook.course(course.id), isNull);
      expect(store.notebook.entry(added.id), isNull);
      expect(store.notebook.entries, hasLength(10));
    },
  );

  testWidgets('A new local profile starts empty, demo data is retained', (
    tester,
  ) async {
    final store = await launchNotebook(tester);
    await tapVisible(tester, find.byTooltip('Profile'));
    await tapVisible(tester, find.text('Log out'));
    expect(find.text('Welcome back'), findsOneWidget);
    await tapVisible(tester, find.text('Create a local profile'));
    await tester.enterText(byId('profile-name'), 'Sample User');
    await tester.enterText(byId('profile-email'), 'bad email');
    await tapVisible(tester, find.text('Create profile'));
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    await tester.enterText(byId('profile-email'), 'test@example.com');
    await tapVisible(tester, find.text('Create profile'));
    expect(find.text('Your first notebook'), findsOneWidget);
    expect(store.notebook.name, 'Sample User');
    await tapVisible(tester, find.byTooltip('Profile'));
    await tapVisible(tester, find.text('Log out'));
    await tapVisible(tester, find.text('Open demo notebook'));
    expect(store.notebook.entries, hasLength(10));
  });
}
