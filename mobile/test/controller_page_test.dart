import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulgapp_mobile/controller_connection.dart';
import 'package:pulgapp_mobile/controller_profile.dart';
import 'package:pulgapp_mobile/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final vibrateCalls = <MethodCall>[];
  final platformCalls = <MethodCall>[];

  setUp(() {
    vibrateCalls.clear();
    platformCalls.clear();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('pulgapp/vibrate'),
      (call) async {
        vibrateCalls.add(call);
        return null;
      },
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('pulgapp/wakelock'),
      (call) async => null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call);
        return null;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('pulgapp/vibrate'),
      null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('pulgapp/wakelock'),
      null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  testWidgets(
    'activates immersiveSticky on enter and restores edgeToEdge on dispose',
    (tester) async {
      final connection = ControllerConnection(
        clientId: 'test-client',
        clientName: 'Test Phone',
        saveEndpoint: (_) async {},
      );
      addTearDown(connection.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: ControllerPage(
            connection: connection,
            profile: ControllerProfile.fallback,
          ),
        ),
      );

      final immersiveCalls = platformCalls
          .where((c) => c.method == 'SystemChrome.setEnabledSystemUIMode')
          .toList();
      expect(immersiveCalls, isNotEmpty);
      expect(
        immersiveCalls.last.arguments,
        contains('SystemUiMode.immersiveSticky'),
      );

      // Unmount ControllerPage
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));

      final restoreCalls = platformCalls
          .where((c) => c.method == 'SystemChrome.setEnabledSystemUIMode')
          .toList();
      expect(restoreCalls.last.arguments, contains('SystemUiMode.edgeToEdge'));
      expect(
        vibrateCalls.any((c) => c.method == 'rumble' && c.arguments['lowFrequency'] == 0),
        isTrue,
      );
    },
  );
}
