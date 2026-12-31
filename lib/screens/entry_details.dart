import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/notebook_store.dart';
import '../models.dart';
import '../ui/common.dart';
import '../ui/remote_image.dart';
import '../ui/entry_widgets.dart';
import '../ui/theme.dart';
import 'ai_note_review.dart';
import 'entry_form.dart';

class EntryDetails extends StatelessWidget {
  final String entryId;
  const EntryDetails({super.key, required this.entryId});

  Future<void> remove(BuildContext context, NotebookEntry entry) async {
    final store = NotebookScope.of(context);
    final confirmed = await confirmDelete(
      context,
      'Delete entry?',
      '“${entry.title}” will be permanently removed from this notebook.',
    );
    if (!confirmed || !context.mounted) return;
    final ok = await saveChange(context, () => store.deleteEntry(entryId));
    if (ok && context.mounted) Navigator.pop(context);
  }

  Future<void> openLink(BuildContext context, Uri url) async {
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Keep the URL selectable in the note if a browser is unavailable.
    }
    if (context.mounted) {
      message(
        context,
        'Unable to open the link. You can copy it from the note.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final book = NotebookScope.of(context).notebook;
    final entry = book.entry(entryId);
    if (entry == null) return const Scaffold();
    final course = book.course(entry.courseId)!;
    final palette = covers[course.color];
    final links = RegExp(r'https?://[^\s<>]+', caseSensitive: false)
        .allMatches(entry.content)
        .map((m) => Uri.tryParse(m[0]!.replaceFirst(RegExp(r'[.,!?]+$'), '')))
        .whereType<Uri>()
        .where((url) => url.host.isNotEmpty)
        .toSet();
    final photo = entry.imageBase64 == null
        ? null
        : base64Decode(entry.imageBase64!);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Entry details'),
        actions: [
          BookmarkButton(entry: entry),
          IconButton(
            tooltip: 'Edit entry',
            onPressed: () =>
                openScreen(context, EntryForm(course: course, entry: entry)),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete entry',
            onPressed: () => remove(context, entry),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: PageWidth(
          width: 710,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 30),
            children: [
              Row(
                children: [
                  Icon(
                    courseIcons[course.icon],
                    size: 18,
                    color: palette.foreground,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${course.code}  ·  ${course.name}',
                      style: metaStyle.copyWith(
                        color: palette.foreground,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 19),
              SelectableText(
                entry.title,
                style: titleStyle.copyWith(fontSize: 29, height: 1.24),
              ),
              const SizedBox(height: 15),
              Wrap(
                spacing: 12,
                runSpacing: 9,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: palette.background,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Text(
                      entry.type.label,
                      style: TextStyle(
                        color: palette.foreground,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    'Created ${DateFormat.yMMMd().add_jm().format(entry.createdAt)}',
                    style: metaStyle,
                  ),
                ],
              ),
              if (entry.eventDate != null) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Icon(Icons.event_rounded, color: pine, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        DateFormat.yMMMMEEEEd().format(entry.eventDate!),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: pine,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 21),
              const Divider(),
              const SizedBox(height: 21),
              SelectableText(
                entry.content,
                style: const TextStyle(fontSize: 17, height: 1.6, color: ink),
              ),

              if (NotebookScope.of(context).isCloud) ...[
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 12),

                const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: pine),
                    SizedBox(width: 8),
                    Text(
                      'AI Tools',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: pine,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                FilledButton.icon(
                  onPressed: () => openScreen(
                    context,
                    AiNoteReviewScreen(entry: entry, action: 'summarize'),
                  ),
                  icon: const Icon(Icons.summarize_outlined),
                  label: const Text('Summarize with AI'),
                ),

                const SizedBox(height: 10),

                OutlinedButton.icon(
                  onPressed: () => openScreen(
                    context,
                    AiNoteReviewScreen(entry: entry, action: 'organize'),
                  ),
                  icon: const Icon(Icons.format_list_bulleted),
                  label: const Text('Organize with AI'),
                ),

                const SizedBox(height: 16),
              ],

              for (final link in links)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: OutlinedButton.icon(
                    onPressed: () => openLink(context, link),
                    icon: const Icon(Icons.open_in_new_rounded, size: 19),
                    label: Text(
                      'Open ${link.host}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              if (entry.imagePath != null) ...[
                const SizedBox(height: 20),
                RemoteImage(
                  path: entry.imagePath!,
                  builder: (bytes) => attachment(context, bytes),
                ),
              ] else if (photo != null) ...[
                const SizedBox(height: 20),
                attachment(context, photo),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget attachment(BuildContext context, Uint8List photo) => InkWell(
    onTap: () => showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              InteractiveViewer(
                maxScale: 5,
                child: Image.memory(photo, fit: BoxFit.contain),
              ),
              Align(
                alignment: Alignment.topRight,
                child: IconButton.filled(
                  tooltip: 'Close image',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: Image.memory(
        photo,
        fit: BoxFit.contain,
        semanticLabel: 'Open attached image',
        cacheWidth: 960,
        errorBuilder: (_, error, stack) =>
            const Text('This image could not be displayed.'),
      ),
    ),
  );
}
