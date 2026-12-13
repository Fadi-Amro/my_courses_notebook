import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/notebook_store.dart';
import '../models.dart';
import 'common.dart';
import 'theme.dart';

class BookmarkButton extends StatelessWidget {
  final NotebookEntry entry;
  const BookmarkButton({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final store = NotebookScope.of(context);
    return IconButton(
      key: ValueKey('bookmark-${entry.id}'),
      tooltip: entry.isBookmarked ? 'Remove bookmark' : 'Bookmark entry',
      icon: Icon(
        entry.isBookmarked
            ? Icons.bookmark_rounded
            : Icons.bookmark_border_rounded,
        color: entry.isBookmarked ? pine : muted,
        size: 23,
      ),
      onPressed: () =>
          saveChange(context, () => store.toggleBookmark(entry.id)),
    );
  }
}

class EntryTile extends StatelessWidget {
  final NotebookEntry entry;
  final Course course;
  final VoidCallback onTap;
  final bool showCourse;
  final bool showContent;
  final bool calendar;

  const EntryTile({
    super.key,
    required this.entry,
    required this.course,
    required this.onTap,
    this.showCourse = true,
    this.showContent = false,
    this.calendar = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = covers[course.color];
    final date = calendar ? entry.eventDate! : entry.createdAt;
    final info = [
      if (showCourse) course.code,
      if (!calendar) entry.type.label,
      shortDate(date),
    ].join('  ·  ');
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('entry-${entry.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            children: [
              Container(
                width: calendar ? 53 : 43,
                height: calendar ? 60 : 43,
                decoration: BoxDecoration(
                  color: palette.background,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: calendar
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              DateFormat.MMM().format(date).toUpperCase(),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                                letterSpacing: .6,
                                color: palette.foreground,
                              ),
                            ),
                            Text(
                              '${date.day}',
                              style: TextStyle(
                                fontSize: 21,
                                height: 1.1,
                                color: palette.foreground,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Icon(
                        entry.type.symbol,
                        size: 24,
                        color: palette.foreground,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ink,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        height: 1.25,
                      ),
                    ),
                    if (showContent) ...[
                      const SizedBox(height: 4),
                      Text(
                        entry.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: metaStyle.copyWith(fontSize: 14),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      calendar ? '${course.name}  ·  ${shortDate(date)}' : info,
                      style: metaStyle.copyWith(fontSize: 12.5),
                    ),
                    if (!calendar &&
                        (entry.eventDate != null || entry.imageBase64 != null))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 5,
                          children: [
                            if (entry.eventDate != null) ...[
                              const Icon(
                                Icons.event_outlined,
                                size: 15,
                                color: pine,
                              ),
                              Text(
                                shortDate(entry.eventDate!),
                                style: metaStyle.copyWith(color: pine),
                              ),
                            ],
                            if (entry.imageBase64 != null)
                              const Icon(
                                Icons.image_outlined,
                                semanticLabel: 'Image attached',
                                color: muted,
                                size: 16,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              BookmarkButton(entry: entry),
            ],
          ),
        ),
      ),
    );
  }
}

class TypeFilter extends StatelessWidget {
  final EntryType? type;
  final ValueChanged<EntryType?> onChanged;
  const TypeFilter({super.key, required this.type, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: 'Filter by type',
      initialValue: type?.index ?? -1,
      onSelected: (value) =>
          onChanged(value == -1 ? null : EntryType.values[value]),
      itemBuilder: (context) => [
        const PopupMenuItem(value: -1, child: Text('All types')),
        for (final t in EntryType.values)
          PopupMenuItem(
            value: t.index,
            child: Row(
              children: [
                Icon(t.symbol, size: 21),
                const SizedBox(width: 12),
                Text(t.label),
              ],
            ),
          ),
      ],
      child: FilterPill(
        icon: Icons.tune_rounded,
        text: type?.label ?? 'All types',
        selected: type != null,
        arrow: true,
      ),
    );
  }
}

class FilterPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool selected;
  final bool arrow;
  const FilterPill({
    super.key,
    required this.icon,
    required this.text,
    required this.selected,
    this.arrow = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: selected ? pine : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: selected ? pine : line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (arrow) Icon(Icons.expand_more_rounded, color: color, size: 18),
        ],
      ),
    );
  }
}
