import 'package:uuid/uuid.dart';

enum EntryType {
  lecture('Lecture note'),
  date('Important date'),
  announcement('Announcement'),
  resource('Resource'),
  general('General note');

  const EntryType(this.label);
  final String label;
}

String newId() => const Uuid().v4();

// Event dates represent calendar days. Creation times represent instants.
DateTime dayOnly(DateTime date) => DateTime(date.year, date.month, date.day);

class Course {
  final String id;
  final String name;
  final String code;
  final String instructor;
  final String description;
  final int color;
  final int icon;

  const Course({
    required this.id,
    required this.name,
    required this.code,
    required this.instructor,
    required this.description,
    required this.color,
    required this.icon,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'code': code,
    'instructor': instructor,
    'description': description,
    'color': color,
    'icon': icon,
  };

  factory Course.fromJson(Map<String, dynamic> json) => Course(
    id: json['id'],
    name: json['name'],
    code: json['code'],
    instructor: json['instructor'],
    description: json['description'],
    color: json['color'],
    icon: json['icon'],
  );
}

class NotebookEntry {
  final String id;
  final String courseId;
  final String title;
  final String content;
  final EntryType type;
  final DateTime createdAt;
  final DateTime? eventDate;
  final bool isBookmarked;
  final String? imageBase64;
  final String? imagePath;

  bool get hasImage => imageBase64 != null || imagePath != null;

  const NotebookEntry({
    required this.id,
    required this.courseId,
    required this.title,
    required this.content,
    required this.type,
    required this.createdAt,
    this.eventDate,
    this.isBookmarked = false,
    this.imageBase64,
    this.imagePath,
  });

  NotebookEntry toggleBookmark() => NotebookEntry(
    id: id,
    courseId: courseId,
    title: title,
    content: content,
    type: type,
    createdAt: createdAt,
    eventDate: eventDate,
    isBookmarked: !isBookmarked,
    imageBase64: imageBase64,
    imagePath: imagePath,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'course_id': courseId,
    'title': title,
    'content': content,
    'type': type.name,
    'created_at': createdAt.toUtc().toIso8601String(),
    'event_date': eventDate?.toIso8601String().split('T').first,
    'is_bookmarked': isBookmarked,
    'image': imageBase64,
    if (imagePath != null) 'image_path': imagePath,
  };

  /// Database JSON contains a private Storage object path, never Base64.
  Map<String, dynamic> toDatabaseJson(String userId, String? path) => {
    ...(toJson()..remove('image')),
    'user_id': userId,
    'image_path': path,
  };

  factory NotebookEntry.fromJson(Map<String, dynamic> json) => NotebookEntry(
    id: json['id'],
    courseId: json['course_id'],
    title: json['title'],
    content: json['content'],
    type: EntryType.values.byName(json['type']),
    createdAt: DateTime.parse(json['created_at']).toLocal(),
    eventDate: json['event_date'] == null
        ? null
        : DateTime.parse(json['event_date']),
    isBookmarked: json['is_bookmarked'],
    imageBase64: json['image'],
    imagePath: json['image_path'],
  );
}

class Notebook {
  final String name;
  final String email;
  final List<Course> courses;
  final List<NotebookEntry> entries;

  const Notebook({
    required this.name,
    required this.email,
    this.courses = const [],
    this.entries = const [],
  });

  Course? course(String id) => courses.where((c) => c.id == id).firstOrNull;
  NotebookEntry? entry(String id) =>
      entries.where((e) => e.id == id).firstOrNull;

  Notebook copyWith({List<Course>? courses, List<NotebookEntry>? entries}) {
    return Notebook(
      name: name,
      email: email,
      courses: courses ?? this.courses,
      entries: entries ?? this.entries,
    );
  }

  List<NotebookEntry> findEntries({
    String? courseId,
    EntryType? type,
    String query = '',
    bool? bookmarked,
    bool datedOnly = false,
  }) {
    final search = query.trim().toLowerCase();
    final results = entries.where((e) {
      return (courseId == null || e.courseId == courseId) &&
          (type == null || e.type == type) &&
          (bookmarked == null || e.isBookmarked == bookmarked) &&
          (!datedOnly || e.eventDate != null) &&
          (e.title.toLowerCase().contains(search) ||
              e.content.toLowerCase().contains(search));
    }).toList();
    results.sort((a, b) {
      if (datedOnly) {
        final order = a.eventDate!.compareTo(b.eventDate!);
        if (order != 0) return order;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return results;
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'courses': courses.map((c) => c.toJson()).toList(),
    'entries': entries.map((e) => e.toJson()).toList(),
  };

  factory Notebook.fromJson(Map<String, dynamic> json) => Notebook(
    name: json['name'],
    email: json['email'],
    courses: [for (final c in json['courses']) Course.fromJson(c)],
    entries: [for (final e in json['entries']) NotebookEntry.fromJson(e)],
  );
}
