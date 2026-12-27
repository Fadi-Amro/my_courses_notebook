import 'package:flutter_test/flutter_test.dart';
import 'package:my_courses_notebook/models.dart';

void main() {
  test('new IDs are valid UUID v4 values', () {
    final pattern = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    final first = newId();
    expect(pattern.hasMatch(first), isTrue);
    expect(newId(), isNot(first));
  });

  test('database JSON contains owner and image path, not Base64', () {
    final owner = newId();
    final id = newId();
    final path = '$owner/$id/example.png';
    final entry = NotebookEntry(
      id: id,
      courseId: newId(),
      title: 'Exam',
      content: 'Review Dart',
      type: EntryType.date,
      createdAt: DateTime.utc(2026, 12, 24, 9),
      eventDate: DateTime(2027, 1, 5),
      imageBase64: 'AAEC',
      isBookmarked: true,
    );
    final json = entry.toDatabaseJson(owner, path);
    expect(json['user_id'], owner);
    expect(json['image_path'], path);
    expect(json.containsKey('image'), isFalse);
    expect(json['event_date'], '2027-01-05');
    final loaded = NotebookEntry.fromJson(json);
    expect(loaded.imagePath, path);
    expect(loaded.imageBase64, isNull);
    expect(loaded.hasImage, isTrue);
    expect(loaded.toggleBookmark().imagePath, path);
    expect(loaded.toggleBookmark().isBookmarked, isFalse);
  });
}
