import 'package:flutter/material.dart';

/// Exact PadLink v2.0.0 "Hardware Industrial Táctil" tokens from `DESIGN.md`.
abstract final class PadLinkColors {
  static const bgRecessed = Color(0xFF0C0C0B);
  static const bgBase = Color(0xFF111110);
  static const bgSurface = Color(0xFF181715);
  static const bgElevated = Color(0xFF22201D);

  static const borderSubtle = Color(0xFF312E29);
  static const borderStrong = Color(0xFF45413A);

  static const textPrimary = Color(0xFFF2EFE9);
  static const textSecondary = Color(0xFFA6A095);
  static const textMuted = Color(0xFF6F6A61);

  static const accent = Color(0xFFF47B20);
  static const accentHover = Color(0xFFFF923F);
  static const accentPressed = Color(0xFFD66612);
  static const accentSoft = Color(0xFF2A1D12);

  static const ledX360 = Color(0xFF34C77B);
  static const ledDs4 = Color(0xFF3B82F6);
  static const ledDanger = Color(0xFFE5484D);
  static const ledWarning = Color(0xFFEAB308);
}

abstract final class PadLinkTypography {
  static const uiFontFamily = 'SpaceGrotesk';
  static const monoFontFamily = 'JetBrainsMono';

  static TextStyle mono({
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w500,
    Color color = PadLinkColors.textPrimary,
    double letterSpacing = 0.4,
    double? height,
  }) => TextStyle(
    fontFamily: monoFontFamily,
    fontFeatures: const [FontFeature.tabularFigures()],
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}

ThemeData buildPadLinkTheme() {
  const scheme = ColorScheme.dark(
    primary: PadLinkColors.accent,
    onPrimary: PadLinkColors.bgRecessed,
    primaryContainer: PadLinkColors.accentSoft,
    onPrimaryContainer: PadLinkColors.accentHover,
    secondary: PadLinkColors.textSecondary,
    onSecondary: PadLinkColors.bgRecessed,
    secondaryContainer: PadLinkColors.bgElevated,
    onSecondaryContainer: PadLinkColors.textPrimary,
    error: PadLinkColors.ledDanger,
    onError: PadLinkColors.textPrimary,
    errorContainer: Color(0xFF2F1517),
    onErrorContainer: Color(0xFFFFB3B5),
    surface: PadLinkColors.bgSurface,
    onSurface: PadLinkColors.textPrimary,
    onSurfaceVariant: PadLinkColors.textSecondary,
    outline: PadLinkColors.borderStrong,
    outlineVariant: PadLinkColors.borderSubtle,
    surfaceContainerLowest: PadLinkColors.bgRecessed,
    surfaceContainerLow: PadLinkColors.bgBase,
    surfaceContainer: PadLinkColors.bgSurface,
    surfaceContainerHigh: PadLinkColors.bgElevated,
    surfaceContainerHighest: Color(0xFF2A2723),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: PadLinkTypography.uiFontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: PadLinkColors.bgBase,
    canvasColor: PadLinkColors.bgSurface,
    dividerColor: PadLinkColors.borderSubtle,
    appBarTheme: const AppBarTheme(
      backgroundColor: PadLinkColors.bgBase,
      foregroundColor: PadLinkColors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: PadLinkTypography.uiFontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: PadLinkColors.textPrimary,
        letterSpacing: 0.2,
      ),
    ),
    cardTheme: CardThemeData(
      color: PadLinkColors.bgSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: PadLinkColors.borderSubtle),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: PadLinkColors.bgSurface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: PadLinkColors.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        side: BorderSide(color: PadLinkColors.borderSubtle),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: PadLinkColors.bgElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: PadLinkColors.borderStrong),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: PadLinkColors.bgElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: PadLinkColors.borderStrong),
      ),
      textStyle: const TextStyle(
        fontFamily: PadLinkTypography.uiFontFamily,
        color: PadLinkColors.textPrimary,
        fontSize: 14,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: PadLinkColors.bgElevated,
      contentTextStyle: const TextStyle(
        fontFamily: PadLinkTypography.uiFontFamily,
        color: PadLinkColors.textPrimary,
        fontSize: 13,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: PadLinkColors.borderStrong),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: PadLinkColors.accent,
      inactiveTrackColor: PadLinkColors.bgRecessed,
      thumbColor: PadLinkColors.textPrimary,
      overlayColor: PadLinkColors.accent.withValues(alpha: 0.18),
      trackHeight: 4,
      activeTickMarkColor: PadLinkColors.accentPressed,
      inactiveTickMarkColor: PadLinkColors.borderSubtle,
      valueIndicatorColor: PadLinkColors.bgElevated,
      valueIndicatorTextStyle: PadLinkTypography.mono(
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return PadLinkColors.textPrimary;
        }
        return PadLinkColors.textMuted;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return PadLinkColors.accent;
        }
        return PadLinkColors.bgRecessed;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return PadLinkColors.accentHover;
        }
        return PadLinkColors.borderSubtle;
      }),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return PadLinkColors.accentSoft;
          }
          return PadLinkColors.bgRecessed;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return PadLinkColors.accentHover;
          }
          return PadLinkColors.textSecondary;
        }),
        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const BorderSide(color: PadLinkColors.accent);
          }
          return const BorderSide(color: PadLinkColors.borderSubtle);
        }),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: PadLinkTypography.uiFontFamily,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: PadLinkColors.accent,
      foregroundColor: PadLinkColors.bgRecessed,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: PadLinkColors.bgRecessed,
      labelStyle: const TextStyle(color: PadLinkColors.textSecondary),
      hintStyle: const TextStyle(color: PadLinkColors.textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: PadLinkColors.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: PadLinkColors.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: PadLinkColors.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: PadLinkColors.ledDanger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: PadLinkColors.ledDanger, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: PadLinkColors.textSecondary,
        textStyle: const TextStyle(
          fontFamily: PadLinkTypography.uiFontFamily,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

/// Precision geometric D-pad + Signal Link vector mark matching
/// `assets/brand/padlink-icon.svg`.
class PadLinkLogoMark extends StatelessWidget {
  const PadLinkLogoMark({
    super.key,
    this.size = 44,
    this.showPlate = true,
  });

  final double size;
  final bool showPlate;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'PadLink',
    image: true,
    child: SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PadLinkLogoPainter(showPlate: showPlate)),
    ),
  );
}

