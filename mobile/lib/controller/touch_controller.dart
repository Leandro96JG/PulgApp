import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_haptics.dart';
import '../controller_profile.dart';
import '../gamepad_input_model.dart';
import '../gamepad_state.dart';
import '../l10n/app_strings.dart';
import '../theme/padlink_theme.dart';

/// Touch-first hardware controller chassis. Every control owns a disjoint
/// rectangular hit area with >= 8px gutters. Networking remains outside.
class TouchController extends StatefulWidget {
  const TouchController({
    super.key,
    required this.model,
    required this.status,
    this.controllerType = ControllerType.x360,
    this.stickSettings = ControllerStickSettings.defaults,
    this.buttonMapping = ControllerButtonMapping.identity,
    this.layoutSettings = ControllerLayoutSettings.defaults,
    this.enabled = true,
    this.statusLedColor,
    this.profileLabel,
    this.onExit,
    this.exitTooltip,
    this.exitKey,
    this.exitText,
  });

  final GamepadInputModel model;
  final String status;
  final bool enabled;
  final ControllerType controllerType;
  final ControllerStickSettings stickSettings;
  final ControllerButtonMapping buttonMapping;
  final ControllerLayoutSettings layoutSettings;
  final Color? statusLedColor;
  final String? profileLabel;
  final VoidCallback? onExit;
  final String? exitTooltip;
  final Key? exitKey;
  final String? exitText;

  @override
  State<TouchController> createState() => _TouchControllerState();
}

