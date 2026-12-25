# Sổ Thu Chi: thiết kế

Trạng thái: người dùng đã xem ngày 2026-12-22 và bổ sung sao lưu tự động; không có ý kiến khác. Mục đánh dấu **(đề xuất)** là lựa chọn của Claude.

## Mục đích

App ghi thu chi cá nhân cho một người dùng, dựa trên bố cục và luồng thao tác của Money Tracker
(`com.freeman.moneymanager` 1.1.153). Việc chính là ghi, sửa, xóa khoản thu và chi thật nhanh,
tìm lại được, và xem thống kê.

## Yêu cầu đã chốt

1. Chỉ tiếng Việt.
2. Một người dùng, không đăng nhập.
3. Trọng tâm: thêm, sửa, xóa khoản thu và chi.
4. Thống kê theo ngày, tuần, tháng, năm, danh mục.
5. Có biểu đồ.
6. Chạy offline.
7. Gợi ý nội dung từ các khoản đã lưu.
8. Tìm kiếm theo nội dung và danh mục: rất quan trọng.
9. Icon: rất quan trọng.
10. Tự động sao lưu định kỳ ra một file trên máy, chu kỳ tùy chỉnh, bản sau ghi đè bản trước.

## Không làm

Chuyển khoản, nhiều ví, ngân sách, ngoại tệ, ảnh đính kèm, màn hình lịch, danh mục con, khoản định kỳ,
nhắc nhở, đồng bộ, sổ chung, AI, quảng cáo, Premium.

Không chép code, icon, âm thanh hay tên của app gốc.

## Các cách đã cân nhắc

- **A. Flutter + SQLite (đề xuất, chọn):** máy có sẵn Flutter 3.38.7, app gốc cũng là Flutter nên dễ dựng giống.
- B. Kotlin + Compose: nhẹ hơn, nhưng chỉ Android và không có lợi ích nào bù lại cho nhu cầu này.
- C. Flutter + file JSON: ít thư viện nhất, nhưng mỗi lần sửa ghi lại cả file nên dễ hỏng dữ liệu.

## Màn hình

Thanh dưới: **Trang chủ · Thống kê · (+) · Tìm kiếm · Cài đặt**. Màu vàng `#FFD84A`, chữ đen, nền trắng.
Tìm kiếm được đưa thẳng ra thanh dưới, thay cho nút nhỏ ở góc như app gốc.

### Trang chủ
- Chọn tháng; tổng Chi, Thu, Số dư của tháng đó.
- Danh sách nhóm theo ngày, mới nhất trước, mỗi ngày có tổng thu và chi.
- Mỗi dòng: icon danh mục, ghi chú (trống thì hiện tên danh mục), số tiền.
- Chạm để sửa. Vuốt để xóa, hỏi lại trước khi xóa, có nút Hoàn tác.

### Thêm / Sửa
```
 Hủy            Thêm
 [   Chi   |   Thu   ]
 (icon) (icon) (icon) (icon)     lưới 4 cột
 ------------------------------
 Ghi chú: cà|             35.000
  Cà phê sáng    Ăn uống  35.000   <- gợi ý
  Cà phê với bạn Ăn uống  60.000
  7   8   9   [Hôm nay]
  4   5   6    +   −
  1   2   3    ×   ÷
 000  0   ⌫    [ ✓ ]
```
- Phím `000` thay phím `.` vì VND không có số lẻ.
- Phép tính theo thứ tự ưu tiên thông thường; kết quả làm tròn đến đồng. Chia cho 0 hoặc kết quả ≤ 0 thì không cho lưu.
- Bắt buộc có danh mục và số tiền. Ghi chú có thể trống. Ngày mặc định là hôm nay.
- Màn Sửa có thêm nút Xóa, hỏi lại trước khi xóa.

### Gợi ý nội dung
- Khớp không phân biệt hoa thường và dấu ("ca" ra "Cà", "do" ra "Đổ xăng").
- Ghi chú còn trống: gợi ý các ghi chú hay dùng của danh mục đang chọn.
- Gộp theo cặp ghi chú + danh mục; số tiền lấy từ lần ghi gần nhất. Tối đa 5 dòng, chỉ lấy đúng loại Thu hoặc Chi đang chọn.
- Thứ tự: bắt đầu bằng từ đã gõ trước, rồi số lần dùng trong 90 ngày gần đây, rồi lần dùng mới nhất.
- Chạm vào: điền ghi chú và danh mục. Số tiền chỉ điền khi ô số tiền còn trống, để không ghi đè số đã nhập.

### Tìm kiếm
- Kết quả hiện ngay khi gõ. Một ô tìm cả ghi chú lẫn tên danh mục, không phân biệt dấu; nhiều từ thì phải khớp tất cả.
- Bộ lọc: Tất cả / Chi / Thu, chọn nhiều danh mục (hiện bằng icon), khoảng thời gian.
- Đầu danh sách: số khoản tìm được, tổng thu, tổng chi.
- Chạm kết quả để sửa; quay lại thì giữ nguyên từ khóa và bộ lọc.

