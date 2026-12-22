import 'dart:convert';

import 'package:flutter/services.dart';

import 'calc.dart';
import 'models.dart';
import 'store.dart';
import 'text.dart';

const backupChannel = MethodChannel('vn.sothuchi.app/backup');

String encodeBackup(AppStore s) => jsonEncode({
      'app': 'so-thu-chi',
      'version': 1,
      'categories': [for (final c in s.categories.values) c.toMap()],
      'records': [for (final r in s.records) r.toMap()],
    });

/// Kiểm tra toàn bộ file trước khi trả về; ném [FormatException] nếu có bất kỳ chỗ nào sai.
({List<Category> categories, List<Record> records}) decodeBackup(String text) {
  try {
    final m = jsonDecode(text) as Map<String, dynamic>;
    if (m['app'] != 'so-thu-chi') throw const FormatException('Đây không phải file sao lưu của Sổ Thu Chi');
    if (m['version'] != 1) throw const FormatException('File sao lưu thuộc phiên bản khác');
    final categories = [for (final c in m['categories'] as List) Category.fromMap(c as Map<String, dynamic>)];
    final records = [for (final r in m['records'] as List) Record.fromMap(r as Map<String, dynamic>)];
    final ids = {for (final c in categories) c.id};
    final ok = categories.isNotEmpty &&
        ids.length == categories.length &&
        categories.every((c) => c.id > 0 && c.name.trim().isNotEmpty) &&
        records.map((r) => r.id).toSet().length == records.length &&
        records.every((r) =>
            r.id > 0 &&
            ids.contains(r.categoryId) &&
            r.amount > 0 &&
            r.amount <= maxAmount &&
            isoDate(DateTime.parse(r.date)) == r.date);
    if (!ok) throw const FormatException('File sao lưu bị hỏng');
    return (categories: categories, records: records);
  } on FormatException catch (e) {
    throw FormatException(e.source == null ? e.message : 'File sao lưu bị hỏng');
  } on TypeError {
    throw const FormatException('File sao lưu bị hỏng');
  } on ArgumentError {
    throw const FormatException('File sao lưu bị hỏng');
  }
}

/// Tính theo ngày dương lịch để giờ mở app không làm trễ thêm một ngày.
bool backupDue({required bool enabled, required int days, required DateTime? last, required DateTime now}) {
  if (!enabled) return false;
  if (last == null || last.isAfter(now)) return true;
  final passed =
      DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(last.year, last.month, last.day)).inDays;
  return passed >= days;
}

bool backupEnabled(AppStore s) => (s.setting('backup_enabled') ?? '1') == '1';
int backupDays(AppStore s) => int.tryParse(s.setting('backup_days') ?? '') ?? 7;
DateTime? lastBackup(AppStore s) => DateTime.tryParse(s.setting('backup_last') ?? '');

Future<void> backupNow(AppStore s) async {
  await backupChannel.invokeMethod('write', encodeBackup(s));
  await s.setSetting('backup_last', DateTime.now().toIso8601String());
  await s.setSetting('backup_error', '');
}

bool _running = false;

/// Gọi khi mở app hoặc quay lại app. Sổ trống thì bỏ qua để không ghi đè bản tốt.
Future<void> autoBackup(AppStore s) async {
  final due = backupDue(enabled: backupEnabled(s), days: backupDays(s), last: lastBackup(s), now: DateTime.now());
  if (_running || s.records.isEmpty || !due) return;
  _running = true;
  try {
    await backupNow(s);
  } catch (e) {
    await s.setSetting('backup_error', e is PlatformException ? e.message ?? e.code : '$e');
  } finally {
    _running = false;
  }
}

/// Nội dung file người dùng chọn; null khi hủy.
Future<String?> pickBackup() => backupChannel.invokeMethod<String>('pick');
