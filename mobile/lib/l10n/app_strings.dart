import 'dart:ui';

import 'package:flutter/widgets.dart';

/// Supported language preference modes persisted in [ClientPreferences].
enum AppLanguageMode {
  auto('auto'),
  es('es'),
  en('en');

  const AppLanguageMode(this.code);
  final String code;

  static AppLanguageMode fromCode(String? code) => switch (code?.toLowerCase()) {
    'es' => AppLanguageMode.es,
    'en' => AppLanguageMode.en,
    _ => AppLanguageMode.auto,
  };

  AppLanguageMode get next => switch (this) {
    AppLanguageMode.auto => AppLanguageMode.es,
    AppLanguageMode.es => AppLanguageMode.en,
    AppLanguageMode.en => AppLanguageMode.auto,
  };

  String get chipLabel => switch (this) {
    AppLanguageMode.auto => 'AUTO',
    AppLanguageMode.es => 'ES',
    AppLanguageMode.en => 'EN',
  };
}

/// Zero-dependency bilingual (Spanish / English) string table for PadLink.
final class AppStrings {
  const AppStrings._({required this.isSpanish});

  final bool isSpanish;

  static const english = AppStrings._(isSpanish: false);
  static const spanish = AppStrings._(isSpanish: true);

  /// Resolves `'auto'`, `'es'`, or `'en'` against [systemLocale] (defaults to
  /// [PlatformDispatcher.instance.locale]).
  static AppStrings resolve(String preference, {Locale? systemLocale}) {
    final mode = AppLanguageMode.fromCode(preference);
    return switch (mode) {
      AppLanguageMode.es => spanish,
      AppLanguageMode.en => english,
      AppLanguageMode.auto =>
        (systemLocale ?? PlatformDispatcher.instance.locale).languageCode
                .toLowerCase()
                .startsWith('es')
            ? spanish
            : english,
    };
  }

  String get languageCode => isSpanish ? 'es' : 'en';

  // Common
  String get appName => 'PadLink';
  String get wordmark => 'PADLINK';
  String get cancel => isSpanish ? 'Cancelar' : 'Cancel';
  String get save => isSpanish ? 'Guardar' : 'Save';
  String get create => isSpanish ? 'Crear' : 'Create';
  String get delete => isSpanish ? 'Eliminar' : 'Delete';
  String get keep => isSpanish ? 'Conservar' : 'Keep';
  String get reset => isSpanish ? 'Restablecer' : 'Reset';
  String get back => isSpanish ? 'Atrás' : 'Back';
  String get close => isSpanish ? 'Cerrar' : 'Close';

  // Connect page
  String get lanBadge => 'LAN';
  String get pairSubtitle =>
      isSpanish
          ? 'Mando táctil por red local Wi-Fi'
          : 'Touch gamepad over your local Wi-Fi';
  String get testPadTooltip => isSpanish ? 'Prueba sin conexión' : 'Offline Test Pad';
  String get supportLabel => isSpanish ? 'Apoyar · Ko-fi' : 'Support · Ko-fi';
  String get supportTooltip => isSpanish
      ? 'Apoyar PadLink en ko-fi.com/lgprint'
      : 'Support PadLink on ko-fi.com/lgprint';
  String languageToggleTooltip(AppLanguageMode mode) => isSpanish
      ? 'Idioma: ${mode.chipLabel} (toca para cambiar)'
      : 'Language: ${mode.chipLabel} (tap to cycle)';
  String get heroSectionLabel => isSpanish ? 'EMPAREJAMIENTO RÁPIDO' : 'QUICK PAIRING';
  String get heroDescription => isSpanish
      ? 'Escanea el QR de la app de Windows o descubre el PC en tu red local.'
      : 'Scan the QR code from the Windows app or discover your PC on the LAN.';
  String get manualSectionLabel => isSpanish ? 'CONEXIÓN MANUAL' : 'MANUAL CONNECTION';
  String get scanQr => isSpanish ? 'ESCANEAR QR' : 'SCAN QR';
  String get discoverLan => isSpanish ? 'BUSCAR EN LAN' : 'DISCOVER LAN';
  String get discoveringLan => isSpanish ? 'BUSCANDO…' : 'SEARCHING…';
  String get connect => isSpanish ? 'CONECTAR' : 'CONNECT';
  String get connecting => isSpanish ? 'CONECTANDO…' : 'CONNECTING…';
  String get endpointLabel =>
      isSpanish ? 'IPv4 de Windows o host' : 'Windows IP or hostname';
  String get endpointHint => '192.168.1.42';
  String get pinLabel => isSpanish ? 'PIN de seis dígitos' : 'Six-digit PIN';
  String get pinHint => '000000';
  String get pasteAddressTooltip => isSpanish ? 'Pegar dirección' : 'Paste address';
  String get pastePinTooltip => isSpanish ? 'Pegar PIN' : 'Paste PIN';
  String get hidePinTooltip => isSpanish ? 'Ocultar PIN' : 'Hide PIN';
  String get showPinTooltip => isSpanish ? 'Mostrar PIN' : 'Show PIN';
  String get discoveredServersHeader =>
      isSpanish ? 'SERVIDORES EN LAN' : 'DISCOVERED SERVERS';
  String discoveredServersCount(int count) => isSpanish
      ? 'Servidores encontrados ($count)'
      : 'Available servers ($count)';
  String foundServerSnack(String host) =>
      isSpanish ? 'Servidor encontrado: $host' : 'Found server: $host';
  String scannedQrSnack(String endpoint) =>
      isSpanish ? 'QR detectado: $endpoint' : 'Scanned QR code: $endpoint';
  String get noServersError => isSpanish
      ? 'No se encontraron servidores. Escribe la dirección IPv4 manualmente.'
      : 'No servers found. Enter the IPv4 address manually.';
  String get discoveryFailedError => isSpanish
      ? 'Error al buscar servidores. Revisa el Wi-Fi y escribe la dirección manualmente.'
      : 'Server search failed. Check Wi-Fi and enter the address manually.';
  String get invalidEndpointError => isSpanish
      ? 'Introduce una dirección IPv4 o nombre de host.'
      : 'Enter an IPv4 address or hostname.';
  String get invalidPinError => isSpanish
      ? 'Introduce el PIN de seis dígitos.'
      : 'Enter the six-digit PIN.';
  String get rejectedPinError => isSpanish
      ? 'El servidor rechazó este PIN.'
      : 'The server rejected this PIN.';
  String get unreachableServerError => isSpanish
      ? 'No se pudo alcanzar este servidor en la red local.'
      : 'Could not reach this server on the local network.';
  String get driverFailureError => isSpanish
      ? 'Windows no pudo crear el mando virtual. Revisa el controlador e inténtalo de nuevo.'
      : 'Windows could not create the controller. Check the PC driver and try again.';
  String get genericConnectionError => isSpanish
      ? 'Falló la conexión. Revisa el servidor e inténtalo de nuevo.'
      : 'Connection failed. Check the server and try again.';

