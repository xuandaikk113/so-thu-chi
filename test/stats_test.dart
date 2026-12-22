import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/stats.dart';
import 'package:so_thu_chi/text.dart';

import 'fixtures.dart';

String span(Period p) => '${isoDate(p.start)}..${isoDate(p.end)}';

void main() {
  test('ranh giới kỳ', () {
    expect(span(periodOf(PeriodType.week, DateTime(2027, 1, 1))), '2026-12-28..2027-01-03');
    expect(periodOf(PeriodType.month, DateTime(2028, 2, 10)).days, 29);
    expect(span(periodOf(PeriodType.month, DateTime(2027, 3, 31)).shift(-1)), '2027-02-01..2027-02-28');
    expect(span(periodOf(PeriodType.month, DateTime(2026, 12, 5)).shift(1)), '2027-01-01..2027-01-31');
    expect(span(periodOf(PeriodType.year, DateTime(2026, 5, 5)).shift(-1)), '2025-01-01..2025-12-31');
    expect(span(periodOf(PeriodType.day, DateTime(2026, 12, 31)).shift(1)), '2027-01-01..2027-01-01');
    final c = Period(PeriodType.custom, DateTime(2026, 12, 11), DateTime(2026, 12, 20));
    expect(span(c.shift(-1)), '2026-12-01..2026-12-10');
    expect([c.contains('2026-12-10'), c.contains('2026-12-11'), c.contains('2026-12-20'), c.contains('2026-12-21')],
        [false, true, true, false]);
  });
  test('trung bình mỗi ngày của kỳ đang diễn ra tính theo ngày đã qua', () {
    final p = periodOf(PeriodType.month, DateTime(2026, 12, 5));
    expect(averagePerDay(1000, p, DateTime(2026, 12, 10, 9)), 100);
    expect(averagePerDay(3100, p, DateTime(2027, 1, 2)), 100);
  });
  test('gộp danh mục', () {
    final r = byCategory([rec('', 1, 100, '2026-12-01'), rec('', 2, 300, '2026-12-01'), rec('', 1, 50, '2026-12-02')]);
    expect(r.map((e) => (e.categoryId, e.total)), [(2, 300), (1, 150)]);
    expect(r.fold(0.0, (s, e) => s + e.share), closeTo(1, 1e-9));
    expect(byCategory([]), isEmpty);
  });
  test('cột biểu đồ', () {
    final d = [rec('', 1, 100, '2026-12-01'), rec('', 1, 50, '2026-12-01'), rec('', 1, 7, '2026-11-30')];
    final m = buckets(d, periodOf(PeriodType.month, DateTime(2026, 12, 5)));
    expect((m.length, m.first.total, m[1].total), (31, 150, 0));
    final y = buckets(d, periodOf(PeriodType.year, DateTime(2026, 12, 5)));
    expect((y.length, y[10].total, y[11].total), (12, 7, 150));
    expect(buckets(d, periodOf(PeriodType.week, DateTime(2026, 12, 1))).length, 7);
    expect(buckets(d, periodOf(PeriodType.day, DateTime(2026, 12, 1))), isEmpty);
    expect(buckets(d, Period(PeriodType.custom, DateTime(2026, 12, 1), DateTime(2026, 12, 31))).length, 31);
    final long = buckets(d, Period(PeriodType.custom, DateTime(2026, 11, 30), DateTime(2026, 12, 31)));
    expect(long.map((e) => e.total), [7, 150]);
  });
}
