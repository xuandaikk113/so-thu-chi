# Giao diện khối mềm, sáng/tối và thẻ Phân tích: thiết kế

Trạng thái: người dùng đã duyệt ngày 2026-12-22. Bổ sung cho `2026-12-22-so-thu-chi-design.md`; chỗ nào khác nhau thì theo file này.
Mục đánh dấu **(đề xuất)** là lựa chọn của Claude, người dùng chưa nói trực tiếp.

## Mục đích

Người dùng muốn app của mình đẹp và có cảm giác hơn khi dùng: hơi 3D, gradient cam sang vàng, chuyển động mượt.
Họ cũng muốn nhìn vào thống kê là hiểu tiền của mình đang đi đâu, chứ không chỉ thấy tổng số.

## Đã chốt với người dùng

1. 3D mức B, "khối mềm như đất nặn": khối nổi mặt phẳng, nút dày lún xuống khi bấm, thẻ nổi rõ.
2. Gradient cam → vàng.
3. Hiệu ứng và chuyển tiếp mượt khi chạm và đổi trang.
4. Cài đặt giao diện: Sáng, Tối, Theo hệ thống.
5. Đủ 6 loại thống kê mới, kèm vài câu nhận xét tự động.
6. Thống kê chia 2 thẻ: **Tổng quan** (biểu đồ hiện có) và **Phân tích** (phần mới).

## Không làm

- Không đổi chức năng, luồng nhập, cấu trúc cơ sở dữ liệu, định dạng file sao lưu.
- Không lật trang phối cảnh, không nghiêng biểu đồ, không mô hình 3D thật.
- Không ngân sách, không AI, không gọi mạng.
- Không bật/tắt từng biểu đồ. Không cho chọn màu chủ đạo.
- Không chụp lại ảnh Play Store trong đợt này; ảnh trong `store/` sẽ cũ đi và cần làm lại trước khi phát hành.

**Coi là hỏng nếu:** số tiền khó đọc hơn trước, ghi một khoản mất nhiều thao tác hoặc phải chờ hiệu ứng, cuộn danh sách bị giật.

## Các cách đã cân nhắc

**Mức 3D:** A nổi nhẹ (ít chất 3D); **B khối mềm (người dùng chọn)**; C thêm lật trang và biểu đồ nghiêng (dễ rối, biểu đồ nghiêng làm sai cảm nhận tỉ lệ).

**Xếp phần thống kê:** A một trang dài (cuộn nhiều); **B hai thẻ (người dùng chọn)**; C tự bật/tắt từng biểu đồ (thêm một màn cài đặt ít dùng).

**Cách dựng (đề xuất):** tự dựng bằng widget có sẵn của Flutter và `fl_chart` đang dùng. Không thêm thư viện: phần cần chỉ là
gradient, bóng đổ và vài animation ngầm định; thư viện neumorphism hay animation sẽ thêm phụ thuộc cho vài chục dòng code.

## Giao diện

### Màu (đề xuất)

| Vai trò | Sáng | Tối |
|---|---|---|
| Gradient chủ đạo, trên trái → dưới phải | `#FF9A3D` → `#FFD84A` | như bản sáng |
| Cạnh dưới của khối gradient | `#D9731A` | `#B85C10` |
| Chữ và icon trên gradient | `#1F1300` | `#1F1300` |
| Nền trang | `#FFF8EF` | `#1B1613` |
| Thẻ | `#FFFFFF` | `#29221D` |
| Nền phụ (bàn phím, dòng ngày) | `#F7EDDF` | `#231D19` |
| Chữ chính | `#241A10` | `#F7EFE6` |
| Chữ phụ | `#6B5D4F` | `#BFB0A1` |
| Thu | `#00796B` | `#4DD0B8` |
| Báo lỗi, xóa | `#C62828` | `#FF8A80` |

- Chữ thường phải đạt tương phản 4,5:1 trên nền của nó ở cả hai chế độ. Mã màu có thể chỉnh nhẹ để đạt mức này.
- Mọi màu lấy từ theme (`ColorScheme` cộng một `ThemeExtension` nhỏ cho phần thiếu). Không để mã màu rải trong các màn hình.
- Màu danh mục người dùng đã chọn giữ nguyên trong dữ liệu.
- Ô nhập, chip, hộp thoại, bảng chọn ngày, thông báo và thanh trạng thái đều phải đúng ở chế độ tối.

