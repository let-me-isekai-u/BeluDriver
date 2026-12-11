import 'package:beludriver_app/screens/driver/driver_home.dart';
import 'package:beludriver_app/screens/driver/driver_register_screen.dart';
import 'package:beludriver_app/screens/chat_to_order/chat_group_list_screen.dart';
import 'package:beludriver_app/ui/brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async => null,
        );
  });
  Future<void> show(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: Brand.theme(), home: screen));
    await tester.pumpAndSettle();
  }

  testWidgets('TC_Register_01 visible header and working back', (tester) async {
    await show(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
            ),
            child: const Text('Mở đăng ký'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở đăng ký'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text('Đăng ký tài khoản')).style?.color,
      Brand.ink,
    );
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is IconButton &&
                  widget.tooltip == 'Quay lại đăng nhập',
            ),
          )
          .color,
      Brand.navy,
    );
    await tester.tap(find.byTooltip('Quay lại đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('Mở đăng ký'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TC_Home_07 chat back returns to caller', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await show(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const DriverChatGroupListScreen(),
              ),
            ),
            child: const Text('Trang chủ'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Trang chủ'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<BackButton>(find.byType(BackButton)).color,
      Colors.white,
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Trang chủ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TC_Home_12/15 invalid withdrawals show feedback without POST', (
    tester,
  ) async {
    final requests = <http.Request>[];
    await http.runWithClient(
      () async {
        await show(
          tester,
          const Scaffold(
            body: WithdrawDialogContent(currentWallet: 100, driverId: 1),
          ),
        );
        await tester.tap(find.text('Gửi yêu cầu rút tiền'));
        await tester.pumpAndSettle();
        expect(find.text('Vui lòng nhập số tiền muốn rút'), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, '101');
        await tester.tap(find.text('Gửi yêu cầu rút tiền'));
        await tester.pumpAndSettle();
        expect(find.text('Số dư ví không đủ để rút tiền'), findsOneWidget);
        expect(requests.where((request) => request.method == 'POST'), isEmpty);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((request) async {
        requests.add(request);
        return http.Response('{"code":"00","data":[]}', 200);
      }),
    );
  });
}
