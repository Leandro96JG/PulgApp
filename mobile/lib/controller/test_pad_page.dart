import 'package:flutter/material.dart';

import '../controller_profile.dart';
import '../gamepad_input_model.dart';
import '../gamepad_state.dart';
import '../l10n/app_strings.dart';
import '../orientation_controller.dart';
import '../theme/padlink_theme.dart';
import 'touch_controller.dart';

/// Interactive offline test pad to calibrate sticks, triggers, buttons, and
/// layout without connecting to a Windows host.
class ControllerTestPadPage extends StatefulWidget {
  const ControllerTestPadPage({super.key, required this.profile});

  final ControllerProfile profile;

  @override
  State<ControllerTestPadPage> createState() => _ControllerTestPadPageState();
}

class _ControllerTestPadPageState extends State<ControllerTestPadPage> {
  final _model = GamepadInputModel();

  @override
  void initState() {
    super.initState();
    OrientationController.applyControllerMode();
  }

  @override
  void dispose() {
    _model.dispose();
    OrientationController.applyPairingMode();
    super.dispose();
  }

  String _statusText(GamepadState state, AppStrings strings) {
    final pressed = <String>[];
    for (final action in ControllerButtonAction.all) {
      if (state.buttons & action.bit != 0) {
        pressed.add(widget.profile.controllerType.actionLabel(action.id));
      }
    }
    if (state.buttons & GamepadButton.dpadUp != 0) pressed.add(strings.dpadUp);
    if (state.buttons & GamepadButton.dpadDown != 0) {
      pressed.add(strings.dpadDown);
    }
    if (state.buttons & GamepadButton.dpadLeft != 0) {
      pressed.add(strings.dpadLeft);
    }
    if (state.buttons & GamepadButton.dpadRight != 0) {
      pressed.add(strings.dpadRight);
    }

    final btnStr = pressed.isEmpty
        ? strings.testPadActiveNone
        : pressed.join('+');
    final lt = ((state.leftTrigger / 65535) * 100).round();
    final rt = ((state.rightTrigger / 65535) * 100).round();
    final lsX = (state.leftX / 32767).toStringAsFixed(1);
    final lsY = (state.leftY / 32767).toStringAsFixed(1);
    final ltLabel = widget.profile.controllerType == ControllerType.ds4
        ? 'L2'
        : 'LT';
    final rtLabel = widget.profile.controllerType == ControllerType.ds4
        ? 'R2'
        : 'RT';

    return 'LS: ($lsX,$lsY) $ltLabel:$lt% $rtLabel:$rt%\nActive: $btnStr';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStringsScope.of(context);
    return Scaffold(
      backgroundColor: PadLinkColors.bgBase,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _model,
          builder: (context, _) => TouchController(
            model: _model,
            controllerType: widget.profile.controllerType,
            stickSettings: widget.profile.sticks,
            buttonMapping: widget.profile.buttons,
            layoutSettings: widget.profile.layout,
            enabled: true,
            statusLedColor: PadLinkColors.accent,
            status: _statusText(_model.state, strings),
            onExit: () => Navigator.of(context).pop(),
            exitKey: const ValueKey('exit-test-pad'),
            exitText: strings.exitTestPad(widget.profile.name),
            exitTooltip: strings.exitTestPad(widget.profile.name),
          ),
        ),
      ),
    );
  }
}