  // Profile summary & modes
  String get activeProfileLabel => isSpanish ? 'PERFIL ACTIVO' : 'ACTIVE PROFILE';
  String get defaultButtonMapping =>
      isSpanish ? 'Mapeo predeterminado' : 'Default button mapping';
  String get analogShort => isSpanish ? 'Analógico' : 'Analog';
  String get digitalShort => 'Digital';
  String get controllerTypeX360 => 'Xbox 360';
  String get controllerTypeDs4 => 'PlayStation 4';
  String get controllerTypeX360Short => 'X360';
  String get controllerTypeDs4Short => 'DS4';

  // Profile Manager page
  String get profilesTitle => isSpanish ? 'Perfiles de mando' : 'Controller profiles';
  String get profilesIntro => isSpanish
      ? 'Elige el estilo y la respuesta de tus controles antes de conectar. Los perfiles se guardan solo en este teléfono.'
      : 'Choose the controls and response you use before connecting. Profiles stay only on this phone.';
  String get newProfile => isSpanish ? 'Nuevo perfil' : 'New profile';
  String get renameProfile => isSpanish ? 'Renombrar perfil' : 'Rename profile';
  String get profileNameLabel => isSpanish ? 'Nombre del perfil' : 'Profile name';
  String get profileNameHint => isSpanish ? 'Noche de juegos' : 'Friday party';
  String get uniqueNameWarning => isSpanish
      ? 'Usa un nombre único de hasta 24 caracteres.'
      : 'Use a unique name of up to 24 characters.';
  String get deleteProfileTitle => isSpanish ? '¿Eliminar perfil?' : 'Delete profile?';
  String deleteProfileBody(String name) => isSpanish
      ? '“$name” se eliminará de este teléfono.'
      : '“$name” will be removed from this phone.';
  String get testSelectedProfileTooltip =>
      isSpanish ? 'Probar perfil activo' : 'Test selected profile';
  String get menuTestController => isSpanish ? 'Probar mando' : 'Test controller';
  String get menuSettings =>
      isSpanish ? 'Estilo y respuesta' : 'Controller style & response';
  String get menuMapping => isSpanish ? 'Mapeo de botones' : 'Button mapping';
  String get menuLayout => isSpanish ? 'Distribución y tamaños' : 'Layout and sizes';
  String get menuRename => isSpanish ? 'Renombrar' : 'Rename';
  String get menuDelete => isSpanish ? 'Eliminar' : 'Delete';
  String get settingsSheetSubtitle => isSpanish
      ? 'Tipo de mando y calibración de respuesta'
      : 'Controller type & response settings';
  String get controllerStyleLabel => isSpanish ? 'Estilo de mando' : 'Controller style';
  String get deadZoneLabel => isSpanish ? 'Zona muerta' : 'Dead zone';
  String get sensitivityLabel => isSpanish ? 'Sensibilidad' : 'Sensitivity';
  String digitalTriggersTitle(bool isDs4) => isSpanish
      ? 'Gatillos digitales (${isDs4 ? 'L2 / R2' : 'LT / RT'})'
      : 'Digital triggers (${isDs4 ? 'L2 / R2' : 'LT / RT'})';
  String get digitalTriggersSubtitle => isSpanish
      ? 'Respuesta instantánea al 100% al tocar, sin deslizar'
      : 'Instant 100% response on touch without vertical sliding';
  String get saveSettings => isSpanish ? 'Guardar ajustes' : 'Save settings';
  String get buttonMappingSubtitle => isSpanish
      ? 'Mapeo de botones · los intercambios son automáticos'
      : 'Button mapping · assignments swap automatically';
  String positionLabel(String slot) => isSpanish ? 'Posición $slot' : 'Position $slot';
  String get saveMapping => isSpanish ? 'Guardar mapeo' : 'Save mapping';
  String get layoutSheetSubtitle => isSpanish
      ? 'Arrastra para reordenar · ajusta el ancho'
      : 'Drag to reorder · adjust width below';
  String get narrowLabel => isSpanish ? 'Estrecho' : 'Narrow';
  String get wideLabel => isSpanish ? 'Ancho' : 'Wide';
  String get saveLayout => isSpanish ? 'Guardar distribución' : 'Save layout';
  String zoneName(String zone) => switch (zone) {
    'leftStick' => isSpanish ? 'Stick izquierdo' : 'Left stick',
    'dpad' => isSpanish ? 'Cruceta (D-pad)' : 'D-pad',
    'rightStick' => isSpanish ? 'Stick derecho' : 'Right stick',
    'actions' => isSpanish ? 'Botones de acción' : 'Action buttons',
    _ => zone,
  };

