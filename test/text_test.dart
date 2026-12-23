import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/text.dart';

void main() {
  english = false;

  test('fold bỏ dấu, hoa thường, cả dạng NFD', () {
    expect(fold('Đổ XĂNG'), 'do xang');
    expect(fold('Ca\u0300 phe\u0302'), 'ca phe');
    expect(fold('ỲÝỶỸỴ ưởng'), 'yyyyy uong');
  });
  test('định dạng', () {
    expect(money(1234567), '1.234.567');
    expect(money(-5000), '-5.000');
    expect(isoDate(DateTime(2026, 2, 3, 23, 59)), '2026-02-03');
  });
  test('từ khóa chỉ có ký hiệu không khớp mọi thứ', () {
    expect(matchesWords('Phở', '🎉'), isFalse);
    expect(matchesWords('Sinh nhật 🎉', '🎉'), isTrue);
    expect(matchesWords('Phở', '  '), isTrue);
  });
}
