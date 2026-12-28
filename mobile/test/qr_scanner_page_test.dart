import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulgapp_mobile/l10n/app_strings.dart';
import 'package:pulgapp_mobile/qr_scanner_page.dart';
import 'package:pulgapp_mobile/theme/padlink_theme.dart';

void main() {
  testWidgets('QrScannerPage renders localized PadLink header and torch toggle', (
    tester,
  ) async {
    await tester.pumpWidget(
      AppStringsScope(
        strings: AppStrings.spanish,
        child: MaterialApp(
          theme: buildPadLinkTheme(),
          home: const QrScannerPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Escanear QR de PadLink'), findsOneWidget);
    expect(find.text('Apunta al código QR en la pantalla de tu PC'), findsOneWidget);
    expect(find.byKey(const ValueKey('toggle-torch')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QrScannerPage renders English copy under EN scope', (
    tester,
  ) async {
    await tester.pumpWidget(
      AppStringsScope(
        strings: AppStrings.english,
        child: MaterialApp(
          theme: buildPadLinkTheme(),
          home: const QrScannerPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Scan PadLink QR'), findsOneWidget);
    expect(find.text('Point at the QR code on your PC screen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
