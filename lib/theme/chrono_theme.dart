import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

/// The selectable app themes.
enum ChronoTheme { midnight, oled, graphite, porcelain }

/// Every colour the UI and the dial painters read.
@immutable
class ChronoPalette {
  const ChronoPalette({
    required this.name,
    required this.isLight,
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.hairline,
    required this.hairlineSoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.face,
    required this.rimLight,
    required this.rimDark,
    required this.knob,
    required this.knobCenter,
    required this.dotEmpty,
    required this.shadowAlpha,
  });

  final String name;
  final bool isLight;
  final Color background;
  final Color surface;
  final Color surfaceHigh;
  final Color hairline;
  final Color hairlineSoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  /// Three radial stops for the dial face, centre to edge.
  final List<Color> face;
  final Color rimLight;
  final Color rimDark;

  /// Five sweep stops for the brushed knob.
  final List<Color> knob;

  /// Colour the knob centre fades to, for readout legibility.
  final Color knobCenter;
  final Color dotEmpty;

  /// Strength of drop shadows.
  final double shadowAlpha;
}

extension ChronoThemeX on ChronoTheme {
  ChronoPalette get palette => switch (this) {
        ChronoTheme.midnight => const ChronoPalette(
            name: 'Midnight',
            isLight: false,
            background: Color(0xFF0A0A0C),
            surface: Color(0xFF141418),
            surfaceHigh: Color(0xFF1B1B21),
            hairline: Color(0xFF2A2A32),
            hairlineSoft: Color(0xFF1E1E25),
            textPrimary: Color(0xFFF2F2F5),
            textSecondary: Color(0xFF8E8E98),
            textTertiary: Color(0xFF55555F),
            face: [Color(0xFF1D1D23), Color(0xFF111115), Color(0xFF0B0B0D)],
            rimLight: Color(0xFF6A6A74),
            rimDark: Color(0xFF1E1E24),
            knob: [
              Color(0xFF2A2A31),
              Color(0xFF16161A),
              Color(0xFF2E2E36),
              Color(0xFF141418),
              Color(0xFF2A2A31),
            ],
            knobCenter: Color(0xFF0C0C0F),
            dotEmpty: Color(0xFF3A3A44),
            shadowAlpha: 0.6,
          ),
        ChronoTheme.oled => const ChronoPalette(
            name: 'OLED Black',
            isLight: false,
            background: Color(0xFF000000),
            surface: Color(0xFF0B0B0D),
            surfaceHigh: Color(0xFF111114),
            hairline: Color(0xFF1F1F24),
            hairlineSoft: Color(0xFF141418),
            textPrimary: Color(0xFFF5F5F7),
            textSecondary: Color(0xFF86868F),
            textTertiary: Color(0xFF4A4A52),
            face: [Color(0xFF121215), Color(0xFF070708), Color(0xFF000000)],
            rimLight: Color(0xFF4A4A52),
            rimDark: Color(0xFF141417),
            knob: [
              Color(0xFF1C1C21),
              Color(0xFF0B0B0D),
              Color(0xFF202026),
              Color(0xFF0A0A0C),
              Color(0xFF1C1C21),
            ],
            knobCenter: Color(0xFF050506),
            dotEmpty: Color(0xFF2A2A30),
            shadowAlpha: 0.7,
          ),
        ChronoTheme.graphite => const ChronoPalette(
            name: 'Graphite',
            isLight: false,
            background: Color(0xFF1C1D21),
            surface: Color(0xFF26282D),
            surfaceHigh: Color(0xFF2E3036),
            hairline: Color(0xFF3A3D44),
            hairlineSoft: Color(0xFF30333A),
            textPrimary: Color(0xFFF0F1F4),
            textSecondary: Color(0xFF9A9CA5),
            textTertiary: Color(0xFF646770),
            face: [Color(0xFF34363C), Color(0xFF27292E), Color(0xFF1F2025)],
            rimLight: Color(0xFF8A8D96),
            rimDark: Color(0xFF2A2C31),
            knob: [
              Color(0xFF3C3E45),
              Color(0xFF2A2C31),
              Color(0xFF42444C),
              Color(0xFF282A2F),
              Color(0xFF3C3E45),
            ],
            knobCenter: Color(0xFF202227),
            dotEmpty: Color(0xFF4A4D55),
            shadowAlpha: 0.5,
          ),
        ChronoTheme.porcelain => const ChronoPalette(
            name: 'Porcelain',
            isLight: true,
            background: Color(0xFFF2F1EE),
            surface: Color(0xFFFFFFFF),
            surfaceHigh: Color(0xFFF7F6F3),
            hairline: Color(0xFFD9D7D1),
            hairlineSoft: Color(0xFFE6E4DF),
            textPrimary: Color(0xFF1C1C1E),
            textSecondary: Color(0xFF6B6A66),
            textTertiary: Color(0xFFA3A19B),
            face: [Color(0xFFFFFFFF), Color(0xFFF1EFEA), Color(0xFFE3E0D9)],
            rimLight: Color(0xFFFFFFFF),
            rimDark: Color(0xFFB9B5AC),
            knob: [
              Color(0xFFF4F2EE),
              Color(0xFFDCD9D2),
              Color(0xFFFAF9F6),
              Color(0xFFD6D3CB),
              Color(0xFFF4F2EE),
            ],
            knobCenter: Color(0xFFF7F6F3),
            dotEmpty: Color(0xFFC9C6BF),
            shadowAlpha: 0.18,
          ),
      };

