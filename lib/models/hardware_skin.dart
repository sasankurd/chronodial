import 'package:flutter/material.dart';

import '../theme/chrono_theme.dart';

/// The three hardware "feels" the dial can wear.
enum HardwareSkin { vaultSafe, luxuryWatch, cameraAperture }

/// Shape of the position marker on the rotating knob.
enum NeedleStyle { bar, slim, triangle }

/// Painting parameters for a skin. Lengths and arc width are fractions of
/// the dial radius; stroke widths are logical pixels at a 160px radius and
/// are scaled with the dial.
@immutable
class SkinStyle {
  const SkinStyle({
    required this.name,
    required this.shortName,
    required this.minorTickWidth,
    required this.majorTickWidth,
    required this.minorTickLength,
    required this.majorTickLength,
    required this.minorTickColor,
    required this.majorTickColor,
    required this.zeroMarkerColor,
    required this.arcWidth,
    required this.glowSigma,
    required this.needle,
    required this.needleColor,
    required this.knurlCount,
    required this.numeralWeight,
    required this.numeralColor,
  });

  final String name;
  final String shortName;
  final double minorTickWidth;
  final double majorTickWidth;
  final double minorTickLength;
  final double majorTickLength;
  final Color minorTickColor;
  final Color majorTickColor;

  /// Colour of the 12 o'clock tick, or null to treat it like any major tick.
  final Color? zeroMarkerColor;
  final double arcWidth;
  final double glowSigma;
  final NeedleStyle needle;

  /// Fixed needle colour, or null to use the mode accent.
  final Color? needleColor;

  /// Grip notches around the knob edge.
  final int knurlCount;
  final FontWeight numeralWeight;
  final Color numeralColor;
}

extension HardwareSkinX on HardwareSkin {
  SkinStyle get style => switch (this) {
        // Heavy metallic ticks, bold bar marker.
        HardwareSkin.vaultSafe => const SkinStyle(
            name: 'Vault Safe',
            shortName: 'VAULT',
            minorTickWidth: 2.2,
            majorTickWidth: 4.2,
            minorTickLength: 0.035,
            majorTickLength: 0.07,
            minorTickColor: Color(0xFF6E6E78),
            majorTickColor: Color(0xFFC8C8D0),
            zeroMarkerColor: null,
            arcWidth: 0.03,
            glowSigma: 10,
            needle: NeedleStyle.bar,
            needleColor: null,
            knurlCount: 48,
            numeralWeight: FontWeight.w700,
            numeralColor: Color(0xFF9A9AA4),
          ),
        // Fine 60-tick chronograph markings, slim needle.
        HardwareSkin.luxuryWatch => const SkinStyle(
            name: 'Luxury Watch',
            shortName: 'WATCH',
            minorTickWidth: 0.8,
            majorTickWidth: 1.7,
            minorTickLength: 0.03,
            majorTickLength: 0.065,
            minorTickColor: Color(0xFF4A4A55),
            majorTickColor: Color(0xFFB4B4BE),
            zeroMarkerColor: null,
            arcWidth: 0.014,
            glowSigma: 6,
            needle: NeedleStyle.slim,
            needleColor: null,
            knurlCount: 120,
            numeralWeight: FontWeight.w300,
            numeralColor: Color(0xFF7A7A85),
          ),
        // High-contrast white/red detent markings, technical ticks.
        HardwareSkin.cameraAperture => const SkinStyle(
            name: 'Camera Aperture',
            shortName: 'APERTURE',
            minorTickWidth: 1.2,
            majorTickWidth: 2.4,
            minorTickLength: 0.035,
            majorTickLength: 0.07,
            minorTickColor: Color(0x8CE5E5EA),
            majorTickColor: Color(0xFFFFFFFF),
            zeroMarkerColor: ChronoColors.signalRed,
            arcWidth: 0.022,
            glowSigma: 8,
            needle: NeedleStyle.triangle,
            needleColor: ChronoColors.signalRed,
            knurlCount: 36,
            numeralWeight: FontWeight.w600,
            numeralColor: Color(0xFFE5E5EA),
          ),
      };

  HardwareSkin get next =>
      HardwareSkin.values[(index + 1) % HardwareSkin.values.length];

  static HardwareSkin fromName(String? name) => HardwareSkin.values.firstWhere(
        (s) => s.name == name,
        orElse: () => HardwareSkin.luxuryWatch,
      );
}
