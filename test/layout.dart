import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/main.dart';
import 'package:so_thu_chi/models.dart';
import 'package:so_thu_chi/screens/categories.dart';
import 'package:so_thu_chi/screens/edit.dart';
import 'package:so_thu_chi/screens/records.dart';
import 'package:so_thu_chi/stats.dart';
import 'package:so_thu_chi/text.dart';

import 'ui.dart';

/// Kích thước theo dp. Tràn ở đâu thì Flutter tự báo lỗi và test hỏng.
const _screens = {
  'máy nhỏ cũ': Size(320, 568),
  'phổ thông 16:9': Size(360, 640),
  'Galaxy A/S': Size(360, 800),
  'Pixel': Size(412, 915),
  'chia đôi màn hình': Size(360, 380),
  'gập, màn ngoài': Size(344, 882),
  'gập, mở ra': Size(673, 841),
  'máy tính bảng ngang': Size(1280, 800),
};

void layoutTests(String language) {
  useStore();

  setUpAll(() async {
    // Phông mặc định của test có mọi chữ vuông, rộng gấp đôi thật.
    final fonts = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final f in ['regular', 'medium', 'bold']) {
      loader.addFont(File('$fonts/roboto-$f.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await loader.load();
  });

  for (final MapEntry(key: name, value: size) in _screens.entries) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('$language, không vỡ: $name ${size.width.toInt()}x${size.height.toInt()}, cỡ chữ $scale', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = size;
        // Thanh trạng thái có camera và thanh điều hướng 3 nút.
        t.view.padding = t.view.viewPadding = const FakeViewPadding(top: 40, bottom: 48);
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);

        final now = DateTime.now(), today = isoDate(now);
        await t.runAsync(() async {
          await store.setSetting('language', language);
          await store.setSetting('backup_enabled', '0');
          await store.saveCategory(cat('Cà phê').copyWith(name: 'Tên danh mục dài đủ 30 ký tự ạ'));
          final cats = [cat('Tên danh mục dài đủ 30 ký tự ạ'), cat('Lương'), cat('Ăn uống')];
          for (var i = 0; i < 9; i++) {
            await store.saveRecord(Record(
                categoryId: cats[i % 3].id,
                amount: i < 3 ? 999999999999 : 35000,
                note: i.isEven ? 'Ghi chú rất dài để thử xuống dòng trên màn hình hẹp, lần $i' : '',
                date: i < 6 ? today : isoDate(DateTime(now.year, now.month - 1, 1)),
                createdAt: i));
          }
        });

        Future<void> open(Widget w) async {
          await t.pumpWidget(themedApp(w, store));
          await t.pumpAndSettle();
        }

        // Kéo hết trang để các phần bên dưới cũng được dựng.
        Future<void> scroll() async {
          for (var i = 0; i < 8; i++) {
            await t.dragFrom(Offset(size.width / 2, size.height * 0.75), Offset(0, -size.height * 0.4));
            await t.pump(const Duration(milliseconds: 300));
          }
          for (var i = 0; i < 8; i++) {
            await t.dragFrom(Offset(size.width / 2, size.height * 0.45), Offset(0, size.height * 0.4));
            await t.pump(const Duration(milliseconds: 300));
          }
          await t.pumpAndSettle();
        }

        // Màn thấp thì mục cần chạm có thể phải cuộn mới thấy.
        Future<void> reach(Finder f) async {
          await t.ensureVisible(f);
          await t.pumpAndSettle();
          await tap(t, f);
        }

        await open(AppShell(key: UniqueKey(), store: store));
        await tap(t, find.byTooltip(tr('Sort', 'Sắp xếp')));
        await reach(find.textContaining(tr('high → low', 'cao → thấp')));
        await tap(t, find.text(monthLabel(now)));
        await reach(find.text(monthShort(now.month)));
        await scroll();
        for (final tab in [tr('Stats', 'Thống kê'), tr('Search', 'Tìm kiếm'), tr('Settings', 'Cài đặt')]) {
          await tap(t, find.text(tab).last);
          if (tab == tr('Stats', 'Thống kê')) {
            await scroll();
            await reach(find.text(tr('Report', 'Báo cáo')));
            await scroll();
            await reach(find.text(tr('Analysis', 'Phân tích')));
          }
          await scroll();
        }

        await open(EditScreen(key: UniqueKey(), store: store));
        // Nút Hủy nằm trên một dòng.
        expect(t.renderObject<RenderBox>(find.text(tr('Cancel', 'Hủy'))).size.height, lessThan(16 * scale * 2));
        // Luôn còn thấy ít nhất một hàng danh mục.
        expect(find.text(cat('Ăn uống').label).hitTestable(), findsOneWidget);
        await open(EditScreen(key: UniqueKey(), store: store, record: store.records.first));
        t.view.viewInsets = FakeViewPadding(bottom: size.height * 0.4);
        await t.pumpAndSettle();
        t.view.viewInsets = FakeViewPadding.zero;
        await open(CategoriesScreen(key: UniqueKey(), store: store));
        await open(CategoryEditScreen(
            key: UniqueKey(), store: store, kind: Kind.expense, category: cat('Tên danh mục dài đủ 30 ký tự ạ')));
        await scroll();
        await open(RecordsScreen(
            key: UniqueKey(), store: store, kind: Kind.expense, period: periodOf(PeriodType.month, now)));
      });
    }
  }
}
