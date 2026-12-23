import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/main.dart';
import 'package:so_thu_chi/models.dart';
import 'package:so_thu_chi/query.dart';
import 'package:so_thu_chi/screens/categories.dart';
import 'package:so_thu_chi/store.dart';
import 'package:so_thu_chi/text.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'ui.dart';

final _vietnamese = RegExp('[À-ỹ]');

void main() {
  useStore();

  test('sổ mới mặc định tiếng Anh, mọi danh mục có sẵn đều có tên tiếng Anh', () async {
    await store.close();
    store = await AppStore.open(inMemoryDatabasePath);
    expect(english, isTrue);
    expect(store.categories.values.where((c) => _vietnamese.hasMatch(c.label)), isEmpty);
    expect((money(1234567), percent(0.125), entries(1), entries(2)), ('1,234,567', '12.5%', '1 entry', '2 entries'));
  });

  testWidgets('đổi ngôn ngữ trong Cài đặt: cả app đổi ngay, vẫn ở tab Cài đặt', (t) async {
    await t.runAsync(() => store.setSetting('language', 'en'));
    await show(t, AppShell(store: store));
    await tap(t, find.text('Settings'));
    expect(find.text('Appearance'), findsOneWidget);
    await tap(t, find.text('Tiếng Việt'));
    expect(store.setting('language'), 'vi');
    expect(find.text('Giao diện'), findsOneWidget);
    expect(find.text('Trang chủ'), findsOneWidget);
    expect(find.text('Chưa có khoản nào trong tháng này', skipOffstage: false), findsOneWidget);
    expect(Localizations.localeOf(t.element(find.text('Giao diện'))).languageCode, 'vi');
    await tap(t, find.text('English'));
    expect(find.text('Appearance'), findsOneWidget);
    // Không còn chữ Việt nào ngoài tên ngôn ngữ, kể cả ở các tab đang ẩn.
    final left = t
        .widgetList<Text>(find.byType(Text, skipOffstage: false))
        .map((w) => w.data ?? '')
        .where((s) => _vietnamese.hasMatch(s) && s != 'Tiếng Việt');
    expect(left, isEmpty);
  });

  testWidgets('tiếng Anh: sửa danh mục có sẵn mà không đổi tên thì giữ tên gốc', (t) async {
    await t.runAsync(() => store.setSetting('language', 'en'));
    await show(t, CategoryEditScreen(store: store, kind: Kind.expense, category: cat('Ăn uống')));
    await tap(t, find.byTooltip('coffee'));
    await tap(t, find.text('Save'));
    expect(cat('Ăn uống').icon, 'coffee');
    // Trùng với tên đang hiện của danh mục khác.
    await show(t, CategoryEditScreen(key: UniqueKey(), store: store, kind: Kind.expense));
    await t.enterText(find.byType(TextField), 'fuel');
    await tap(t, find.text('Save'));
    expect(find.text('A category with this name already exists'), findsOneWidget);
  });

  test('tìm theo tên danh mục đang hiện', () async {
    await store.setSetting('language', 'en');
    await store.saveRecord(
        Record(categoryId: cat('Xăng xe').id, amount: 1, note: '', date: '2026-12-01', createdAt: 1));
    expect(search(store.records, store.categories, const SearchFilter(text: 'fuel')).length, 1);
  });
}
