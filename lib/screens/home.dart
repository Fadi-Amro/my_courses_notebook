import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/notebook_store.dart';
import '../models.dart';
import '../ui/common.dart';
import '../ui/course_cover.dart';
import '../ui/entry_widgets.dart';
import '../ui/theme.dart';
import 'course_form.dart';
import 'entry_details.dart';
import 'notebook.dart';
import 'profiles.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selected = 0;

  @override
  Widget build(BuildContext context) {
    final store = NotebookScope.of(context);
    final book = store.notebook;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: PageWidth(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 9, 14, 6),
                child: Row(
                  children: [
                    const AppMark(),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Notebook',
                        style: sectionStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (store.isCloud)
                      IconButton(
                        tooltip: 'Refresh notebook',
                        onPressed: () => saveChange(context, store.refresh),
                        icon: const Icon(Icons.refresh),
                      ),
                    IconButton(
                      tooltip: 'Profile',
                      onPressed: () =>
                          openScreen(context, const ProfileScreen()),
                      icon: ProfileIcon(name: book.name),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: selected == 0
                    ? const _Courses()
                    : _Collection(
                        key: ValueKey(selected),
                        dates: selected == 2,
                      ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: line)),
        ),
        child: NavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          height: 72,
          indicatorColor: covers.first.background,
          selectedIndex: selected,
          onDestinationSelected: (index) {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => selected = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.auto_stories_outlined),
              selectedIcon: Icon(Icons.auto_stories_rounded, color: pine),
              label: 'Courses',
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmark_border_rounded),
              selectedIcon: Icon(Icons.bookmark_rounded, color: pine),
              label: 'Bookmarks',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded, color: pine),
              label: 'Dates',
            ),
          ],
        ),
      ),
    );
  }
}

class _Courses extends StatefulWidget {
  const _Courses();

  @override
  State<_Courses> createState() => _CoursesState();
}

class _CoursesState extends State<_Courses> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final book = NotebookScope.of(context).notebook;
    final search = query.trim().toLowerCase();
    final courses = book.courses
        .where(
          (c) => [
            c.name,
            c.code,
            c.instructor,
            c.description,
          ].any((s) => s.toLowerCase().contains(search)),
        )
        .toList();
    final entries = book.findEntries(query: search);
    final searching = search.isNotEmpty;
    final limit = searching ? entries.length : entries.take(4).length;

    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
      itemCount: limit + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeading(
                title: 'My Courses',
                action: 'Add course',
                onTap: () => openScreen(context, const CourseForm()),
              ),
              const SizedBox(height: 17),
              SearchBox(
                hint: 'Search courses and entries',
                onChanged: (value) => setState(() => query = value),
              ),
              const SizedBox(height: 19),
              if (courses.isNotEmpty)
                CourseGrid(
                  courses: courses,
                  notebook: book,
                  onOpen: (course) {
                    openScreen(
                      context,
                      CourseNotebookScreen(courseId: course.id),
                    );
                  },
                ),
              if (courses.isEmpty && entries.isEmpty)
                EmptyView(
                  icon: searching
                      ? Icons.search_off_rounded
                      : Icons.auto_stories_outlined,
                  title: searching ? 'No results' : 'Your first notebook',
                  hint: searching
                      ? 'Try another course, title or phrase.'
                      : 'Tap Add course to make a place for your notes.',
                ),
              if (entries.isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(
                    top: courses.isEmpty ? 0 : 23,
                    bottom: 4,
                  ),
                  child: Text(
                    searching ? 'Matching entries' : 'Recent entries',
                    style: sectionStyle,
                  ),
                ),
            ],
          );
        }
        final entry = entries[index - 1];
        return Column(
          children: [
            if (index > 1) const Divider(),
            EntryTile(
              entry: entry,
              course: book.course(entry.courseId)!,
              onTap: () => openScreen(context, EntryDetails(entryId: entry.id)),
            ),
          ],
        );
      },
    );
  }
}

// Dates and bookmarks share the cross-course list and its filters.
class _Collection extends StatefulWidget {
  final bool dates;
  const _Collection({super.key, required this.dates});

  @override
  State<_Collection> createState() => _CollectionState();
}

class _CollectionState extends State<_Collection> {
  String query = '';
  EntryType? type;

  @override
  Widget build(BuildContext context) {
    final book = NotebookScope.of(context).notebook;
    final dates = widget.dates;
    final entries = book.findEntries(
      datedOnly: dates,
      bookmarked: dates ? null : true,
      type: type,
      query: query,
    );
    final filtering = type != null || query.trim().isNotEmpty;
    final month = DateFormat.yMMMM();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: entries.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dates ? 'Important Dates' : 'Bookmarks', style: titleStyle),
              const SizedBox(height: 7),
              Text(
                dates
                    ? 'All courses, in calendar order'
                    : 'Saved entries from all your courses',
                style: metaStyle.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 17),
              SearchBox(
                hint: dates ? 'Search dated entries' : 'Search bookmarks',
                onChanged: (value) => setState(() => query = value),
              ),
              const SizedBox(height: 12),
              TypeFilter(
                type: type,
                onChanged: (value) => setState(() => type = value),
              ),
              const SizedBox(height: 10),
              if (entries.isEmpty)
                Center(
                  child: EmptyView(
                    icon: filtering
                        ? Icons.search_off
                        : dates
                        ? Icons.event_outlined
                        : Icons.bookmark_border,
                    title: filtering
                        ? 'No matching entries'
                        : dates
                        ? 'No dates yet'
                        : 'No bookmarks yet',
                    hint: filtering
                        ? 'Change your search or filter.'
                        : dates
                        ? 'Add an event date to any entry to see it here.'
                        : 'Tap the bookmark icon beside an entry to save it here.',
                  ),
                ),
            ],
          );
        }
        final entry = entries[index - 1];
        final newMonth =
            dates &&
            (index == 1 ||
                month.format(entry.eventDate!) !=
                    month.format(entries[index - 2].eventDate!));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (newMonth)
              Padding(
                padding: const EdgeInsets.only(top: 14, bottom: 3),
                child: Text(
                  month.format(entry.eventDate!),
                  style: sectionStyle,
                ),
              )
            else if (index > 1)
              const Divider(),
            EntryTile(
              entry: entry,
              course: book.course(entry.courseId)!,
              calendar: dates,
              onTap: () => openScreen(context, EntryDetails(entryId: entry.id)),
            ),
          ],
        );
      },
    );
  }
}