  static ChronoTheme fromName(String? name) => ChronoTheme.values.firstWhere(
        (t) => t.name == name,
        orElse: () => ChronoTheme.midnight,
      );
}

/// The active palette. Read through these getters so a theme switch
/// reaches every widget and painter.
abstract final class ChronoColors {
  static ChronoTheme _theme = ChronoTheme.midnight;
  static ChronoPalette _p = ChronoTheme.midnight.palette;

  /// Notifies the app shell (MaterialApp) when the theme changes.
  static final ValueNotifier<ChronoTheme> notifier = ValueNotifier(ChronoTheme.midnight);

  static ChronoTheme get theme => _theme;
  static ChronoPalette get palette => _p;

  static void apply(ChronoTheme theme) {
    _theme = theme;
    _p = theme.palette;
    notifier.value = theme;
  }

  static Color get background => _p.background;
  static Color get surface => _p.surface;
  static Color get surfaceHigh => _p.surfaceHigh;
  static Color get hairline => _p.hairline;
  static Color get hairlineSoft => _p.hairlineSoft;
  static Color get textPrimary => _p.textPrimary;
  static Color get textSecondary => _p.textSecondary;
  static Color get textTertiary => _p.textTertiary;

  static const Color signalRed = Color(0xFFFF3B30);

  /// On a light theme, flips light-grey "ink" (ticks, numerals) to dark grey
  /// so dial markings stay visible. Saturated colours (red markers) are kept.
  static Color ink(Color c) {
    if (!_p.isLight) return c;
    final hsl = HSLColor.fromColor(c);
    if (hsl.saturation > 0.25) return c;
    return hsl.withLightness((1 - hsl.lightness).clamp(0.08, 0.92).toDouble()).toColor();
  }

  /// Keeps very light accents (the Desk Clock off-white) visible on light themes.
  static Color accent(Color c) =>
      _p.isLight && c.computeLuminance() > 0.6 ? const Color(0xFF1C1C1E) : c;
}

/// Typography. Every number uses tabular figures so digits never jitter.
abstract final class ChronoType {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  /// Letter spacing that switches off for joined scripts (Arabic, Kurdish
  /// Sorani, Persian, Urdu), where tracking would break letters apart.
  static double track(double value) => L.language.rtl ? 0 : value;

  static TextStyle get readout => TextStyle(
        fontFeatures: tabular,
        fontWeight: FontWeight.w200,
        color: ChronoColors.textPrimary,
        letterSpacing: track(-1.0),
        height: 1.0,
      );

  static TextStyle get caption => TextStyle(
        fontFeatures: tabular,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: track(2.4),
        color: ChronoColors.textSecondary,
        height: 1.2,
      );

  static TextStyle get label => TextStyle(
        fontFeatures: tabular,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        letterSpacing: track(0.4),
        color: ChronoColors.textPrimary,
      );
}

ThemeData buildChronoTheme() {
  final p = ChronoColors.palette;
  final scheme = p.isLight
      ? ColorScheme.light(
          primary: const Color(0xFFFF9F0A),
          surface: p.surface,
          onSurface: p.textPrimary,
          outline: p.hairline,
        )
      : ColorScheme.dark(
          primary: const Color(0xFFFF9F0A),
          surface: p.surface,
          onSurface: p.textPrimary,
          outline: p.hairline,
        );
  return ThemeData(
    useMaterial3: true,
    brightness: p.isLight ? Brightness.light : Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    splashColor: Colors.transparent,
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
      textStyle: TextStyle(color: p.textPrimary, fontSize: 12),
    ),
  );
}
