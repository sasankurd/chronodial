import 'package:flutter/material.dart';

/// The seven instruments ChronoDial can become.
enum TimerMode { deepWork, flowtime, interval, breathwork, sleepMixer, deskClock, game }

/// Static configuration for a mode. All durations are in whole seconds.
@immutable
class TimerModeConfig {
  const TimerModeConfig({
    required this.label,
    required this.shortLabel,
    required this.accent,
    required this.tickCount,
    required this.majorTickEvery,
    required this.defaultSeconds,
    required this.minSeconds,
    required this.maxSeconds,
    required this.stepSeconds,
    required this.secondsPerTurn,
    required this.cycleDots,
    required this.dialAdjustable,
    required this.numerals,
  });

  /// Full name shown in the header.
  final String label;

  /// Short label used in the bottom mode selector.
  final String shortLabel;

  /// Accent colour the whole UI morphs to.
  final Color accent;

  /// Number of ticks around the dial (tick density).
  final int tickCount;

  /// Every n-th tick is drawn as a major marker.
  final int majorTickEvery;

  /// Value the dial starts at.
  final int defaultSeconds;
  final int minSeconds;
  final int maxSeconds;

  /// Detent size: the dial snaps to multiples of this.
  final int stepSeconds;

  /// How many seconds one full 360° turn of the dial represents.
  final int secondsPerTurn;

  /// Number of cycle dots shown inside the knob.
  final int cycleDots;

  /// Whether dragging the dial sets a value in this mode.
  final bool dialAdjustable;

  /// Labels printed at evenly spaced positions around the dial.
  final List<String> numerals;
}

extension TimerModeX on TimerMode {
  TimerModeConfig get config => switch (this) {
        TimerMode.deepWork => const TimerModeConfig(
            label: 'Deep Work',
            shortLabel: 'FOCUS',
            accent: Color(0xFFFF9F0A),
            tickCount: 60,
            majorTickEvery: 5,
            defaultSeconds: 25 * 60,
            minSeconds: 60,
            maxSeconds: 90 * 60,
            stepSeconds: 60,
            secondsPerTurn: 60 * 60,
            cycleDots: 4,
            dialAdjustable: true,
            numerals: ['0', '15', '30', '45'],
          ),
        TimerMode.flowtime => const TimerModeConfig(
            label: 'Flowtime',
            shortLabel: 'FLOW',
            accent: Color(0xFF38BDF8),
            tickCount: 60,
            majorTickEvery: 5,
            defaultSeconds: 0,
            minSeconds: 0,
            maxSeconds: 0,
            stepSeconds: 1,
            secondsPerTurn: 60,
            cycleDots: 0,
            dialAdjustable: false,
            numerals: ['0', '15', '30', '45'],
          ),
        TimerMode.interval => const TimerModeConfig(
            label: 'Interval',
            shortLabel: 'HIIT',
            accent: Color(0xFFFF453A),
            tickCount: 60,
            majorTickEvery: 5,
            defaultSeconds: 40,
            minSeconds: 5,
            maxSeconds: 300,
            stepSeconds: 5,
            secondsPerTurn: 60,
            cycleDots: 0,
            dialAdjustable: true,
            numerals: ['0', '15', '30', '45'],
          ),
        TimerMode.breathwork => const TimerModeConfig(
            label: 'Breathwork',
            shortLabel: 'BREATH',
            accent: Color(0xFF30D158),
            tickCount: 24,
            majorTickEvery: 6,
            defaultSeconds: 0,
            minSeconds: 0,
            maxSeconds: 0,
            stepSeconds: 1,
            secondsPerTurn: 60,
            cycleDots: 0,
            dialAdjustable: false,
            numerals: [],
          ),
        TimerMode.sleepMixer => const TimerModeConfig(
            label: 'Sleep Mixer',
            shortLabel: 'SLEEP',
            accent: Color(0xFF7C3AED),
            tickCount: 24,
            majorTickEvery: 6,
            defaultSeconds: 30 * 60,
            minSeconds: 15 * 60,
            maxSeconds: 120 * 60,
            stepSeconds: 5 * 60,
            secondsPerTurn: 120 * 60,
            cycleDots: 0,
            dialAdjustable: true,
            numerals: ['0', '30', '60', '90'],
          ),
        TimerMode.deskClock => const TimerModeConfig(
            label: 'Desk Clock',
            shortLabel: 'CLOCK',
            accent: Color(0xFFE5E5EA),
            tickCount: 60,
            majorTickEvery: 5,
            defaultSeconds: 0,
            minSeconds: 0,
            maxSeconds: 0,
            stepSeconds: 1,
            secondsPerTurn: 60,
            cycleDots: 0,
            dialAdjustable: false,
            numerals: [],
          ),
        TimerMode.game => const TimerModeConfig(
            label: 'Blind Stop',
            shortLabel: 'GAME',
            accent: Color(0xFFFFD60A),
            tickCount: 60,
            majorTickEvery: 5,
            defaultSeconds: 10,
            minSeconds: 1,
            maxSeconds: 60,
            stepSeconds: 1,
            secondsPerTurn: 60,
            cycleDots: 0,
            dialAdjustable: true,
            numerals: ['0', '15', '30', '45'],
          ),
      };

  static TimerMode fromName(String? name) => TimerMode.values.firstWhere(
        (m) => m.name == name,
        orElse: () => TimerMode.deepWork,
      );
}
