const maxAmount = 999999999999;

final _valid = RegExp(r'^\d+([+−×÷]\d+)*$');

/// Kết quả làm tròn đến đồng; null nếu dở dang hoặc ngoài khoảng 1..[maxAmount].
int? evaluate(String expr) {
  if (!_valid.hasMatch(expr)) return null;
  final nums = expr.split(RegExp('[+−×÷]')).map(double.parse).toList();
  final ops = RegExp('[+−×÷]').allMatches(expr).map((m) => m[0]!).toList();
  var sum = 0.0, term = nums[0], sign = 1;
  for (var i = 0; i < ops.length; i++) {
    final n = nums[i + 1];
    switch (ops[i]) {
      case '×':
        term *= n;
      case '÷':
        term /= n;
      default:
        sum += sign * term;
        sign = ops[i] == '+' ? 1 : -1;
        term = n;
    }
  }
  sum += sign * term;
  if (!sum.isFinite || sum > maxAmount) return null;
  final r = sum.round();
  return r > 0 ? r : null;
}
