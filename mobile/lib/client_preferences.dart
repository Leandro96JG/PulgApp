import 'dart:math';

import 'package:flutter/services.dart';

import 'controller_profile.dart';

final class ClientPreferences {
  ClientPreferences._(this._values);

  static const _clientIdKey = 'client-id';
  static const _endpointKey = 'last-endpoint';
  static const _pinKey = 'last-pin';
  static const _profilesKey = 'controller-profiles-v1';
  static const _languageKey = 'app-language';
  static const _channel = MethodChannel('pulgapp/preferences');
  final Map<String, String> _values;

  static Future<ClientPreferences> load() async {
    final values =
        await _channel.invokeMapMethod<String, String>('getAll') ?? {};
    return ClientPreferences._(values);
  }

  String get clientId {
    final existing = _values[_clientIdKey];
    if (existing != null) return existing;
    final bytes = Uint8List(16);
    final random = Random.secure();
    for (var index = 0; index < bytes.length; index++) {
      bytes[index] = random.nextInt(256);
    }
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    final value =
        '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
    _values[_clientIdKey] = value;
    _channel.invokeMethod<void>('setString', {
      'key': _clientIdKey,
      'value': value,
    });
    return value;
  }

  String? get lastEndpoint => _values[_endpointKey];

  String? get lastPin => _values[_pinKey];

  String get language {
    final value = _values[_languageKey]?.toLowerCase();
    return switch (value) {
      'es' => 'es',
      'en' => 'en',
      _ => 'auto',
    };
  }

  Future<void> saveLanguage(String language) async {
    final normalized = switch (language.toLowerCase()) {
      'es' => 'es',
      'en' => 'en',
      _ => 'auto',
    };
    _values[_languageKey] = normalized;
    await _channel.invokeMethod<void>('setString', {
      'key': _languageKey,
      'value': normalized,
    });
  }

  ControllerProfileLibrary get controllerProfiles =>
      ControllerProfileLibrary.decode(_values[_profilesKey]);

  Future<void> saveControllerProfiles(ControllerProfileLibrary profiles) async {
    final value = profiles.encode();
    _values[_profilesKey] = value;
    await _channel.invokeMethod<void>('setString', {
      'key': _profilesKey,
      'value': value,
    });
  }

  Future<void> saveEndpoint(String endpoint) async {
    _values[_endpointKey] = endpoint;
    await _channel.invokeMethod<void>('setString', {
      'key': _endpointKey,
      'value': endpoint,
    });
  }

  Future<void> savePin(String pin) async {
    _values[_pinKey] = pin;
    await _channel.invokeMethod<void>('setString', {
      'key': _pinKey,
      'value': pin,
    });
  }
}
