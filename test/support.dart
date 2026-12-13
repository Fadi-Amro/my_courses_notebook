import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:my_courses_notebook/data/notebook_store.dart';
import 'package:my_courses_notebook/main.dart';

// Widget tests run with a fake clock. Use a simple in-memory box here.
// The storage tests exercise the real Hive box on a temporary filesystem.
class MemoryBox implements Box<String> {
  final data = <dynamic, String>{};

  @override
  bool containsKey(dynamic key) => data.containsKey(key);

  @override
  String? get(dynamic key, {String? defaultValue}) => data[key] ?? defaultValue;

  @override
  Future<void> put(dynamic key, String value) async => data[key] = value;

  @override
  Future<void> putAll(Map<dynamic, String> entries) async =>
      data.addAll(entries);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<NotebookStore> launchNotebook(
  WidgetTester tester, {
  double width = 390,
  double height = 844,
  Key? boundary,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final store = NotebookStore(MemoryBox());
  await store.restore();
  await tester.pumpWidget(
    RepaintBoundary(
      key: boundary,
      child: NotebookApp(store: store),
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

Future<void> tapVisible(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder byId(String id) => find.byKey(ValueKey(id));
