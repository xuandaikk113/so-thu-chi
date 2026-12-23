import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/main.dart';
import 'package:so_thu_chi/screens/home.dart';
import 'package:so_thu_chi/screens/search.dart';
import 'package:so_thu_chi/screens/settings.dart';
import 'package:so_thu_chi/screens/stats.dart';

import 'ui.dart';

void main() {
  useStore();

  Finder screen(Type type) => find.byType(type, skipOffstage: false);

  testWidgets('mở app chỉ dựng Trang chủ, xong hiệu ứng mới dựng các tab còn lại', (t) async {
    await t.pumpWidget(themedApp(AppShell(store: store), store));
    await t.pump(const Duration(milliseconds: 600));
    expect(screen(HomeScreen), findsOneWidget);
    for (final other in [StatsScreen, SearchScreen, SettingsScreen]) {
      expect(screen(other), findsNothing);
    }
    await t.pumpAndSettle();
    for (final other in [StatsScreen, SearchScreen, SettingsScreen]) {
      expect(screen(other), findsOneWidget);
    }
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
