# Mở thông báo nhắc tài xế

FirebaseNotificationService lưu brokerReminderId dạng UUID khi bấm thông báo nền, khi khởi động từ thông báo và khi bấm thông báo cục bộ. Màn chính tài xế nhận mã chờ sau đăng nhập. GET /api/rideapi/reminders/{batch} dùng JWT, chỉ hiển thị nguồn 2 còn đủ điều kiện. Một thẻ mở chi tiết nhận chuyến, nhiều thẻ xếp theo giờ đón. Danh sách rỗng có lối sang Tất cả đơn. Lệnh nhận dùng lại API và xử lý ví, phiên như danh sách chờ.

Chạy flutter test --no-pub test/broker_reminders_test.dart. Khi thử trên máy thật, dùng tài khoản và môi trường thử riêng, kiểm tra foreground, background và cold start trên Android và iOS, gồm đơn đã nhận và đổi tài khoản.
