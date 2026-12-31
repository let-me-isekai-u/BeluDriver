import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class ForegroundNotifications {
  final _shown = <String>{};

  bool shouldShow(RemoteMessage message, TargetPlatform platform) {
    // iOS already presents notification payloads via Firebase while active.
    if (platform == TargetPlatform.iOS && message.notification != null) {
      return false;
    }
    final key = message.data['notificationId']?.toString() ?? message.messageId;
    if (key == null || key.isEmpty) return true;
    if (!_shown.add(key)) return false;
    if (_shown.length > 128) _shown.remove(_shown.first);
    return true;
  }
}

/// Keep taps until the authenticated driver home has mounted, including cold starts.
class BrokerReminderTaps extends ValueNotifier<String?> {
  BrokerReminderTaps() : super(null);
  static final _id = RegExp(
    r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$',
  );

  void open(Object? id) {
    if (id is String && _id.hasMatch(id)) value = id;
  }

  String? take() {
    final id = value;
    value = null;
    return id;
  }
}

class FirebaseNotificationService {
  static final reminders = BrokerReminderTaps();
  static const String _channelId = 'high_importance_channel';
  static const String _channelName = 'High Importance Notifications';
  static const String _channelDescription = 'Notifications for driver updates';
  static const String _androidNotificationIcon = 'app_icon';

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNoti =
      FlutterLocalNotificationsPlugin();
  static final _foreground = ForegroundNotifications();
  static bool _listening = false;

  @pragma('vm:entry-point')
  static Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message,
  ) async {
    await Firebase.initializeApp();
    debugPrint('[BG] Message received: [message received]');
  }

  static Future<void> init() async {
    if (_listening) return;
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

    try {
      await _messaging.subscribeToTopic('drivers');
      debugPrint('[FCM] Subscribed to topic: drivers');
    } catch (e) {
      debugPrint('[FCM] Failed to subscribe topic: ${e.runtimeType}');
    }

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.max,
      playSound: true,
    );

    await _localNoti
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    const androidInit = AndroidInitializationSettings(_androidNotificationIcon);
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _localNoti.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
      onDidReceiveNotificationResponse: (details) =>
          reminders.open(details.payload),
    );

    if (_listening) return;
    _listening = true;
    FirebaseMessaging.onMessage.listen(_onMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_onMessageOpened);
    final initial = await _messaging.getInitialMessage();
    if (initial != null) {
      _onMessageOpened(initial);
    } else {
      final launch = await _localNoti.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        reminders.open(launch?.notificationResponse?.payload);
      }
    }
  }

  static Future<String?> getDeviceToken() async {
    try {
      final String? token = await _messaging.getToken();
      debugPrint('[FCM] Device token available');
      return token;
    } catch (e) {
      debugPrint('[FCM] Failed to get token: ${e.runtimeType}');
      return null;
    }
  }

  static Future<void> _onMessage(RemoteMessage message) async {
    final RemoteNotification? notification = message.notification;
    final String? title =
        notification?.title ?? message.data['title']?.toString();
    final String? body = notification?.body ?? message.data['body']?.toString();

    if (title == null && body == null) {
      debugPrint('[FG] Message received without title/body');
      return;
    }

    if (!_foreground.shouldShow(message, defaultTargetPlatform)) return;
    try {
      await _localNoti.show(
        id: (message.data['notificationId'] ?? message).hashCode & 0x7fffffff,
        title: title,
        body: body,
        payload: message.data['brokerReminderId']?.toString(),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDescription,
            icon: _androidNotificationIcon,
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
    } catch (e) {
      debugPrint('[FG] Failed to show local notification: ${e.runtimeType}');
    }

    debugPrint('[FG] Received: [notification]');
  }

  static void _onMessageOpened(RemoteMessage message) {
    reminders.open(message.data['brokerReminderId']);
  }
}
