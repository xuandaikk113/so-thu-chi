# Sổ Thu Chi

App Android ghi thu chi cá nhân, tiếng Việt, chạy hoàn toàn offline. Cần Android 10 trở lên.

## Chạy và cài

```sh
flutter pub get
flutter run                    # chạy thử trên emulator hoặc điện thoại
flutter build apk --release --split-per-abi   # điện thoại thật: build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
flutter test
```

Bản phát hành đang ký bằng khóa debug của máy build. Build trên máy khác thì khóa khác: phải gỡ app cũ mới cài được,
nên hãy sao lưu trước.

## Dữ liệu

Dữ liệu nằm trong SQLite riêng của app. App tự sao lưu ra `Download/SoThuChi/so-thu-chi-backup.json` theo chu kỳ
trong Cài đặt, mỗi lần mở app nếu đã đến hạn. Bản sau thay bản trước. Khôi phục bằng Cài đặt → Khôi phục từ file.

Icon: [Phosphor](https://phosphoricons.com), giấy phép MIT.
