import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/blocks.dart';
import 'package:so_thu_chi/icons.dart';
import 'package:so_thu_chi/main.dart';
import 'package:so_thu_chi/screens/edit.dart';
import 'package:so_thu_chi/screens/search.dart';
import 'package:so_thu_chi/screens/settings.dart';
import 'package:so_thu_chi/theme.dart';
import 'package:so_thu_chi/widgets.dart';

import 'ui.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
}

void main() {
  useStore();

  test('chữ đọc được ở cả hai chế độ', () {
    for (final b in Brightness.values) {
      final t = appTheme(b), s = t.colorScheme, c = t.extension<AppColors>()!;
      final pairs = {
        for (final (n, bg) in [('nền', s.surface), ('thẻ', c.card), ('nền phụ', c.soft)]) ...{
          'chữ/$n': (s.onSurface, bg),
          'chữ phụ/$n': (c.muted, bg),
          'nhấn/$n': (s.primary, bg),
          'thu/$n': (c.income, bg),
          'lỗi/$n': (s.error, bg),
        },
        'chữ/rãnh': (s.onSurface, c.line),
        'nút': (s.onPrimary, s.primary),
        'xóa': (s.onError, s.error),
        for (final g in brandGradient.colors) 'gradient $g': (onBrand, g),
      };
      for (final e in pairs.entries) {
        expect(contrast(e.value.$1, e.value.$2), greaterThanOrEqualTo(4.5), reason: '$b ${e.key}');
      }
    }
    for (final p in palette) {
      expect(contrast(readableOn(Color(p)), Color(p)), greaterThanOrEqualTo(4.5), reason: '$p');
    }
  });

  testWidgets('đổi giao diện: áp dụng ngay và được lưu; giá trị lạ thì theo hệ thống', (t) async {
    Brightness now() => Theme.of(t.element(find.byType(SettingsScreen))).brightness;
    await show(t, SettingsScreen(store: store));
    expect(now(), Brightness.light);
    await tap(t, find.text('Tối'));
    expect((now(), store.setting('theme_mode')), (Brightness.dark, 'dark'));
    await tap(t, find.text('Hệ thống'));
    expect(now(), Brightness.light);
    await t.runAsync(() => store.setSetting('theme_mode', 'lạ'));
    expect(themeModeOf(store), ThemeMode.system);
  });

  testWidgets('nút khối: gọi một lần, lún mà không đổi kích thước', (t) async {
    var taps = 0;
    await show(t, Center(child: Block(onTap: () => taps++, child: const SizedBox.square(dimension: 50))));
    final size = t.getSize(find.byType(Block)), top = t.getTopLeft(find.byType(InkWell)).dy;
    final g = await t.startGesture(t.getCenter(find.byType(InkWell)));
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.byType(InkWell)).dy, top + 4);
    expect(t.getSize(find.byType(Block)), size);
    await g.up();
    await t.pumpAndSettle();
    expect((t.getTopLeft(find.byType(InkWell)).dy, taps), (top, 1));
  });

  testWidgets('lưới danh mục: tên dài không làm lệch icon', (t) async {
    await t.runAsync(() => store.saveCategory(cat('Cà phê').copyWith(name: 'Tên danh mục rất dài phải cắt')));
    await show(t, EditScreen(store: store));
    final tops = [for (var i = 0; i < 4; i++) t.getTopLeft(find.byType(CategoryIcon).at(i)).dy];
    expect(tops.toSet().length, 1);
    final line = t.getSize(find.text('Ăn uống')).height;
    expect(t.getSize(find.text('Tên danh mục rất dài phải cắt')).height, line);
  });

  testWidgets('đổi tab liên tục khi hiệu ứng còn chạy vẫn ra đúng trang', (t) async {
    await show(t, AppShell(store: store));
    for (final tab in ['Thống kê', 'Cài đặt', 'Trang chủ', 'Tìm kiếm']) {
      await t.tap(find.text(tab).last);
      await t.pump(const Duration(milliseconds: 30));
    }
    await t.pumpAndSettle();
    expect(find.byType(SearchScreen).hitTestable(), findsOneWidget);
  });
}
