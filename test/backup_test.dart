import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/backup.dart';
import 'package:so_thu_chi/models.dart';
import 'package:so_thu_chi/store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfiNoIsolate;
  late AppStore s;
  late List<MethodCall> calls;
  Object? Function(MethodCall) reply = (_) => null;
  setUp(() async {
    s = await AppStore.open(inMemoryDatabasePath);
    calls = [];
    reply = (_) => null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(backupChannel, (c) async {
      calls.add(c);
      return reply(c);
    });
  });
  tearDown(() => s.close());
  Future<void> add(String note) => s.saveRecord(Record(
      categoryId: s.categories.keys.first, amount: 35000, note: note, date: '2026-12-22', createdAt: 5));

  test('sao lưu rồi khôi phục ra dữ liệu y hệt', () async {
    await add('Cà phê "sữa"\n🎉');
    await s.saveCategory(s.categories.values.last.copyWith(hidden: true));
    final json = encodeBackup(s);
    final cats = s.categories.values.map((c) => c.toMap()).toList(), recs = s.records.map((r) => r.toMap()).toList();
    await s.deleteRecord(s.records.single.id);
    final b = decodeBackup(json);
    await s.replaceAll(b.categories, b.records);
    expect(s.categories.values.map((c) => c.toMap()).toList(), cats);
    expect(s.records.map((r) => r.toMap()).toList(), recs);
  });

  test('từ chối file hỏng', () async {
    await add('a');
    final good = encodeBackup(s);
    void bad(String why, void Function(Map<String, dynamic>) edit) {
      final m = jsonDecode(good) as Map<String, dynamic>;
      edit(m);
      expect(() => decodeBackup(jsonEncode(m)), throwsFormatException, reason: why);
    }

    decodeBackup(good);
    for (final t in ['', 'xin chào', '[]', '{}', 'null', good.substring(0, good.length ~/ 2)]) {
      expect(() => decodeBackup(t), throwsFormatException, reason: t);
    }
    bad('phiên bản', (m) => m['version'] = 2);
    bad('app khác', (m) => m['app'] = 'x');
    bad('thiếu trường', (m) => m['records'][0].remove('note'));
    bad('tiền 0', (m) => m['records'][0]['amount'] = 0);
    bad('tiền lẻ', (m) => m['records'][0]['amount'] = 1.5);
    bad('ngày', (m) => m['records'][0]['date'] = '2026-02-30');
    bad('ngày sai dạng', (m) => m['records'][0]['date'] = '2026-2-3');
    bad('trùng id', (m) => m['records'].add(m['records'][0]));
    bad('id 0', (m) => m['records'][0]['id'] = 0);
    bad('danh mục lạ', (m) => m['records'][0]['category_id'] = 999);
    bad('loại lạ', (m) => m['categories'][0]['type'] = 'x');
    bad('không có danh mục', (m) => m
      ..['categories'] = []
      ..['records'] = []);
  });

  test('đến hạn', () {
    final now = DateTime(2026, 12, 22, 8);
    bool due(DateTime? last, {bool on = true, int days = 7}) =>
        backupDue(enabled: on, days: days, last: last, now: now);
    expect(due(null), isTrue);
    expect(due(null, on: false), isFalse);
    expect(due(DateTime(2026, 12, 15, 23)), isTrue);
    expect(due(DateTime(2026, 12, 16, 1)), isFalse);
    expect(due(DateTime(2026, 12, 20, 9), days: 2), isTrue);
    expect(due(DateTime(2027, 1, 5)), isTrue, reason: 'giờ máy bị lùi');
  });

  test('tự động: bỏ qua khi trống, ghi một lần khi đến hạn, báo lỗi và thử lại', () async {
    await autoBackup(s);
    expect(calls, isEmpty);
    await add('a');
    reply = (_) => throw PlatformException(code: 'io', message: 'Hết dung lượng');
    await autoBackup(s);
    expect(s.setting('backup_error'), contains('Hết dung lượng'));
    expect(s.setting('backup_last'), isNull);
    reply = (_) => null;
    await Future.wait([autoBackup(s), autoBackup(s)]);
    await autoBackup(s);
    expect(calls.length, 2);
    expect(decodeBackup((calls.last.arguments as Map)['json'] as String).records.length, 1);
    expect(s.setting('backup_error'), '');
    expect(s.setting('backup_last'), isNotNull);
  });
  test('chỉ thay đúng file mà sổ này đã ghi', () async {
    await add('a');
    var n = 0;
    reply = (_) => 'uri${++n}';
    await backupNow(s);
    await backupNow(s);
    expect(calls.map((c) => (c.arguments as Map)['old']), [null, 'uri1']);
  });

  test('hai lần sao lưu không chạy chồng nhau', () async {
    await add('a');
    var active = 0, peak = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(backupChannel, (c) async {
      peak = ++active > peak ? active : peak;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      active--;
      return 'u';
    });
    await Future.wait([autoBackup(s), backupNow(s), backupNow(s)]);
    expect(peak, 1);
  });
}
