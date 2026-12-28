import 'package:flutter/services.dart';

/// Compile-time toggle so Play Store builds can hide external donation links
/// via `--dart-define=SHOW_DONATIONS=false`.
const bool kShowDonations = bool.fromEnvironment(
  'SHOW_DONATIONS',
  defaultValue: true,
);

/// Opens strictly allowlisted external links via the native Android channel.
///
/// No URL string is accepted across the channel: native code hardcodes the
/// destination HTTPS URL (`https://ko-fi.com/lgprint`) to eliminate arbitrary
/// intent injection or open-redirect risks.
final class ExternalLinks {
  static const MethodChannel _channel = MethodChannel('pulgapp/links');

  /// Canonical domain shown to users in tooltips/captions before opening.
  static const String supportDisplayHost = 'ko-fi.com/lgprint';

  /// Opens the hardcoded PadLink Ko-fi support page in an external browser.
  /// Returns `false` cleanly if no browser is available or on unsupported hosts.
  static Future<bool> openSupport() async {
    try {
      final opened = await _channel.invokeMethod<bool>('openSupport');
      return opened ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
