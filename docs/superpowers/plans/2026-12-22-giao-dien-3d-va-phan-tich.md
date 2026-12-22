# Giao diện khối mềm và thẻ Phân tích Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Giao diện 3D mềm, gradient cam → vàng, sáng/tối, chuyển động mượt, và thẻ Phân tích.

**Architecture:** Màu và theme ở `lib/theme.dart`; khối, thẻ, thanh đầu trang và hiệu ứng ở `lib/blocks.dart`; phép tính thuần ở `lib/stats.dart`. Mọi màn hình chỉ lấy màu từ theme.

**Tech Stack:** Flutter 3.38.7, fl_chart, phosphor_flutter. Không thêm thư viện.

**Spec:** `docs/superpowers/specs/2026-12-22-giao-dien-3d-va-phan-tich-design.md`

## Global Constraints

- Chỉ tiếng Việt. Không đổi cấu trúc cơ sở dữ liệu, file sao lưu hay luồng nhập.
- Bảng màu, thời gian hiệu ứng và quy tắc so cùng kỳ: đúng theo spec.
- Chữ thường tương phản ít nhất 4,5:1 ở cả hai chế độ.
- `AnimationController` mặc định của Flutter tự rút còn 5% thời gian khi máy tắt hiệu ứng (dưới một khung hình); không dùng `AnimationBehavior.preserve`.

## Review Focus

1. Ngày 31 so với tháng ngắn hơn, 29/2 so với năm thường: không tràn sang tháng sau (Task 4).
2. Khoản ghi ngày tương lai: dự kiến không thấp hơn tổng đã ghi (Task 4).
3. `theme_mode` có giá trị lạ: coi như theo hệ thống (Task 1).
4. Bấm đổi tab liên tục khi hiệu ứng còn chạy: ra đúng trang cuối (Task 3).
5. Cỡ chữ hệ thống lớn: không tràn khung ở mọi màn hình (Task 5).

---

### Task 1: Theme và cài đặt giao diện

**Files:** Create `lib/theme.dart`. Modify `lib/main.dart`, `lib/widgets.dart`, `lib/screens/*.dart`. Test `test/theme_test.dart`, `test/ui.dart`

**Produces:** `ThemeData appTheme(Brightness)`, `AppColors` (`ThemeExtension`), `context.colors`, `ThemeMode themeModeOf(AppStore)`, `themedApp(Widget home, [AppStore? store])`

- [ ] Test: mọi cặp chữ/nền ≥ 4,5:1; chọn Tối thì `theme_mode == 'dark'` và app đổi sang tối; giá trị lạ ra `ThemeMode.system`
- [ ] Làm, rồi `flutter test` qua

### Task 2: Khối mềm

**Files:** Create `lib/blocks.dart`. Modify `lib/widgets.dart`, mọi màn hình

**Produces:** `Block` (nút lún), `SoftCard`, `GradientBar` (AppBar), `OnBrand`, `readableOn(Color)`; `Segments(onGradient:)`

- [ ] Test: bấm `Block` gọi `onTap` một lần, kích thước không đổi khi lún; `readableOn` ≥ 4,5:1 với mọi màu trong `palette`
- [ ] Làm, rồi `flutter test` qua

### Task 3: Chuyển động

**Files:** Modify `lib/blocks.dart`, `lib/theme.dart`, `lib/main.dart`, `home.dart`, `stats.dart`

**Produces:** `SwapIn(value: Comparable, child:)`: chạy lại hiệu ứng khi `value` đổi, giữ state của con; `PageTransitionsBuilder` riêng

- [ ] Test: đổi tab liên tục không chờ ra đúng trang cuối; test giữ từ khóa hiện có vẫn qua
- [ ] Làm, rồi `flutter test` qua

### Task 4: Phép tính

**Files:** Modify `lib/stats.dart`. Test `test/stats_test.dart`

**Produces:**
- `({Period current, Period previous})? comparison(Period p, DateTime now)`: null khi kỳ chưa bắt đầu
- `bool ongoing(Period p, DateTime now)`: kỳ đang dở, trừ kỳ Ngày
- `List<({int categoryId, int delta, bool isNew})> categoryChanges(List<Record>, Period, DateTime)`
- `({List<int> current, List<int> previous, int? forecast}) pace(List<Record>, Period, DateTime)`
- `List<int>? weekdayAverages(List<Record>, Period, DateTime)`
- `Map<String, int> heatLevels(Map<String, int> dayTotals)`: 1–4
- `List<({DateTime month, int income, int expense})> sixMonths(List<Record>, Kind Function(Record), Period, DateTime)`

- [ ] Test các trường hợp trong mục Kiểm tra của spec, chạy thấy lỗi, làm, chạy qua

### Task 5: Thẻ Phân tích và kiểm tra cuối

**Files:** Create `lib/screens/analysis.dart`, `lib/screens/records.dart`. Modify `lib/screens/stats.dart`. Test `test/analysis_test.dart`

- [ ] Test: đổi thẻ giữ kỳ; chạm ô lịch ra đúng khoản; kỳ trống vẫn có biểu đồ 6 tháng; cỡ chữ 1,6 không tràn ở mọi màn hình, cả sáng và tối
- [ ] Làm, `flutter test` và `flutter analyze` sạch
- [ ] Chụp màn hình trên emulator, sáng và tối; đo cuộn 1.000 khoản ở bản profile