### Khối mềm (đề xuất)

- **Icon danh mục:** ô vuông bo góc, mặt phẳng một màu, nổi lên nhờ cạnh dưới dày và sẫm hơn (người dùng yêu cầu khi xem bản đầu, thay cho viên tròn bóng).
  Hình bên trong màu trắng hoặc đen, màu nào tương phản hơn thì dùng. Vì icon luôn tô đậm nên ô đang chọn trong lưới nhận biết
  bằng viền cam, phóng nhẹ và chữ đậm.
- **Nút khối:** (+), Lưu ✓, phím số, Thêm danh mục. Có cạnh dưới dày 4px; khi giữ thì mặt nút lún xuống đúng phần cạnh đó, thả ra thì nảy lên.
  Kích thước ô chạm không đổi khi lún.
- **Thẻ:** bo góc 20, bóng mềm. Trang chủ gom mỗi ngày thành một thẻ có đầu ngày và các khoản trong ngày; danh sách vẫn dựng theo nhu cầu khi cuộn.
  Ở chế độ tối, thẻ tách nền bằng màu sáng hơn vì bóng gần như không thấy.
- **Đầu trang:** gradient, bo hai góc dưới 28. Trang chủ để thanh chọn tháng và ba số tổng ở đây, mỗi phần là một khối riêng có khoảng cách và cạnh rõ (người dùng yêu cầu). Thống kê chỉ để nút Chi/Thu ở đây; ba ô số tổng nằm đầu trang Tổng quan và cuộn theo nội dung.
- **Nút chọn nhiều mục:** rãnh lõm, viên gradient trượt sang mục được chọn. Thay cho nền đen chữ vàng.
- **Biểu đồ:** cột đổ gradient và bo đầu; biểu đồ tròn giữ mặt phẳng, chỉ có bóng nhẹ.
- Không dùng làm mờ nền (`BackdropFilter`) vì tốn máy.

### Chuyển động (đề xuất)

| Tình huống | Hiệu ứng | Thời gian |
|---|---|---|
| Bấm nút khối | lún xuống / nảy lên | 80ms / 160ms |
| Đổi tab dưới | trang mới mờ dần hiện và trượt nhẹ theo hướng tab | 220ms |
| Mở trang con | hiện dần và trượt từ phải; màn Thêm/Sửa trượt từ dưới lên | 280ms, đóng 220ms |
| Đổi mục trong nút chọn | viên gradient trượt | 200ms |
| Đổi tháng, đổi kỳ | nội dung trượt theo hướng trước/sau | 220ms |
| Biểu đồ | chuyển từ số cũ sang số mới | 300ms |
| Đổi sáng/tối | màu chuyển dần | 200ms |

- Hiệu ứng không chặn thao tác: đang chạy vẫn bấm tiếp được, và bấm nhanh liên tiếp vẫn ra đúng trạng thái cuối.
- Điện thoại tắt hiệu ứng (`MediaQuery.disableAnimations`) thì đổi ngay, không chạy hiệu ứng.
- Đổi tab phải giữ vị trí cuộn, từ khóa và bộ lọc như hiện nay.
- Không chạy số đếm tăng dần: số tiền phải đọc được ngay.
- Vuốt/nút Back của Android vẫn hoạt động như cũ.

**Cập nhật sau khi người dùng xem bản đầu** ("chưa lung linh, chưa mượt"), thay cho các dòng tương ứng trong bảng trên:
đổi tab, tháng, kỳ thì các thẻ trượt vào trong 600ms và một vệt sáng lướt qua đầu trang (đổi tab thì mọi thẻ trượt cùng lúc; không mờ dần, để không bị khựng); mở app thì Trang chủ hiện sẵn; biểu đồ mọc lên cùng lúc; số mới đẩy số cũ lên (250ms, không mờ dần); bóng thẻ sắc nét, không làm nhòe;
trang con trượt trọn màn hình (450ms, đóng 320ms); màn Thêm lan ra thành vòng tròn từ nút (+); nút khối nảy như lò xo và rung nhẹ.

### Sắp xếp ở Trang chủ (người dùng yêu cầu)

Nút cạnh tên app: Mặc định (theo ngày) · Tiền cao → thấp · Tiền thấp → cao · Gom theo danh mục (nhiều khoản nhất trước, bằng nhau thì tổng tiền lớn hơn trước).
Xếp theo tiền thì gộp thành một danh sách có ghi ngày. Không lưu lựa chọn; mở lại app thì về mặc định.

