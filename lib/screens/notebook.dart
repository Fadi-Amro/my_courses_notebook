import 'package:flutter/material.dart';

import '../data/notebook_store.dart';
import '../models.dart';
import '../ui/common.dart';
import '../ui/entry_widgets.dart';
import '../ui/theme.dart';
import 'ai_assistant.dart';
import 'course_form.dart';
import 'entry_details.dart';
import 'entry_form.dart';

class CourseNotebookScreen extends StatefulWidget {
  final String courseId;
  const CourseNotebookScreen({super.key, required this.courseId});

  @override
  State<CourseNotebookScreen> createState() => _CourseNotebookScreenState();
}

class _CourseNotebookScreenState extends State<CourseNotebookScreen> {
  String query = '';
  EntryType? type;
  bool? bookmarked;

  Future<void> remove(Course course) async {
    final store = NotebookScope.of(context);
    final count = store.notebook.findEntries(courseId: course.id).length;
    final confirmed = await confirmDelete(
      context,
      'Delete course?',
      '“${course.name}” and ${countLabel(count)} will be permanently removed from this profile.',
    );
    if (!confirmed || !mounted) return;
    final ok = await saveChange(context, () => store.deleteCourse(course.id));
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final book = NotebookScope.of(context).notebook;
    final course = book.course(widget.courseId);
    if (course == null) return const Scaffold();
    final entries = book.findEntries(
      courseId: course.id,
      query: query,
      type: type,
      bookmarked: bookmarked,
    );
    final filtering =
        bookmarked != null || query.trim().isNotEmpty || type != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Course notebook'),
        actions: [
          IconButton(
            tooltip: 'Edit course',
            onPressed: () => openScreen(context, CourseForm(course: course)),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete course',
            onPressed: () => remove(course),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: PageWidth(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            itemCount: entries.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _CourseHeader(course: course),

                    if (NotebookScope.of(context).isCloud) ...[
                      const SizedBox(height: 16),

                      FilledButton.icon(
                        onPressed: () => openScreen(
                          context,
                          AiAssistantScreen(courseId: course.id),
                        ),
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('Notebook AI Assistant'),
                      ),
                    ],

                    const SizedBox(height: 23),

                    SectionHeading(
                      title: 'Entries',
                      action: 'Add entry',
                      small: true,
                      onTap: () =>
                          openScreen(context, EntryForm(course: course)),
                    ),
                    const SizedBox(height: 13),
                    SearchBox(
                      hint: 'Search this notebook',
                      onChanged: (q) => setState(() => query = q),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 9,
                      runSpacing: 8,
                      children: [
                        TypeFilter(
                          type: type,
                          onChanged: (value) => setState(() => type = value),
                        ),
                        PopupMenuButton<int>(
                          tooltip: 'Filter by bookmark status',
                          initialValue: bookmarked == null
                              ? 0
                              : bookmarked!
                              ? 1
                              : 2,
                          onSelected: (value) => setState(() {
                            bookmarked = value == 0 ? null : value == 1;
                          }),
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 0, child: Text('All entries')),
                            PopupMenuItem(value: 1, child: Text('Bookmarked')),
                            PopupMenuItem(
                              value: 2,
                              child: Text('Unbookmarked'),
                            ),
                          ],
                          child: FilterPill(
                            text: bookmarked == null
                                ? 'Any status'
                                : bookmarked!
                                ? 'Bookmarked'
                                : 'Unbookmarked',
                            selected: bookmarked != null,
                            arrow: true,
                            icon: bookmarked == true
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (entries.isEmpty)
                      EmptyView(
                        icon: filtering
                            ? Icons.search_off_rounded
                            : Icons.edit_note_rounded,
                        title: filtering
                            ? 'No matching entries'
                            : 'No entries yet',
                        hint: filtering
                            ? 'Try a different word or change your filters.'
                            : 'Tap Add entry to write your first note.',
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
                    course: course,
                    showCourse: false,
                    showContent: true,
                    onTap: () =>
                        openScreen(context, EntryDetails(entryId: entry.id)),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CourseHeader extends StatelessWidget {
  final Course course;
  const _CourseHeader({required this.course});

  @override
  Widget build(BuildContext context) {
    final palette = covers[course.color];
    final color = palette.foreground;
    return Container(
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(courseIcons[course.icon], size: 22, color: color),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  course.code,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            course.name,
            style: titleStyle.copyWith(fontSize: 27, color: color),
          ),
          if (course.instructor.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              course.instructor,
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
          ],
          if (course.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              course.description,
              style: TextStyle(fontSize: 15, color: color),
            ),
          ],
        ],
      ),
    );
  }
}
