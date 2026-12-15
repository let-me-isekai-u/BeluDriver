# Đo lượt cài đặt Tài xế Đông Dương

BeluDriver dùng Meta App Events và Google Analytics for Firebase trên Android và iOS. Sự kiện lượt mở đầu tiên và kích hoạt app do SDK ghi tự động. App không gửi dữ liệu đăng nhập, GPS, KYC hoặc ví đến các SDK quảng cáo.

| Nền tảng | Định danh |
| --- | --- |
| Android | Package `com.beludriver.beluga`, Activity `com.beludriver.beluga.MainActivity` |
| iOS | Bundle ID `com.beludriver.beluga`, [App Store ID `6756838068`](https://apps.apple.com/vn/app/id6756838068) |

## Meta Ads

Repo đã có App ID và Client Token của **Tài xế Đông Dương** để build sau khi checkout. Trong Meta for Developers, thêm cả Android và iOS vào Meta App rồi liên kết app với tài khoản quảng cáo. Đối với Android, dùng key hash của chứng chỉ ký app do Google Play phân phối.

- Android đọc `android/meta.local.properties`. Biến môi trường hoặc Gradle properties có thể ghi đè cấu hình này.
- iOS đọc `ios/Flutter/Meta.local.xcconfig` trong Debug, Profile và Release.

Giữ App Secret trong Meta for Developers. Hai tệp cấu hình dùng Client Token dành cho SDK.

Trên iOS, app hỏi quyền App Tracking Transparency sau lời nhắc thông báo. Meta chỉ bắt đầu ghi App Events khi người dùng cho phép. iOS đăng ký đo lượt cài đặt qua SKAdNetwork độc lập với quyết định ATT. Google Analytics trên iOS sử dụng `FirebaseAnalytics/Core` để đo lượt mở đầu tiên mà không thu IDFA.

## Google Ads

Trong Firebase Console, kiểm tra Google Analytics đã bật, hai app `com.beludriver.beluga` đã có luồng dữ liệu, và app iOS có App Store ID `6756838068` trong cài đặt dự án. Firebase đọc `android/app/google-services.json` và `ios/GoogleService-Info.plist` để xác định hai app. App Store ID quản lý tại Firebase Console.

Liên kết thuộc tính Google Analytics hoặc dự án Firebase với tài khoản Google Ads và nhập sự kiện `first_open` từ đúng luồng tài xế làm hành động chuyển đổi cho chiến dịch quảng cáo ứng dụng. [Hướng dẫn Google Ads](https://support.google.com/google-ads/answer/6397604)

## Kiểm tra trước khi phát hành

1. Android dùng `flutter build appbundle --release`. Trên macOS chạy `flutter pub get`, `pod install` trong `ios`, rồi archive bằng Xcode hoặc `flutter build ipa` với cấu hình ký phát hành.
2. Trên thiết bị thử, cài mới và mở app. Xác nhận `first_open` trong Firebase DebugView và sự kiện kích hoạt trong Meta Events Manager. Trên iOS, thử cả cho phép và từ chối ATT. [Firebase DebugView](https://firebase.google.com/docs/analytics/debugview)
3. Trước khi gửi bản cập nhật, đối chiếu manifest của SDK với khai báo Advertising ID và Data safety trong Play Console, App Privacy trong App Store Connect và chính sách quyền riêng tư của app. [Google Play](https://support.google.com/googleplay/android-developer/answer/6048248), [Apple](https://developer.apple.com/support/user-privacy-and-data-use/)
