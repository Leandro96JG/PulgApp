import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../gamepad_input_model.dart';
import '../gamepad_state.dart';
import '../controller_profile.dart';
import '../app_haptics.dart';

const _surface = Color(0xff101419);
const _control = Color(0xff252c34);
const _outline = Color(0xff46515e);
const _ink = Color(0xffe8eef4);
const _accent = Color(0xff91bdd8);

/// Touch-first layout. Every control owns a disjoint rectangular hit area.
/// Networking and canonical input remain outside this widget.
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
  });
  final GamepadInputModel model;
  final String status;
  final bool enabled;
  final ControllerType controllerType;
  final ControllerStickSettings stickSettings;
  final ControllerButtonMapping buttonMapping;
  final ControllerLayoutSettings layoutSettings;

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

  Widget _button(String slot, {Color color = _ink}) {
    final action = widget.buttonMapping.actionFor(slot);
    final posLabel = widget.controllerType.slotLabel(slot);
    final actLabel = widget.controllerType.actionLabel(action.id);
    return _TouchButton(
      controlId: slot,
      positionLabel: posLabel,
      label: actLabel,
      bit: action.bit,
      model: widget.model,
      color: color,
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
                  color: widget.controllerType == ControllerType.ds4
                      ? const Color(0xffd173ac)
                      : const Color(0xff71b7f3),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _button(
                  'Y',
                  color: widget.controllerType == ControllerType.ds4
                      ? const Color(0xff62c073)
                      : const Color(0xffe7c64d),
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
                  color: widget.controllerType == ControllerType.ds4
                      ? const Color(0xff5b9bd5)
                      : const Color(0xff7cda96),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _button(
                  'B',
                  color: widget.controllerType == ControllerType.ds4
                      ? const Color(0xffe06c75)
                      : const Color(0xfff08790),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
    _ => const SizedBox.shrink(),
  };

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _surface,
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final band = (bounds.maxHeight * .18).clamp(48.0, 60.0);
          return IgnorePointer(
            ignoring: !widget.enabled,
            child: AnimatedBuilder(
              animation: widget.model,
              builder: (context, _) => Column(
                key: ValueKey(_gestureEpoch),
                children: [
                  SizedBox(
                    height: band,
                    child: Row(
                      children: [
                        Expanded(
                          child: _Trigger(
                            left: true,
                            model: widget.model,
                            digital: widget.stickSettings.digitalTriggers,
                            controllerType: widget.controllerType,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: _button('LB')),
                        Expanded(
                          flex: 2,
                          child: IgnorePointer(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xff141a22)
                                        .withValues(alpha: 0.90),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: (widget.enabled &&
                                              !widget.status
                                                  .toLowerCase()
                                                  .contains('unavailable'))
                                          ? const Color(0xff61d6a3)
                                              .withValues(alpha: 0.35)
                                          : const Color(0xffffb454)
                                              .withValues(alpha: 0.45),
                                      width: 1.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.35,
                                        ),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: (widget.enabled &&
                                                  !widget.status
                                                      .toLowerCase()
                                                      .contains('unavailable'))
                                              ? const Color(0xff61d6a3)
                                              : const Color(0xffffb454),
                                          boxShadow: [
                                            BoxShadow(
                                              color: ((widget.enabled &&
                                                          !widget.status
                                                              .toLowerCase()
                                                              .contains(
                                                                'unavailable',
                                                              ))
                                                      ? const Color(0xff61d6a3)
                                                      : const Color(0xffffb454))
                                                  .withValues(alpha: 0.6),
                                              blurRadius: 6,
                                              spreadRadius: 1,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      Flexible(
                                        child: Text(
                                          widget.status,
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                            fontSize: 11,
                                            letterSpacing: 0.4,
                                            fontWeight: FontWeight.w600,
                                            color: (widget.enabled &&
                                                    !widget.status
                                                        .toLowerCase()
                                                        .contains(
                                                          'unavailable',
                                                        ))
                                                ? _accent
                                                : const Color(0xffffb454),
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
                        Expanded(child: _button('RB')),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _Trigger(
                            left: false,
                            model: widget.model,
                            digital: widget.stickSettings.digitalTriggers,
                            controllerType: widget.controllerType,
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
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 48,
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
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _TouchButton extends StatelessWidget {
  const _TouchButton({
    required this.controlId,
    required this.positionLabel,
    required this.label,
    required this.bit,
    required this.model,
    required this.color,
  });
  final String controlId;
  final String positionLabel;
  final String label;
  final int bit;
  final GamepadInputModel model;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pressed = model.state.buttons & bit != 0;
    final remapped = positionLabel.toLowerCase() != label.toLowerCase();
    return Semantics(
      label: '$label button',
      button: true,
      value: pressed ? 'pressed' : 'released',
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
              : const Duration(milliseconds: 70),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: pressed
                  ? [
                      color.withValues(alpha: 0.95),
                      color.withValues(alpha: 0.75),
                    ]
                  : [
                      const Color(0xff2a323d),
                      const Color(0xff1a2027),
                    ],
            ),
            border: Border.all(
              color: pressed
                  ? Colors.white.withValues(alpha: 0.95)
                  : color.withValues(alpha: 0.45),
              width: pressed ? 2.0 : 1.5,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: pressed
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.65),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.5),
                      blurRadius: 3,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.5),
                      blurRadius: 4,
                      offset: const Offset(0, 3),
                    ),
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.06),
                      blurRadius: 1,
                      offset: const Offset(0, -1),
                    ),
                  ],
          ),
          child: AnimatedScale(
            scale: pressed ? 0.95 : 1.0,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        color: pressed ? _surface : color,
                        fontSize: label.length == 1 ? 26 : 14,
                        fontWeight: FontWeight.w700,
                        shadows: pressed
                            ? null
                            : [
                                Shadow(
                                  color: color.withValues(alpha: 0.4),
                                  blurRadius: 6,
                                ),
                              ],
                      ),
                    ),
                    if (remapped)
                      Text(
                        '$positionLabel → $label',
                        maxLines: 1,
                        style: TextStyle(
                          color: (pressed ? _surface : color).withValues(
                            alpha: .85,
                          ),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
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
              color: _control.withValues(alpha: .55),
              border: Border.all(color: _pointer == null ? _outline : _accent),
              borderRadius: BorderRadius.circular(20),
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
      final x = (widget.left
              ? widget.model.state.leftX
              : widget.model.state.rightX) /
          32767;
      final y = -(widget.left
              ? widget.model.state.leftY
              : widget.model.state.rightY) /
          32767;
      final isClickActive = widget.model.state.buttons &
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
                accentColor: _accent,
              ),
              child: Center(
                child: Transform.translate(
                  offset: thumbOffset,
                  child: Container(
                    width: diameter * .52,
                    height: diameter * .52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: isClickActive
                            ? [
                                const Color(0xffd4edfb),
                                const Color(0xff70a8ce),
                                const Color(0xff457c9f),
                              ]
                            : (active
                                ? [
                                    const Color(0xff3f5a70),
                                    const Color(0xff233442),
                                    const Color(0xff152028),
                                  ]
                                : [
                                    const Color(0xff2e3640),
                                    const Color(0xff20262e),
                                    const Color(0xff161a20),
                                  ]),
                        stops: const [0.0, 0.7, 1.0],
                      ),
                      border: Border.all(
                        color: isClickActive
                            ? Colors.white
                            : (active ? _accent : _accent.withValues(alpha: .4)),
                        width: isClickActive ? 2.5 : 2.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (isClickActive || active)
                              ? _accent.withValues(
                                  alpha: isClickActive ? 0.7 : 0.4,
                                )
                              : Colors.black.withValues(alpha: 0.5),
                          blurRadius: active ? 12 : 5,
                          spreadRadius: active ? 1 : 0,
                        ),
                      ],
                    ),
                    child: Text(
                      isClickActive
                          ? (widget.left ? 'L3' : 'R3')
                          : (widget.left ? 'LS' : 'RS'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: (active || isClickActive)
                            ? (isClickActive ? _surface : Colors.white)
                            : _ink,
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
    required this.accentColor,
  });

  final bool active;
  final bool isClickActive;
  final Offset thumbOffset;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Dark telemetry base circle
    final basePaint = Paint()
      ..color = const Color(0xff141a22).withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, basePaint);

    // Concentric telemetry rings
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Outer perimeter ring
    ringPaint.color = isClickActive
        ? accentColor
        : (active ? accentColor.withValues(alpha: 0.55) : _outline.withValues(alpha: 0.45));
    ringPaint.strokeWidth = isClickActive ? 2.5 : (active ? 1.8 : 1.2);
    canvas.drawCircle(center, radius, ringPaint);

    // Middle ring (70%)
    ringPaint.color = accentColor.withValues(alpha: active ? 0.25 : 0.12);
    ringPaint.strokeWidth = 1.0;
    canvas.drawCircle(center, radius * 0.70, ringPaint);

    // Inner ring (40%)
    ringPaint.color = accentColor.withValues(alpha: active ? 0.35 : 0.15);
    canvas.drawCircle(center, radius * 0.40, ringPaint);

    // Crosshair ticks on perimeter (N, S, W, E)
    final tickPaint = Paint()
      ..color = accentColor.withValues(alpha: active ? 0.55 : 0.25)
      ..strokeWidth = 1.5;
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

    // Guide line from center origin to thumb position
    if (active && thumbOffset.distance > 2.0) {
      final linePaint = Paint()
        ..color = accentColor.withValues(alpha: 0.55)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(center, center + thumbOffset, linePaint);

      final originDot = Paint()
        ..color = accentColor.withValues(alpha: 0.75)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, 3.5, originDot);
    }
  }

  @override
  bool shouldRepaint(_StickTelemetryPainter oldDelegate) =>
      oldDelegate.active != active ||
      oldDelegate.isClickActive != isClickActive ||
      oldDelegate.thumbOffset != thumbOffset ||
      oldDelegate.accentColor != accentColor;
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
      final currentDpad = model.state.buttons &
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
              accentColor: _accent,
            ),
          ),
          for (final item in [
            (const Alignment(0, -.72), Icons.keyboard_arrow_up, up),
            (const Alignment(0, .72), Icons.keyboard_arrow_down, down),
            (const Alignment(-.78, 0), Icons.keyboard_arrow_left, left),
            (const Alignment(.78, 0), Icons.keyboard_arrow_right, right),
          ])
            Align(
              alignment: item.$1,
              child: Icon(
                item.$2,
                size: 28,
                color: item.$3 ? _surface : (active ? _accent : _ink),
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
    required this.accentColor,
  });

  final bool up;
  final bool down;
  final bool left;
  final bool right;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final crossSize = math.min(size.width, size.height) * 0.82;
    final armW = crossSize * 0.34;
    final halfCross = crossSize / 2;
    final halfArm = armW / 2;

    const inactiveBg = Color(0xff182028);
    final activeBg = accentColor.withValues(alpha: 0.80);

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

      final paint = Paint()
        ..color = active ? activeBg : inactiveBg
        ..style = PaintingStyle.fill;
      canvas.drawRRect(rrect, paint);

      if (active) {
        final glowPaint = Paint()
          ..color = accentColor.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 8);
        canvas.drawRRect(rrect, glowPaint);
      }

      final borderPaint = Paint()
        ..color = active
            ? Colors.white.withValues(alpha: 0.9)
            : _outline.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 2.0 : 1.0;
      canvas.drawRRect(rrect, borderPaint);
    }

    const r = Radius.circular(10);
    // North arm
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

    // South arm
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

    // West arm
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

    // East arm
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

    // Center core
    final centerRect = Rect.fromCenter(
      center: center,
      width: armW,
      height: armW,
    );
    final anyActive = up || down || left || right;
    final centerPaint = Paint()
      ..color = anyActive ? const Color(0xff222d38) : const Color(0xff182028)
      ..style = PaintingStyle.fill;
    canvas.drawRect(centerRect, centerPaint);

    final pivotPaint = Paint()
      ..color = (anyActive ? accentColor : _outline).withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 5.0, pivotPaint);
  }

  @override
  bool shouldRepaint(_DpadCrossPainter oldDelegate) =>
      oldDelegate.up != up ||
      oldDelegate.down != down ||
      oldDelegate.left != left ||
      oldDelegate.right != right ||
      oldDelegate.accentColor != accentColor;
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
      model.updateTrigger(
        pointer: pointer,
        left: left,
        amount: amount,
      );
    },
    builder: (size, active, origin) {
      final rawValue =
          left ? model.state.leftTrigger : model.state.rightTrigger;
      final fillFactor = (rawValue / 65535.0).clamp(0.0, 1.0);
      final label = controllerType == ControllerType.ds4
          ? (left ? 'L2' : 'R2')
          : (left ? 'LT' : 'RT');
      return Stack(
        children: [
          // Dynamic vertical fill bar with soft gradient
          if (fillFactor > 0)
            Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                widthFactor: 1.0,
                heightFactor: fillFactor,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        _accent.withValues(alpha: 0.25),
                        _accent.withValues(alpha: 0.55 + fillFactor * 0.25),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _accent.withValues(alpha: 0.40 * fillFactor),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          // Illuminated top border on fill level
          if (fillFactor > 0.02)
            Align(
              alignment: Alignment(0, 1.0 - 2.0 * fillFactor),
              child: Container(
                height: 2.0,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          // Trigger label
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: fillFactor > 0.5 ? Colors.white : _ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    letterSpacing: 0.5,
                    shadows: fillFactor > 0.2
                        ? [
                            Shadow(
                              color: _accent.withValues(alpha: 0.7),
                              blurRadius: 6,
                            ),
                          ]
                        : null,
                  ),
                ),
                if (fillFactor > 0)
                  Text(
                    '${(fillFactor * 100).round()}%',
                    style: TextStyle(
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: Colors.white.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w600,
                      fontSize: 9,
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
