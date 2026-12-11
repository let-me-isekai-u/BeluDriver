import 'dart:convert';

import 'package:beludriver_app/models/broker_ride_models.dart';
import 'package:beludriver_app/models/broker_submission.dart';
import 'package:beludriver_app/providers/driver/activity_history_provider.dart';
import 'package:beludriver_app/screens/driver/driver_booking_screen.dart';
import 'package:beludriver_app/services/broker_submission_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/driver_session_fixture.dart';

Map<String, Object?> _submission({
  int id = 7,
  int status = 0,
  int? brokerRideId,
}) => {
  'id': id,
  'code': 'BR-FIXTURE-$id',
  'status': status,
  'customerPhone': '0900000001',
  'note': 'Một kiện hàng, gửi lúc 9h',
  'offerPrice': 250000,
  'creatorEarn': 0,
  'createdDate': '2026-12-11T09:00:00',
  'brokerRideId': brokerRideId,
};

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => installDriverSessionFixture('driver-fixture'));

  test('recognizes Vietnamese phone formats and cargo display', () {
    expect(
      BrokerSubmissionInput.normalizePhone('+84 900-000-001'),
      '0900000001',
    );
    expect(BrokerSubmissionInput.normalizePhone('0900000001'), '0900000001');
    expect(BrokerSubmissionInput.normalizePhone('900-123'), isNull);
    expect(BrokerRideType.summaryOf(4, 1), 'Chở hàng');
    expect(BrokerRideType.isValid(4), isFalse);
  });

  testWidgets('broker form contains exactly four required fields', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: DriverBookingScreen()));
    expect(find.byType(TextFormField), findsNWidgets(4));
    for (final label in ['SĐT khách', 'Mô tả đơn', 'Giá chào', 'Tiền cắt']) {
      expect(find.text(label), findsOneWidget);
    }

    final submit = find.text('Gửi đơn');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Nhập số điện thoại khách hợp lệ.'), findsOneWidget);
    expect(
      find.text('Nhập mô tả để quản trị viên hoàn thiện đơn.'),
      findsOneWidget,
    );
    expect(find.text('Nhập giá chào hợp lệ.'), findsOneWidget);
    expect(find.text('Nhập tiền cắt hợp lệ.'), findsOneWidget);
  });

  test(
    'an unconfirmed submission retries with the same request and key',
    () async {
      final sends = <http.Request>[];
      final attempt = BrokerSubmissionAttempt(
        const BrokerSubmissionInput(
          customerPhone: '0900000001',
          note: 'Một kiện hàng, gửi lúc 9h',
          offerPrice: 250000,
          creatorEarn: 0,
        ),
      );
      await http.runWithClient(
        () async {
          final failed = await attempt.submit('driver-fixture');
          expect(failed.statusCode, 504);
          final confirmed = await attempt.submit('driver-fixture');
          final item = BrokerSubmission.fromJson(
            jsonDecode(utf8.decode(confirmed.bodyBytes))
                as Map<String, dynamic>,
          );
          expect(item.code, 'BR-FIXTURE-7');
          expect(item.statusLabel, 'Chờ duyệt');
          expect(sends, hasLength(2));
          expect(sends[0].url.path, '/api/v2/ride/broker-submissions');
          expect(sends[0].headers['authorization'], 'Bearer driver-fixture');
          expect(sends[0].headers['idempotency-key'], isNotEmpty);
          expect(
            sends[1].headers['idempotency-key'],
            sends[0].headers['idempotency-key'],
          );
          expect(sends[1].body, sends[0].body);
          expect(jsonDecode(sends[0].body), {
            'customerPhone': '0900000001',
            'note': 'Một kiện hàng, gửi lúc 9h',
            'offerPrice': 250000,
            'creatorEarn': 0,
          });
        },
        () => MockClient((request) async {
          sends.add(request);
          if (sends.length == 1) return _json({'message': 'Mất kết nối'}, 504);
          return _json(_submission(), 201);
        }),
      );
    },
  );

  test(
    'creator history merges submissions with rides by their linked ID',
    () async {
      await http.runWithClient(
        () async {
          final provider = ActivityHistoryProvider();
          addTearDown(provider.dispose);
          await provider.fetchBrokerRides();
          expect(
            provider.brokerRides.single.rideTypeOrQuantityText,
            'Chở hàng',
          );
          expect(provider.visibleBrokerSubmissions.single.code, 'BR-FIXTURE-7');
          expect(provider.hasMoreBrokerSubmissions, isTrue);

          await provider.loadMoreBrokerSubmissions();
          expect(provider.visibleBrokerSubmissions.map((item) => item.id), [
            7,
            10,
          ]);
          expect(provider.hasMoreBrokerSubmissions, isFalse);
          expect(
            await provider.cancelBrokerSubmission(
              provider.visibleBrokerSubmissions.first,
            ),
            isTrue,
          );
          expect(provider.visibleBrokerSubmissions.first.statusLabel, 'Đã hủy');
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/ride-broker')) {
            return _json({
              'success': true,
              'data': [
                {'rideId': 31, 'code': 'BR-FIXTURE-6', 'type': 4, 'status': 1},
              ],
            });
          }
          if (request.url.path.endsWith('/7/cancel')) {
            return _json(_submission(status: 5));
          }
          final firstPage = request.url.queryParameters['page'] == '1';
          return _json({
            'items': firstPage
                ? [
                    _submission(),
                    _submission(id: 6, status: 1, brokerRideId: 31),
                  ]
                : [_submission(id: 10, status: 6)],
            'page': firstPage ? 1 : 2,
            'pageSize': 2,
            'totalCount': 3,
          });
        }),
      );
    },
  );
}
