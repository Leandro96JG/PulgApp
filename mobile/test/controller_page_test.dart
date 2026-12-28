import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulgapp_mobile/controller/test_pad_page.dart';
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
    'ControllerPage locks landscape+immersiveSticky on enter and restores pairing mode on dispose',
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

      final enterUiCalls = platformCalls
          .where((c) => c.method == 'SystemChrome.setEnabledSystemUIMode')
          .toList();
      expect(enterUiCalls, isNotEmpty);
      expect(
        enterUiCalls.last.arguments,
        contains('SystemUiMode.immersiveSticky'),
      );

      final enterOrientationCalls = platformCalls
          .where((c) => c.method == 'SystemChrome.setPreferredOrientations')
          .toList();
      expect(enterOrientationCalls, isNotEmpty);
      expect(
        enterOrientationCalls.last.arguments,
        equals([
          'DeviceOrientation.landscapeLeft',
          'DeviceOrientation.landscapeRight',
        ]),
      );

      // Unmount ControllerPage
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));

      final restoreUiCalls = platformCalls
          .where((c) => c.method == 'SystemChrome.setEnabledSystemUIMode')
          .toList();
      expect(restoreUiCalls.last.arguments, contains('SystemUiMode.edgeToEdge'));

      final restoreOrientationCalls = platformCalls
          .where((c) => c.method == 'SystemChrome.setPreferredOrientations')
          .toList();
      expect(
        restoreOrientationCalls.last.arguments,
        equals([
          'DeviceOrientation.portraitUp',
          'DeviceOrientation.landscapeLeft',
          'DeviceOrientation.landscapeRight',
        ]),
      );

      expect(
        vibrateCalls.any(
          (c) => c.method == 'rumble' && c.arguments['lowFrequency'] == 0,
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'ControllerTestPadPage locks landscape+immersiveSticky on enter and restores pairing mode on dispose',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ControllerTestPadPage(profile: ControllerProfile.fallback),
        ),
      );

      final enterOrientationCalls = platformCalls
          .where((c) => c.method == 'SystemChrome.setPreferredOrientations')
          .toList();
      expect(enterOrientationCalls, isNotEmpty);
      expect(
        enterOrientationCalls.last.arguments,
        equals([
          'DeviceOrientation.landscapeLeft',
          'DeviceOrientation.landscapeRight',
        ]),
      );

      final enterUiCalls = platformCalls
          .where((c) => c.method == 'SystemChrome.setEnabledSystemUIMode')
          .toList();
      expect(
        enterUiCalls.last.arguments,
        contains('SystemUiMode.immersiveSticky'),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));

      final restoreOrientationCalls = platformCalls
          .where((c) => c.method == 'SystemChrome.setPreferredOrientations')
          .toList();
      expect(
        restoreOrientationCalls.last.arguments,
        equals([
          'DeviceOrientation.portraitUp',
          'DeviceOrientation.landscapeLeft',
          'DeviceOrientation.landscapeRight',
        ]),
      );

      final restoreUiCalls = platformCalls
          .where((c) => c.method == 'SystemChrome.setEnabledSystemUIMode')
          .toList();
      expect(restoreUiCalls.last.arguments, contains('SystemUiMode.edgeToEdge'));
    },
  );
}