class _PadLinkLogoPainter extends CustomPainter {
  const _PadLinkLogoPainter({required this.showPlate});

  final bool showPlate;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 108.0;
    canvas.save();
    canvas.translate(
      (size.width - 108.0 * scale) / 2,
      (size.height - 108.0 * scale) / 2,
    );
    canvas.scale(scale, scale);

    if (showPlate) {
      final plate = RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 108, 108),
        const Radius.circular(24),
      );
      canvas.drawRRect(plate, Paint()..color = PadLinkColors.bgSurface);

      final bezel = RRect.fromRectAndRadius(
        const Rect.fromLTWH(2, 2, 104, 104),
        const Radius.circular(22),
      );
      canvas.drawRRect(
        bezel,
        Paint()
          ..color = PadLinkColors.borderSubtle
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    // Hardware D-pad cross (bone white)
    final dpadPaint = Paint()..color = PadLinkColors.textPrimary;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(25.5, 51.75, 42.0, 15.5),
        const Radius.circular(3.8),
      ),
      dpadPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(38.75, 38.5, 15.5, 42.0),
        const Radius.circular(3.8),
      ),
      dpadPaint,
    );

    // Recessed pivot well
    canvas.drawCircle(
      const Offset(46.5, 59.5),
      4.6,
      Paint()..color = PadLinkColors.bgSurface,
    );

    // Signal Amber core LED
    canvas.drawCircle(
      const Offset(46.5, 59.5),
      3.0,
      Paint()..color = PadLinkColors.accent,
    );

    // Two concentric 90° wireless link arcs
    final arcPaint = Paint()
      ..color = PadLinkColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.8
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      const Rect.fromLTWH(51.0, 37.0, 18.0, 18.0),
      -1.5707963267948966,
      1.5707963267948966,
      false,
      arcPaint,
    );
    canvas.drawArc(
      const Rect.fromLTWH(41.0, 27.0, 38.0, 38.0),
      -1.5707963267948966,
      1.5707963267948966,
      false,
      arcPaint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_PadLinkLogoPainter oldDelegate) =>
      oldDelegate.showPlate != showPlate;
}

