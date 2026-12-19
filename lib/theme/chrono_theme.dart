import 'package:flutter/material.dart';

/// Core palette for ChronoDial. Dark mode only.
abstract final class ChronoColors {
  static const Color background = Color(0xFF0A0A0C);
  static const Color surface = Color(0xFF141418);
  static const Color surfaceHigh = Color(0xFF1B1B21);
  static const Color hairline = Color(0xFF2A2A32);
  static const Color hairlineSoft = Color(0xFF1E1E25);
  static const Color textPrimary = Color(0xFFF2F2F5);
  static const Color textSecondary = Color(0xFF8E8E98);
  static const Color textTertiary = Color(0xFF55555F);
  static const Color signalRed = Color(0xFFFF3B30);
}

/// Typography. Every number uses tabular figures so digits never jitter.
abstract final class ChronoType {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static const TextStyle readout = TextStyle(
    fontFeatures: tabular,
    fontWeight: FontWeight.w200,
    color: ChronoColors.textPrimary,
    letterSpacing: -1.0,
    height: 1.0,
  );

  static const TextStyle caption = TextStyle(
    fontFeatures: tabular,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 2.4,
    color: ChronoColors.textSecondary,
    height: 1.2,
  );

  static const TextStyle label = TextStyle(
    fontFeatures: tabular,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.4,
    color: ChronoColors.textPrimary,
  );
}

ThemeData buildChronoTheme() {
  const scheme = ColorScheme.dark(
    primary: Color(0xFFFF9F0A),
    secondary: Color(0xFF38BDF8),
    surface: ChronoColors.surface,
    onSurface: ChronoColors.textPrimary,
    outline: ChronoColors.hairline,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: ChronoColors.background,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    splashColor: Colors.transparent,
    tooltipTheme: const TooltipThemeData(
      decoration: BoxDecoration(
        color: ChronoColors.surfaceHigh,
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      textStyle: TextStyle(color: ChronoColors.textPrimary, fontSize: 12),
    ),
  );
}
