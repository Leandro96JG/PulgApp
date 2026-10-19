import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulgapp_mobile/app_haptics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final log = <MethodCall>[];

  setUp(() {
    log.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('pulgapp/vibrate'),
      (call) async {
        log.add(call);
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
  });

  test('buttonPress calls pulgapp/vibrate click', () {
    AppHaptics.buttonPress();
    expect(log, hasLength(1));
    expect(log.single.method, 'click');
  });

  test('firmImpact calls pulgapp/vibrate heavyClick', () {
    AppHaptics.firmImpact();
    expect(log, hasLength(1));
    expect(log.single.method, 'heavyClick');
  });

  test('tick calls pulgapp/vibrate tick', () {
    AppHaptics.tick();
    expect(log, hasLength(1));
    expect(log.single.method, 'tick');
  });

  test('rumble sends lowFrequency and highFrequency arguments', () {
    AppHaptics.rumble(180, 64);
    expect(log, hasLength(1));
    expect(log.single.method, 'rumble');
    expect(log.single.arguments, {
      'lowFrequency': 180,
      'highFrequency': 64,
    });
  });

  test('rumble handles channel error gracefully without throwing', () {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('pulgapp/vibrate'),
      (call) async => throw PlatformException(code: 'unavailable'),
    );

    expect(() => AppHaptics.rumble(255, 255), returnsNormally);
  });
}
