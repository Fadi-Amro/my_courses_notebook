import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../data/notebook_store.dart';
import '../models.dart';
import '../ui/common.dart';
import '../ui/remote_image.dart';
import '../ui/theme.dart';

class EntryForm extends StatefulWidget {
  final Course course;
  final NotebookEntry? entry;
  const EntryForm({super.key, required this.course, this.entry});

  @override
  State<EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends State<EntryForm> {
  final formKey = GlobalKey<FormState>();
  String title = '', content = '';
  late EntryType type = widget.entry?.type ?? EntryType.lecture;
  late bool bookmarked = widget.entry?.isBookmarked ?? false;
  late DateTime? date = widget.entry?.eventDate;
  Uint8List? photo;
  late String? remotePath = widget.entry?.imagePath;
  bool get hasPhoto => photo != null || remotePath != null;
  bool saving = false, picking = false, showDateError = false;

  @override
  void initState() {
    super.initState();
    final source = widget.entry?.imageBase64;
    if (source != null) photo = base64Decode(source);
  }

  Future<void> pickDate() async {
    final value = await showDatePicker(
      context: context,
      initialDate: date ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2199, 12, 31),
    );
    if (value == null || !mounted) return;
    setState(() {
      date = dayOnly(value);
      showDateError = false;
    });
  }

  Future<void> pickPhoto() async {
    if (picking) return;
    setState(() => picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxHeight: 1500,
        maxWidth: 1500,
        imageQuality: 80,
      );
      if (file == null) return;
      if (await file.length() > 2 * 1024 * 1024) {
        if (mounted) {
          message(context, 'Choose a smaller image. The limit is 2 MB.');
        }
        return;
      }
      final bytes = await file.readAsBytes();
      // Reject unreadable files before saving them.
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 120);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (mounted) {
        setState(() {
        photo = bytes;
        remotePath = null;
      });
      }
    } catch (_) {
      if (mounted) {
        message(context, 'Unable to open that image. Try a JPG or PNG.');
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> submit() async {
    if (saving || picking) return;
    setState(() => showDateError = type == EntryType.date && date == null);
    if (!formKey.currentState!.validate() || showDateError) return;
    formKey.currentState!.save();
    final store = NotebookScope.of(context);
    final entry = NotebookEntry(
      id: widget.entry?.id ?? newId(),
      courseId: widget.course.id,
      title: title,
      content: content,
      type: type,
      eventDate: date,
      isBookmarked: bookmarked,
      createdAt: widget.entry?.createdAt ?? DateTime.now(),
      imageBase64: photo == null ? null : base64Encode(photo!),
      imagePath: remotePath,
    );
    setState(() => saving = true);
    final ok = await saveChange(context, () => store.saveEntry(entry));
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    return Scaffold(
      appBar: AppBar(title: Text(entry == null ? 'Add entry' : 'Edit entry')),
      body: SafeArea(
        child: PageWidth(
          width: 640,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${widget.course.code}  ·  ${widget.course.name}',
                    style: metaStyle.copyWith(
                      color: pine,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const FormLabel('Title'),
                  TextFormField(
                    key: const ValueKey('entry-title'),
                    initialValue: entry?.title,
                    decoration: const InputDecoration(
                      hintText: 'Give this entry a title',
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    validator: (v) => nonBlank(v, 'a title'),
                    onSaved: (v) => title = v!.trim(),
                  ),
                  const FormLabel('Entry type'),
                  DropdownButtonFormField<EntryType>(
                    initialValue: type,
                    isExpanded: true,
                    items: [
                      for (final t in EntryType.values)
                        DropdownMenuItem(
                          value: t,
                          child: Row(
                            children: [
                              Icon(t.symbol, size: 21, color: pine),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  t.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      type = value!;
                      showDateError = false;
                    }),
                  ),
                  const FormLabel('Content'),
                  TextFormField(
                    key: const ValueKey('entry-content'),
                    initialValue: entry?.content,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 5,
                    maxLines: 14,
                    decoration: InputDecoration(
                      hintText: type == EntryType.resource
                          ? 'Paste a link or describe the resource'
                          : 'Write your note here…',
                    ),
                    validator: (v) => nonBlank(v, 'the content'),
                    onSaved: (v) => content = v!.trim(),
                  ),
                  FormLabel(
                    type == EntryType.date
                        ? 'Event date'
                        : 'Event date (optional)',
                  ),
                  Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      side: BorderSide(color: showDateError ? danger : line),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: const Icon(Icons.event_outlined, color: pine),
                      title: Text(
                        date == null
                            ? 'Choose date'
                            : DateFormat.yMMMMd().format(date!),
                      ),
                      onTap: pickDate,
                      trailing: date == null
                          ? const Icon(Icons.expand_more)
                          : IconButton(
                              tooltip: 'Clear date',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => setState(() => date = null),
                            ),
                    ),
                  ),
                  if (showDateError)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Choose an event date for this entry.',
                        style: TextStyle(color: danger),
                      ),
                    ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Bookmark entry'),
                    value: bookmarked,
                    onChanged: (value) => setState(() => bookmarked = value),
                  ),
                  const Divider(),
                  const FormLabel('Image (optional)'),
                  if (photo != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        photo!,
                        height: 175,
                        fit: BoxFit.contain,
                        semanticLabel: 'Selected image',
                      ),
                    ),
                  if (photo == null && remotePath != null)
                    RemoteImage(
                      path: remotePath!,
                      builder: (bytes) => ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(bytes, height: 175, fit: BoxFit.contain),
                      ),
                    ),
                  Wrap(
                    spacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: picking ? null : pickPhoto,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: Text(
                          picking
                              ? 'Opening…'
                              : !hasPhoto
                              ? 'Attach image'
                              : 'Change image',
                        ),
                      ),
                      if (!hasPhoto)
                        const Text('Up to 2 MB', style: metaStyle)
                      else
                        TextButton(
                          onPressed: () => setState(() {
                            photo = null;
                            remotePath = null;
                          }),
                          child: const Text('Remove image'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 21),
                  SubmitButton(
                    text: entry == null ? 'Save entry' : 'Save changes',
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
