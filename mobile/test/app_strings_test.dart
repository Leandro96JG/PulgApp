import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulgapp_mobile/client_preferences.dart';
import 'package:pulgapp_mobile/l10n/app_strings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('AppStrings resolves auto, es, and en accurately', () {
    expect(
      AppStrings.resolve('auto', systemLocale: const Locale('es', 'ES'))
          .isSpanish,
      isTrue,
    );
    expect(
      AppStrings.resolve('auto', systemLocale: const Locale('es', 'MX'))
          .isSpanish,
      isTrue,
    );
    expect(
      AppStrings.resolve('auto', systemLocale: const Locale('en', 'US'))
          .isSpanish,
      isFalse,
    );
    expect(
      AppStrings.resolve('auto', systemLocale: const Locale('fr', 'FR'))
          .isSpanish,
      isFalse,
    );
    expect(
      AppStrings.resolve('es', systemLocale: const Locale('en', 'US'))
          .isSpanish,
      isTrue,
    );
    expect(
      AppStrings.resolve('en', systemLocale: const Locale('es', 'ES'))
          .isSpanish,
      isFalse,
    );
    expect(
      AppStrings.resolve('unknown', systemLocale: const Locale('es'))
          .isSpanish,
      isTrue,
    );
  });

  test('ClientPreferences persists and normalizes language preference', () async {
    final storage = <String, String>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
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
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('pulgapp/preferences'),
        null,
      ),
    );

    final prefs = await ClientPreferences.load();
    expect(prefs.language, 'auto');

    await prefs.saveLanguage('es');
    expect(prefs.language, 'es');
    expect(storage['app-language'], 'es');

    await prefs.saveLanguage('EN');
    expect(prefs.language, 'en');
    expect(storage['app-language'], 'en');

    await prefs.saveLanguage('invalid');
    expect(prefs.language, 'auto');
    expect(storage['app-language'], 'auto');
  });
}
