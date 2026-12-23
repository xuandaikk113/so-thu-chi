import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/main.dart';
import 'package:so_thu_chi/screens/home.dart';
import 'package:so_thu_chi/screens/stats.dart';

import 'ui.dart';

void main() {
  useStore();

  testWidgets('đổi tab không dựng lại các màn hình, đổi ngôn ngữ thì có', (t) async {
    await show(t, AppShell(store: store));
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
}
