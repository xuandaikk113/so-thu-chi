import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/screens/stats.dart';
import 'package:so_thu_chi/text.dart';
import 'package:so_thu_chi/widgets.dart';

import 'ui.dart';

void main() {
  useStore();
  final now = DateTime.now();
  final today = isoDate(now);

  testWidgets('đổi kỳ, biểu đồ và chênh lệch', (t) async {
    await add(t, 'a', 'Ăn uống', 30000, today);
    await add(t, 'b', 'Đi lại', 10000, today);
    await show(t, StatsScreen(store: store));
    expect(find.text('40.000'), findsWidgets);
    expect(find.byType(BarChart), findsOneWidget);
    expect(find.byType(PieChart), findsOneWidget);
    expect(find.text('75,0%'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    await tap(t, find.text('Ngày'));
    expect(find.byType(BarChart), findsNothing);
    await add(t, 'c', 'Ăn uống', 20000, isoDate(DateTime(now.year, now.month, now.day - 1)));
    await t.pumpAndSettle();
    expect(find.text('+100%'), findsOneWidget);
    await tap(t, find.byTooltip('Kỳ trước'));
    expect(find.text('20.000'), findsWidgets);
    await tap(t, find.text('Thu'));
    expect(find.byType(EmptyState), findsOneWidget);
  });

  testWidgets('chạm danh mục ra đúng các khoản trong kỳ', (t) async {
    await add(t, 'trong kỳ', 'Ăn uống', 30000, today);
    await add(t, 'khác danh mục', 'Đi lại', 10000, today);
    await add(t, 'khác kỳ', 'Ăn uống', 1, '2020-01-01');
    await show(t, StatsScreen(store: store));
    await t.scrollUntilVisible(find.text('Ăn uống'), 200);
    await t.pumpAndSettle();
    await tap(t, find.text('Ăn uống'));
    expect(find.byType(RecordTile), findsOneWidget);
    expect(find.text('trong kỳ'), findsOneWidget);
  });
}