### Cài đặt giao diện

Mục **Giao diện** đặt đầu màn Cài đặt, là nút chọn 3 mục: Sáng · Tối · Hệ thống. Mặc định Hệ thống. Đổi là áp dụng ngay.
Lưu trong bảng `settings` với khóa `theme_mode` (`light`, `dark`, `system`); giá trị lạ thì coi như `system`.
Không đưa vào file sao lưu, giống các cài đặt khác. Màn chờ lúc mở app vẫn theo hệ thống vì Android vẽ nó trước khi app đọc được cài đặt.

## Thống kê

```
 [   Chi   |   Thu   ]
 [ Tổng quan | Phân tích ]
 [Ngày|Tuần|Tháng|Năm|Tùy chọn]
  <     Tháng 12/2026     >
 ┌ Nhận xét ───────────────────┐
 │ Chi ít hơn 12% so với cùng  │
 │ thời điểm kỳ trước          │
 └─────────────────────────────┘
 ┌ Nhịp chi tiêu ──────────────┐
 │ kỳ này ━━   kỳ trước ┄┄     │
 └─────────────────────────────┘
 ...
```

Phần đứng yên khi cuộn: Chi/Thu, chọn thẻ, chọn kỳ. Ba số tổng chỉ có ở Tổng quan, Phân tích không lặp lại.
Hai thẻ dùng chung lựa chọn Chi/Thu và kỳ. Đổi thẻ không làm mất kỳ đang xem. Mặc định mở Tổng quan.

### Quy tắc so với kỳ trước (áp dụng cho cả hai thẻ)

Hiện app so kỳ đang dở với trọn kỳ trước, nên giữa tháng gần như luôn báo giảm. Đổi thành:

- Kỳ đã xong: so trọn kỳ với trọn kỳ.
- Kỳ chứa hôm nay: chỉ tính đến hết hôm nay, và chỉ tính kỳ trước đến ngày tương ứng. Tháng: cùng số ngày trong tháng, tháng trước ngắn hơn
  thì lấy hết tháng trước. Năm: cùng ngày và tháng. Tuần và Tùy chọn: cùng số ngày từ đầu kỳ. Ngày: trọn ngày với trọn ngày.
- Khoản ghi ngày tương lai không tính vào phép so, nhưng vẫn nằm trong tổng của kỳ như hiện nay.
- Kỳ bắt đầu sau hôm nay: không so, hiện `—`.
- Khoản ngày tương lai trong thẻ Phân tích: phần 2, 3, 4 chỉ tính đến hôm nay; phần 5, 6, 7 và câu "danh mục chiếm nhiều nhất" tính cả, để khớp với tổng.
- Kỳ trước bằng 0 thì hiện `—`, không hiện phần trăm.
- Nhãn đổi thành "So với cùng kỳ" khi kỳ đang dở, giữ "So với kỳ trước" khi đã xong.

### Các phần của thẻ Phân tích, theo thứ tự

Chữ "chi" đổi thành "thu" khi đang xem Thu. Phần không áp dụng cho kỳ đang chọn thì ẩn hẳn.

1. **Nhận xét**, tối đa 3 câu, câu nào thiếu dữ liệu thì bỏ:
   - Tổng tăng/giảm bao nhiêu % theo quy tắc trên. Chênh dưới 1% thì ghi "gần như bằng".
   - Danh mục tăng nhiều tiền nhất so với kỳ trước (chỉ khi có danh mục tăng).
   - Danh mục chiếm nhiều nhất và phần trăm của nó.
2. **Nhịp chi tiêu** (Tuần, Tháng, Năm, Tùy chọn từ 2 ngày): hai đường cộng dồn theo ngày, kỳ Năm thì theo tháng. Đường kỳ này dừng ở hôm nay; đường kỳ trước vẽ trọn, nét đứt.
   Mỗi ngày (hoặc tháng) một vạch dọc. Điểm neo: Tuần đủ 7 thứ, Năm đủ 12 tháng, Tháng là những ngày có khoản; kỳ này có thêm điểm ở hôm nay.
   Nhãn trục của Tháng là ngày thật (05/12), cách 5 ngày để chữ không dính nhau.
   Dự kiến cuối kỳ = đã chi đến nay + số kỳ trước đã chi trong phần ngày còn lại. Cách này không bị lệch khi tiền nhà trả đầu tháng.
   Nếu tổng đã ghi trong kỳ (kể cả khoản ngày tương lai) lớn hơn thì lấy tổng đó, để dự kiến không bao giờ thấp hơn số đã ghi.
   Chỉ hiện dự kiến cho Chi, kỳ đang dở và trọn kỳ trước có ít nhất một khoản; ghi rõ là "ước tính".
