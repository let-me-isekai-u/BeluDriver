import 'dart:convert';
import 'package:beludriver_app/models/driver/driver_profile_model.dart';
import 'package:beludriver_app/models/driver/withdrawal_history_model.dart';
import 'package:beludriver_app/models/driver/withdrawal_policy.dart';
import 'package:beludriver_app/screens/driver/withdraw_dialog.dart';
import 'support/driver_session_fixture.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const policy = {
  'version': 7,
  'depositFee': 1100,
  'tiers': [
    {'minimum': 10000, 'basisPoints': 1500},
    {'minimum': 200000, 'basisPoints': 1000},
    {'minimum': 500000, 'basisPoints': 500},
    {'minimum': 1000001, 'basisPoints': 0},
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('preview follows inclusive thresholds and rounds halves up', () {
    final fees = WithdrawalPolicy.fromJson(policy);
    expect(fees.preview(100000, reward: false), 1100);
    for (final item in {
      9999: null,
      10000: 1500,
      10010: 1502,
      199999: 30000,
      200000: 20000,
      499999: 50000,
      500000: 25000,
      1000000: 50000,
      1000001: 0,
    }.entries) {
      expect(fees.preview(item.key, reward: true), item.value);
    }
  });
  test('old payloads and historical fees do not depend on today’s policy', () {
    expect(DriverProfileModel.fromJson({'wallet': 100}).rewardWallet, 0);
    final old = WithdrawalHistoryModel.fromJson({'amount': 12000});
    expect(old.netAmount, 12000);
    expect(old.fee, 0);
    expect(old.walletType, 'deposit');
    final entry = WithdrawalHistoryModel.fromJson({
      'amount': 100000,
      'fee': 7000,
      'netAmount': 93000,
      'walletType': 'reward',
      'feeVersion': 2,
    });
    expect(entry.netAmount, 93000);
    expect(entry.fee, 7000);
    expect(entry.feeVersion, 2);
  });
  testWidgets('switching wallet updates the fee and net on a small screen', (
    tester,
  ) async {
    await installDriverSessionFixture('fixture');
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: WithdrawDialogContent(
                driverId: 1,
                currentWallet: 200000,
                rewardWallet: 300000,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, '100000');
        await tester.pumpAndSettle();
        expect(find.text('Thực nhận 98.900 đ'), findsOneWidget);
        await tester.tap(find.text('Ký quỹ').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lương thưởng').last);
        await tester.pumpAndSettle();
        expect(find.text('Phí rút 15.000 đ'), findsOneWidget);
        expect(find.text('Thực nhận 85.000 đ'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      () => MockClient(
        (request) async => http.Response(
          request.url.path.endsWith('/fees')
              ? jsonEncode(policy)
              : '{"code":"00","data":[]}',
          200,
        ),
      ),
    );
  });
}
