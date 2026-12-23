import 'dart:convert';

import 'package:flutter/services.dart';

import 'calc.dart';
import 'models.dart';
import 'store.dart';
import 'text.dart';

const backupChannel = MethodChannel('com.daixlabs.sothuchi/backup');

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
    if (m['app'] != 'so-thu-chi') throw FormatException(tr('This is not a Sổ Thu Chi backup file', 'Đây không phải file sao lưu của Sổ Thu Chi'));
    if (m['version'] != 1) throw FormatException(tr('This backup file is from a different version', 'File sao lưu thuộc phiên bản khác'));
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
    if (!ok) throw FormatException(tr('The backup file is damaged', 'File sao lưu bị hỏng'));
    return (categories: categories, records: records);
  } on FormatException catch (e) {
    throw FormatException(e.source == null ? e.message : tr('The backup file is damaged', 'File sao lưu bị hỏng'));
  } on TypeError {
    throw FormatException(tr('The backup file is damaged', 'File sao lưu bị hỏng'));
  } on ArgumentError {
    throw FormatException(tr('The backup file is damaged', 'File sao lưu bị hỏng'));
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

Future<void>? _queue; // null khi rảnh

/// Sao lưu và khôi phục chạy lần lượt, để không lần nào xóa file mà lần khác đang dùng.
Future<T> exclusive<T>(Future<T> Function() work) {
  final result = _queue == null ? work() : _queue!.then((_) => work());
  late final Future<void> mine;
  void done() {
    if (identical(_queue, mine)) _queue = null;
  }

  mine = result.then((_) => done(), onError: (_) => done());
  _queue = mine;
  return result;
}

Future<void> backupNow(AppStore s) => exclusive(() => _write(s));

/// Chỉ thay file mà chính cơ sở dữ liệu này đã ghi. Sổ mới tạo lại không biết file cũ nên không xóa nó.
Future<void> _write(AppStore s) async {
  final uri = await backupChannel
      .invokeMethod<String>('write', {'json': encodeBackup(s), 'old': s.setting('backup_uri')});
  if (uri != null) await s.setSetting('backup_uri', uri);
  await s.setSetting('backup_last', clock().toIso8601String());
  await s.setSetting('backup_error', '');
}

/// Gọi khi mở app hoặc quay lại app. Sổ trống thì bỏ qua để không ghi đè bản tốt.
Future<void> autoBackup(AppStore s) => exclusive(() async {
      final due = backupDue(enabled: backupEnabled(s), days: backupDays(s), last: lastBackup(s), now: clock());
      if (s.records.isEmpty || !due) return;
      try {
        await _write(s);
      } catch (e) {
        await s.setSetting('backup_error', e is PlatformException ? e.message ?? e.code : '$e');
      }
    });

/// Nội dung file người dùng chọn; null khi hủy.
Future<String?> pickBackup() => backupChannel.invokeMethod<String>('pick');
