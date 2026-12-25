import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/main.dart';
import 'package:so_thu_chi/screens/home.dart';
import 'package:so_thu_chi/screens/search.dart';
import 'package:so_thu_chi/screens/settings.dart';
import 'package:so_thu_chi/screens/stats.dart';
import 'package:so_thu_chi/text.dart';

import 'ui.dart';

void main() {
  useStore();

  Finder screen(Type type) => find.byType(type, skipOffstage: false);

  testWidgets('mở app hiện sẵn Trang chủ, rồi dựng lần lượt từng tab còn lại', (t) async {
    await t.pumpWidget(themedApp(AppShell(store: store), store));
    expect(screen(HomeScreen), findsOneWidget);
    const others = [StatsScreen, SearchScreen, SettingsScreen];
    int built() => others.where((s) => screen(s).evaluate().isNotEmpty).length;
    await t.pump(const Duration(milliseconds: 600));
    expect(built(), 0);
    expect(t.hasRunningAnimations, isFalse);
    for (var n = 1; n <= others.length; n++) {
      await t.pump(const Duration(milliseconds: 1000));
      expect(built(), n);
    }
  });

  testWidgets('đang có chuyển động thì chưa dựng tab ẩn', (t) async {
    await t.pumpWidget(themedApp(AppShell(store: store), store));
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(find.text('Cài đặt'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 150));
    expect(screen(StatsScreen), findsNothing);
    await t.pumpAndSettle();
    await t.pump(const Duration(milliseconds: 1000));
    expect(screen(StatsScreen), findsOneWidget);
  });

  testWidgets('đổi tab: các thẻ hiện ngay và trượt cùng lúc, biểu đồ mọc lên', (t) async {
    await add(t, 'phở', 'Ăn uống', 1000, isoDate(clock()));
    await add(t, 'cũ', 'Ăn uống', 1000, isoDate(DateTime(clock().year, clock().month, clock().day == 1 ? 2 : 1)));
    await show(t, AppShell(store: store));
    final cards = [find.text('phở'), find.text('cũ')];
    final places = [for (final c in cards) t.getTopLeft(c).dy];
    await tap(t, find.text('Cài đặt'));
    await t.tap(find.text('Trang chủ'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    for (final (i, c) in cards.indexed) {
      expect(t.getTopLeft(c).dy, greaterThan(places[i]));
      expect(find.ancestor(of: c, matching: find.byWidgetPredicate((w) => w is Opacity && w.opacity < 1)), findsNothing);
    }
    await t.pumpAndSettle();
    expect([for (final c in cards) t.getTopLeft(c).dy], places);

    await t.tap(find.text('Thống kê'));
    await t.pump();
    double bar() => t.widget<BarChart>(find.byType(BarChart)).data.barGroups.map((g) => g.barRods.first.toY).reduce(max);
    await t.pump(const Duration(milliseconds: 250));
    final growing = bar();
    await t.pumpAndSettle();
    expect(growing, lessThan(bar()));
  });

  testWidgets('chạm tab khác khi hiệu ứng mở app chưa xong vẫn hiện ngay', (t) async {
    await t.pumpWidget(themedApp(AppShell(store: store), store));
    await t.pump(const Duration(milliseconds: 100));
    await t.tap(find.text('Thống kê'));
    await t.pump();
    expect(find.byType(StatsScreen), findsOneWidget);
    await t.pumpAndSettle();
  });
}
