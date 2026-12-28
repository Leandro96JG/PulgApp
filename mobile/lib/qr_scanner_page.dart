import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'l10n/app_strings.dart';
import 'orientation_controller.dart';
import 'qr_pairing.dart';
import 'theme/padlink_theme.dart';

final class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

final class _QrScannerPageState extends State<QrScannerPage> {
  late final MobileScannerController _controller;
  bool _detected = false;
  bool _torchOn = false;

  @override
  void initState() {
    super.initState();
    OrientationController.applyPairingMode();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_detected) return;

    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null) {
        final pairingData = QrPairingParser.tryParse(raw);
        if (pairingData != null) {
          _detected = true;
          HapticFeedback.mediumImpact();
          Navigator.of(context).pop(pairingData);
          return;
        }
      }
    }
  }

  Future<void> _toggleTorch() async {
    await _controller.toggleTorch();
    if (mounted) setState(() => _torchOn = !_torchOn);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStringsScope.of(context);
    return Scaffold(
      backgroundColor: PadLinkColors.bgRecessed,
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: HardwarePanel(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.videocam_off_rounded,
                          size: 46,
                          color: PadLinkColors.ledDanger,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          strings.cameraError(error.errorCode.name),
                          style: const TextStyle(
                            color: PadLinkColors.textPrimary,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          style: padLinkPrimaryButtonStyle(),
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(strings.returnToManualPairing),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Calibrated graphite surround mask + Signal Amber corner reticle
          const IgnorePointer(
            child: SizedBox.expand(
              child: CustomPaint(painter: _ScannerReticlePainter()),
            ),
          ),
          // Top controls bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    tooltip: strings.back,
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: PadLinkColors.bgSurface.withValues(
                        alpha: 0.90,
                      ),
                      foregroundColor: PadLinkColors.textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(
                          color: PadLinkColors.borderStrong,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: PadLinkColors.bgSurface.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: PadLinkColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          const PadLinkLogoMark(size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              strings.scanQrTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: PadLinkColors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    key: const ValueKey('toggle-torch'),
                    icon: Icon(
                      _torchOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                    ),
                    tooltip: strings.toggleTorchTooltip,
                    onPressed: _toggleTorch,
                    style: IconButton.styleFrom(
                      backgroundColor: _torchOn
                          ? PadLinkColors.accent
                          : PadLinkColors.bgSurface.withValues(alpha: 0.90),
                      foregroundColor: _torchOn
                          ? PadLinkColors.bgRecessed
                          : PadLinkColors.textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(
                          color: _torchOn
                              ? PadLinkColors.accentHover
                              : PadLinkColors.borderStrong,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Bottom helper pill
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: SafeArea(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: PadLinkColors.bgSurface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: PadLinkColors.borderStrong),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const HardwareLedDot(
                        color: PadLinkColors.accent,
                        size: 7,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          strings.scanQrHint,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: PadLinkColors.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerReticlePainter extends CustomPainter {
  const _ScannerReticlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final windowSize = (size.shortestSide * 0.62).clamp(180.0, 260.0);
    final windowRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: windowSize,
      height: windowSize,
    );
    final rrect = RRect.fromRectAndRadius(
      windowRect,
      const Radius.circular(14),
    );

    // Warm dark graphite mask around the calibrated scan bay
    final maskPath = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      maskPath,
      Paint()..color = PadLinkColors.bgRecessed.withValues(alpha: 0.64),
    );

    // Faint hairline bezel
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = PadLinkColors.borderStrong.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Four Signal Amber calibrated L-bracket corners
    final cornerPaint = Paint()
      ..color = PadLinkColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const arm = 26.0;
    final l = windowRect.left;
    final t = windowRect.top;
    final r = windowRect.right;
    final b = windowRect.bottom;

    canvas.drawPath(
      Path()
        ..moveTo(l, t + arm)
        ..lineTo(l, t)
        ..lineTo(l + arm, t),
      cornerPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(r - arm, t)
        ..lineTo(r, t)
        ..lineTo(r, t + arm),
      cornerPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(l, b - arm)
        ..lineTo(l, b)
        ..lineTo(l + arm, b),
      cornerPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(r - arm, b)
        ..lineTo(r, b)
        ..lineTo(r, b - arm),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(_ScannerReticlePainter oldDelegate) => false;
}
