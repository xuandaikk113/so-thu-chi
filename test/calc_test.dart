import 'package:flutter_test/flutter_test.dart';
import 'package:so_thu_chi/calc.dart';

void main() {
  test('tính đúng thứ tự ưu tiên và làm tròn', () {
    expect(evaluate('35000'), 35000);
    expect(evaluate('10000+5000×2'), 20000);
    expect(evaluate('100000÷3'), 33333);
    expect(evaluate('10−2−3'), 5);
    expect(evaluate('100÷10×2'), 20);
    expect(evaluate('999999999999'), 999999999999);
  });
  test('từ chối biểu thức không dùng được', () {
    for (final e in ['', '5+', '+5', '5++5', '5÷0', '0', '5−9', '5−5', '1000000000000', '9' * 30, 'abc']) {
      expect(evaluate(e), isNull, reason: e);
    }
  });
}
