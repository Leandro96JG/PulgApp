import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulgapp_mobile/client_preferences.dart';
import 'package:pulgapp_mobile/controller_profile.dart';
import 'package:pulgapp_mobile/external_links.dart';
import 'package:pulgapp_mobile/main.dart';

Future<ClientPreferences> _loadPreferences(
  WidgetTester tester, [
  Map<String, String> values = const {},
]) async {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('pulgapp/preferences'),
    (call) async => call.method == 'getAll' ? values : null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('pulgapp/preferences'),
      null,
    ),
  );
  return ClientPreferences.load();
}

Future<void> _showConnectPage(
  WidgetTester tester, {
  required Size size,
  double textScale = 1,
  Map<String, String> values = const {},
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final preferences = await _loadPreferences(tester, values);
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: ConnectPage(preferences: preferences),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'invalid endpoint and PIN identify both fields before connecting',
    (tester) async {
      await _showConnectPage(tester, size: const Size(640, 320));
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '192.168.1.3:26760');
      await tester.enterText(fields.at(1), '12');
      await tester.tap(find.text('CONNECT'));
      await tester.pump();

      expect(find.text('Enter an IPv4 address or hostname.'), findsOneWidget);
      expect(find.text('Enter the six-digit PIN.'), findsOneWidget);
      expect(find.textContaining('ArgumentError'), findsNothing);
    },
  );

  testWidgets('landscape login uses the available width without overflow', (
    tester,
  ) async {
    await _showConnectPage(tester, size: const Size(640, 320), textScale: 1.5);
    final fields = find.byType(TextField);
    final endpoint = tester.getRect(fields.at(0));
    final pin = tester.getRect(fields.at(1));

    expect((endpoint.top - pin.top).abs(), lessThan(2));
    expect(endpoint.width, greaterThanOrEqualTo(250));
    expect(pin.width, greaterThanOrEqualTo(250));
    expect(tester.takeException(), isNull);
  });

  testWidgets('portrait login stacks fields without overflow', (tester) async {
    await _showConnectPage(tester, size: const Size(360, 640), textScale: 1.5);
    final fields = find.byType(TextField);
    expect(
      tester.getTopLeft(fields.at(1)).dy,
      greaterThan(tester.getBottomLeft(fields.at(0)).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('selected button mapping is visible before connecting', (
    tester,
  ) async {
    final mapping = ControllerButtonMapping.identity.remap('A', 'b');
    final profiles = ControllerProfileLibrary.initial()
        .create(id: 'custom', name: 'Custom')
        .updateButtonMapping('custom', mapping)
        .select('custom');
    await _showConnectPage(
      tester,
      size: const Size(640, 320),
      values: {'controller-profiles-v1': profiles.encode()},
    );

    expect(find.textContaining('A → B'), findsOneWidget);
    expect(find.textContaining('B → A'), findsOneWidget);
  });

  testWidgets('PIN visibility can be toggled', (tester) async {
    await _showConnectPage(tester, size: const Size(640, 320));
    final pinFieldFinder = find.byKey(const ValueKey('pin-field'));
    var pinField = tester.widget<TextField>(pinFieldFinder);
    expect(pinField.obscureText, isFalse);

    await tester.tap(find.byKey(const ValueKey('toggle-pin-visibility')));
    await tester.pump();

    pinField = tester.widget<TextField>(pinFieldFinder);
    expect(pinField.obscureText, isTrue);
  });

  testWidgets('pre-populates endpoint and PIN from preferences', (tester) async {
    await _showConnectPage(
      tester,
      size: const Size(640, 320),
      values: {
        'last-endpoint': '192.168.1.50',
        'last-pin': '654321',
      },
    );
    expect(find.text('192.168.1.50'), findsOneWidget);
    expect(find.text('654321'), findsOneWidget);
  });

  testWidgets('opens offline test pad from header shortcut', (tester) async {
    await _showConnectPage(tester, size: const Size(640, 320));
    final testPadBtn = find.byTooltip('Offline Test Pad');
    expect(testPadBtn, findsOneWidget);

    await tester.tap(testPadBtn);
    await tester.pumpAndSettle();

    expect(find.textContaining('LS:'), findsOneWidget);
  });

  testWidgets('pastes endpoint from clipboard', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.getData') {
          return const <String, dynamic>{'text': '192.168.1.99'};
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _showConnectPage(tester, size: const Size(640, 320));
    await tester.tap(find.byTooltip('Paste address'));
    await tester.pump();

    final endpointField = tester.widget<TextField>(
      find.byKey(const ValueKey('endpoint-field')),
    );
    expect(endpointField.controller?.text, '192.168.1.99');
  });

  testWidgets('pastes and sanitizes PIN from clipboard', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.getData') {
          return const <String, dynamic>{'text': 'PIN: 987654321'};
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _showConnectPage(tester, size: const Size(640, 320));
    await tester.tap(find.byTooltip('Paste PIN'));
    await tester.pump();

    final pinField = tester.widget<TextField>(
      find.byKey(const ValueKey('pin-field')),
    );
    expect(pinField.controller?.text, '987654');
  });

  for (final (label, size) in const [
    ('portrait 390x844', Size(390, 844)),
    ('landscape 844x390', Size(844, 390)),
    ('tablet 1024x768', Size(1024, 768)),
  ]) {
    for (final lang in const ['en', 'es']) {
      testWidgets('ConnectPage renders cleanly in $label ($lang)', (
        tester,
      ) async {
        await _showConnectPage(
          tester,
          size: size,
          values: {'app-language': lang},
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('PADLINK'), findsOneWidget);
        expect(
          find.text(lang == 'es' ? 'ESCANEAR QR' : 'SCAN QR'),
          findsOneWidget,
        );
        expect(
          find.text(lang == 'es' ? 'CONECTAR' : 'CONNECT'),
          findsOneWidget,
        );
      });
    }
  }

  testWidgets('language toggle cycles AUTO -> ES -> EN -> AUTO and persists', (
    tester,
  ) async {
    final storage = <String, String>{};
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('pulgapp/preferences'),
      (call) async {
        if (call.method == 'getAll') return storage;
        if (call.method == 'setString') {
          final args = call.arguments as Map<dynamic, dynamic>;
          storage[args['key'] as String] = args['value'] as String;
          return null;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('pulgapp/preferences'),
        null,
      ),
    );

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final preferences = await ClientPreferences.load();
    await tester.pumpWidget(
      MaterialApp(home: ConnectPage(preferences: preferences)),
    );

    expect(find.text('AUTO'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('language-toggle')));
    await tester.pump();
    expect(find.text('ES'), findsOneWidget);
    expect(find.text('ESCANEAR QR'), findsOneWidget);
    expect(storage['app-language'], 'es');

    await tester.tap(find.byKey(const ValueKey('language-toggle')));
    await tester.pump();
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('SCAN QR'), findsOneWidget);
    expect(storage['app-language'], 'en');

    await tester.tap(find.byKey(const ValueKey('language-toggle')));
    await tester.pump();
    expect(find.text('AUTO'), findsOneWidget);
    expect(storage['app-language'], 'auto');
  });

  testWidgets(
    'discreet support button opens Ko-fi via zero-arg native channel',
    (tester) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('pulgapp/links'),
        (call) async {
          calls.add(call);
          return true;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('pulgapp/links'),
          null,
        ),
      );

      await _showConnectPage(
        tester,
        size: const Size(390, 844),
        values: {'app-language': 'es'},
      );

      final supportFinder = find.byKey(const ValueKey('support-button'));
      expect(supportFinder, findsOneWidget);
      expect(find.text('Apoyar · Ko-fi'), findsOneWidget);

      await tester.ensureVisible(supportFinder);
      await tester.tap(supportFinder);
      await tester.pump();

      expect(calls, hasLength(1));
      expect(calls.single.method, 'openSupport');
      expect(calls.single.arguments, isNull);
    },
  );

  testWidgets('support button is hidden when showDonations is false', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final preferences = await _loadPreferences(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: ConnectPage(preferences: preferences, showDonations: false),
      ),
    );

    expect(find.byKey(const ValueKey('support-button')), findsNothing);
  });

  test('ExternalLinks.openSupport handles channel failure gracefully', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('pulgapp/links'),
      (call) async => throw PlatformException(code: 'unavailable'),
    );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('pulgapp/links'), null),
    );

    expect(await ExternalLinks.openSupport(), isFalse);
  });
}


