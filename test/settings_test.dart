import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/backup.dart';
import 'package:so_thu_chi/models.dart';
import 'package:so_thu_chi/screens/categories.dart';
import 'package:so_thu_chi/screens/settings.dart';

import 'ui.dart';

void main() {
  useStore();
  void picked(Object? Function() f) => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(backupChannel, (_) async => f());

  testWidgets('chu kỳ sao lưu: chọn sẵn và tự nhập', (t) async {
    await show(t, SettingsScreen(store: store));
    expect(find.text('Mỗi 7 ngày'), findsOneWidget);
    expect(find.textContaining('HAJICON'), findsOneWidget, reason: 'Flaticon bắt buộc ghi nguồn');
    await tap(t, find.text('Chu kỳ'));
    await tap(t, find.text('Mỗi 5 ngày'));
    expect(store.setting('backup_days'), '5');
    for (final (input, saved) in [('0', '5'), ('400', '5'), ('', '5'), ('10', '10')]) {
      await tap(t, find.text('Chu kỳ'));
      await tap(t, find.text('Tự nhập…'));
      await t.enterText(find.byType(TextField), input);
      await tap(t, find.text('Lưu'));
      expect(store.setting('backup_days'), saved, reason: input);
      if (input != '10') await tap(t, find.text('Hủy').last);
    }
    await tap(t, find.byType(Switch));
    expect(backupEnabled(store), isFalse);
  });

  testWidgets('khôi phục: file lỗi giữ dữ liệu, file đúng thì hỏi trước', (t) async {
    await add(t, 'cũ', 'Ăn uống', 1000, '2026-12-01');
    final good = encodeBackup(store);
    await add(t, 'mới', 'Ăn uống', 1000, '2026-12-01');
    await show(t, SettingsScreen(store: store));
    picked(() => 'hỏng');
    await tap(t, find.text('Khôi phục từ file'));
    expect(find.textContaining('hỏng'), findsOneWidget);
    expect(store.records.length, 2);
    picked(() => good);
    await tap(t, find.text('Khôi phục từ file'));
    expect(find.textContaining('2 khoản hiện có'), findsOneWidget);
    await tap(t, find.text('Khôi phục').last);
    expect(store.records.single.note, 'cũ');
  });

  testWidgets('sao lưu ngay lỗi thì báo', (t) async {
    await add(t, 'x', 'Ăn uống', 1000, '2026-12-01');
    await show(t, SettingsScreen(store: store));
    picked(() => throw PlatformException(code: 'io', message: 'đầy bộ nhớ'));
    await tap(t, find.text('Sao lưu ngay'));
    expect(find.textContaining('đầy bộ nhớ'), findsWidgets);
    expect(store.setting('backup_last'), isNull);
  });

  testWidgets('tên danh mục trống hoặc trùng bị từ chối', (t) async {
    await show(t, CategoryEditScreen(store: store, kind: Kind.expense));
    for (final name in ['  ', 'ăn uống']) {
      await t.enterText(find.byType(TextField), name);
      await tap(t, find.text('Lưu'));
      expect(store.categories.length, 28, reason: name);
    }
    await t.enterText(find.byType(TextField), 'Trà sữa');
    await tap(t, find.byTooltip('coffee'));
    await tap(t, find.text('Lưu'));
    expect(cat('Trà sữa').icon, 'coffee');
  });

  testWidgets('danh mục đang dùng chỉ ẩn được', (t) async {
    await add(t, 'x', 'Ăn uống', 1000, '2026-12-01');
    await show(t, CategoryEditScreen(store: store, kind: Kind.expense, category: cat('Ăn uống')));
    expect(find.text('Xóa'), findsNothing);
    await tap(t, find.text('Ẩn'));
    expect(cat('Ăn uống').hidden, isTrue);
    await show(t, CategoryEditScreen(key: UniqueKey(), store: store, kind: Kind.expense, category: cat('Đi chợ')));
    await tap(t, find.text('Xóa'));
    await tap(t, find.text('Xóa').last);
    expect(store.categories.length, 27);
  });
  testWidgets('ẩn danh mục giữ luôn phần vừa sửa', (t) async {
    await show(t, CategoryEditScreen(store: store, kind: Kind.expense, category: cat('Đi chợ')));
    await t.enterText(find.byType(TextField), 'Siêu thị');
    await tap(t, find.text('Ẩn'));
    expect(cat('Siêu thị').hidden, isTrue);
  });

  testWidgets('đang khôi phục thì tự động sao lưu phải chờ', (t) async {
    await add(t, 'x', 'Ăn uống', 1000, '2026-12-01');
    final good = encodeBackup(store);
    final calls = <String>[];
    final chosen = Completer<String?>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(backupChannel, (c) async {
      calls.add(c.method);
      if (c.method == 'pick') return await chosen.future;
      return 'u';
    });
    await show(t, SettingsScreen(store: store));
    await tap(t, find.text('Khôi phục từ file'));
    unawaited(autoBackup(store));
    await settle(t);
    expect(calls, ['pick']);
    chosen.complete(good);
    await settle(t);
    expect(calls, ['pick']);
    await tap(t, find.text('Hủy'));
    expect(calls, ['pick', 'write']);
  });

  testWidgets('sổ trống thì không sao lưu tay', (t) async {
    var called = false;
    picked(() {
      called = true;
      return null;
    });
    await show(t, SettingsScreen(store: store));
    await tap(t, find.text('Sao lưu ngay'));
    expect(called, isFalse);
  });
}
