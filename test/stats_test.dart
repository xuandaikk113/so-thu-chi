import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/models.dart';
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

  String? compared(PeriodType t, DateTime now, [DateTime? at]) {
    final c = comparison(periodOf(t, at ?? now), now);
    return c == null ? null : '${span(c.current)} | ${span(c.previous)}';
  }

  test('so cùng kỳ', () {
    expect(compared(PeriodType.month, DateTime(2026, 12, 22)), '2026-12-01..2026-12-22 | 2026-11-01..2026-11-22');
    expect(compared(PeriodType.month, DateTime(2026, 12, 31)), '2026-12-01..2026-12-31 | 2026-11-01..2026-11-30');
    expect(compared(PeriodType.month, DateTime(2027, 3, 30)), '2027-03-01..2027-03-30 | 2027-02-01..2027-02-28');
    expect(compared(PeriodType.month, DateTime(2026, 12, 22), DateTime(2026, 10)),
        '2026-10-01..2026-10-31 | 2026-09-01..2026-09-30');
    expect(compared(PeriodType.year, DateTime(2028, 2, 29)), '2028-01-01..2028-02-29 | 2027-01-01..2027-02-28');
    expect(compared(PeriodType.week, DateTime(2027, 1, 1)), '2026-12-28..2027-01-01 | 2026-12-21..2026-12-25');
    expect(compared(PeriodType.day, DateTime(2026, 12, 1)), '2026-12-01..2026-12-01 | 2026-11-30..2026-11-30');
    expect(compared(PeriodType.month, DateTime(2026, 12, 22), DateTime(2027, 1)), isNull);
  });

  final now = DateTime(2026, 12, 10, 9);
  final december = periodOf(PeriodType.month, now);

  test('nhịp chi tiêu và dự kiến', () {
    final d = [
      rec('', 1, 500, '2026-11-01'), rec('', 1, 40, '2026-11-20'), //
      rec('', 1, 510, '2026-12-01'), rec('', 1, 30, '2026-12-10'),
    ];
    final p = pace(d, december, now);
    expect((p.current.length, p.current.first, p.current.last), (10, 510, 540));
    expect((p.previous.length, p.previous.last), (30, 540));
    expect(p.forecast, 580);
    // Khoản đã ghi sẵn cho ngày tương lai: dự kiến không thấp hơn tổng đã ghi.
    final early = pace([...d, rec('', 1, 900, '2026-12-28')], december, now);
    expect((early.current.last, early.forecast), (540, 1440));
    expect(pace([rec('', 1, 5, '2026-12-01')], december, now).forecast, isNull);
    expect(pace(d, december, DateTime(2027, 1, 5)).forecast, isNull, reason: 'kỳ đã xong');
    expect(pace(d, periodOf(PeriodType.month, DateTime(2027, 1)), now).current, isEmpty);
  });

  test('tăng giảm theo danh mục', () {
    final r = categoryChanges([
      rec('', 1, 100, '2026-11-05'), rec('', 1, 150, '2026-12-05'), rec('', 2, 900, '2026-11-05'), //
      rec('', 3, 70, '2026-12-05'), rec('', 4, 60, '2026-11-25'), rec('', 4, 60, '2026-12-05'),
      rec('', 5, 10, '2026-11-05'), rec('', 5, 10, '2026-12-05'), rec('', 1, 999, '2026-12-25'),
    ], december, now);
    expect(r.map((e) => (e.categoryId, e.delta, e.isNew)), [(2, -900, false), (3, 70, true), (4, 60, false), (1, 50, false)]);
    expect(categoryChanges([rec('', 1, 1, '2026-12-05')], december, now), isEmpty);
  });

  test('trung bình theo thứ', () {
    // 01/12/2026 là thứ Ba; đến 15/12 có 3 thứ Ba, 2 mỗi thứ còn lại.
    final d = [rec('', 1, 300, '2026-12-01'), rec('', 1, 100, '2026-12-07'), rec('', 1, 999, '2026-12-22')];
    expect(weekdayAverages(d, december, DateTime(2026, 12, 15)), [50, 100, 0, 0, 0, 0, 0]);
    expect(weekdayAverages(d, december, DateTime(2026, 12, 13)), isNull);
    expect(weekdayAverages(d, periodOf(PeriodType.week, now), now), isNull);
  });

  test('nhịp theo năm có 12 mốc tháng, năm nay dừng ở tháng này', () {
    final d = [rec('', 1, 10, '2025-01-31'), rec('', 1, 5, '2025-12-31'), rec('', 1, 7, '2026-02-01')];
    final p = pace(d, periodOf(PeriodType.year, DateTime(2026)), DateTime(2026, 3, 10));
    expect(p.previous, [for (var i = 0; i < 11; i++) 10, 15]);
    expect(p.current, [0, 7, 7]);
  });

  test('sáu tháng qua năm mới', () {
    final d = [rec('', 1, 10, '2026-08-01'), rec('', 1, 7, '2027-01-31'), rec('', 2, 50, '2027-01-01')];
    Kind kind(Record r) => r.categoryId == 2 ? Kind.income : Kind.expense;
    final m = sixMonths(d, kind, periodOf(PeriodType.year, DateTime(2027)), DateTime(2027, 1, 5));
    expect(m.map((e) => isoDate(e.month).substring(0, 7)),
        ['2026-08', '2026-09', '2026-10', '2026-11', '2026-12', '2027-01']);
    expect((m.first.expense, m.last.income, m.last.expense), (10, 50, 7));
  });

  test('tổng từng tháng, mới nhất trước', () {
    final d = [rec('', 1, 10, '2025-12-31'), rec('', 2, 50, '2026-01-01'), rec('', 1, 7, '2026-01-31'), rec('', 1, 3, '2026-01-02')];
    final m = monthlyTotals(d, (r) => r.categoryId == 2 ? Kind.income : Kind.expense);
    expect(m, [
      (month: DateTime(2026), income: 50, expense: 10),
      (month: DateTime(2025, 12), income: 0, expense: 10),
    ]);
    expect(monthlyTotals([], (_) => Kind.expense), isEmpty);
  });

  test('gom danh mục nhiều khoản trước, xếp theo tiền', () {
    final d = [rec('a', 1, 900, '2026-12-03'), rec('b', 2, 5, '2026-12-02'), rec('c', 3, 70, '2026-12-02'), rec('d', 2, 9, '2026-12-01'), rec('e', 4, 80, '2026-12-01')];
    final g = byMostUsed(d);
    expect(g.map((e) => e.categoryId), [2, 1, 4, 3]);
    expect(g.first.records.map((r) => r.note), ['b', 'd']);
    expect(byAmount(d).map((r) => r.amount), [900, 80, 70, 9, 5]);
    expect(byAmount(d, ascending: true).map((r) => r.amount), [5, 9, 70, 80, 900]);
  });
}
