# Sổ Thu Chi

App Android ghi thu chi cá nhân, tiếng Anh (mặc định) hoặc tiếng Việt, chạy hoàn toàn offline. Cần Android 10 trở lên.

## Chạy và cài

```sh
flutter pub get
flutter run                    # chạy thử trên emulator hoặc điện thoại
flutter build apk --release --split-per-abi   # điện thoại thật: build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
flutter test
```

## Phát hành lên Google Play (thử nghiệm nội bộ)

Khóa tải lên khai báo trong `android/key.properties` (không nằm trong git):

```
storeFile=D:/CODE/STS/VIBE/key-store/so-thu-chi.jks
keyAlias=upload
storePassword=...
keyPassword=...
```

Mỗi lần phát hành, tăng số sau dấu `+` ở `version` trong `pubspec.yaml`, rồi:

```sh
flutter build appbundle --release   # releases/so-thu-chi-<phiên bản>.aab
```

Bản build được chép ra `releases/` (không nằm trong git) với tên kèm phiên bản, nên bản cũ không bị ghi đè
miễn là đã tăng số phiên bản.

Không có `key.properties` thì bản release ký bằng khóa debug: cài thử được, nhưng Google Play từ chối.
App cài từ Google Play và app cài từ file APK có chữ ký khác nhau, muốn đổi qua lại phải sao lưu, gỡ rồi khôi phục.

## Dữ liệu

Dữ liệu nằm trong SQLite riêng của app. App tự sao lưu ra `Download/SoThuChi/so-thu-chi-backup.json` theo chu kỳ
trong Cài đặt, mỗi lần mở app nếu đã đến hạn. Bản sau thay bản trước. Khôi phục bằng Cài đặt → Khôi phục từ file.

Chính sách quyền riêng tư: `index.html`, đăng qua GitHub Pages tại https://xuandaikk113.github.io/so-thu-chi/

## Nguồn icon

- Icon ứng dụng: tự vẽ cho app này.
- Icon danh mục: [Phosphor](https://phosphoricons.com), giấy phép MIT.
