import 'package:intl/intl.dart';

/// Đồng hồ của app, để test được chuyện qua ngày.
DateTime Function() clock = DateTime.now;

const _accents = {
  'a': 'àáảãạăằắẳẵặâầấẩẫậ',
  'e': 'èéẻẽẹêềếểễệ',
  'i': 'ìíỉĩị',
  'o': 'òóỏõọôồốổỗộơờớởỡợ',
  'u': 'ùúủũụưừứửữự',
  'y': 'ỳýỷỹỵ',
  'd': 'đ',
};
final _plain = {
  for (final e in _accents.entries)
    for (final c in e.value.split('')) c: e.key,
};
final _combining = RegExp('[\u0300-\u036f\u031b]');

/// Chữ thường, không dấu, để so khớp.
String fold(String s) => s.toLowerCase().replaceAll(_combining, '').split('').map((c) => _plain[c] ?? c).join();

final _money = NumberFormat('#,##0', 'vi');
String money(int v) => _money.format(v);

final _short = NumberFormat.compact(locale: 'vi');
String shortMoney(num v) => _short.format(v);

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _weekdays = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ Nhật'];

String _two(int n) => n.toString().padLeft(2, '0');
String shortDate(DateTime d) => '${_two(d.day)}/${_two(d.month)}';
String fullDate(DateTime d) => '${shortDate(d)}/${d.year}';
String dayLabel(DateTime d) => '${_weekdays[d.weekday - 1]}, ${fullDate(d)}';

List<String> _words(String s) => fold(s).split(RegExp('[^a-z0-9]+')).where((w) => w.isNotEmpty).toList();

/// Mọi từ trong [query] phải là phần đầu của một từ trong [text].
/// Khớp giữa từ thì "an uong" sẽ ra cả "Lương tháng".
bool matchesWords(String text, String query) {
  final wanted = _words(query);
  // Từ khóa chỉ có ký hiệu hoặc emoji: so nguyên chuỗi, nếu không sẽ khớp tất cả.
  if (wanted.isEmpty) return fold(text).contains(fold(query).trim());
  final words = _words(text);
  return wanted.every((q) => words.any((w) => w.startsWith(q)));
}

String percent(double share) => '${(share * 100).toStringAsFixed(1).replaceAll('.', ',')}%';
