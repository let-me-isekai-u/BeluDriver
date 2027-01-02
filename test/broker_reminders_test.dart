import 'dart:convert';

import 'package:beludriver_app/screens/driver/recieve_order_screen.dart';
import 'package:beludriver_app/services/firebase_notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'support/driver_session_fixture.dart';

void main() {
  const batch = 'a1211424-f88b-49b5-bbfa-fc35cf97e712';
  test('only a reminder UUID can be consumed after login', () {
    final taps = BrokerReminderTaps();
    taps.open('../waiting');
    expect(taps.take(), isNull);
    taps.open(batch);
    taps.open(null);
    expect(taps.take(), batch);
    expect(taps.take(), isNull);
  });

  testWidgets('opens expired, single and grouped reminders', (tester) async {
    await initializeDateFormatting('vi_VN');
    await installDriverSessionFixture('test-driver');
    for (final count in [0, 1, 2]) {
      var showAll = false;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MaterialApp(
              home: RecieveOrderScreen(
                reminderBatch: batch,
                onShowAll: () => showAll = true,
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (count == 0) {
            expect(find.text('Không còn chuyến phù hợp'), findsOneWidget);
          } else {
            expect(find.text('BR0'), findsOneWidget);
            expect(
              find.text(count == 1 ? 'Chi tiết chuyến' : 'Chuyến được nhắc'),
              findsOneWidget,
            );
            expect(find.text('NHẬN ĐƠN NGAY'), findsWidgets);
          }
          await tester.tap(find.text('Tất cả đơn'));
          expect(showAll, isTrue);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          expect(request.url.path, '/api/rideapi/reminders/$batch');
          final data = List.generate(
            count,
            (index) => {
              'id': 123 + index,
              'code': 'BR$index',
              'rideSource': count == 1 ? 1 : 2,
              'paymentMethod': 3,
              'fromAddress': 'Hà Nội',
              'toAddress': 'Phú Thọ',
              'quantity': 1,
              'type': 1,
              'price': 300000,
              'netIncome': 270000,
              'pickupTime': '2027-01-01T10:00:00',
            },
          );
          return http.Response(
            jsonEncode({'success': true, 'data': data}),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
