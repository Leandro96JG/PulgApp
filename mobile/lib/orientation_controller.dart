import 'dart:async';

import 'package:flutter/services.dart';

/// Coordinates device orientation and system UI chrome per route.
///
/// Pairing, profile management, and QR scanning allow natural portrait or
/// landscape viewing with edge-to-edge system bars. Active gamepad routes
/// lock to landscape with immersive sticky mode and restore pairing mode on exit.
abstract final class OrientationController {
  static const pairingOrientations = [
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  static const controllerOrientations = [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  static void applyPairingMode() {
    unawaited(SystemChrome.setPreferredOrientations(pairingOrientations));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  }

  static void applyControllerMode() {
    unawaited(SystemChrome.setPreferredOrientations(controllerOrientations));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  }

  static void reassertImmersive() {
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky));
  }
}
