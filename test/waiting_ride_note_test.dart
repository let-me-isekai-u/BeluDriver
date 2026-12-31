import 'dart:convert';

import 'package:beludriver_app/models/waiting_ride_model.dart';
import 'package:beludriver_app/providers/received_order_provider.dart';
import 'package:beludriver_app/screens/driver/recieve_order_screen.dart';
import 'package:beludriver_app/ui/brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'support/driver_session_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await initializeDateFormatting('vi_VN');
    final fonts = FontLoader(Brand.font);
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      fonts.addFont(rootBundle.load('assets/fonts/BeVietnamPro-$weight.ttf'));
    }
    await fonts.load();
  });

  test('missing, blank and invalid notes do not create a preview', () {
    expect(WaitingRide.fromJson({'code': 'ABC'}).note, isNull);
    for (final note in [null, ' \r\n ', 42, <String, dynamic>{}]) {
      final ride = WaitingRide.fromJson({'code': 'ABC', 'note': note});
      expect(ride.note, isNull);
      expect(ride.code, 'ABC');
    }
  });

  testWidgets('waiting and district notes for customer and broker rides', (
    tester,
  ) async {
    await installDriverSessionFixture('test-driver');
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final source in [1, 2]) {
      tester.view.physicalSize = Size(source == 1 ? 360 : 390, 760);
      const code = 'BRQE490C1A74FFF4ACE92FA';
      const note = 'Cần cốp rộng.\nKhách mang theo 2 vali lớn.';
      final longNote = 'Hàng dễ vỡ. ' * 40 + 'Giữ thẳng đứng.';
      final row = {
        'id': 331,
        'rideSource': source,
        'code': code,
        'type': 1,
        'quantity': 1,
        'paymentMethod': 3,
        'price': 250000,
        'netIncome': 230000,
        'pickupTime': '2026-12-31T08:30:00',
        'fromAddress': 'Phường Xuân Phương, Hà Nội',
        'toAddress': 'Phường Việt Trì, Phú Thọ',
        'routeDistanceM': 76200,
        'routeDurationS': 5100,
      };
      var legacy = false;
      final paths = <String>[];
      await http.runWithClient(
        () async {
          final theme = Brand.theme();
          await tester.pumpWidget(
            MaterialApp(
              theme: theme.copyWith(
                textTheme: theme.textTheme.apply(fontFamily: Brand.font),
              ),
              home: const RecieveOrderScreen(),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text(code), findsOneWidget);
          expect(find.text('Giờ đón 08:30 31/12'), findsOneWidget);
          final preview = find.text('Ghi chú: $note');
          expect(preview, findsOneWidget);
          expect(
            tester.getTopLeft(preview).dy,
            greaterThan(
              tester.getBottomLeft(find.textContaining('Dự kiến')).dy,
            ),
          );
          final provider = tester.element(preview).read<RecieveOrderProvider>();
          provider.selectedDistrictId = 7;
          await provider.fetchNewRidesPage(1);
          await tester.pumpAndSettle();
          expect(
            paths.any((p) => p.endsWith('/search?fromDistrictId=7')),
            isTrue,
          );
          expect(preview, findsNothing);
          final long = find.text('Ghi chú: $longNote');
          expect(long, findsOneWidget);
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: long, matching: find.byType(RichText)),
          );
          expect(paragraph.didExceedMaxLines, isFalse);
          final accept = find.text('NHẬN ĐƠN NGAY');
          await tester.ensureVisible(accept);
          await tester.pumpAndSettle();
          expect(accept.hitTestable(), findsOneWidget);
          legacy = true;
          provider.selectedDistrictId = null;
          await provider.fetchNewRidesPage(1);
          await tester.pumpAndSettle();
          expect(find.textContaining('Ghi chú:'), findsNothing);
          expect(find.text(code), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          final url = request.url;
          paths.add(url.toString());
          final data = switch (url.path.toLowerCase()) {
            '/api/rideapi/waiting' => {
              'items': [
                {...row, if (!legacy) 'note': ' $note '},
              ],
            },
            '/api/rideapi/search' => [
              {...row, 'note': longNote},
            ],
            _ => [],
          };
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
