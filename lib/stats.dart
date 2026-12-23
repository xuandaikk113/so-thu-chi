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
  for (final r in within(records, p)) {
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

/// Kỳ chứa hôm nay. Kỳ Ngày luôn so trọn ngày nên không tính là đang dở.
bool ongoing(Period p, DateTime now) => p.type != PeriodType.day && p.contains(isoDate(now));

/// Hai khoảng ngày để so với nhau; null khi kỳ chưa bắt đầu.
({Period current, Period previous})? comparison(Period p, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  if (p.start.isAfter(today)) return null;
  final before = p.shift(-1);
  if (!ongoing(p, now)) return (current: p, previous: before);
  // Ngày 31 so với tháng ngắn hơn, 29/2 so với năm thường: lấy ngày cuối tháng đó.
  DateTime sameDay(int y, int m) {
    final last = DateTime(y, m + 1, 0);
    return today.day > last.day ? last : DateTime(y, m, today.day);
  }

  final cut = switch (p.type) {
    PeriodType.month => sameDay(before.start.year, before.start.month),
    PeriodType.year => sameDay(before.start.year, today.month),
    _ => DateTime(before.start.year, before.start.month,
        before.start.day + Period(PeriodType.custom, p.start, today).days - 1),
  };
  return (current: Period(PeriodType.custom, p.start, today), previous: Period(PeriodType.custom, before.start, cut));
}

List<Record> within(List<Record> records, Period p) {
  // Đổi ngày ra chữ một lần, không phải cho từng khoản.
  final from = isoDate(p.start), to = isoDate(p.end);
  return records.where((r) => r.date.compareTo(from) >= 0 && r.date.compareTo(to) <= 0).toList();
}

Map<String, int> dayTotals(Iterable<Record> records) {
  final totals = <String, int>{};
  for (final r in records) {
    totals[r.date] = (totals[r.date] ?? 0) + r.amount;
  }
  return totals;
}

/// Phần trăm tăng giảm theo cùng kỳ; null khi không có gì để so.
double? changePercent(List<Record> records, Period p, DateTime now) {
  final c = comparison(p, now);
  if (c == null) return null;
  final before = sumOf(within(records, c.previous));
  return before == 0 ? null : (sumOf(within(records, c.current)) - before) / before * 100;
}

/// Chênh lệch từng danh mục theo cùng kỳ, chênh nhiều nhất trước. Trống khi trọn kỳ trước không có khoản nào.
List<({int categoryId, int delta, bool isNew})> categoryChanges(List<Record> records, Period p, DateTime now) {
  final c = comparison(p, now);
  final before = within(records, p.shift(-1));
  if (c == null || before.isEmpty) return [];
  final delta = <int, int>{};
  for (final r in within(records, c.current)) {
    delta[r.categoryId] = (delta[r.categoryId] ?? 0) + r.amount;
  }
  for (final r in within(before, c.previous)) {
    delta[r.categoryId] = (delta[r.categoryId] ?? 0) - r.amount;
  }
  final known = {for (final r in before) r.categoryId};
  return [
    for (final e in delta.entries)
      if (e.value != 0) (categoryId: e.key, delta: e.value, isNew: !known.contains(e.key)),
  ]..sort((a, b) => b.delta.abs().compareTo(a.delta.abs()));
}

/// Cộng dồn theo ngày, kỳ Năm thì theo tháng: kỳ này đến hôm nay, kỳ trước trọn kỳ. Dự kiến chỉ có khi kỳ đang dở và kỳ trước có khoản.
({List<int> current, List<int> previous, int? forecast}) pace(List<Record> records, Period p, DateTime now) {
  List<int> running(Period q) {
    final totals = dayTotals(within(records, q));
    final points = <int>[];
    var sum = 0;
    for (var i = 0; i < q.days; i++) {
      final d = DateTime(q.start.year, q.start.month, q.start.day + i);
      sum += totals[isoDate(d)] ?? 0;
      final monthEnd = DateTime(d.year, d.month, d.day + 1).day == 1;
      if (p.type != PeriodType.year || monthEnd || i == q.days - 1) points.add(sum);
    }
    return points;
  }

  final c = comparison(p, now), before = within(records, p.shift(-1));
  int? forecast;
  if (c != null && ongoing(p, now) && before.isNotEmpty) {
    final rest = sumOf(before) - sumOf(within(before, c.previous));
    final guess = sumOf(within(records, c.current)) + rest, entered = sumOf(within(records, p));
    forecast = guess > entered ? guess : entered;
  }
  return (current: c == null ? [] : running(c.current), previous: running(p.shift(-1)), forecast: forecast);
}

/// Trung bình từng thứ, Thứ Hai trước. Null khi chưa đủ 14 ngày để mỗi thứ có ít nhất 2 lần.
List<int>? weekdayAverages(List<Record> records, Period p, DateTime now) {
  final span = comparison(p, now)?.current;
  if (span == null || span.days < 14) return null;
  final totals = List.filled(7, 0), times = List.filled(7, 0);
  for (var i = 0; i < span.days; i++) {
    times[(span.start.weekday - 1 + i) % 7]++;
  }
  for (final r in within(records, span)) {
    totals[DateTime.parse(r.date).weekday - 1] += r.amount;
  }
  return [for (var i = 0; i < 7; i++) (totals[i] / times[i]).round()];
}

/// Gom theo danh mục: nhiều khoản nhất trước, bằng nhau thì tổng tiền lớn hơn trước. Giữ thứ tự khoản trong nhóm.
List<({int categoryId, List<Record> records})> byMostUsed(List<Record> records) {
  final groups = <int, List<Record>>{};
  for (final r in records) {
    (groups[r.categoryId] ??= []).add(r);
  }
  return [for (final e in groups.entries) (categoryId: e.key, records: e.value)]..sort((a, b) =>
      a.records.length != b.records.length
          ? b.records.length - a.records.length
          : sumOf(b.records).compareTo(sumOf(a.records)));
}

/// Theo số tiền; bằng tiền thì khoản mới hơn trước.
List<Record> byAmount(List<Record> records, {bool ascending = false}) => [...records]..sort((a, b) =>
    a.amount != b.amount ? (a.amount.compareTo(b.amount)) * (ascending ? 1 : -1) : newestFirst(a, b));

List<Record> largest(List<Record> records) => byAmount(records).take(5).toList();

/// Sáu tháng kết thúc ở tháng cuối kỳ, không quá tháng hiện tại.
List<({DateTime month, int income, int expense})> sixMonths(
    List<Record> records, Kind Function(Record) kindOf, Period p, DateTime now) {
  final end = p.end.isAfter(now) ? now : p.end;
  return [
    for (var i = 5; i >= 0; i--)
      () {
        final m = periodOf(PeriodType.month, DateTime(end.year, end.month - i));
        final list = within(records, m);
        return (
          month: m.start,
          income: sumOf(list.where((r) => kindOf(r) == Kind.income)),
          expense: sumOf(list.where((r) => kindOf(r) == Kind.expense)),
        );
      }(),
  ];
}

typedef MonthTotals = ({DateTime month, int income, int expense});

/// Thu chi từng tháng có khoản, tháng mới nhất trước.
List<MonthTotals> monthlyTotals(List<Record> records, Kind Function(Record) kindOf) {
  final totals = <String, MonthTotals>{};
  for (final r in records) {
    final key = r.date.substring(0, 7);
    final old = totals[key] ?? (month: DateTime.parse('$key-01'), income: 0, expense: 0);
    final income = kindOf(r) == Kind.income;
    totals[key] = (
      month: old.month,
      income: old.income + (income ? r.amount : 0),
      expense: old.expense + (income ? 0 : r.amount),
    );
  }
  return totals.values.toList()..sort((a, b) => b.month.compareTo(a.month));
}
