import 'models.dart';
import 'text.dart';

class SearchFilter {
  const SearchFilter({this.text = '', this.kind, this.categoryIds = const {}, this.from, this.to});

  final String text;
  final Kind? kind;
  final Set<int> categoryIds; // trống = tất cả
  final String? from;
  final String? to;
}

/// Giữ thứ tự của [records]; kho dữ liệu đã xếp mới nhất trước.
List<Record> search(List<Record> records, Map<int, Category> categories, SearchFilter f) {
  return records.where((r) {
    final c = categories[r.categoryId]!;
    if (f.kind != null && c.kind != f.kind) return false;
    if (f.categoryIds.isNotEmpty && !f.categoryIds.contains(c.id)) return false;
    if (f.from != null && r.date.compareTo(f.from!) < 0) return false;
    if (f.to != null && r.date.compareTo(f.to!) > 0) return false;
    return matchesWords('${r.note} ${c.label}', f.text);
  }).toList();
}

class Suggestion {
  const Suggestion(this.note, this.categoryId, this.amount);
  final String note;
  final int categoryId;
  final int amount;
}

List<Suggestion> suggest(
  List<Record> records,
  Map<int, Category> categories, {
  required Kind kind,
  required String text,
  int? categoryId,
  required DateTime now,
}) {
  final q = fold(text).trim();
  final since = isoDate(DateTime(now.year, now.month, now.day - 90));
  final groups = <(String, int), ({Record latest, int uses})>{};
  for (final r in records) {
    final c = categories[r.categoryId]!;
    final note = folded(r.note).text.trim();
    if (note.isEmpty || c.kind != kind || c.hidden) continue;
    if (q.isEmpty ? c.id != categoryId : !matchesWords(note, q)) continue;
    final old = groups[(note, c.id)];
    groups[(note, c.id)] = (
      latest: old == null || newestFirst(r, old.latest) < 0 ? r : old.latest,
      uses: (old?.uses ?? 0) + (r.date.compareTo(since) >= 0 ? 1 : 0),
    );
  }
  int rank(String note) => note.startsWith(q) ? 0 : 1;
  final list = groups.entries.toList()
    ..sort((a, b) {
      final p = rank(a.key.$1) - rank(b.key.$1);
      if (p != 0) return p;
      final u = b.value.uses - a.value.uses;
      return u != 0 ? u : newestFirst(a.value.latest, b.value.latest);
    });
  return [
    for (final e in list.take(5)) Suggestion(e.value.latest.note.trim(), e.key.$2, e.value.latest.amount),
  ];
}
