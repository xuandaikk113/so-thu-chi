import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/main.dart';
import 'package:so_thu_chi/models.dart';
import 'package:so_thu_chi/store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

late AppStore store;

/// Mở kho trong bộ nhớ trước mỗi test.
void useStore() {
  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    store = await AppStore.open(inMemoryDatabasePath);
    await store.setSetting('language', 'vi'); // các test tìm theo chữ tiếng Việt
  });
  tearDown(() => store.close());
}

Category cat(String name) => store.categories.values.firstWhere((c) => c.name == name);

Future<void> add(WidgetTester t, String note, String category, int amount, String date) => t.runAsync(() =>
    store.saveRecord(Record(categoryId: cat(category).id, amount: amount, note: note, date: date, createdAt: 1)));

Future<void> show(WidgetTester t, Widget home) async {
  t.view.physicalSize = const Size(1080, 2400);
  t.view.devicePixelRatio = 2.625;
  addTearDown(t.view.reset);
  await t.pumpWidget(themedApp(home, store));
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.tap(f);
  await settle(t);
}

/// Cho SQLite thật chạy xong rồi vẽ lại.
Future<void> settle(WidgetTester t) async {
  await t.pump();
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await t.pumpAndSettle();
}