### Thống kê
- Chọn Chi hoặc Thu, và kỳ: Ngày, Tuần (bắt đầu thứ Hai), Tháng, Năm, Tùy chọn. Có nút qua kỳ trước và sau.
- Tổng, trung bình mỗi ngày, chênh lệch so với kỳ trước.
- Biểu đồ tròn theo danh mục, kèm danh sách xếp hạng: icon, tên, phần trăm, số tiền.
- Biểu đồ cột: theo ngày với Tuần và Tháng, theo tháng với Năm. Kỳ Ngày không có biểu đồ cột. Tùy chọn: theo ngày nếu tối đa 31 ngày, dài hơn thì theo tháng.
- Chạm một danh mục để xem các khoản của nó trong kỳ đó.

### Cài đặt
- Danh mục: thêm, sửa tên, icon, màu, kéo để sắp xếp, ẩn. Chỉ xóa được danh mục chưa có khoản nào.
- Sao lưu: bật/tắt tự động, chu kỳ 1, 2, 3, 5, 7, 14, 30 ngày hoặc tự nhập (mặc định 7), giờ sao lưu gần nhất, nút Sao lưu ngay, nút Khôi phục từ file.

## Icon

- Bộ Phosphor (`phosphor_flutter` 2.1.0, giấy phép MIT), nét mảnh giống app gốc. Đã kiểm tra: có đủ hình cho các danh mục mặc định.
- Mỗi danh mục có icon và màu riêng, dùng thống nhất ở lưới, danh sách, tìm kiếm và biểu đồ.
- Khi sửa danh mục: khoảng 100 icon chia nhóm (ăn uống, đi lại, nhà cửa, mua sắm, sức khỏe, học tập, giải trí, tài chính, khác).
- Icon ứng dụng tự vẽ, không dùng logo gốc.

**Danh mục chi mặc định:** Ăn uống, Cà phê, Đi chợ, Mua sắm, Đi lại, Xăng xe, Nhà cửa, Điện nước, Điện thoại & mạng,
Sức khỏe, Làm đẹp, Quần áo, Học tập, Giải trí, Thể thao, Du lịch, Con cái, Thú cưng, Quà tặng, Giao lưu, Sửa chữa, Khác.

**Danh mục thu mặc định:** Lương, Thưởng, Làm thêm, Đầu tư, Quà tặng, Khác.

## Dữ liệu

SQLite, 2 bảng dữ liệu, cộng một bảng `settings` nhỏ cho cấu hình sao lưu:

- `categories`: `id`, `type` (chi/thu), `name`, `icon` (tên icon), `color`, `sort_order`, `hidden`
- `records`: `id`, `category_id` (khóa ngoại), `amount` (số nguyên, đồng, > 0), `note`, `date` (`YYYY-MM-DD`), `created_at`

Loại thu hay chi lấy từ danh mục, không lưu lặp trong `records`.

App nạp toàn bộ vào bộ nhớ khi mở; tìm kiếm, gợi ý và thống kê là các hàm Dart thuần trên danh sách đó.
SQLite không tự bỏ dấu tiếng Việt, và dữ liệu một người đủ nhỏ để làm vậy. Mọi thay đổi ghi xuống SQLite xong mới cập nhật màn hình.

**Sao lưu:** một file JSON có số phiên bản, tại `Download/SoThuChi/so-thu-chi-backup.json`. Thư mục này còn nguyên khi gỡ app.
Chọn JSON thay vì CSV vì phải giữ cả danh mục, icon và màu để khôi phục đủ.

- Kiểm tra đến hạn khi mở app hoặc quay lại app. Không chạy nền: dữ liệu chỉ đổi khi app đang mở.
- Ghi xong bản mới rồi mới xóa bản cũ, vì chỉ giữ một bản.
- Chưa có khoản nào thì không tự sao lưu, để không ghi đè bản tốt bằng bản trống.
- Sao lưu lỗi thì báo trong app và giữ bản cũ; lần mở sau thử lại.
- Cài lại app thì Android không cho ghi đè file của bản cài trước, nên sẽ có file mới tên `… (1).json`.

Khi khôi phục, kiểm tra toàn bộ file trước, hỏi lại, rồi thay hết dữ liệu trong
một transaction. File lỗi thì dữ liệu cũ giữ nguyên.

**(đề xuất)** Tắt tự sao lưu của Android lên Google Drive và không xin quyền Internet ở bản phát hành, đúng với yêu cầu chỉ offline.

## Thư viện

`sqflite`, `fl_chart`, `phosphor_flutter`, `intl`, `flutter_localizations`. Ghi và chọn file sao lưu bằng một đoạn Kotlin ngắn (MediaStore, trình chọn file của Android), nên cần Android 10 trở lên và không phải xin quyền.
Quản lý trạng thái bằng `ChangeNotifier` có sẵn trong Flutter.

## Kiểm tra

- Test tự động: phép tính số tiền, bỏ dấu, xếp hạng gợi ý, tìm kiếm và bộ lọc, ranh giới kỳ (tuần qua năm mới, tháng 2), sao lưu rồi khôi phục, file sao lưu lỗi, tính ngày đến hạn sao lưu.
- Chạy thật trên emulator: thêm, sửa, xóa, tìm kiếm, thống kê; tắt app mở lại vẫn còn dữ liệu.