class _TouchControllerState extends State<TouchController>
    with WidgetsBindingObserver {
  int _gestureEpoch = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(TouchController oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      widget.model.cancelAll();
      _gestureEpoch++;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      widget.model.cancelAll();
      // Old pointer moves must not reactivate input after backgrounding.
      setState(() => _gestureEpoch++);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Color _faceAccentColor(String slot) => switch (widget.controllerType) {
    ControllerType.x360 => switch (slot) {
      'A' => PadLinkColors.ledX360,
      'B' => PadLinkColors.ledDanger,
      'X' => PadLinkColors.ledDs4,
      'Y' => PadLinkColors.ledWarning,
      _ => PadLinkColors.textPrimary,
    },
    ControllerType.ds4 => switch (slot) {
      'A' => PadLinkColors.ledDs4,
      'B' => PadLinkColors.ledDanger,
      'X' => const Color(0xFFD68BB8),
      'Y' => PadLinkColors.ledX360,
      _ => PadLinkColors.textPrimary,
    },
  };

  Widget _button(String slot, {Color? accentColor, bool isFace = false}) {
    final action = widget.buttonMapping.actionFor(slot);
    final posLabel = widget.controllerType.slotLabel(slot);
    final actLabel = widget.controllerType.actionLabel(action.id);
    return _TouchButton(
      controlId: slot,
      positionLabel: posLabel,
      label: actLabel,
      actionId: action.id,
      controllerType: widget.controllerType,
      bit: action.bit,
      model: widget.model,
      accentColor: accentColor ?? PadLinkColors.accent,
      isFace: isFace,
    );
  }

  Widget _mainZone(String zone) => switch (zone) {
    'leftStick' => _Stick(
      left: true,
      model: widget.model,
      settings: widget.stickSettings,
    ),
    'dpad' => _Dpad(model: widget.model),
    'rightStick' => _Stick(
      left: false,
      model: widget.model,
      settings: widget.stickSettings,
    ),
    'actions' => Column(
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _button(
                  'X',
                  accentColor: _faceAccentColor('X'),
                  isFace: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _button(
                  'Y',
                  accentColor: _faceAccentColor('Y'),
                  isFace: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _button(
                  'A',
                  accentColor: _faceAccentColor('A'),
                  isFace: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _button(
                  'B',
                  accentColor: _faceAccentColor('B'),
                  isFace: true,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
    _ => const SizedBox.shrink(),
  };

  Color _effectiveLedColor() {
    if (widget.statusLedColor != null) return widget.statusLedColor!;
    final isUnavailable =
        !widget.enabled || widget.status.toLowerCase().contains('unavailable');
    if (isUnavailable) return PadLinkColors.ledWarning;
    return widget.controllerType == ControllerType.ds4
        ? PadLinkColors.ledDs4
        : PadLinkColors.ledX360;
  }

  @override
  Widget build(BuildContext context) {
    final ledColor = _effectiveLedColor();
    return ColoredBox(
      color: PadLinkColors.bgBase,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final band = (bounds.maxHeight * .18).clamp(48.0, 60.0);
            final showProfilePill =
                widget.profileLabel != null && bounds.maxWidth >= 780;
            return AnimatedBuilder(
              animation: widget.model,
              builder: (context, _) => Column(
                key: ValueKey(_gestureEpoch),
                children: [
                  SizedBox(
                    height: band,
                    child: Row(
                      children: [
                        Expanded(
                          child: IgnorePointer(
                            ignoring: !widget.enabled,
                            child: _Trigger(
                              left: true,
                              model: widget.model,
                              digital: widget.stickSettings.digitalTriggers,
                              controllerType: widget.controllerType,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: IgnorePointer(
                            ignoring: !widget.enabled,
                            child: _button('LB'),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Center(
                              child: _HudCapsule(
                                status: widget.status,
                                ledColor: ledColor,
                                profileLabel: showProfilePill
                                    ? widget.profileLabel
                                    : null,
                                onExit: widget.onExit,
                                exitTooltip: widget.exitTooltip,
                                exitKey: widget.exitKey,
                                exitText: widget.exitText,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: IgnorePointer(
                            ignoring: !widget.enabled,
                            child: _button('RB'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: IgnorePointer(
                            ignoring: !widget.enabled,
                            child: _Trigger(
                              left: false,
                              model: widget.model,
                              digital: widget.stickSettings.digitalTriggers,
                              controllerType: widget.controllerType,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: IgnorePointer(
                      ignoring: !widget.enabled,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (
                            var index = 0;
                            index < widget.layoutSettings.order.length;
                            index++
                          ) ...[
                            if (index != 0) const SizedBox(width: 8),
                            Expanded(
                              flex: widget.layoutSettings.widthFor(
                                widget.layoutSettings.order[index],
                              ),
                              child: _mainZone(
                                widget.layoutSettings.order[index],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 48,
                    child: IgnorePointer(
                      ignoring: !widget.enabled,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _button('L3')),
                          const SizedBox(width: 8),
                          Expanded(child: _button('Back')),
                          const SizedBox(width: 8),
                          Expanded(child: _button('Guide')),
                          const SizedBox(width: 8),
                          Expanded(child: _button('Start')),
                          const SizedBox(width: 8),
                          Expanded(child: _button('R3')),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HudCapsule extends StatelessWidget {
  const _HudCapsule({
    required this.status,
    required this.ledColor,
    this.profileLabel,
    this.onExit,
    this.exitTooltip,
    this.exitKey,
    this.exitText,
  });

  final String status;
  final Color ledColor;
  final String? profileLabel;
  final VoidCallback? onExit;
  final String? exitTooltip;
  final Key? exitKey;
  final String? exitText;

  @override
  Widget build(BuildContext context) {
    final strings = AppStringsScope.of(context);
    final clampedMedia = MediaQuery.of(context).copyWith(
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.25),
    );
    return MediaQuery(
      data: clampedMedia,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tightHeight = constraints.maxHeight < 48;
          return Container(
            padding: EdgeInsets.symmetric(
              horizontal: onExit != null ? 7 : 10,
              vertical: tightHeight ? 2 : 4,
            ),
            decoration: BoxDecoration(
              color: PadLinkColors.bgRecessed,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: PadLinkColors.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                HardwareLedDot(color: ledColor, size: 7),
                const SizedBox(width: 6),
                Flexible(
                  flex: 3,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          status,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: PadLinkTypography.mono(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: PadLinkColors.textPrimary,
                            letterSpacing: 0.3,
                            height: 1.15,
                          ),
                        ),
                        if (profileLabel != null && !tightHeight)
                          Text(
                            profileLabel!.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: PadLinkTypography.mono(
                              fontSize: 8.5,
                              color: PadLinkColors.textMuted,
                              letterSpacing: 0.6,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (onExit != null) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    flex: exitText != null ? 2 : 0,
                    fit: FlexFit.loose,
                    child: Tooltip(
                      message: exitTooltip ?? strings.disconnectTooltip,
                      child: Material(
                        color: PadLinkColors.bgElevated,
                        borderRadius: BorderRadius.circular(6),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: exitKey ?? const ValueKey('hud-disconnect'),
                          onTap: onExit,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: exitText != null ? 6 : 6,
                              vertical: tightHeight ? 3 : 5,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: PadLinkColors.borderStrong,
                              ),
                            ),
                            child: exitText != null
                                ? FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.arrow_back_rounded,
                                          size: 12,
                                          color: PadLinkColors.accentHover,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          exitText!,
                                          maxLines: 1,
                                          style: PadLinkTypography.mono(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w600,
                                            color: PadLinkColors.accentHover,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : const Icon(
                                    Icons.power_settings_new_rounded,
                                    size: 14,
                                    color: PadLinkColors.ledDanger,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TouchButton extends StatelessWidget {
  const _TouchButton({
    required this.controlId,
    required this.positionLabel,
    required this.label,
    required this.actionId,
    required this.controllerType,
    required this.bit,
    required this.model,
    required this.accentColor,
    required this.isFace,
  });

  final String controlId;
  final String positionLabel;
  final String label;
  final String actionId;
  final ControllerType controllerType;
  final int bit;
  final GamepadInputModel model;
  final Color accentColor;
  final bool isFace;

  bool get _hasDs4GeometricSymbol =>
      controllerType == ControllerType.ds4 &&
      const {'a', 'b', 'x', 'y'}.contains(actionId);

  @override
  Widget build(BuildContext context) {
    final strings = AppStringsScope.of(context);
    final pressed = model.state.buttons & bit != 0;
    final remapped = positionLabel.toLowerCase() != label.toLowerCase();
    final keycapBg = pressed
        ? (isFace ? accentColor : PadLinkColors.accent)
        : PadLinkColors.bgElevated;
    final keycapBorder = pressed
        ? PadLinkColors.textPrimary
        : (isFace
              ? accentColor.withValues(alpha: 0.45)
              : PadLinkColors.borderStrong);
    final fgColor = pressed
        ? PadLinkColors.bgRecessed
        : (isFace ? accentColor : PadLinkColors.textPrimary);

    return Semantics(
      label: strings.buttonSemanticLabel(label),
      button: true,
      value: strings.pressedSemanticValue(pressed),
      child: Listener(
        key: ValueKey('control-$controlId'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          AppHaptics.buttonPress();
          model.pressButton(event.pointer, bit);
        },
        onPointerUp: (event) => model.releasePointer(event.pointer),
        onPointerCancel: (event) => model.releasePointer(event.pointer),
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 90),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: keycapBg,
            border: Border.all(color: keycapBorder, width: pressed ? 1.8 : 1.0),
            borderRadius: BorderRadius.circular(10),
            boxShadow: pressed
                ? null
                : const [
                    BoxShadow(
                      color: PadLinkColors.bgRecessed,
                      offset: Offset(0, 2),
                      blurRadius: 0,
                    ),
                  ],
          ),
          child: AnimatedScale(
            scale: pressed ? 0.96 : 1.0,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 70),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_hasDs4GeometricSymbol)
                      _Ds4Symbol(
                        key: ValueKey('ds4-symbol-$actionId'),
                        actionId: actionId,
                        color: fgColor,
                        size: 26,
                      )
                    else
                      Text(
                        label,
                        maxLines: 1,
                        style: label.length == 1
                            ? TextStyle(
                                fontFamily: PadLinkTypography.uiFontFamily,
                                color: fgColor,
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                              )
                            : PadLinkTypography.mono(
                                color: fgColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.6,
                              ),
                      ),
                    if (remapped)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          '$positionLabel → $label',
                          maxLines: 1,
                          style: PadLinkTypography.mono(
                            color: fgColor.withValues(alpha: 0.85),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ds4Symbol extends StatelessWidget {
  const _Ds4Symbol({
    super.key,
    required this.actionId,
    required this.color,
    required this.size,
  });

  final String actionId;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _Ds4SymbolPainter(actionId: actionId, color: color),
    ),
  );
}

class _Ds4SymbolPainter extends CustomPainter {
  const _Ds4SymbolPainter({required this.actionId, required this.color});

  final String actionId;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final pad = size.shortestSide * 0.16;
    final left = pad;
    final top = pad;
    final right = size.width - pad;
    final bottom = size.height - pad;
    final center = Offset(size.width / 2, size.height / 2);

    switch (actionId) {
      case 'a': // Cross
        canvas.drawLine(Offset(left, top), Offset(right, bottom), stroke);
        canvas.drawLine(Offset(right, top), Offset(left, bottom), stroke);
      case 'b': // Circle
        canvas.drawCircle(center, (right - left) / 2, stroke);
      case 'x': // Square
        canvas.drawRect(Rect.fromLTRB(left, top, right, bottom), stroke);
      case 'y': // Triangle
        final path = Path()
          ..moveTo(center.dx, top)
          ..lineTo(right, bottom)
          ..lineTo(left, bottom)
          ..close();
        canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(_Ds4SymbolPainter oldDelegate) =>
      oldDelegate.actionId != actionId || oldDelegate.color != color;
}

/// One owner per analog/slide surface; another finger cannot steal its origin.
class _GestureSurface extends StatefulWidget {
  const _GestureSurface({
    required this.id,
    required this.model,
    required this.onUpdate,
    required this.builder,
    this.onPointerDown,
  });

  final String id;
  final GamepadInputModel model;
  final void Function(int pointer, Offset position, Offset origin, Size size)
  onUpdate;
  final void Function(int pointer, Offset origin)? onPointerDown;
  final Widget Function(Size size, bool active, Offset origin) builder;

  @override
  State<_GestureSurface> createState() => _GestureSurfaceState();
}

class _GestureSurfaceState extends State<_GestureSurface> {
  int? _pointer;
  Offset _origin = Offset.zero;

  @override
  void dispose() {
    // Flutter may still route an existing gesture to a removed render object.
    _pointer = null;
    super.dispose();
  }

  void _release(PointerEvent event) {
    if (event.pointer != _pointer) return;
    widget.model.releasePointer(event.pointer);
    setState(() => _pointer = null);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      void update(PointerEvent event) {
        if (event.pointer == _pointer) {
          widget.onUpdate(
            event.pointer,
            event.localPosition,
            _origin,
            bounds.biggest,
          );
        }
      }

      return Semantics(
        label: widget.id,
        child: Listener(
          key: ValueKey('control-${widget.id}'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (_pointer != null) return;
            setState(() {
              _pointer = event.pointer;
              _origin = event.localPosition;
            });
            widget.onPointerDown?.call(event.pointer, event.localPosition);
            update(event);
          },
          onPointerMove: update,
          onPointerUp: _release,
          onPointerCancel: _release,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: PadLinkColors.bgRecessed,
              border: Border.all(
                color: _pointer == null
                    ? PadLinkColors.borderSubtle
                    : PadLinkColors.accent,
                width: _pointer == null ? 1.0 : 1.5,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: widget.builder(bounds.biggest, _pointer != null, _origin),
          ),
        ),
      );
    },
  );
}

class _Stick extends StatefulWidget {
  const _Stick({
    required this.left,
    required this.model,
    required this.settings,
  });

  final bool left;
  final GamepadInputModel model;
  final ControllerStickSettings settings;

  @override
  State<_Stick> createState() => _StickState();
}

class _StickState extends State<_Stick> {
  DateTime? _lastTapTime;
  Offset? _lastTapOrigin;

  void _handlePointerDown(int pointer, Offset origin) {
    final now = DateTime.now();
    if (_lastTapTime != null && _lastTapOrigin != null) {
      final elapsed = now.difference(_lastTapTime!);
      final distance = (origin - _lastTapOrigin!).distance;
      if (elapsed < const Duration(milliseconds: 300) && distance < 60) {
        final button = widget.left ? GamepadButton.l3 : GamepadButton.r3;
        widget.model.pressButton(pointer, button);
        AppHaptics.firmImpact();
        _lastTapTime = null;
        _lastTapOrigin = null;
        return;
      }
    }
    _lastTapTime = now;
    _lastTapOrigin = origin;
  }

  @override
  Widget build(BuildContext context) => _GestureSurface(
    id: widget.left ? 'LS' : 'RS',
    model: widget.model,
    onPointerDown: _handlePointerDown,
    onUpdate: (pointer, position, origin, size) {
      final radius = math.min(size.width, size.height) * .28;
      final delta = (position - origin) / radius;
      final distance = delta.distance;
      final clamped = distance == 0
          ? Offset.zero
          : delta / distance * widget.settings.mapMagnitude(distance);
      widget.model.updateStick(
        pointer: pointer,
        left: widget.left,
        x: clamped.dx,
        y: clamped.dy,
      );
    },
    builder: (size, active, origin) {
      final diameter = math.min(size.width, size.height) * .80;
      final radius = diameter / 2;
      final x =
          (widget.left ? widget.model.state.leftX : widget.model.state.rightX) /
          32767;
      final y =
          -(widget.left
              ? widget.model.state.leftY
              : widget.model.state.rightY) /
          32767;
      final isClickActive =
          widget.model.state.buttons &
              (widget.left ? GamepadButton.l3 : GamepadButton.r3) !=
          0;
      final center = active
          ? Offset(
              origin.dx.clamp(radius, size.width - radius),
              origin.dy.clamp(radius, size.height - radius),
            )
          : Offset(size.width / 2, size.height / 2);
      final thumbOffset = Offset(x, y) * diameter * .22;
      return Stack(
        children: [
          Positioned(
            left: center.dx - radius,
            top: center.dy - radius,
            width: diameter,
            height: diameter,
            child: CustomPaint(
              size: Size(diameter, diameter),
              painter: _StickTelemetryPainter(
                active: active,
                isClickActive: isClickActive,
                thumbOffset: thumbOffset,
              ),
              child: Center(
                child: Transform.translate(
                  offset: thumbOffset,
                  child: Container(
                    width: diameter * .50,
                    height: diameter * .50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isClickActive
                          ? PadLinkColors.accent
                          : (active
                                ? const Color(0xFF2D2720)
                                : PadLinkColors.bgElevated),
                      border: Border.all(
                        color: isClickActive
                            ? PadLinkColors.textPrimary
                            : (active
                                  ? PadLinkColors.accent
                                  : PadLinkColors.borderStrong),
                        width: isClickActive || active ? 2.0 : 1.5,
                      ),
                    ),
                    child: Text(
                      isClickActive
                          ? (widget.left ? 'L3' : 'R3')
                          : (widget.left ? 'LS' : 'RS'),
                      style: PadLinkTypography.mono(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                        color: isClickActive
                            ? PadLinkColors.bgRecessed
                            : (active
                                  ? PadLinkColors.accentHover
                                  : PadLinkColors.textSecondary),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _StickTelemetryPainter extends CustomPainter {
  const _StickTelemetryPainter({
    required this.active,
    required this.isClickActive,
    required this.thumbOffset,
  });

  final bool active;
  final bool isClickActive;
  final Offset thumbOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Machined recessed gate
    canvas.drawCircle(center, radius, Paint()..color = PadLinkColors.bgSurface);

    // Outer calibrated ring
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = isClickActive || active
            ? PadLinkColors.accent.withValues(alpha: 0.75)
            : PadLinkColors.borderStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 1.6 : 1.1,
    );

    // Concentric deadzone / throw rings
    final innerRing = Paint()
      ..color = active
          ? PadLinkColors.accent.withValues(alpha: 0.28)
          : PadLinkColors.borderSubtle
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, radius * 0.70, innerRing);
    canvas.drawCircle(center, radius * 0.40, innerRing);

    // Cardinal crosshair ticks (N, S, W, E)
    final tickPaint = Paint()
      ..color = active ? PadLinkColors.accentHover : PadLinkColors.textMuted
      ..strokeWidth = 1.4;
    const tickLen = 6.0;
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy - radius + tickLen),
      tickPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy + radius - tickLen),
      Offset(center.dx, center.dy + radius),
      tickPaint,
    );
    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx - radius + tickLen, center.dy),
      tickPaint,
    );
    canvas.drawLine(
      Offset(center.dx + radius - tickLen, center.dy),
      Offset(center.dx + radius, center.dy),
      tickPaint,
    );

    // Amber vector readout line when deflected
    if (active && thumbOffset.distance > 2.0) {
      canvas.drawLine(
        center,
        center + thumbOffset,
        Paint()
          ..color = PadLinkColors.accent
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        center,
        3.0,
        Paint()..color = PadLinkColors.accentHover,
      );
    }
  }

  @override
  bool shouldRepaint(_StickTelemetryPainter oldDelegate) =>
      oldDelegate.active != active ||
      oldDelegate.isClickActive != isClickActive ||
      oldDelegate.thumbOffset != thumbOffset;
}

class _Dpad extends StatelessWidget {
  const _Dpad({required this.model});

  final GamepadInputModel model;

  @override
  Widget build(BuildContext context) => _GestureSurface(
    id: 'D-pad',
    model: model,
    onUpdate: (pointer, position, origin, size) {
      final delta = position - Offset(size.width / 2, size.height / 2);
      var bits = 0;
      final deadZone = math.min(size.width, size.height) * .12;
      if (delta.distance > deadZone) {
        // Eight sectors; the whole square accepts directions and diagonals.
        if (delta.dx.abs() >= delta.dy.abs() * .45) {
          bits |= delta.dx < 0
              ? GamepadButton.dpadLeft
              : GamepadButton.dpadRight;
        }
        if (delta.dy.abs() >= delta.dx.abs() * .45) {
          bits |= delta.dy < 0 ? GamepadButton.dpadUp : GamepadButton.dpadDown;
        }
      }
      final currentDpad =
          model.state.buttons &
          (GamepadButton.dpadUp |
              GamepadButton.dpadDown |
              GamepadButton.dpadLeft |
              GamepadButton.dpadRight);
      if (bits != 0 && bits != currentDpad) {
        AppHaptics.buttonPress();
      }
      model.pressButton(pointer, bits);
    },
    builder: (size, active, origin) {
      final up = model.state.buttons & GamepadButton.dpadUp != 0;
      final down = model.state.buttons & GamepadButton.dpadDown != 0;
      final left = model.state.buttons & GamepadButton.dpadLeft != 0;
      final right = model.state.buttons & GamepadButton.dpadRight != 0;

      return Stack(
        children: [
          CustomPaint(
            size: size,
            painter: _DpadCrossPainter(
              up: up,
              down: down,
              left: left,
              right: right,
            ),
          ),
          for (final item in [
            (const Alignment(0, -.70), Icons.keyboard_arrow_up_rounded, up),
            (const Alignment(0, .70), Icons.keyboard_arrow_down_rounded, down),
            (const Alignment(-.74, 0), Icons.keyboard_arrow_left_rounded, left),
            (const Alignment(.74, 0), Icons.keyboard_arrow_right_rounded, right),
          ])
            Align(
              alignment: item.$1,
              child: Icon(
                item.$2,
                size: 26,
                color: item.$3
                    ? PadLinkColors.bgRecessed
                    : (active
                          ? PadLinkColors.accentHover
                          : PadLinkColors.textSecondary),
              ),
            ),
        ],
      );
    },
  );
}

class _DpadCrossPainter extends CustomPainter {
  const _DpadCrossPainter({
    required this.up,
    required this.down,
    required this.left,
    required this.right,
  });

  final bool up;
  final bool down;
  final bool left;
  final bool right;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final crossSize = math.min(size.width, size.height) * 0.82;
    final armW = crossSize * 0.34;
    final halfCross = crossSize / 2;
    final halfArm = armW / 2;

    void drawArm({
      required Rect rect,
      required bool active,
      required Radius topLeft,
      required Radius topRight,
      required Radius bottomLeft,
      required Radius bottomRight,
    }) {
      final rrect = RRect.fromRectAndCorners(
        rect,
        topLeft: topLeft,
        topRight: topRight,
        bottomLeft: bottomLeft,
        bottomRight: bottomRight,
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = active ? PadLinkColors.accent : PadLinkColors.bgElevated
          ..style = PaintingStyle.fill,
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = active
              ? PadLinkColors.textPrimary
              : PadLinkColors.borderStrong
          ..style = PaintingStyle.stroke
          ..strokeWidth = active ? 1.5 : 1.0,
      );
    }

    const r = Radius.circular(8);
    drawArm(
      rect: Rect.fromLTRB(
        center.dx - halfArm,
        center.dy - halfCross,
        center.dx + halfArm,
        center.dy - halfArm + 2,
      ),
      active: up,
      topLeft: r,
      topRight: r,
      bottomLeft: Radius.zero,
      bottomRight: Radius.zero,
    );
    drawArm(
      rect: Rect.fromLTRB(
        center.dx - halfArm,
        center.dy + halfArm - 2,
        center.dx + halfArm,
        center.dy + halfCross,
      ),
      active: down,
      topLeft: Radius.zero,
      topRight: Radius.zero,
      bottomLeft: r,
      bottomRight: r,
    );
    drawArm(
      rect: Rect.fromLTRB(
        center.dx - halfCross,
        center.dy - halfArm,
        center.dx - halfArm + 2,
        center.dy + halfArm,
      ),
      active: left,
      topLeft: r,
      topRight: Radius.zero,
      bottomLeft: r,
      bottomRight: Radius.zero,
    );
    drawArm(
      rect: Rect.fromLTRB(
        center.dx + halfArm - 2,
        center.dy - halfArm,
        center.dx + halfCross,
        center.dy + halfArm,
      ),
      active: right,
      topLeft: Radius.zero,
      topRight: r,
      bottomLeft: Radius.zero,
      bottomRight: r,
    );

    // Center hub + recessed pivot micro-LED (nod to PadLink brand mark)
    final anyActive = up || down || left || right;
    canvas.drawRect(
      Rect.fromCenter(center: center, width: armW, height: armW),
      Paint()..color = PadLinkColors.bgSurface,
    );
    canvas.drawCircle(
      center,
      armW * 0.28,
      Paint()..color = PadLinkColors.bgRecessed,
    );
    canvas.drawCircle(
      center,
      armW * 0.16,
      Paint()
        ..color = anyActive ? PadLinkColors.accent : PadLinkColors.borderStrong,
    );
  }

  @override
  bool shouldRepaint(_DpadCrossPainter oldDelegate) =>
      oldDelegate.up != up ||
      oldDelegate.down != down ||
      oldDelegate.left != left ||
      oldDelegate.right != right;
}

class _Trigger extends StatelessWidget {
  const _Trigger({
    required this.left,
    required this.model,
    this.digital = false,
    this.controllerType = ControllerType.x360,
  });

  final bool left;
  final GamepadInputModel model;
  final bool digital;
  final ControllerType controllerType;

  @override
  Widget build(BuildContext context) => _GestureSurface(
    id: left ? 'LT' : 'RT',
    model: model,
    onUpdate: (pointer, position, origin, size) {
      final prev = left ? model.state.leftTrigger : model.state.rightTrigger;
      final amount = digital ? 1.0 : (1 - position.dy / size.height);
      if (prev == 0 && amount > 0) {
        AppHaptics.firmImpact();
      }
      model.updateTrigger(pointer: pointer, left: left, amount: amount);
    },
    builder: (size, active, origin) {
      final rawValue = left
          ? model.state.leftTrigger
          : model.state.rightTrigger;
      final fillFactor = (rawValue / 65535.0).clamp(0.0, 1.0);
      final label = controllerType == ControllerType.ds4
          ? (left ? 'L2' : 'R2')
          : (left ? 'LT' : 'RT');
      return Stack(
        children: [
          if (fillFactor > 0)
            Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                widthFactor: 1.0,
                heightFactor: fillFactor,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        PadLinkColors.accentPressed,
                        PadLinkColors.accent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (fillFactor > 0.02)
            Align(
              alignment: Alignment(0, 1.0 - 2.0 * fillFactor),
              child: Container(height: 2.0, color: PadLinkColors.textPrimary),
            ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: PadLinkTypography.mono(
                    color: fillFactor > 0.52
                        ? PadLinkColors.bgRecessed
                        : PadLinkColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                    letterSpacing: 0.6,
                  ),
                ),
                if (fillFactor > 0)
                  Text(
                    '${(fillFactor * 100).round()}%',
                    style: PadLinkTypography.mono(
                      color: fillFactor > 0.52
                          ? PadLinkColors.bgRecessed
                          : PadLinkColors.accentHover,
                      fontWeight: FontWeight.w600,
                      fontSize: 9.5,
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
