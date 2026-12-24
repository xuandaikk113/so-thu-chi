import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:so_thu_chi/main.dart';
import 'package:so_thu_chi/screens/edit.dart';
import 'package:so_thu_chi/screens/search.dart';
import 'package:so_thu_chi/text.dart';
import 'package:so_thu_chi/widgets.dart';

import 'ui.dart';

void main() {
  useStore();
  Future<void> data(WidgetTester t) async {
    await add(t, 'Đổ xăng', 'Xăng xe', 50000, '2026-12-01');
    await add(t, 'Đổ xăng về quê', 'Du lịch', 200000, '2026-12-02');
    await add(t, 'Lương', 'Lương', 9000000, '2026-12-03');
  }

  testWidgets('gõ không dấu ra ngay kết quả và tổng', (t) async {
    await data(t);
    await show(t, SearchScreen(store: store));
    expect(find.byType(RecordTile), findsNWidgets(3));
    await t.enterText(find.byType(TextField), 'do xang');
    await t.pumpAndSettle();
    expect(find.byType(RecordTile), findsNWidgets(2));
    expect(find.textContaining('2 khoản'), findsOneWidget);
    expect(find.text('250.000'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'xang xe');
    await t.pumpAndSettle();
    expect(find.byType(RecordTile), findsOneWidget);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pumpAndSettle();
    expect(find.text('Không tìm thấy khoản nào'), findsOneWidget);
  });

  testWidgets('lọc danh mục và loại', (t) async {
    await data(t);
    await show(t, SearchScreen(store: store));
    await tap(t, find.text('Danh mục'));
    await tap(t, find.widgetWithText(CategoryCell, 'Du lịch'));
    await tap(t, find.text('Xong'));
    expect(find.byType(RecordTile), findsOneWidget);
    await tap(t, find.text('Thu').first);
    expect(find.text('Đổ xăng về quê'), findsNothing);
    expect(find.byType(RecordTile), findsOneWidget, reason: 'đổi loại thì bỏ danh mục khác loại');
  });

  testWidgets('xếp theo tiền: cao → thấp, chạm nữa thì thấp → cao, bấm x về theo ngày', (t) async {
    await add(t, 'vừa', 'Xăng xe', 50000, '2026-12-03');
    await add(t, 'nhỏ', 'Xăng xe', 20000, '2026-12-02');
    await add(t, 'lớn', 'Xăng xe', 90000, '2026-12-01');
    await show(t, SearchScreen(store: store));
    List<String> order() => t.widgetList<RecordTile>(find.byType(RecordTile)).map((r) => r.record.note).toList();
    expect(order(), ['vừa', 'nhỏ', 'lớn']);
    await tap(t, find.text('Số tiền'));
    expect(order(), ['lớn', 'vừa', 'nhỏ']);
    await tap(t, find.text('Cao → thấp'));
    expect(order(), ['nhỏ', 'vừa', 'lớn']);
    await tap(t, find.byTooltip('Xếp theo ngày'));
    expect(order(), ['vừa', 'nhỏ', 'lớn']);
    expect(find.text('Số tiền'), findsOneWidget);
  });

  testWidgets('sửa rồi quay lại, đổi tab: giữ từ khóa', (t) async {
    await data(t);
    await show(t, AppShell(store: store));
    await tap(t, find.text('Tìm kiếm'));
    await t.enterText(find.byType(TextField), 'do xang');
    await t.pumpAndSettle();
    await tap(t, find.text('Đổ xăng về quê'));
    expect(find.byType(EditScreen), findsOneWidget);
    await tap(t, find.text('Hủy'));
    await tap(t, find.text('Thống kê'));
    await tap(t, find.text('Tìm kiếm'));
    expect(find.text('do xang'), findsOneWidget);
    expect(find.byType(RecordTile), findsNWidgets(2));
  });

  testWidgets('mở lại app sang tháng mới: Trang chủ và màn Thêm theo ngày mới', (t) async {
    addTearDown(() => clock = DateTime.now);
    clock = () => DateTime(2026, 12, 31, 23, 50);
    await show(t, AppShell(store: store));
    expect(find.text('Tháng 12/2026'), findsWidgets);
    clock = () => DateTime(2027, 1, 1, 8);
    for (final s in ['inactive', 'hidden', 'paused', 'hidden', 'inactive', 'resumed']) {
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.values.byName(s));
    }
    await settle(t);
    expect(find.text('Tháng 1/2027'), findsWidgets);
    clock = () => DateTime(2026, 12, 31, 23, 50);
    await show(t, EditScreen(store: store));
    clock = () => DateTime(2027, 1, 1, 0, 10);
    await tap(t, find.text('Ăn uống'));
    await tap(t, find.byKey(const ValueKey('key5')));
    await tap(t, find.byKey(const ValueKey('key✓')));
    expect(store.records.single.date, '2027-01-01');
  });
}
