import 'models.dart';
import 'text.dart';

enum PeriodType { day, week, month, year, custom }

class Period {
  const Period(this.type, this.start, this.end);

  final PeriodType type;
  final DateTime start;
  final DateTime end; // tính cả ngày này

  // UTC để không lệch khi vùng giờ có giờ mùa hè.
  int get days =>
      DateTime.utc(end.year, end.month, end.day).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
      1;

  bool contains(String date) => date.compareTo(isoDate(start)) >= 0 && date.compareTo(isoDate(end)) <= 0;

  Period shift(int n) => switch (type) {
        PeriodType.month => periodOf(type, DateTime(start.year, start.month + n)),
        PeriodType.year => periodOf(type, DateTime(start.year + n)),
        _ => Period(type, DateTime(start.year, start.month, start.day + n * days),
            DateTime(end.year, end.month, end.day + n * days)),
      };
}

/// Kỳ chứa ngày [d]. Với [PeriodType.custom] trả về đúng ngày đó.
Period periodOf(PeriodType type, DateTime d) {
  final day = DateTime(d.year, d.month, d.day);
  return switch (type) {
    PeriodType.day || PeriodType.custom => Period(type, day, day),
    PeriodType.week => Period(type, DateTime(d.year, d.month, d.day - d.weekday + 1),
        DateTime(d.year, d.month, d.day - d.weekday + 7)),
    PeriodType.month => Period(type, DateTime(d.year, d.month), DateTime(d.year, d.month + 1, 0)),
    PeriodType.year => Period(type, DateTime(d.year), DateTime(d.year, 12, 31)),
  };
}

int sumOf(Iterable<Record> records) => records.fold(0, (s, r) => s + r.amount);

List<({int categoryId, int total, double share})> byCategory(List<Record> records) {
  final totals = <int, int>{};
  for (final r in records) {
    totals[r.categoryId] = (totals[r.categoryId] ?? 0) + r.amount;
  }
  final all = sumOf(records);
  return [for (final e in totals.entries) (categoryId: e.key, total: e.value, share: e.value / all)]
    ..sort((a, b) => b.total.compareTo(a.total));
}

/// Kỳ đang diễn ra chỉ chia cho số ngày đã qua.
int averagePerDay(int total, Period p, DateTime now) {
  final days = p.contains(isoDate(now)) ? Period(p.type, p.start, now).days : p.days;
  return (total / days).round();
}

bool monthlyBuckets(Period p) => p.type == PeriodType.year || (p.type == PeriodType.custom && p.days > 31);

List<({DateTime start, int total})> buckets(List<Record> records, Period p) {
  if (p.type == PeriodType.day) return [];
  final len = monthlyBuckets(p) ? 7 : 10; // độ dài khóa YYYY-MM hoặc YYYY-MM-DD
  final totals = <String, int>{};
  for (final r in records.where((r) => p.contains(r.date))) {
    final k = r.date.substring(0, len);
    totals[k] = (totals[k] ?? 0) + r.amount;
  }
  DateTime at(int i) => len == 7
      ? DateTime(p.start.year, p.start.month + i)
      : DateTime(p.start.year, p.start.month, p.start.day + i);
  return [
    for (var i = 0; !at(i).isAfter(p.end); i++)
      (start: at(i), total: totals[isoDate(at(i)).substring(0, len)] ?? 0),
  ];
}
