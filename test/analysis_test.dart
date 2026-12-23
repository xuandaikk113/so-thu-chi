import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/models.dart';
import 'package:so_thu_chi/screens/categories.dart';
import 'package:so_thu_chi/screens/edit.dart';
import 'package:so_thu_chi/screens/home.dart';
import 'package:so_thu_chi/screens/search.dart';
import 'package:so_thu_chi/screens/settings.dart';
import 'package:so_thu_chi/screens/stats.dart';
import 'package:so_thu_chi/text.dart';
import 'package:so_thu_chi/widgets.dart';

import 'ui.dart';

void main() {
  useStore();
  setUp(() => clock = () => DateTime(2026, 12, 22, 9));
  tearDown(() => clock = DateTime.now);

  Future<void> data(WidgetTester t) async {
    await add(t, 'Tiền nhà', 'Nhà cửa', 5000000, '2026-11-05');
    await add(t, 'Tiền nhà', 'Nhà cửa', 5000000, '2026-12-05');
    await add(t, 'Lẩu', 'Ăn uống', 700000, '2026-12-20');
    await add(t, 'Lương', 'Lương', 20000000, '2026-12-01');
  }

  Finder list() => find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
  Future<void> reveal(WidgetTester t, Finder f) => t.scrollUntilVisible(f, 200, scrollable: list());

  testWidgets('phân tích: nhận xét, dự kiến, danh mục xuất hiện nhiều và khoản lớn nhất', (t) async {
    await data(t);
    await show(t, StatsScreen(store: store));
    expect(find.text('So với cùng kỳ'), findsOneWidget);
    expect(find.text('+14%'), findsOneWidget);
    await tap(t, find.text('Phân tích'));
    expect(find.text('Chi nhiều hơn 14% so với cùng thời điểm kỳ trước.'), findsOneWidget);
    expect(find.text('Ăn uống tăng nhiều nhất: +700.000.'), findsOneWidget);
    expect(find.text('Nhà cửa chiếm nhiều nhất: 87,7% tổng chi.'), findsOneWidget);
    await reveal(t, find.textContaining('Dự kiến hết kỳ khoảng 5.700.000'));
    // Điểm neo của tháng: ngày 5 và 20 có khoản chi, và hôm nay (22).
    final line = t.widget<LineChart>(find.byType(LineChart)).data.lineBarsData.last;
    expect([for (final s in line.spots) if (line.dotData.checkToShowDot(s, line)) s.x + 1], [5, 20, 22]);
    expect(find.text('05/12'), findsOneWidget);
    await reveal(t, find.text('mới'));
    final frequent = find.ancestor(of: find.text('Danh mục xuất hiện nhiều'), matching: find.byType(ChartCard));
    await reveal(t, frequent);
    final food = find.descendant(of: frequent, matching: find.text('Ăn uống'));
    await t.ensureVisible(food);
    await t.pumpAndSettle();
    expect(find.descendant(of: frequent, matching: find.text('1 khoản')), findsNWidgets(2));
    await tap(t, food);
    expect(find.byType(RecordTile), findsOneWidget);
    expect(find.text('Lẩu'), findsOneWidget);
    await tap(t, find.byType(BackButton));
    await reveal(t, find.text('Để dành'));
    expect(find.text('71,5%'), findsOneWidget);
  });

  testWidgets('đổi thẻ giữ kỳ; kỳ trống vẫn có biểu đồ 6 tháng', (t) async {
    await data(t);
    await show(t, StatsScreen(store: store));
    await tap(t, find.byTooltip('Kỳ trước'));
    await tap(t, find.byTooltip('Kỳ trước'));
    await tap(t, find.text('Phân tích'));
    expect(find.text('Tháng 10/2026'), findsOneWidget);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('Thu và chi 6 tháng'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    await tap(t, find.text('Tổng quan'));
    expect(find.text('Tháng 10/2026'), findsOneWidget);
  });

  testWidgets('mọi kỳ, cả Chi và Thu, đều dựng được', (t) async {
    await data(t);
    await show(t, StatsScreen(store: store));
    await tap(t, find.text('Phân tích'));
    for (final k in ['Thu', 'Chi']) {
      await tap(t, find.text(k).first);
      for (final p in ['Ngày', 'Tuần', 'Tháng', 'Năm']) {
        await tap(t, find.text(p));
        for (final way in ['Kỳ sau', 'Kỳ trước', 'Kỳ trước']) {
          await tap(t, find.byTooltip(way));
          await reveal(t, find.text('Để dành'));
        }
      }
    }
  });

  testWidgets('chữ lớn không tràn khung, cả sáng và tối', (t) async {
    await data(t);
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final mode in ['light', 'dark']) {
      await t.runAsync(() => store.setSetting('theme_mode', mode));
      for (final screen in [
        HomeScreen(store: store),
        SearchScreen(store: store),
        SettingsScreen(store: store),
        EditScreen(store: store, record: store.records.first),
        CategoriesScreen(store: store),
        CategoryEditScreen(store: store, kind: Kind.expense, category: cat('Ăn uống')),
        StatsScreen(store: store),
      ]) {
        await show(t, KeyedSubtree(key: UniqueKey(), child: screen));
      }
      await t.drag(list(), const Offset(0, -900));
      await t.pumpAndSettle();
      await tap(t, find.text('Phân tích'));
      await reveal(t, find.text('Để dành'));
    }
  });
}