  // QR Scanner page
  String get scanQrTitle => isSpanish ? 'Escanear QR de PadLink' : 'Scan PadLink QR';
  String get toggleTorchTooltip => isSpanish ? 'Linterna' : 'Toggle Flash';
  String get scanQrHint => isSpanish
      ? 'Apunta al código QR en la pantalla de tu PC'
      : 'Point at the QR code on your PC screen';
  String cameraError(String code) => isSpanish
      ? 'No se pudo iniciar la cámara: $code'
      : 'Camera could not be started: $code';
  String get returnToManualPairing =>
      isSpanish ? 'Volver al emparejamiento manual' : 'Return to manual pairing';

  // Controller HUD & Test Pad
  String get disconnectTooltip => isSpanish ? 'Desconectar' : 'Disconnect';
  String get udpUnavailableStatus => isSpanish
      ? 'UDP no disponible: revisa Wi-Fi y firewall'
      : 'UDP unavailable: check Wi-Fi and firewall';
  String slotPrefix(int? slot) =>
      slot == null ? 'S--' : 'S${slot.toString().padLeft(2, '0')}';
  String connectionStateLabel(String stateName) => switch (stateName) {
    'connected' => isSpanish ? 'CONECTADO' : 'ONLINE',
    'connecting' => isSpanish ? 'CONECTANDO' : 'LINKING',
    'reconnecting' => isSpanish ? 'RECONECTANDO' : 'RETRY',
    'inputUnavailable' => isSpanish ? 'SIN UDP' : 'NO UDP',
    'error' => 'ERROR',
    _ => isSpanish ? 'OFFLINE' : 'OFFLINE',
  };
  String exitTestPad(String profileName) =>
      isSpanish ? 'Salir · $profileName' : 'Exit · $profileName';
  String get testPadActiveNone => isSpanish ? 'Ninguno' : 'None';
  String get dpadUp => isSpanish ? 'Arriba' : 'Up';
  String get dpadDown => isSpanish ? 'Abajo' : 'Down';
  String get dpadLeft => isSpanish ? 'Izq' : 'Left';
  String get dpadRight => isSpanish ? 'Der' : 'Right';
  String buttonSemanticLabel(String label) =>
      isSpanish ? 'botón $label' : '$label button';
  String pressedSemanticValue(bool pressed) => isSpanish
      ? (pressed ? 'pulsado' : 'suelto')
      : (pressed ? 'pressed' : 'released');
}

/// Provides live [AppStrings] down the widget tree without external packages.
class AppStringsScope extends InheritedWidget {
  const AppStringsScope({
    super.key,
    required this.strings,
    required super.child,
  });

  final AppStrings strings;

  static AppStrings? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppStringsScope>()?.strings;

  static AppStrings of(BuildContext context) =>
      maybeOf(context) ?? AppStrings.resolve('auto');

  @override
  bool updateShouldNotify(AppStringsScope oldWidget) =>
      oldWidget.strings.isSpanish != strings.isSpanish;
}
