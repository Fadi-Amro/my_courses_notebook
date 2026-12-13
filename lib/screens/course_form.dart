import 'package:flutter/material.dart';

import '../data/notebook_store.dart';
import '../models.dart';
import '../ui/common.dart';
import '../ui/theme.dart';

class CourseForm extends StatefulWidget {
  final Course? course;
  const CourseForm({super.key, this.course});

  @override
  State<CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends State<CourseForm> {
  final formKey = GlobalKey<FormState>();
  String name = '', code = '', instructor = '', description = '';
  late int color = widget.course?.color ?? 0;
  late int icon = widget.course?.icon ?? 4;
  bool saving = false;

  Future<void> submit() async {
    if (saving || !formKey.currentState!.validate()) return;
    formKey.currentState!.save();
    final store = NotebookScope.of(context);
    final course = Course(
      id: widget.course?.id ?? newId(),
      name: name,
      code: code,
      instructor: instructor,
      description: description,
      color: color,
      icon: icon,
    );
    setState(() => saving = true);
    final ok = await saveChange(context, () => store.saveCourse(course));
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final selected = covers[color];
    return Scaffold(
      appBar: AppBar(
        title: Text(course == null ? 'Add course' : 'Edit course'),
      ),
      body: SafeArea(
        child: PageWidth(
          width: 620,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
            child: Form(
              key: formKey,

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const FormLabel('Course name'),
                  TextFormField(
                    key: const ValueKey('course-name'),
                    initialValue: course?.name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'Mobile App Development',
                    ),
                    textInputAction: TextInputAction.next,
                    maxLength: 100,
                    validator: (v) => nonBlank(v, 'a course name'),
                    onSaved: (v) => name = v!.trim(),
                  ),
                  const FormLabel('Course code'),
                  TextFormField(
                    key: const ValueKey('course-code'),
                    initialValue: course?.code,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(hintText: 'CS 421'),
                    textInputAction: TextInputAction.next,
                    maxLength: 25,
                    validator: (v) => nonBlank(v, 'a course code'),
                    onSaved: (v) => code = v!.trim(),
                  ),
                  const FormLabel('Instructor (optional)'),
                  TextFormField(
                    initialValue: course?.instructor,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      hintText: 'Instructor name',
                    ),
                    onSaved: (v) => instructor = v!.trim(),
                  ),
                  const FormLabel('Description (optional)'),
                  TextFormField(
                    initialValue: course?.description,
                    minLines: 2,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'What does this course cover?',
                    ),
                    onSaved: (v) => description = v!.trim(),
                  ),
                  const FormLabel('Notebook color'),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: [
                      for (int i = 0; i < covers.length; i++)
                        Semantics(
                          selected: color == i,
                          child: IconButton(
                            tooltip: covers[i].name,
                            onPressed: () => setState(() => color = i),
                            style: IconButton.styleFrom(
                              minimumSize: const Size.square(44),
                              backgroundColor: covers[i].background,
                              side: color == i
                                  ? BorderSide(
                                      color: selected.foreground,
                                      width: 2,
                                    )
                                  : null,
                            ),
                            icon: Icon(
                              Icons.check_rounded,
                              color: color == i
                                  ? selected.foreground
                                  : Colors.transparent,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const FormLabel('Notebook icon'),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (int i = 0; i < courseIcons.length; i++)
                        Semantics(
                          selected: icon == i,
                          child: IconButton(
                            tooltip: iconNames[i],
                            onPressed: () => setState(() => icon = i),
                            style: IconButton.styleFrom(
                              minimumSize: const Size.square(44),
                              backgroundColor: icon == i
                                  ? selected.background
                                  : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                              side: BorderSide(
                                color: icon == i ? selected.foreground : line,
                              ),
                            ),
                            icon: Icon(
                              courseIcons[i],
                              color: icon == i ? selected.foreground : muted,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  SubmitButton(
                    text: course == null ? 'Create course' : 'Save changes',
                    saving: saving,
                    onPressed: submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
