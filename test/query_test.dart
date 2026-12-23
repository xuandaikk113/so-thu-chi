import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/models.dart';
import 'package:so_thu_chi/query.dart';
import 'package:so_thu_chi/text.dart';

import 'fixtures.dart';

void main() {
  english = false;

  final now = DateTime(2026, 12, 22);

  group('search', () {
    final data = [
      rec('Đổ xăng', 2, 50000, '2026-12-01'),
      rec('', 1, 30000, '2026-12-10'),
      rec('Phở', 1, 45000, '2026-12-20'),
      rec('Lương tháng 12', 3, 9000000, '2026-12-20'),
      rec('Đồ linh tinh', 4, 1000, '2026-11-30'),
    ]..sort(newestFirst);
    List<String> notes(SearchFilter f) => search(data, cats, f).map((r) => r.note).toList();

    test('nội dung và danh mục, không dấu, mọi từ phải khớp', () {
      expect(notes(const SearchFilter(text: 'xang do')), ['Đổ xăng']);
      expect(notes(const SearchFilter(text: 'an uong')), ['Phở', '']);
      expect(notes(const SearchFilter(text: ' pho  AN ')), ['Phở']);
      expect(notes(const SearchFilter(text: 'phở xăng')), isEmpty);
    });
    test('danh mục đã ẩn vẫn tìm được', () => expect(notes(const SearchFilter(text: 'cu')), ['Đồ linh tinh']));
    test('mới nhất trước', () {
      expect(notes(const SearchFilter()), ['Lương tháng 12', 'Phở', '', 'Đổ xăng', 'Đồ linh tinh']);
    });
    test('kết hợp bộ lọc, tính cả ngày biên', () {
      expect(notes(const SearchFilter(kind: Kind.expense, categoryIds: {1, 2}, from: '2026-12-01', to: '2026-12-10')),
          ['', 'Đổ xăng']);
      expect(notes(const SearchFilter(kind: Kind.income)), ['Lương tháng 12']);
    });
  });

  group('suggest', () {
    List<Suggestion> s(List<Record> d, String text, {Kind kind = Kind.expense, int? cat}) =>
        suggest(d, cats, kind: kind, text: text, categoryId: cat, now: now);

    test('bắt đầu bằng từ đã gõ xếp trước, tiền lấy lần gần nhất', () {
      final r = s([
        rec('Bánh canh cá', 1, 40000, '2026-12-20'),
        rec('Bánh canh cá', 1, 40000, '2026-12-21'),
        rec('Cà phê', 1, 35000, '2026-12-18'),
        rec('cà phê', 1, 25000, '2026-12-01'),
      ], 'ca');
      expect(r.map((e) => e.note), ['Cà phê', 'Bánh canh cá']);
      expect(r.first.amount, 35000);
    });
    test('hay dùng trong 90 ngày xếp trước', () {
      final r = s([
        for (var i = 1; i <= 5; i++) rec('Cơm cũ', 1, 1, '2026-01-0$i'),
        rec('Cơm tấm', 1, 1, '2026-12-01'),
        rec('Cơm tấm', 1, 1, '2026-12-02'),
        rec('Cơm gà', 1, 1, '2026-12-20'),
      ], 'com');
      expect(r.map((e) => e.note), ['Cơm tấm', 'Cơm gà', 'Cơm cũ']);
    });
    test('không lẫn thu chi, bỏ ghi chú trống và danh mục ẩn, tối đa 5', () {
      final d = [
        rec('Lương', 3, 1, '2026-12-01'),
        rec('', 1, 1, '2026-12-01'),
        rec('Lạ', 4, 1, '2026-12-01'),
        for (var i = 0; i < 8; i++) rec('Lẩu $i', 1, 1, '2026-12-01'),
      ];
      expect(s(d, 'l').length, 5);
      expect(s(d, 'l').every((e) => e.categoryId == 1), isTrue);
      expect(s(d, 'l', kind: Kind.income).single.note, 'Lương');
    });
    test('chữ trống chỉ gợi ý danh mục đang chọn', () {
      final d = [rec('Phở', 1, 1, '2026-12-01'), rec('Đổ xăng', 2, 1, '2026-12-01')];
      expect(s(d, '', cat: 2).single.note, 'Đổ xăng');
      expect(s(d, ''), isEmpty);
    });
  });
}