/// Crisp micro-LED status indicator dot (6-8px).
class HardwareLedDot extends StatelessWidget {
  const HardwareLedDot({
    super.key,
    required this.color,
    this.size = 7,
    this.active = true,
  });

  final Color color;
  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final effective = active ? color : PadLinkColors.textMuted;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: effective,
        border: Border.all(
          color: effective.withValues(alpha: active ? 0.5 : 0.25),
          width: 1,
        ),
      ),
    );
  }
}

/// Machined flat hardware panel with hairline bezel border.
class HardwarePanel extends StatelessWidget {
  const HardwarePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = PadLinkColors.bgSurface,
    this.borderColor = PadLinkColors.borderSubtle,
    this.radius = 12,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor),
    ),
    child: child,
  );
}

/// Compact 4px-radius monospace technical badge.
class HardwareBadge extends StatelessWidget {
  const HardwareBadge({
    super.key,
    required this.label,
    this.color = PadLinkColors.textSecondary,
    this.backgroundColor = PadLinkColors.bgRecessed,
    this.borderColor = PadLinkColors.borderSubtle,
    this.ledColor,
  });

  final String label;
  final Color color;
  final Color backgroundColor;
  final Color borderColor;
  final Color? ledColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: borderColor),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ledColor != null) ...[
          HardwareLedDot(color: ledColor!, size: 6),
          const SizedBox(width: 5),
        ],
        Text(
          label,
          style: PadLinkTypography.mono(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
            letterSpacing: 0.6,
          ),
        ),
      ],
    ),
  );
}

/// Signal Amber primary action button style following N1 tactile rules.
ButtonStyle padLinkPrimaryButtonStyle({bool compact = false}) => ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(compact ? 44 : 48)),
  padding: WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: 16, vertical: compact ? 8 : 12),
  ),
  backgroundColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.disabled)) return PadLinkColors.bgElevated;
    if (states.contains(WidgetState.pressed)) return PadLinkColors.accentPressed;
    if (states.contains(WidgetState.hovered)) return PadLinkColors.accentHover;
    return PadLinkColors.accent;
  }),
  foregroundColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.disabled)) return PadLinkColors.textMuted;
    return PadLinkColors.bgRecessed;
  }),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  ),
  elevation: const WidgetStatePropertyAll(0),
  textStyle: const WidgetStatePropertyAll(
    TextStyle(
      fontFamily: PadLinkTypography.uiFontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.8,
    ),
  ),
);

/// Secondary recessed hardware button style with hairline bezel.
ButtonStyle padLinkSecondaryButtonStyle({bool compact = false}) => ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size.fromHeight(compact ? 44 : 48)),
  padding: WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: 14, vertical: compact ? 8 : 12),
  ),
  backgroundColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.disabled)) return PadLinkColors.bgSurface;
    if (states.contains(WidgetState.pressed)) return PadLinkColors.bgRecessed;
    return PadLinkColors.bgElevated;
  }),
  foregroundColor: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.disabled)) return PadLinkColors.textMuted;
    return PadLinkColors.textPrimary;
  }),
  side: WidgetStateProperty.resolveWith((states) {
    if (states.contains(WidgetState.disabled)) {
      return const BorderSide(color: PadLinkColors.borderSubtle);
    }
    if (states.contains(WidgetState.pressed) ||
        states.contains(WidgetState.focused)) {
      return const BorderSide(color: PadLinkColors.accent);
    }
    return const BorderSide(color: PadLinkColors.borderStrong);
  }),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  ),
  elevation: const WidgetStatePropertyAll(0),
  textStyle: const WidgetStatePropertyAll(
    TextStyle(
      fontFamily: PadLinkTypography.uiFontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.6,
    ),
  ),
);
