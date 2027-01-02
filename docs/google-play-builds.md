# BeluDriver trên Google Play

Package Android là `com.beludriver.beluga`. Mã dùng để tải bản mới lên Google Play nằm sau dấu `+` trong trường `version` của `pubspec.yaml`.

## Mỗi lần build để bàn giao

1. Đối chiếu mã cao nhất đã sử dụng trên Play Console, kể cả các kênh thử nghiệm. Ghi mã mới vào `pubspec.yaml` trước khi build.
2. Chạy `flutter build appbundle --release` ở thư mục gốc và dùng upload key của ứng dụng. Lấy file từ `build/app/outputs/bundle/release/app-release.aab`.
3. Xác minh package, mã phiên bản và chữ ký trong bundle. Lưu bản bàn giao với tên `BeluDriver-<phiên bản>+<mã>.aab`.
4. Thêm một dòng vào nhật ký sau mỗi lần build bàn giao. Cập nhật trạng thái khi Play Console đã nhận file hoặc khi bản build được thay thế.

## Nhật ký build

| Ngày | Phiên bản | Mã | File | Trạng thái |
| --- | --- | --- | --- | --- |
| 2026-12-24 | 1.2.7 | 31 | `BeluDriver-1.2.7+31.aab` | Đã build và xác minh. Được thay trong gói bàn giao bằng mã 37. |
| 2026-12-24 | 1.2.7 | 37 | `BeluDriver-1.2.7+37.aab` | Đã build và xác minh chữ ký, target API 36 và căn chỉnh 16 KB. |
| 2026-12-28 | 1.2.7 | 38 | `app-release.apk` | APK cài trực tiếp trên Android 15. Đã xác minh chữ ký, cập nhật từ mã 27 và mở ứng dụng. |
| 2026-12-28 | 1.2.7 | 38 | `BeluDriver-1.2.7+38.aab` | Đã kiểm tra cấu trúc, chữ ký khớp bản 37, target API 36 và căn chỉnh 16 KB. Chưa đối chiếu mã trên Play Console hoặc tải lên. |
| 2026-12-28 | 1.2.8 | 39 | `BeluDriver-1.2.8+39.aab` | Bản mã giới thiệu từ commit `159512a`. Đã xác minh chữ ký khớp bản 38, target API 36 và căn chỉnh 16 KB. Chưa đối chiếu mã trên Play Console hoặc tải lên. |
| 2026-12-28 | 1.2.9 | 40 | `BeluDriver-1.2.9+40.aab` | Banner trang chủ và liên kết ngoài từ commit `c124513`. Đã xác minh chữ ký khớp bản 39, target API 36 và căn chỉnh 16 KB. Chưa đối chiếu mã trên Play Console hoặc tải lên. |
| 2026-12-31 | 1.2.10 | 41 | `BeluDriver-1.2.10+41.aab` | Ghi chú trước khi nhận chuyến từ commit `81737ec`. Đã xác minh cấu trúc, API chính thức, chữ ký khớp bản 40, target API 36 và căn chỉnh 16 KB. Chưa đối chiếu mã trên Play Console hoặc tải lên. |
| 2027-01-03 | 1.2.11 | 42 | `BeluDriver-1.2.11+42.apk` | APK release cài thử giao diện thông báo, ví thu nhập và nhắc chuyến khách đặt. Chữ ký khớp AAB 41, target API 36, zipalign và thư viện 64 bit đạt 16 KB. Chưa cài trên thiết bị. |
| 2027-01-03 | 1.2.11 | 42 | `BeluDriver-1.2.11+42.aab` | Đã xác minh bằng bundletool và jarsigner, chữ ký khớp bản 41, target API 36. Cả hai gói dùng API chính thức và hỗ trợ căn chỉnh 16 KB. Chưa đối chiếu mã trên Play Console hoặc tải lên. |