3. **Tăng giảm theo danh mục** (mọi kỳ): 5 danh mục chênh nhiều tiền nhất, cả tăng lẫn giảm, kèm icon, số tiền chênh có dấu và mũi tên.
   Số chênh tính theo cùng kỳ ở trên. Ghi "mới" chỉ khi danh mục không có khoản nào trong *trọn* kỳ trước, và ẩn cả phần này chỉ khi trọn kỳ trước trống.
   Chạm để xem các khoản của danh mục đó, đến hết hôm nay nếu kỳ đang dở, để tổng khớp với số vừa chạm.
4. **Theo thứ trong tuần** (Tháng, Năm, Tùy chọn; khi đã qua ít nhất 14 ngày của kỳ, để mỗi thứ có từ 2 lần): cột Thứ Hai → Chủ Nhật, trung bình mỗi thứ = tổng của thứ đó chia cho số lần thứ đó đã qua trong kỳ.
5. **Danh mục xuất hiện nhiều** (mọi kỳ, nằm sau phần 3): 5 danh mục có nhiều khoản nhất trong kỳ, kèm số khoản và tổng tiền. Chạm để xem các khoản. (Thay cho Lịch chi tiêu, bỏ ngày 2026-12-23.)
6. **Khoản lớn nhất** (mọi kỳ): 5 khoản lớn nhất trong kỳ, bằng tiền thì khoản mới hơn trước. Chạm để sửa.
7. **Thu và chi 6 tháng** (mọi kỳ, không đổi theo nút Chi/Thu): cột đôi cho 6 tháng kết thúc ở tháng chứa ngày cuối kỳ, nhưng không quá tháng hiện tại.
   Dưới biểu đồ là số dư và % để dành của tháng cuối: (thu − chi) / thu, thu bằng 0 thì hiện `—`.

Kỳ không có khoản nào của loại đang chọn: Tổng quan hiện thông báo trống như hiện nay; Phân tích hiện thông báo đó rồi vẫn hiện phần 7, vì phần này không phụ thuộc nút Chi/Thu.

Biểu đồ không chỉ dựa vào màu: đường kỳ trước là nét đứt, tăng giảm có mũi tên và dấu, và mỗi biểu đồ có mô tả cho trình đọc màn hình.
Các phép tính là hàm Dart thuần trong `lib/stats.dart`, nhận danh sách khoản và ngày hiện tại, không đụng cơ sở dữ liệu.

## Kiểm tra

- Test tự động cho phép tính: so cùng kỳ (tháng 31 ngày với tháng 30 ngày, 29/2, tuần qua năm mới, khoản ngày tương lai, kỳ tương lai), dự kiến,
  danh mục mới, trung bình theo thứ, nhịp theo năm, 6 tháng qua năm mới, thu bằng 0.
- Test màn hình: đổi giao diện thì lưu và áp dụng, mở lại vẫn còn; đổi thẻ giữ nguyên kỳ; chạm danh mục ra đúng khoản; đổi tab giữ từ khóa tìm kiếm; bấm đổi tab liên tục ra đúng trang.
- Test hiện có vẫn phải qua; chỉ sửa test khi giao diện mô tả ở đây thật sự thay đổi.
- Chụp màn hình trên emulator ở cả sáng và tối cho mọi màn hình, và một lần với cỡ chữ hệ thống lớn.
- Cuộn danh sách khoảng 1.000 khoản ở bản profile để kiểm tra độ mượt.

## Người dựng tự quyết

Tên và cách chia widget, thông số bóng đổ và đường cong animation, cách giữ trạng thái tab, chiều cao biểu đồ, câu chữ nhỏ.

## Thứ tự làm

1. Màu, theme sáng/tối và cài đặt giao diện.
2. Khối mềm và áp vào mọi màn hình.
3. Chuyển động.
4. Phép tính, rồi thẻ Phân tích.

Mỗi bước xong là app chạy được và test qua.
