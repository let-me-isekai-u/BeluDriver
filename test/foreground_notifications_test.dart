import 'package:beludriver_app/services/firebase_notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const alert = RemoteMessage(
    notification: RemoteNotification(title: 'Đơn mới · Phú Thọ → Bắc Ninh'),
    data: {'notificationId': '123'},
  );

  test('Android shows one alert per outbox item across FCM retries', () {
    final notifications = ForegroundNotifications();
    expect(notifications.shouldShow(alert, TargetPlatform.android), isTrue);
    const retry = RemoteMessage(
      messageId: 'retry',
      data: {'notificationId': '123'},
    );
    expect(notifications.shouldShow(retry, TargetPlatform.android), isFalse);
    const next = RemoteMessage(data: {'notificationId': '124'});
    expect(notifications.shouldShow(next, TargetPlatform.android), isTrue);
  });

  test(
    'iOS leaves visible alerts to Firebase and handles data-only pushes',
    () {
      final notifications = ForegroundNotifications();
      expect(notifications.shouldShow(alert, TargetPlatform.iOS), isFalse);
      const data = RemoteMessage(messageId: 'data', data: {'title': 'Tin mới'});
      expect(notifications.shouldShow(data, TargetPlatform.iOS), isTrue);
      expect(notifications.shouldShow(data, TargetPlatform.iOS), isFalse);
    },
  );
}
