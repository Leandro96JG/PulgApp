import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_haptics.dart';
import 'client_preferences.dart';
import 'controller/profile_manager_page.dart';
import 'controller/test_pad_page.dart';
import 'controller/touch_controller.dart';
import 'controller_connection.dart';
import 'controller_profile.dart';
import 'external_links.dart';
import 'gamepad_input_model.dart';
import 'l10n/app_strings.dart';
import 'orientation_controller.dart';
import 'protocol.dart';
import 'qr_pairing.dart';
import 'qr_scanner_page.dart';
import 'server_discovery.dart';
import 'theme/padlink_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  OrientationController.applyPairingMode();
  final preferences = await ClientPreferences.load();
  runApp(PulgappApp(preferences: preferences));
}

final class PulgappApp extends StatefulWidget {
  const PulgappApp({super.key, required this.preferences});

  final ClientPreferences preferences;

  @override
  State<PulgappApp> createState() => _PulgappAppState();
}

final class _PulgappAppState extends State<PulgappApp>
    with WidgetsBindingObserver {
  late String _language;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _language = widget.preferences.language;
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (AppLanguageMode.fromCode(_language) == AppLanguageMode.auto) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _handleLanguageChanged(String language) {
    if (_language != language) {
      setState(() => _language = language);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.resolve(_language);
    return AppStringsScope(
      strings: strings,
      child: MaterialApp(
        title: strings.appName,
        debugShowCheckedModeBanner: false,
        theme: buildPadLinkTheme(),
        home: ConnectPage(
          preferences: widget.preferences,
          onLanguageChanged: _handleLanguageChanged,
        ),
      ),
    );
  }
}

final class ConnectPage extends StatefulWidget {
  const ConnectPage({
    super.key,
    required this.preferences,
    this.onLanguageChanged,
    this.showDonations = kShowDonations,
  });

  final ClientPreferences preferences;
  final ValueChanged<String>? onLanguageChanged;
  final bool showDonations;

  @override
  State<ConnectPage> createState() => _ConnectPageState();
}

final class _ConnectPageState extends State<ConnectPage> {
  late final TextEditingController _endpoint;
  late final TextEditingController _pin;
  late String _language;
  bool _showPin = true;
  String? _error;
  String? _endpointError;
  String? _pinError;
  bool _connecting = false;
  bool _discovering = false;
  List<DiscoveredServer> _discoveredServers = const [];
  late ControllerProfileLibrary _profiles;

  @override
  void initState() {
    super.initState();
    OrientationController.applyPairingMode();
    _language = widget.preferences.language;
    _endpoint = TextEditingController(
      text: widget.preferences.lastEndpoint ?? '',
    );
    _pin = TextEditingController(
      text: widget.preferences.lastPin ?? '',
    );
    _profiles = widget.preferences.controllerProfiles;
  }

  @override
  void dispose() {
    _endpoint.dispose();
    _pin.dispose();
    super.dispose();
  }

  AppStrings get _strings => AppStrings.resolve(_language);

  AppLanguageMode get _languageMode => AppLanguageMode.fromCode(_language);

  Future<void> _cycleLanguage() async {
    final next = _languageMode.next.code;
    setState(() => _language = next);
    await widget.preferences.saveLanguage(next);
    widget.onLanguageChanged?.call(next);
  }

  Future<void> _connect() async {
    final strings = _strings;
    final endpointError = _validateEndpoint(_endpoint.text, strings);
    final pinError = _validatePin(_pin.text, strings);
    if (endpointError != null || pinError != null) {
      setState(() {
        _endpointError = endpointError;
        _pinError = pinError;
        _error = null;
      });
      return;
    }
    setState(() {
      _error = null;
      _endpointError = null;
      _pinError = null;
      _connecting = true;
    });
    final connection = ControllerConnection(
      clientId: widget.preferences.clientId,
      clientName: 'PadLink Mobile',
      saveEndpoint: widget.preferences.saveEndpoint,
    );
    try {
      await connection.connect(
        endpoint: _endpoint.text,
        pin: _pin.text,
        preferredController: _profiles.selected.controllerType.name,
      );
      await widget.preferences.savePin(_pin.text);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AppStringsScope(
            strings: _strings,
            child: ControllerPage(
              connection: connection,
              profile: _profiles.selected,
            ),
          ),
        ),
      );
    } catch (error) {
      await connection.dispose();
      if (mounted) _showConnectionError(error);
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _discover() async {
    final strings = _strings;
    setState(() {
      _discovering = true;
      _error = null;
      _endpointError = null;
    });
    try {
      final servers = await ServerDiscovery.find();
      if (!mounted) return;
      setState(() => _discoveredServers = servers);
      if (servers.isEmpty) {
        setState(() => _error = strings.noServersError);
        return;
      }
      if (servers.length == 1) {
        setState(() {
          _endpoint.text = servers.first.host;
          _endpointError = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.foundServerSnack(servers.first.host)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = strings.discoveryFailedError);
      }
    } finally {
      if (mounted) setState(() => _discovering = false);
    }
  }

  void _selectServer(DiscoveredServer server) {
    setState(() {
      _endpoint.text = server.host;
      _endpointError = null;
      _error = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_strings.foundServerSnack(server.host)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _scanQr() async {
    final result = await Navigator.of(context).push<QrPairingData>(
      MaterialPageRoute(
        builder: (_) => AppStringsScope(
          strings: _strings,
          child: const QrScannerPage(),
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _endpoint.text = result.endpoint;
      _pin.text = result.pin;
      _endpointError = null;
      _pinError = null;
      _error = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_strings.scannedQrSnack(result.endpoint)),
        duration: const Duration(seconds: 2),
      ),
    );
    await _connect();
  }

  Future<void> _manageProfiles() async {
    final result = await Navigator.of(context).push<ControllerProfileLibrary>(
      MaterialPageRoute(
        builder: (_) => AppStringsScope(
          strings: _strings,
          child: ProfileManagerPage(
            preferences: widget.preferences,
            initialProfiles: _profiles,
          ),
        ),
      ),
    );
    if (mounted && result != null) setState(() => _profiles = result);
  }

  Future<void> _openTestPad() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppStringsScope(
          strings: _strings,
          child: ControllerTestPadPage(profile: _profiles.selected),
        ),
      ),
    );
  }

  Future<void> _pasteToEndpoint() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      setState(() {
        _endpoint.text = text;
        _endpointError = null;
        _error = null;
      });
    }
  }

  Future<void> _pasteToPin() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty) {
      final cleanPin = text.replaceAll(RegExp(r'\D'), '');
      if (cleanPin.isNotEmpty) {
        setState(() {
          _pin.text = cleanPin.length > 6 ? cleanPin.substring(0, 6) : cleanPin;
          _pinError = null;
          _error = null;
        });
      }
    }
  }

  String? _validateEndpoint(String value, AppStrings strings) {
    final host = value.trim().replaceFirst(RegExp(r'^https?://'), '');
    if (host.isEmpty || host.contains('/') || host.contains(':')) {
      return strings.invalidEndpointError;
    }
    return null;
  }

  String? _validatePin(String value, AppStrings strings) =>
      RegExp(r'^\d{6}$').hasMatch(value) ? null : strings.invalidPinError;

  void _showConnectionError(Object error) {
    final strings = _strings;
    final detail = error.toString().toLowerCase();
    setState(() {
      if (detail.contains('pin')) {
        _pinError = strings.rejectedPinError;
        _error = null;
      } else if (detail.contains('socket') ||
          detail.contains('host') ||
          detail.contains('timed out') ||
          detail.contains('connection refused')) {
        _endpointError = strings.unreachableServerError;
        _error = null;
      } else if (detail.contains('virtual controller')) {
        _error = strings.driverFailureError;
      } else {
        _error = strings.genericConnectionError;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = _strings;
    return AppStringsScope(
      strings: strings,
      child: Scaffold(
        backgroundColor: PadLinkColors.bgBase,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = constraints.maxHeight;
              final isTabletSplit = width >= 820;
              final landscapeFields = width >= 560 && !isTabletSplit;
              final compact = height < 420;
              final hPad = width >= 560 ? 20.0 : 16.0;
              final vPad = compact ? 10.0 : 18.0;

              final endpointField = TextField(
                key: const ValueKey('endpoint-field'),
                controller: _endpoint,
                autocorrect: false,
                enableSuggestions: false,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                style: PadLinkTypography.mono(
                  fontSize: compact ? 13 : 14,
                  fontWeight: FontWeight.w500,
                ),
                onChanged: (_) {
                  if (_endpointError != null || _error != null) {
                    setState(() {
                      _endpointError = null;
                      _error = null;
                    });
                  }
                },
                decoration: _fieldDecoration(
                  label: strings.endpointLabel,
                  hint: strings.endpointHint,
                  icon: Icons.lan_outlined,
                  error: _endpointError,
                  compact: compact,
                  suffix: IconButton(
                    icon: Icon(
                      Icons.content_paste_rounded,
                      size: compact ? 18 : 20,
                      color: PadLinkColors.textSecondary,
                    ),
                    tooltip: strings.pasteAddressTooltip,
                    onPressed: _pasteToEndpoint,
                  ),
                ),
              );

              final pinField = TextField(
                key: const ValueKey('pin-field'),
                controller: _pin,
                obscureText: !_showPin,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 6,
                style: PadLinkTypography.mono(
                  fontSize: compact ? 14 : 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 3.0,
                ),
                onSubmitted: (_) {
                  if (!_connecting) _connect();
                },
                onChanged: (_) {
                  if (_pinError != null || _error != null) {
                    setState(() {
                      _pinError = null;
                      _error = null;
                    });
                  }
                },
                decoration: _fieldDecoration(
                  label: strings.pinLabel,
                  hint: strings.pinHint,
                  icon: Icons.dialpad_rounded,
                  error: _pinError,
                  compact: compact,
                  suffix: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.content_paste_rounded,
                          size: compact ? 18 : 20,
                          color: PadLinkColors.textSecondary,
                        ),
                        tooltip: strings.pastePinTooltip,
                        onPressed: _pasteToPin,
                      ),
                      IconButton(
                        key: const ValueKey('toggle-pin-visibility'),
                        icon: Icon(
                          _showPin
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          size: compact ? 18 : 20,
                          color: PadLinkColors.textSecondary,
                        ),
                        tooltip: _showPin
                            ? strings.hidePinTooltip
                            : strings.showPinTooltip,
                        onPressed: () => setState(() => _showPin = !_showPin),
                      ),
                    ],
                  ),
                ).copyWith(counterText: ''),
              );

              final errorBanner = _error == null
                  ? null
                  : Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2F1517),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: PadLinkColors.ledDanger.withValues(
                              alpha: 0.7,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            const HardwareLedDot(
                              color: PadLinkColors.ledDanger,
                              size: 7,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                  color: Color(0xFFFFC2C4),
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );

              final header = _buildHeader(strings, compact);
              final profileCard = _buildProfileCard(strings, compact);
              final scanQrButton = _buildScanQrButton(strings, compact);
              final discoverButton = _buildDiscoverButton(strings, compact);
              final connectButton = _buildConnectButton(strings, compact);
              final discoveredList = _discoveredServers.isEmpty
                  ? null
                  : _buildDiscoveredServers(strings);
              final supportLink = widget.showDonations
                  ? _buildSupportLink(strings, compact)
                  : null;

              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  hPad,
                  vPad,
                  hPad,
                  vPad + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (height - vPad * 2).clamp(0.0, double.infinity),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      key: const ValueKey('pairing-panel'),
                      constraints: BoxConstraints(
                        maxWidth: isTabletSplit ? 980 : 760,
                      ),
                      child: isTabletSplit
                          ? _buildTabletLayout(
                              strings: strings,
                              header: header,
                              scanQrButton: scanQrButton,
                              discoverButton: discoverButton,
                              discoveredList: discoveredList,
                              profileCard: profileCard,
                              endpointField: endpointField,
                              pinField: pinField,
                              connectButton: connectButton,
                              errorBanner: errorBanner,
                              supportLink: supportLink,
                              compact: compact,
                            )
                          : landscapeFields
                          ? _buildCompactLandscapeLayout(
                              strings: strings,
                              header: header,
                              scanQrButton: scanQrButton,
                              discoverButton: discoverButton,
                              discoveredList: discoveredList,
                              profileCard: profileCard,
                              endpointField: endpointField,
                              pinField: pinField,
                              connectButton: connectButton,
                              errorBanner: errorBanner,
                              supportLink: supportLink,
                              compact: compact,
                            )
                          : _buildPortraitLayout(
                              strings: strings,
                              header: header,
                              scanQrButton: scanQrButton,
                              discoverButton: discoverButton,
                              discoveredList: discoveredList,
                              profileCard: profileCard,
                              endpointField: endpointField,
                              pinField: pinField,
                              connectButton: connectButton,
                              errorBanner: errorBanner,
                              supportLink: supportLink,
                            ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPortraitLayout({
    required AppStrings strings,
    required Widget header,
    required Widget scanQrButton,
    required Widget discoverButton,
    required Widget? discoveredList,
    required Widget profileCard,
    required Widget endpointField,
    required Widget pinField,
    required Widget connectButton,
    required Widget? errorBanner,
    required Widget? supportLink,
  }) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      header,
      const SizedBox(height: 18),
      HardwarePanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sectionHeader(strings.heroSectionLabel),
            const SizedBox(height: 6),
            Text(
              strings.heroDescription,
              style: const TextStyle(
                fontSize: 13,
                color: PadLinkColors.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            scanQrButton,
            const SizedBox(height: 10),
            discoverButton,
            if (discoveredList != null) ...[
              const SizedBox(height: 12),
              discoveredList,
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),
      HardwarePanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sectionHeader(strings.manualSectionLabel),
            const SizedBox(height: 12),
            endpointField,
            const SizedBox(height: 12),
            pinField,
            if (errorBanner != null) ...[
              const SizedBox(height: 12),
              errorBanner,
            ],
            const SizedBox(height: 14),
            connectButton,
          ],
        ),
      ),
      const SizedBox(height: 14),
      profileCard,
      if (supportLink != null) ...[
        const SizedBox(height: 14),
        supportLink,
      ],
    ],
  );

  Widget _buildCompactLandscapeLayout({
    required AppStrings strings,
    required Widget header,
    required Widget scanQrButton,
    required Widget discoverButton,
    required Widget? discoveredList,
    required Widget profileCard,
    required Widget endpointField,
    required Widget pinField,
    required Widget connectButton,
    required Widget? errorBanner,
    required Widget? supportLink,
    required bool compact,
  }) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      header,
      SizedBox(height: compact ? 8 : 12),
      Row(
        children: [
          Expanded(child: scanQrButton),
          const SizedBox(width: 10),
          Expanded(child: discoverButton),
        ],
      ),
      if (discoveredList != null) ...[
        const SizedBox(height: 8),
        discoveredList,
      ],
      SizedBox(height: compact ? 8 : 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: endpointField),
          const SizedBox(width: 12),
          Expanded(child: pinField),
        ],
      ),
      if (errorBanner != null) ...[
        const SizedBox(height: 8),
        errorBanner,
      ],
      SizedBox(height: compact ? 8 : 12),
      connectButton,
      SizedBox(height: compact ? 8 : 12),
      profileCard,
      if (supportLink != null) ...[
        SizedBox(height: compact ? 8 : 10),
        supportLink,
      ],
    ],
  );

  Widget _buildTabletLayout({
    required AppStrings strings,
    required Widget header,
    required Widget scanQrButton,
    required Widget discoverButton,
    required Widget? discoveredList,
    required Widget profileCard,
    required Widget endpointField,
    required Widget pinField,
    required Widget connectButton,
    required Widget? errorBanner,
    required Widget? supportLink,
    required bool compact,
  }) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      header,
      const SizedBox(height: 20),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HardwarePanel(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _sectionHeader(strings.heroSectionLabel),
                      const SizedBox(height: 8),
                      Text(
                        strings.heroDescription,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: PadLinkColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      scanQrButton,
                      const SizedBox(height: 10),
                      discoverButton,
                      if (discoveredList != null) ...[
                        const SizedBox(height: 14),
                        discoveredList,
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                profileCard,
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 6,
            child: HardwarePanel(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sectionHeader(strings.manualSectionLabel),
                  const SizedBox(height: 14),
                  endpointField,
                  const SizedBox(height: 14),
                  pinField,
                  if (errorBanner != null) ...[
                    const SizedBox(height: 12),
                    errorBanner,
                  ],
                  const SizedBox(height: 18),
                  connectButton,
                ],
              ),
            ),
          ),
        ],
      ),
      if (supportLink != null) ...[
        const SizedBox(height: 16),
        supportLink,
      ],
    ],
  );

  Widget _buildSupportLink(AppStrings strings, bool compact) => Align(
    alignment: Alignment.center,
    child: Tooltip(
      message: strings.supportTooltip,
      child: InkWell(
        key: const ValueKey('support-button'),
        onTap: () => unawaited(ExternalLinks.openSupport()),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: compact ? 6 : 7,
          ),
          decoration: BoxDecoration(
            color: PadLinkColors.bgSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: PadLinkColors.borderSubtle),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.favorite_outline_rounded,
                size: 14,
                color: PadLinkColors.accent,
              ),
              const SizedBox(width: 6),
              Text(
                strings.supportLabel,
                style: TextStyle(
                  fontFamily: PadLinkTypography.uiFontFamily,
                  fontSize: compact ? 11.5 : 12,
                  fontWeight: FontWeight.w500,
                  color: PadLinkColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _sectionHeader(String text) => Row(
    children: [
      const HardwareLedDot(color: PadLinkColors.accent, size: 6),
      const SizedBox(width: 7),
      Text(
        text,
        style: PadLinkTypography.mono(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: PadLinkColors.textSecondary,
          letterSpacing: 1.1,
        ),
      ),
    ],
  );

  Widget _buildHeader(AppStrings strings, bool compact) => Row(
    children: [
      PadLinkLogoMark(size: compact ? 38 : 44),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 2,
              children: [
                Text(
                  strings.wordmark,
                  style: TextStyle(
                    fontFamily: PadLinkTypography.uiFontFamily,
                    fontSize: compact ? 18 : 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                    color: PadLinkColors.textPrimary,
                  ),
                ),
                HardwareBadge(
                  label: strings.lanBadge,
                  color: PadLinkColors.accentHover,
                  backgroundColor: PadLinkColors.accentSoft,
                  borderColor: PadLinkColors.accent.withValues(alpha: 0.45),
                  ledColor: PadLinkColors.accent,
                ),
              ],
            ),
            Text(
              strings.pairSubtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 11.5 : 12.5,
                color: PadLinkColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 6),
      Tooltip(
        message: strings.languageToggleTooltip(_languageMode),
        child: InkWell(
          key: const ValueKey('language-toggle'),
          onTap: _cycleLanguage,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: compact ? 36 : 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: PadLinkColors.bgSurface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: PadLinkColors.borderSubtle),
            ),
            child: Text(
              _languageMode.chipLabel,
              style: PadLinkTypography.mono(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: PadLinkColors.textPrimary,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 6),
      IconButton(
        tooltip: strings.testPadTooltip,
        onPressed: _connecting ? null : _openTestPad,
        style: IconButton.styleFrom(
          backgroundColor: PadLinkColors.bgSurface,
          foregroundColor: PadLinkColors.textPrimary,
          minimumSize: Size(compact ? 36 : 40, compact ? 36 : 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: PadLinkColors.borderSubtle),
          ),
        ),
        icon: Icon(Icons.gamepad_outlined, size: compact ? 18 : 20),
      ),
    ],
  );

  Widget _buildScanQrButton(AppStrings strings, bool compact) =>
      FilledButton.icon(
        onPressed: (_connecting || _discovering) ? null : _scanQr,
        icon: Icon(Icons.qr_code_scanner_rounded, size: compact ? 18 : 20),
        label: FittedBox(fit: BoxFit.scaleDown, child: Text(strings.scanQr)),
        style: padLinkPrimaryButtonStyle(compact: compact),
      );

  Widget _buildDiscoverButton(AppStrings strings, bool compact) =>
      OutlinedButton.icon(
        onPressed: (_discovering || _connecting) ? null : _discover,
        icon: _discovering
            ? SizedBox(
                width: compact ? 15 : 17,
                height: compact ? 15 : 17,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: PadLinkColors.accent,
                ),
              )
            : Icon(Icons.radar_rounded, size: compact ? 18 : 20),
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _discovering ? strings.discoveringLan : strings.discoverLan,
          ),
        ),
        style: padLinkSecondaryButtonStyle(compact: compact),
      );

  Widget _buildConnectButton(AppStrings strings, bool compact) =>
      OutlinedButton.icon(
        onPressed: _connecting ? null : _connect,
        icon: _connecting
            ? SizedBox(
                width: compact ? 15 : 17,
                height: compact ? 15 : 17,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: PadLinkColors.accent,
                ),
              )
            : Icon(Icons.link_rounded, size: compact ? 18 : 20),
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(_connecting ? strings.connecting : strings.connect),
        ),
        style: padLinkSecondaryButtonStyle(compact: compact).copyWith(
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return const BorderSide(color: PadLinkColors.borderSubtle);
            }
            return const BorderSide(color: PadLinkColors.accent, width: 1.2);
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return PadLinkColors.textMuted;
            }
            return PadLinkColors.accentHover;
          }),
        ),
      );

  Widget _buildDiscoveredServers(AppStrings strings) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        strings.discoveredServersCount(_discoveredServers.length),
        style: PadLinkTypography.mono(
          fontSize: 10,
          color: PadLinkColors.textMuted,
          letterSpacing: 0.7,
        ),
      ),
      const SizedBox(height: 6),
      for (final server in _discoveredServers) ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Material(
            color: PadLinkColors.bgRecessed,
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey('server-card-${server.host}'),
              onTap: () => _selectServer(server),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _endpoint.text.trim() == server.host
                        ? PadLinkColors.accent
                        : PadLinkColors.borderSubtle,
                  ),
                ),
                child: Row(
                  children: [
                    const HardwareLedDot(
                      color: PadLinkColors.ledX360,
                      size: 7,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            server.host,
                            style: PadLinkTypography.mono(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            server.name
                                .replaceAll('._padlink._tcp.local', '')
                                .replaceAll('._pulgapp._tcp.local', ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: PadLinkColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.north_east_rounded,
                      size: 16,
                      color: PadLinkColors.accent,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );

  Widget _buildProfileCard(AppStrings strings, bool compact) {
    final profile = _profiles.selected;
    final deadzonePct = (profile.sticks.deadZone * 100).round();
    final sens = profile.sticks.sensitivity.toStringAsFixed(1);
    final triggerMode = profile.sticks.digitalTriggers
        ? strings.digitalShort
        : strings.analogShort;
    final isDs4 = profile.controllerType == ControllerType.ds4;
    final ledColor = isDs4 ? PadLinkColors.ledDs4 : PadLinkColors.ledX360;
    final typeShort = isDs4
        ? strings.controllerTypeDs4Short
        : strings.controllerTypeX360Short;

    return Material(
      color: PadLinkColors.bgSurface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('active-profile-card'),
        onTap: _connecting ? null : _manageProfiles,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 14,
            vertical: compact ? 8 : 12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: PadLinkColors.borderSubtle),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(compact ? 7 : 9),
                decoration: BoxDecoration(
                  color: PadLinkColors.bgRecessed,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: PadLinkColors.borderSubtle),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  color: PadLinkColors.accent,
                  size: compact ? 17 : 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${strings.activeProfileLabel}: ${profile.name.toUpperCase()}',
                          style: PadLinkTypography.mono(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: PadLinkColors.textPrimary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        HardwareBadge(
                          label: typeShort,
                          ledColor: ledColor,
                          color: PadLinkColors.textPrimary,
                          borderColor: ledColor.withValues(alpha: 0.45),
                        ),
                        HardwareBadge(label: 'DZ $deadzonePct%'),
                        HardwareBadge(label: '${sens}x'),
                        HardwareBadge(label: triggerMode.toUpperCase()),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      profile.buttons.localizedSummary(
                        profile.controllerType,
                        defaultLabel: strings.defaultButtonMapping,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: PadLinkColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: PadLinkColors.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
    required IconData icon,
    required String? error,
    required bool compact,
    Widget? suffix,
  }) => InputDecoration(
    labelText: label,
    hintText: hint,
    errorText: error,
    prefixIcon: Icon(
      icon,
      size: compact ? 18 : 20,
      color: PadLinkColors.textSecondary,
    ),
    suffixIcon: suffix,
    filled: true,
    fillColor: PadLinkColors.bgRecessed,
    isDense: compact,
    contentPadding: EdgeInsets.symmetric(
      horizontal: 14,
      vertical: compact ? 10 : 14,
    ),
  );
}

final class ControllerPage extends StatefulWidget {
  const ControllerPage({
    super.key,
    required this.connection,
    this.profile = ControllerProfile.fallback,
  });

  final ControllerConnection connection;
  final ControllerProfile profile;

  @override
  State<ControllerPage> createState() => _ControllerPageState();
}

final class _ControllerPageState extends State<ControllerPage>
    with WidgetsBindingObserver {
  final _input = GamepadInputModel();
  StreamSubscription<PulgappConnectionState>? _connectionSubscription;
  StreamSubscription<RumbleMessage>? _rumbleSubscription;
  PulgappConnectionState _connectionState = PulgappConnectionState.connected;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Wakelock.enable();
    OrientationController.applyControllerMode();
    _input.addListener(_sendInput);
    _connectionSubscription = widget.connection.states.listen((state) {
      if (mounted) setState(() => _connectionState = state);
    });
    _rumbleSubscription = widget.connection.rumble.listen((rumble) {
      AppHaptics.rumble(rumble.lowFrequency, rumble.highFrequency);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _input.cancelAll();
      AppHaptics.rumble(0, 0);
      unawaited(widget.connection.suspend());
    } else if (state == AppLifecycleState.resumed) {
      OrientationController.reassertImmersive();
      unawaited(widget.connection.resume());
    }
  }

  void _sendInput() => widget.connection.sendState(_input.state);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _input.removeListener(_sendInput);
    _input.cancelAll();
    _connectionSubscription?.cancel();
    _rumbleSubscription?.cancel();
    AppHaptics.rumble(0, 0);
    Wakelock.disable();
    OrientationController.applyPairingMode();
    unawaited(widget.connection.leave());
    super.dispose();
  }

  Color _statusLedColor() => switch (_connectionState) {
    PulgappConnectionState.connected =>
      widget.profile.controllerType == ControllerType.ds4
          ? PadLinkColors.ledDs4
          : PadLinkColors.ledX360,
    PulgappConnectionState.connecting ||
    PulgappConnectionState.reconnecting => PadLinkColors.ledWarning,
    PulgappConnectionState.inputUnavailable ||
    PulgappConnectionState.error ||
    PulgappConnectionState.disconnected => PadLinkColors.ledDanger,
  };

  @override
  Widget build(BuildContext context) {
    final strings = AppStringsScope.of(context);
    final slotTag = strings.slotPrefix(widget.connection.welcome?.slot);
    final typeTag = widget.profile.controllerType == ControllerType.ds4
        ? strings.controllerTypeDs4Short
        : strings.controllerTypeX360Short;
    final statusText =
        _connectionState == PulgappConnectionState.inputUnavailable
        ? strings.udpUnavailableStatus
        : '$slotTag · $typeTag · ${strings.connectionStateLabel(_connectionState.name)}';

    return Scaffold(
      backgroundColor: PadLinkColors.bgBase,
      body: SafeArea(
        child: TouchController(
          model: _input,
          controllerType: widget.profile.controllerType,
          stickSettings: widget.profile.sticks,
          buttonMapping: widget.profile.buttons,
          layoutSettings: widget.profile.layout,
          enabled: _connectionState == PulgappConnectionState.connected,
          status: statusText,
          statusLedColor: _statusLedColor(),
          profileLabel: widget.profile.name,
          onExit: () => Navigator.of(context).maybePop(),
          exitTooltip: strings.disconnectTooltip,
        ),
      ),
    );
  }
}

abstract final class Wakelock {
  static const _channel = MethodChannel('pulgapp/wakelock');

  static void enable() => _channel.invokeMethod<void>('enable');
  static void disable() => _channel.invokeMethod<void>('disable');
}
