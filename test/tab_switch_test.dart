import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/main.dart';
import 'package:so_thu_chi/models.dart';
import 'package:so_thu_chi/screens/home.dart';
import 'package:so_thu_chi/screens/stats.dart';
import 'package:so_thu_chi/text.dart';

import 'ui.dart';

void main() {
  useStore();

  testWidgets('đổi tab không dựng lại các màn hình, đổi ngôn ngữ thì có', (t) async {
    await show(t, AppShell(store: store));
    await t.pump(const Duration(milliseconds: 1000)); // tab Thống kê được dựng sau
    final home = find.byType(HomeScreen, skipOffstage: false), stats = find.byType(StatsScreen, skipOffstage: false);
    final before = (t.widget(home), t.widget(stats));
    await tap(t, find.text('Thống kê'));
    expect(t.widget(home), same(before.$1));
    expect(t.widget(stats), same(before.$2));
    await t.runAsync(() => store.setSetting('language', 'en'));
    await settle(t);
    expect(t.widget(stats), isNot(same(before.$2)));
    expect(find.text('Overview'), findsOneWidget);
  });

  testWidgets('tab ẩn đợi tới lúc mở mới cập nhật, kể cả sau khi khôi phục dữ liệu khác hẳn', (t) async {
    await add(t, 'cũ', 'Ăn uống', 1000, isoDate(clock()));
    await show(t, AppShell(store: store));
    await tap(t, find.text('Cài đặt'));
    await t.runAsync(() => store.replaceAll(
        [const Category(id: 900, kind: Kind.expense, name: 'Khác hẳn', icon: 'star', color: 0xFF257DE0)],
        [Record(id: 1, categoryId: 900, amount: 2000, note: 'mới', date: isoDate(clock()), createdAt: 1)]));
    await settle(t);
    expect(find.text('cũ', skipOffstage: false), findsWidgets);
    // Đổi giao diện khi tab ẩn còn giữ khoản của danh mục đã mất: không được lỗi.
    await tap(t, find.text('Tối'));
    for (final tab in ['Trang chủ', 'Tìm kiếm']) {
      await tap(t, find.text(tab));
      expect(find.text('mới'), findsOneWidget);
      expect(find.text('cũ'), findsNothing);
    }
    await tap(t, find.text('Thống kê'));
    expect(find.text('Khác hẳn'), findsOneWidget);
  });
}
