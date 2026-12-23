import 'text.dart';

enum Kind { expense, income }

class Category {
  const Category({
    this.id = 0,
    required this.kind,
    required this.name,
    required this.icon,
    required this.color,
    this.sortOrder = 0,
    this.hidden = false,
  });

  final int id; // 0 = chưa lưu
  final Kind kind;
  final String name;

  /// Tên để hiện: danh mục mặc định theo ngôn ngữ đang dùng, tên tự đặt giữ nguyên.
  String get label => translate(name);

  final String icon;
  final int color;
  final int sortOrder;
  final bool hidden;

  Category copyWith({int? id, String? name, String? icon, int? color, int? sortOrder, bool? hidden}) => Category(
        id: id ?? this.id,
        kind: kind,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        color: color ?? this.color,
        sortOrder: sortOrder ?? this.sortOrder,
        hidden: hidden ?? this.hidden,
      );

  Map<String, Object?> toMap() => {
        'id': id == 0 ? null : id,
        'type': kind.name,
        'name': name,
        'icon': icon,
        'color': color,
        'sort_order': sortOrder,
        'hidden': hidden ? 1 : 0,
      };

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m['id'] as int,
        kind: Kind.values.byName(m['type'] as String),
        name: m['name'] as String,
        icon: m['icon'] as String,
        color: m['color'] as int,
        sortOrder: m['sort_order'] as int,
        hidden: m['hidden'] as int == 1,
      );
}

class Record {
  const Record({
    this.id = 0,
    required this.categoryId,
    required this.amount,
    required this.note,
    required this.date,
    required this.createdAt,
  });

  final int id; // 0 = chưa lưu
  final int categoryId;
  final int amount;
  final String note;
  final String date; // YYYY-MM-DD
  final int createdAt;

  Map<String, Object?> toMap() => {
        'id': id == 0 ? null : id,
        'category_id': categoryId,
        'amount': amount,
        'note': note,
        'date': date,
        'created_at': createdAt,
      };

  factory Record.fromMap(Map<String, Object?> m) => Record(
        id: m['id'] as int,
        categoryId: m['category_id'] as int,
        amount: m['amount'] as int,
        note: m['note'] as String,
        date: m['date'] as String,
        createdAt: m['created_at'] as int,
      );
}

/// Mới nhất trước.
int newestFirst(Record a, Record b) {
  final d = b.date.compareTo(a.date);
  if (d != 0) return d;
  final c = b.createdAt.compareTo(a.createdAt);
  return c != 0 ? c : b.id.compareTo(a.id);
}
