import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/notebook_store.dart';

import '../models.dart';
import 'theme.dart';

Future<T?> openScreen<T>(BuildContext context, Widget screen) {
  return Navigator.of(
    context,
  ).push<T>(MaterialPageRoute<T>(builder: (_) => screen));
}

void message(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<bool> saveChange(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    // Read the scope before awaiting; a successful logout may remove this route.
    final store = NotebookScope.of(context);
    await action();
    final notice = store.takeNotice();
    if (notice != null && context.mounted) message(context, notice);
    return true;
  } on FormatException catch (error) {
    if (context.mounted) message(context, error.message);
    return false;
  } catch (_) {
    if (context.mounted) {
      message(
        context,
        'Could not complete the operation. Check your connection and try again.',
      );
    }
    return false;
  }
}

Future<bool> confirmDelete(
  BuildContext context,
  String title,
  String detail,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(detail),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: danger),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

String shortDate(DateTime value) {
  final today = dayOnly(DateTime.now());
  final day = dayOnly(value);
  if (today == day) return 'Today';
  if (DateTime(today.year, today.month, today.day - 1) == day) {
    return 'Yesterday';
  }
  if (DateTime(today.year, today.month, today.day + 1) == day) {
    return 'Tomorrow';
  }
  return (today.year == day.year ? DateFormat.MMMd() : DateFormat.yMMMd())
      .format(day);
}

String countLabel(int count) => count == 1 ? '1 entry' : '$count entries';

class PageWidth extends StatelessWidget {
  final Widget child;
  final double width;
  const PageWidth({super.key, required this.child, this.width = 830});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: child,
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String hint;
  final Widget? action;
  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.hint,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 38),
      child: Column(
        children: [
          CircleAvatar(
            backgroundColor: covers.first.background,
            radius: 32,
            child: Icon(icon, color: pine, size: 30),
          ),
          const SizedBox(height: 16),
          Text(title, style: sectionStyle, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            hint,
            style: metaStyle.copyWith(fontSize: 15),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[const SizedBox(height: 18), action!],
        ],
      ),
    );
  }
}

class SearchBox extends StatefulWidget {
  final String hint;
  final ValueChanged<String> onChanged;

  const SearchBox({super.key, required this.hint, required this.onChanged});

  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  final query = TextEditingController();

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: query,
      onChanged: widget.onChanged,
      textInputAction: TextInputAction.search,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search_rounded, size: 23),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        suffixIcon: query.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  query.clear();
                  widget.onChanged('');
                },
              ),
      ),
    );
  }
}

class FormLabel extends StatelessWidget {
  final String text;
  const FormLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 17, bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          color: ink,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }
}

String? nonBlank(String? value, String field) {
  if (value == null || value.trim().isEmpty) return 'Enter $field.';
  return null;
}

class SubmitButton extends StatelessWidget {
  final String text;
  final bool saving;
  final VoidCallback onPressed;

  const SubmitButton({
    super.key,
    required this.text,
    required this.saving,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: saving ? null : onPressed,
        child: saving
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(text),
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onTap;
  final bool small;
  const SectionHeading({
    super.key,
    required this.title,
    required this.action,
    required this.onTap,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final label = Text(title, style: small ? sectionStyle : titleStyle);
    final button = FilledButton.icon(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 42),
        padding: const EdgeInsets.symmetric(horizontal: 14),
      ),
      icon: const Icon(Icons.add_rounded, size: 20),
      label: Text(action),
      onPressed: onTap,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <
            (small ? 235 : 306) * MediaQuery.textScalerOf(context).scale(1)) {
          return Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [label, button],
          );
        }
        return Row(
          children: [
            Expanded(child: label),
            button,
          ],
        );
      },
    );
  }
}
