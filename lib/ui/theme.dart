import 'package:flutter/material.dart';

import '../models.dart';

const paper = Color(0xFFFAF9F5);
const ink = Color(0xFF1B302B);
const pine = Color(0xFF185443);
const muted = Color(0xFF5E6C66);
const line = Color(0xFFE3E5DF);
const danger = Color(0xFFAF3832);

const titleStyle = TextStyle(
  fontFamily: 'Lora',
  fontWeight: FontWeight.w700,
  fontSize: 31,
  color: ink,
  height: 1.15,
  letterSpacing: -1,
);
const sectionStyle = TextStyle(
  fontSize: 19,
  fontWeight: FontWeight.bold,
  color: ink,
  letterSpacing: -.4,
);
const metaStyle = TextStyle(fontSize: 13, color: muted, height: 1.4);

class Cover {
  final String name;
  final Color background;
  final Color foreground;

  const Cover(this.name, this.background, this.foreground);
}

const covers = [
  Cover('Sage', Color(0xFFCEE6D7), Color(0xFF154E3F)),
  Cover('Apricot', Color(0xFFFAD8BD), Color(0xFF783719)),
  Cover('Lilac', Color(0xFFDFDCF7), Color(0xFF483B7A)),
  Cover('Honey', Color(0xFFF6E6AE), Color(0xFF68491B)),
  Cover('Sky', Color(0xFFCDE5F9), Color(0xFF1B4E71)),
  Cover('Rose', Color(0xFFF6D3DF), Color(0xFF7E354F)),
];

const courseIcons = [
  Icons.phone_android_rounded,
  Icons.memory_rounded,
  Icons.code_rounded,
  Icons.account_tree_outlined,
  Icons.menu_book_rounded,
  Icons.science_outlined,
  Icons.language_rounded,
  Icons.calculate_outlined,
  Icons.brush_outlined,
  Icons.business_center_outlined,
  Icons.psychology_outlined,
  Icons.music_note_outlined,
];

const iconNames = [
  'Mobile',
  'Processor',
  'Code',
  'Diagram',
  'Book',
  'Science',
  'Languages',
  'Math',
  'Art',
  'Business',
  'Psychology',
  'Music',
];

extension EntryVisuals on EntryType {
  IconData get symbol => switch (this) {
    EntryType.lecture => Icons.edit_note_rounded,
    EntryType.date => Icons.calendar_month_outlined,
    EntryType.announcement => Icons.campaign_outlined,
    EntryType.resource => Icons.link_rounded,
    EntryType.general => Icons.description_outlined,
  };
}

ThemeData notebookTheme() {
  final shapes = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: line),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'DM Sans',
    scaffoldBackgroundColor: paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: pine,
      primary: pine,
      onPrimary: Colors.white,
      surface: paper,
      onSurface: ink,
      onSurfaceVariant: muted,
      outlineVariant: line,
      error: danger,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: ink,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: ink,
        fontSize: 17,
        fontFamily: 'DM Sans',
        fontWeight: FontWeight.bold,
      ),
    ),
    dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: pine, width: 1.6),
      ),
      hintStyle: const TextStyle(color: Color(0xFF75817D), fontSize: 15),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(46, 48),
        shape: shapes,
        textStyle: const TextStyle(
          fontFamily: 'DM Sans',
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: ink,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 14,
        color: Colors.white,
      ),
    ),
  );
}
