# Tạm ẩn nút quét QR Nhà xe trên màn hình đăng nhập

Ngày 18/12/2026, dự án tạm hoãn triển khai Nhà xe. Bản dựng mặc định của Tài xế Đông Dương ẩn nút “Tài xế nhà xe: quét QR trên xe” và khoảng cách phía trên nút tại [màn hình đăng nhập](../lib/screens/driver/driver_login_screen.dart).

Quyết định này chỉ áp dụng cho nút trên màn hình đăng nhập. Mã quét QR, hàm `openCarrierVehicleMode` và [chế độ xe](../lib/features/carrier_vehicle/carrier_vehicle_screens.dart) vẫn có trong repo. Ứng dụng vẫn có thể [khôi phục phiên xe đã lưu](session-restore-and-concert-removal-2026-11-17.md) khi máy chủ xác nhận phiên còn hợp lệ. QR nạp tiền hoạt động độc lập.

## Khi tiếp tục triển khai

Bật nút cho bản thử nghiệm bằng tham số khi biên dịch. Cách này giúp nhóm Nhà xe thử luồng cũ trên cùng mã nguồn mà không cần sửa màn hình đăng nhập hoặc khôi phục mã từ nhánh cũ.

```sh
flutter run --dart-define=SHOW_CARRIER_QR_LOGIN=true
```

Dùng cùng tham số với lệnh `flutter build` của nền tảng cần phát hành. Bỏ tham số và dựng lại để trở về mặc định ẩn. Thay đổi tham số cần khởi chạy lại bản dựng, hot reload không cập nhật cờ.

Kiểm tra cả hai cấu hình giao diện và vòng đời phiên xe bằng các lệnh sau.

```sh
flutter test test/registration_ui_test.dart test/qr_session_lifecycle_test.dart test/startup_session_restore_test.dart
flutter test --dart-define=SHOW_CARRIER_QR_LOGIN=true test/registration_ui_test.dart
```

Khi quyết định mở mặc định cho mọi bản phát hành, cập nhật cờ, kiểm thử và tài liệu này trong cùng thay đổi. Xem thêm [biên bản rà soát QR tháng 11](qr-audit/2026-11-17.md) để tra cứu luồng quét và phiên xe trước khi tạm ẩn.
