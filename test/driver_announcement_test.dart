import 'dart:convert';

import 'package:beludriver_app/providers/driver/driver_announcement_provider.dart';
import 'package:beludriver_app/widgets/home_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'uses only the driver announcement and keeps the last valid link offline',
    () async {
      SharedPreferences.setMockInitialValues({});
      var version = 1;
      var enabled = true;
      var offline = false;
      var url = 'https://example.invalid/driver';
      DriverAnnouncementProvider create() => DriverAnnouncementProvider(
        client: MockClient((request) async {
          expect(request.url.path, '/api/v2/booking-controls');
          if (offline) return http.Response('', 503);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'version': version,
                'settings': {
                  'noticeEnabled': true,
                  'notice': 'Dành cho khách',
                  'driver': false,
                  'driverNoticeEnabled': enabled,
                  'driverNotice': 'Dành cho tài xế',
                  'driverNoticeLinkText': 'Xem chi tiết',
                  'driverNoticeLinkUrl': url,
                },
              }),
            ),
            200,
          );
        }),
      );
      var provider = create();
      await provider.start();
      expect(provider.announcement.text, 'Dành cho tài xế');
      expect(provider.announcement.link?.path, '/driver');
      provider.dispose();

      offline = true;
      provider = create();
      await provider.start();
      expect(provider.announcement.linkText, 'Xem chi tiết');
      offline = false;
      url = 'javascript:alert(1)';
      version++;
      await provider.refresh();
      expect(provider.announcement.text, 'Dành cho tài xế');
      expect(provider.announcement.link, isNull);

      enabled = false;
      version++;
      await provider.refresh();
      expect(provider.announcement.text, isEmpty);
      provider.dispose();
      offline = true;
      provider = create();
      await provider.start();
      expect(provider.announcement.text, isEmpty);
      provider.dispose();
    },
  );

  testWidgets(
    'opens the linked label outside the app and leaves the banner visible',
    (tester) async {
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final calls = <MethodCall>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeNotice(
              text: 'Thông báo cho tài xế',
              linkText: 'Xem chi tiết',
              link: Uri.parse('https://example.invalid/driver'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Xem chi tiết'));
      await tester.pumpAndSettle();
      expect(
        calls.single.arguments,
        containsPair('url', 'https://example.invalid/driver'),
      );
      expect(calls.single.arguments, containsPair('useWebView', false));
      expect(calls.single.arguments, containsPair('useSafariVC', false));
      expect(find.text('Thông báo cho tài xế'), findsOneWidget);
    },
  );
}
