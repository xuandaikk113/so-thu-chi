import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/models.dart';
import 'package:so_thu_chi/screens/edit.dart';
import 'package:so_thu_chi/screens/home.dart';
import 'package:so_thu_chi/text.dart';
import 'package:so_thu_chi/widgets.dart';

import 'ui.dart';

void main() {
  useStore();
  final today = isoDate(DateTime.now());
  Finder key(String k) => find.byKey(ValueKey('key$k'));
  bool canSave(WidgetTester t) => t.widget<InkWell>(find.descendant(of: key('✓'), matching: find.byType(InkWell))).onTap != null;

  testWidgets('cần danh mục và số tiền mới lưu được', (t) async {
    await show(t, EditScreen(store: store));
    expect(canSave(t), isFalse);
    for (final k in ['3', '5', '000']) {
      await tap(t, key(k));
    }
    expect(find.text('35.000'), findsOneWidget);
    expect(canSave(t), isFalse);
    await tap(t, find.text('Ăn uống'));
    expect(canSave(t), isTrue);
    await tap(t, key('+'));
    expect(canSave(t), isFalse);
    await tap(t, key('5'));
    await tap(t, key('✓'));
    final r = store.records.single;
    expect((r.amount, r.categoryId, r.date), (35005, cat('Ăn uống').id, today));
  });

  testWidgets('chạm gợi ý điền đủ, không ghi đè tiền đã nhập', (t) async {
    await add(t, 'Cà phê sáng', 'Cà phê', 35000, today);
    await show(t, EditScreen(store: store));
    await t.enterText(find.byType(TextField), 'ca');
    await settle(t);
    await tap(t, find.textContaining('Cà phê sáng'));
    expect(t.widget<TextField>(find.byType(TextField)).controller!.text, 'Cà phê sáng');
    await tap(t, key('✓'));
    expect(store.records.length, 2);
    expect(store.records.every((r) => r.amount == 35000 && r.categoryId == cat('Cà phê').id), isTrue);

    await show(t, EditScreen(key: UniqueKey(), store: store));
    await tap(t, key('9'));
    await t.enterText(find.byType(TextField), 'ca');
    await settle(t);
    await tap(t, find.textContaining('Cà phê sáng'));
    await tap(t, key('✓'));
    expect(store.records.map((r) => r.amount).toList()..sort(), [9, 35000, 35000]);
  });

  testWidgets('sửa khoản có danh mục đã ẩn vẫn giữ danh mục', (t) async {
    await add(t, 'x', 'Đi chợ', 1000, today);
    await t.runAsync(() => store.saveCategory(cat('Đi chợ').copyWith(hidden: true)));
    await show(t, EditScreen(store: store, record: store.records.single));
    expect(find.text('Đi chợ'), findsOneWidget);
    await tap(t, key('2'));
    await tap(t, key('✓'));
    expect((store.records.single.amount, store.records.single.categoryId), (10002, cat('Đi chợ').id));
  });

  testWidgets('đổi sang Thu thì phải chọn lại danh mục', (t) async {
    await add(t, 'x', 'Đi chợ', 1000, today);
    await show(t, EditScreen(store: store, record: store.records.single));
    await tap(t, find.text('Thu'));
    expect(canSave(t), isFalse);
    await tap(t, find.text('Lương'));
    await tap(t, key('✓'));
    expect(store.categories[store.records.single.categoryId]!.kind, Kind.income);
  });

  testWidgets('xóa phải hỏi lại', (t) async {
    await add(t, 'x', 'Đi chợ', 1000, today);
    await show(t, EditScreen(store: store, record: store.records.single));
    await tap(t, find.byTooltip('Xóa'));
    await tap(t, find.text('Hủy').last);
    expect(store.records.length, 1);
    await tap(t, find.byTooltip('Xóa'));
    await tap(t, find.text('Xóa').last);
    expect(store.records, isEmpty);
  });

  testWidgets('trang chủ: tổng tháng, vuốt xóa phải hỏi lại, hoàn tác được', (t) async {
    await add(t, 'Phở', 'Ăn uống', 45000, today);
    await add(t, '', 'Lương', 9000000, today);
    await add(t, 'Năm xưa', 'Ăn uống', 1, '2020-01-01');
    await show(t, HomeScreen(store: store));
    expect(find.text('8.955.000'), findsOneWidget);
    expect(find.text('Năm xưa'), findsNothing);
    expect(find.text('Lương'), findsOneWidget);
    await t.drag(find.text('Phở'), const Offset(-500, 0));
    await settle(t);
    await tap(t, find.text('Hủy'));
    expect(find.text('Phở').hitTestable(), findsOneWidget);
    expect(store.records.length, 3);
    await t.drag(find.text('Phở'), const Offset(-500, 0));
    await settle(t);
    await tap(t, find.text('Xóa'));
    expect(find.text('Phở'), findsNothing);
    expect(store.records.length, 2);
    await tap(t, find.text('Hoàn tác'));
    expect(find.text('Phở'), findsOneWidget);
  });
  testWidgets('bàn phím chữ mở thì hiện gợi ý, đóng bằng nút Back thì phím số trở lại', (t) async {
    for (var i = 0; i < 6; i++) {
      await add(t, 'Cà phê $i', 'Cà phê', 35000, today);
    }
    await show(t, EditScreen(store: store));
    t.view.physicalSize = const Size(1080, 1920);
    await t.tap(find.byType(TextField));
    await t.enterText(find.byType(TextField), 'ca');
    t.view.viewInsets = const FakeViewPadding(bottom: 870);
    await t.pumpAndSettle();
    expect(key('✓'), findsNothing);
    expect(find.textContaining('Cà phê 5').hitTestable(), findsOneWidget);
    t.view.viewInsets = FakeViewPadding.zero;
    await t.pumpAndSettle();
    expect(key('✓').hitTestable(), findsOneWidget);
  });

  testWidgets('chọn nhầm danh mục khác vẫn chọn lại được danh mục đã ẩn', (t) async {
    await add(t, 'x', 'Đi chợ', 1000, today);
    await t.runAsync(() => store.saveCategory(cat('Đi chợ').copyWith(hidden: true)));
    await show(t, EditScreen(store: store, record: store.records.single));
    await tap(t, find.text('Ăn uống'));
    expect(find.text('Đi chợ'), findsOneWidget);
  });

  testWidgets('trang chủ: sắp xếp theo tiền và theo danh mục, rồi về mặc định', (t) async {
    await add(t, 'Phở', 'Ăn uống', 45000, today);
    await add(t, 'Bún', 'Ăn uống', 30000, today);
    await add(t, 'Xăng', 'Xăng xe', 90000, today);
    await show(t, HomeScreen(store: store));
    List<String> order() => [for (final r in t.widgetList<RecordTile>(find.byType(RecordTile))) r.record.note];
    final usual = order();
    Future<void> sort(String label) async {
      await tap(t, find.byTooltip('Sắp xếp'));
      await tap(t, find.text(label));
    }

    await sort('Tiền: cao → thấp');
    expect(order(), ['Xăng', 'Phở', 'Bún']);
    await sort('Tiền: thấp → cao');
    expect(order(), ['Bún', 'Phở', 'Xăng']);
    await sort('Gom theo danh mục');
    expect(find.text('Ăn uống · 2 khoản'), findsOneWidget);
    expect(order().last, 'Xăng');
    await sort('Mặc định (theo ngày)');
    expect(order(), usual);
  });
}
