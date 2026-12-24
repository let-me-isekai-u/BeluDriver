import 'dart:convert';

import 'package:beludriver_app/services/financial_intents.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

String token(int id, String revision) =>
    'header.${base64Url.encode(utf8.encode(jsonEncode({'nameid': '$id'})))}.$revision';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final url = Uri.parse('https://fixture.invalid/api/financial');
  const body = '{"amount":200000,"reference":"fixture-only-input"}';

  test(
    'keeps a command across timeout, 429, and new tokens for the same account',
    () async {
      final keys = <String>[];
      Future<http.Response> send(
        String access,
        Future<http.Response> Function() reply,
      ) => FinancialIntents().send(
        token: access,
        method: 'POST',
        url: url,
        body: body,
        transport: (key) {
          keys.add(key);
          return reply();
        },
      );
      await expectLater(
        send(token(41, 'first'), () async => throw StateError('lost response')),
        throwsStateError,
      );
      final prefs = await SharedPreferences.getInstance();
      final slot = prefs.getKeys().single;
      expect(slot, startsWith('financial_retry_v1.'));
      expect(slot, isNot(contains('fixture-only-input')));
      expect(prefs.getString(slot), keys.first);
      expect(
        (await send(
          token(41, 'rotated'),
          () async => http.Response('{"code":"rate_limited"}', 429),
        )).statusCode,
        429,
      );
      expect(
        (await send(
          token(41, 'after-restart'),
          () async => http.Response('{"code":"operation_pending"}', 409),
        )).statusCode,
        409,
      );
      await send(
        token(41, 'after-restart'),
        () async => http.Response('{"success":true}', 200),
      );
      expect(keys, everyElement(keys.first));
      expect(prefs.getKeys(), isEmpty);
      await send(
        token(41, 'next'),
        () async => http.Response('{"success":true}', 200),
      );
      expect(keys.last, isNot(keys.first));
    },
  );

  test('partitions retries by account, body and endpoint', () async {
    final keys = <String>[];
    Future<http.Response> send(int user, Uri route, String payload) =>
        FinancialIntents().send(
          token: token(user, 'fixture'),
          method: 'POST',
          url: route,
          body: payload,
          transport: (key) async {
            keys.add(key);
            return http.Response('', 503);
          },
        );
    await send(1, url, body);
    await send(2, url, body);
    await send(1, url, '{}');
    await send(1, url.replace(path: '/api/other'), body);
    expect(keys.toSet(), hasLength(4));
    await send(1, url, body);
    expect(keys.last, keys.first);
  });

  test('clears only a definitive response', () {
    for (final status in [401, 408, 425, 429, 500, 502, 504]) {
      expect(
        FinancialIntents.isFinal(http.Response('{"code":"fixture"}', status)),
        false,
      );
    }
    for (final code in [
      'operation_pending',
      'operation_in_flight',
      'idempotency_key_reused',
      'session_restored_verify_result',
    ]) {
      expect(
        FinancialIntents.isFinal(
          http.Response(jsonEncode({'code': code}), 409),
        ),
        false,
      );
    }
    expect(FinancialIntents.isFinal(http.Response('bad-json', 200)), false);
    expect(
      FinancialIntents.isFinal(
        http.Response('{"code":"booking_refund_changed"}', 409),
      ),
      true,
    );
  });
}
