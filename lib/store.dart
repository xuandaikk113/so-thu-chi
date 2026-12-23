import 'package:flutter/foundation.dart' hide Category;
import 'package:sqflite/sqflite.dart';

import 'icons.dart';
import 'models.dart';
import 'text.dart';

/// Nơi duy nhất ghi dữ liệu: ghi SQLite xong mới đổi bộ nhớ và báo màn hình.
class AppStore extends ChangeNotifier {
  AppStore._(this._db);

  final Database _db;
  List<Record> records = [];
  Map<int, Category> categories = {};
  Map<String, String> _settings = {};

  static Future<AppStore> open(String path) async {
    final db = await openDatabase(
      path,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE categories (
            id INTEGER PRIMARY KEY, type TEXT NOT NULL, name TEXT NOT NULL, icon TEXT NOT NULL,
            color INTEGER NOT NULL, sort_order INTEGER NOT NULL, hidden INTEGER NOT NULL)''');
        // AUTOINCREMENT: id đã xóa không được dùng lại, để Hoàn tác không đè khoản khác.
        await db.execute('''
          CREATE TABLE records (
            id INTEGER PRIMARY KEY AUTOINCREMENT, category_id INTEGER NOT NULL REFERENCES categories(id),
            amount INTEGER NOT NULL CHECK (amount > 0), note TEXT NOT NULL, date TEXT NOT NULL,
            created_at INTEGER NOT NULL)''');
        await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
        for (final c in defaultCategories()) {
          await db.insert('categories', c.toMap());
        }
      },
    );
    final store = AppStore._(db);
    await store._load();
    return store;
  }

  // shortcut: nạp lại toàn bộ sau mỗi lần ghi, đổi sang cập nhật từng dòng khi có hàng chục nghìn khoản.
  Future<void> _load() async {
    final c = await _db.query('categories', orderBy: 'sort_order, id');
    final r = await _db.query('records');
    final s = await _db.query('settings');
    categories = {for (final m in c) m['id'] as int: Category.fromMap(m)};
    records = r.map(Record.fromMap).toList()..sort(newestFirst);
    _settings = {for (final m in s) m['key'] as String: m['value'] as String};
    notifyListeners();
  }

  Future<void> close() => _db.close();

  List<Category> categoriesOf(Kind kind, {bool includeHidden = false}) =>
      categories.values.where((c) => c.kind == kind && (includeHidden || !c.hidden)).toList()
        ..sort((a, b) => a.sortOrder != b.sortOrder ? a.sortOrder - b.sortOrder : a.id - b.id);

  bool inUse(int categoryId) => records.any((r) => r.categoryId == categoryId);

  /// Thêm khi id là 0. Có id mà không còn trong bảng thì chèn lại (hoàn tác xóa).
  Future<void> saveRecord(Record r) async {
    if (r.id == 0 || await _db.update('records', r.toMap(), where: 'id = ?', whereArgs: [r.id]) == 0) {
      await _db.insert('records', r.toMap());
    }
    await _load();
  }

  Future<void> deleteRecord(int id) async {
    await _db.delete('records', where: 'id = ?', whereArgs: [id]);
    await _load();
  }

  Future<void> saveCategory(Category c) async {
    if (c.id == 0) {
      final order = categoriesOf(c.kind, includeHidden: true).lastOrNull?.sortOrder ?? -1;
      await _db.insert('categories', c.copyWith(sortOrder: order + 1).toMap());
    } else {
      await _db.update('categories', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
    }
    await _load();
  }

  Future<void> deleteCategory(int id) async {
    if (inUse(id)) throw StateError(tr('This category has entries', 'Danh mục đang có khoản thu chi'));
    await _db.delete('categories', where: 'id = ?', whereArgs: [id]);
    await _load();
  }

  Future<void> reorder(List<int> ids) async {
    await _db.transaction((t) async {
      for (final (i, id) in ids.indexed) {
        await t.update('categories', {'sort_order': i}, where: 'id = ?', whereArgs: [id]);
      }
    });
    await _load();
  }

  Future<void> replaceAll(List<Category> newCategories, List<Record> newRecords) async {
    await _db.transaction((t) async {
      await t.delete('records');
      await t.delete('categories');
      final b = t.batch();
      for (final c in newCategories) {
        b.insert('categories', c.toMap());
      }
      for (final r in newRecords) {
        b.insert('records', r.toMap());
      }
      await b.commit(noResult: true);
    });
    await _load();
  }

  @override
  void notifyListeners() {
    english = _settings['language'] != 'vi';
    super.notifyListeners();
  }

  String? setting(String key) => _settings[key];

  Future<void> setSetting(String key, String value) async {
    await _db.insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
    _settings[key] = value;
    notifyListeners();
  }
}
