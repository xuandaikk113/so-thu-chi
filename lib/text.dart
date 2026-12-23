import 'package:intl/intl.dart';

/// Đồng hồ của app, để test được chuyện qua ngày.
DateTime Function() clock = DateTime.now;

/// Ngôn ngữ đang dùng; [AppStore] giữ khớp với cài đặt.
bool english = true;
String tr(String en, String vi) => english ? en : vi;

/// Chữ có sẵn nhưng được lưu hoặc gửi tới bằng tiếng Việt: danh mục mặc định, nhóm icon, lỗi từ Android.
const _english = {
  'Ăn uống': 'Food & drink', 'Cà phê': 'Coffee', 'Đi chợ': 'Groceries', 'Mua sắm': 'Shopping', //
  'Đi lại': 'Transport', 'Xăng xe': 'Fuel', 'Nhà cửa': 'Home', 'Điện nước': 'Utilities',
  'Điện thoại & mạng': 'Phone & internet', 'Sức khỏe': 'Health', 'Làm đẹp': 'Beauty', 'Quần áo': 'Clothing',
  'Học tập': 'Education', 'Giải trí': 'Entertainment', 'Thể thao': 'Sports', 'Du lịch': 'Travel',
  'Con cái': 'Children', 'Thú cưng': 'Pets', 'Quà tặng': 'Gifts', 'Giao lưu': 'Social', 'Sửa chữa': 'Repairs',
  'Khác': 'Other', 'Lương': 'Salary', 'Thưởng': 'Bonus', 'Làm thêm': 'Side job', 'Đầu tư': 'Investment',
  'Tài chính': 'Finance',
  'Không tạo được file sao lưu': 'Could not create the backup file',
  'Không mở được file sao lưu': 'Could not open the backup file',
  'Không mở được trình chọn file': 'Could not open the file picker',
  'Không đọc được file': 'Could not read the file',
  'File quá lớn': 'The file is too large',
};
String translate(String vi) => english ? _english[vi] ?? vi : vi;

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

final _moneyVi = NumberFormat('#,##0', 'vi'), _moneyEn = NumberFormat('#,##0', 'en');
String money(int v) => (english ? _moneyEn : _moneyVi).format(v);

final _shortVi = NumberFormat.compact(locale: 'vi'), _shortEn = NumberFormat.compact(locale: 'en');
String shortMoney(num v) => (english ? _shortEn : _shortVi).format(v);

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _weekdaysVi = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ Nhật'];
const _weekdaysEn = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

List<String> get weekdaysShort =>
    english ? [for (final d in _weekdaysEn) d.substring(0, 3)] : const ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
String monthLabel(DateTime d) => tr('${_months[d.month - 1]} ${d.year}', 'Tháng ${d.month}/${d.year}');
String monthShort(int m) => tr(_months[m - 1].substring(0, 3), 'Th $m');
String entries(int n) => tr(n == 1 ? '1 entry' : '$n entries', '$n khoản');
String everyDays(int n) => tr(n == 1 ? 'Every day' : 'Every $n days', 'Mỗi $n ngày');

String _two(int n) => n.toString().padLeft(2, '0');
String shortDate(DateTime d) => '${_two(d.day)}/${_two(d.month)}';
String fullDate(DateTime d) => '${shortDate(d)}/${d.year}';
String dayLabel(DateTime d) => '${(english ? _weekdaysEn : _weekdaysVi)[d.weekday - 1]}, ${fullDate(d)}';

final _notWord = RegExp('[^a-z0-9]+');
final _folded = <String, ({String text, List<String> words})>{};

/// [fold] và tách từ, nhớ lại kết quả: mỗi chữ gõ vào phải so với mọi khoản trong sổ.
({String text, List<String> words}) folded(String s) => _folded[s] ??= () {
      final text = fold(s);
      return (text: text, words: text.split(_notWord).where((w) => w.isNotEmpty).toList());
    }();

/// Mọi từ trong [query] phải là phần đầu của một từ trong [text].
/// Khớp giữa từ thì "an uong" sẽ ra cả "Lương tháng".
bool matchesWords(String text, String query) {
  final wanted = folded(query).words;
  // Từ khóa chỉ có ký hiệu hoặc emoji: so nguyên chuỗi, nếu không sẽ khớp tất cả.
  if (wanted.isEmpty) return folded(text).text.contains(folded(query).text.trim());
  final words = folded(text).words;
  return wanted.every((q) => words.any((w) => w.startsWith(q)));
}

String percent(double share) {
  final s = (share * 100).toStringAsFixed(1);
  return '${english ? s : s.replaceAll('.', ',')}%';
}
