import 'dart:convert';
import 'support/driver_session_fixture.dart';

import 'package:beludriver_app/services/api_response.dart';
import 'package:beludriver_app/services/v2/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => installDriverSessionFixture('fixture'));
  test('legacy broker form retries the same body and key', () async {
    final sent = <http.Request>[];
    final client = MockClient((request) async {
      sent.add(request);
      return sent.length == 1
          ? http.Response('', 502)
          : http.Response('{"success":true,"data":{"id":12}}', 200);
    });
    await http.runWithClient(() async {
      Future<http.Response> submit() => ApiService.createBrokerRide(
        accessToken: 'fixture',
        fromPlaceId: 'fixture-a',
        toPlaceId: 'fixture-b',
        type: 1,
        customerName: 'Fixture',
        customerPhone: '0900000000',
        quantity: 1,
        pickupTime: '2026-12-25T08:00:00',
        offerPrice: 200000,
        creatorEarn: 10000,
      );
      expect((await submit()).statusCode, 502);
      expect((await submit()).statusCode, 200);
    }, () => client);
    expect(sent.length, 2);
    expect(sent.first.body, sent.last.body);
    expect(
      sent.first.headers['Idempotency-Key'],
      sent.last.headers['Idempotency-Key'],
    );
  });
  test('unknown successful HTTP body preserves the retry key', () async {
    final keys = <String?>[];
    final client = MockClient((request) async {
      keys.add(request.headers['Idempotency-Key']);
      return keys.length == 1
          ? http.Response('{"success":true,"data":null}', 200)
          : http.Response('{"success":true}', 200);
    });
    await http.runWithClient(() async {
      Future<http.Response> accept() =>
          ApiService.acceptRide(accessToken: 'fixture', id: 7, rideSource: 1);
      expect((await accept()).statusCode, 503);
      expect((await accept()).statusCode, 200);
    }, () => client);
    expect(keys, hasLength(2));
    expect(keys.first, keys.last);
  });
  test(
    'accept keeps its key after an unknown outcome and decodes Vietnamese',
    () async {
      final keys = <String?>[];
      final client = MockClient((request) async {
        keys.add(request.headers['Idempotency-Key']);
        if (keys.length == 1) return http.Response('', 502);
        if (keys.length == 2)
          return http.Response('{"code":"rate_limited"}', 429);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'code': 'insufficient_wallet_balance',
              'message': 'Số dư ví không đủ để nhận đơn.',
            }),
          ),
          409,
        );
      });

      await http.runWithClient(() async {
        Future<http.Response> accept() =>
            ApiService.acceptRide(accessToken: 'fixture', id: 7, rideSource: 1);

        expect((await accept()).statusCode, 502);
        expect((await accept()).statusCode, 429);
        final rejected = await accept();
        expect(responseJson(rejected)?['code'], 'insufficient_wallet_balance');
        expect(apiErrorMessage(rejected, ''), 'Số dư ví không đủ để nhận đơn.');
        await accept();
      }, () => client);

      expect(keys.first, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(keys[1], keys.first);
      expect(keys[2], keys.first);
      expect(keys.last, isNot(keys.first));
    },
  );
}
