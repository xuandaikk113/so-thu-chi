import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/icons.dart';
import 'package:so_thu_chi/models.dart';
import 'package:so_thu_chi/store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfiNoIsolate;
  late Directory dir;
  late AppStore s;
  Future<AppStore> open() => AppStore.open('${dir.path}/t.db');
  setUp(() async {
    dir = Directory.systemTemp.createTempSync('stc');
    s = await open();
  });
  tearDown(() async {
    await s.close();
    dir.deleteSync(recursive: true);
  });
  Future<void> reopen() async {
    await s.close();
    s = await open();
  }

  Record r({int id = 0, int? cat, int amount = 1000, String note = 'a'}) => Record(
      id: id, categoryId: cat ?? s.categoriesOf(Kind.expense).first.id, amount: amount, note: note,
      date: '2026-12-22', createdAt: 1);

  test('danh mục mặc định chỉ tạo một lần, icon đều hợp lệ', () async {
    expect([s.categoriesOf(Kind.expense).length, s.categoriesOf(Kind.income).length], [22, 6]);
    await reopen();
    expect(s.categories.length, 28);
    final known = iconGroups.values.expand((g) => g.keys).toList();
    expect(known.toSet().length, known.length);
    expect(s.categories.values.every((c) => known.contains(c.icon)), isTrue);
  });
  test('thêm, sửa, xóa, hoàn tác còn nguyên sau khi mở lại', () async {
    await s.saveRecord(r());
    final saved = s.records.single;
    expect(saved.id, isNot(0));
    await s.saveRecord(r(id: saved.id, amount: 2000, note: 'b'));
    await reopen();
    expect((s.records.single.amount, s.records.single.note), (2000, 'b'));
    final old = s.records.single;
    await s.deleteRecord(old.id);
    await reopen();
    expect(s.records, isEmpty);
    await s.saveRecord(old);
    await reopen();
    expect((s.records.single.id, s.records.single.amount), (old.id, 2000));
  });
  test('từ chối tiền không dương, bộ nhớ giữ nguyên', () async {
    await expectLater(s.saveRecord(r(amount: 0)), throwsA(anything));
    expect(s.records, isEmpty);
  });
  test('danh mục đang dùng không xóa được, ẩn không mất khoản', () async {
    final c = s.categoriesOf(Kind.expense).first;
    await s.saveRecord(r(cat: c.id));
    await expectLater(s.deleteCategory(c.id), throwsStateError);
    await s.saveCategory(c.copyWith(hidden: true));
    await reopen();
    expect(s.records.length, 1);
    expect(s.categoriesOf(Kind.expense).length, 21);
    expect(s.categoriesOf(Kind.expense, includeHidden: true).length, 22);
    await s.deleteCategory(s.categoriesOf(Kind.expense).last.id);
    expect(s.categories.length, 27);
  });
  test('danh mục mới xếp cuối, sắp xếp lại được', () async {
    await s.saveCategory(const Category(kind: Kind.income, name: 'Mới', icon: 'star', color: 1));
    expect(s.categoriesOf(Kind.income).last.name, 'Mới');
    await s.reorder(s.categoriesOf(Kind.income).reversed.map((c) => c.id).toList());
    await reopen();
    expect(s.categoriesOf(Kind.income).first.name, 'Mới');
  });
  test('cấu hình', () async {
    expect(s.setting('x'), isNull);
    await s.setSetting('x', '1');
    await s.setSetting('x', '2');
    await reopen();
    expect(s.setting('x'), '2');
  });
  test('replaceAll lỗi giữa chừng thì giữ dữ liệu cũ', () async {
    await s.saveRecord(r());
    await expectLater(s.replaceAll(const [], [r(id: 9, cat: 999)]), throwsA(anything));
    await reopen();
    expect((s.records.length, s.categories.length), (1, 28));
  });
  test('hoàn tác không đè lên khoản vừa thêm sau khi xóa', () async {
    await s.saveRecord(r(note: 'cũ'));
    final old = s.records.single;
    await s.deleteRecord(old.id);
    await s.saveRecord(r(note: 'mới'));
    await s.saveRecord(old);
    expect(s.records.map((e) => e.note).toSet(), {'cũ', 'mới'});
  });
}
