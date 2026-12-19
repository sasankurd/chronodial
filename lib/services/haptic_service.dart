import 'package:flutter/services.dart';

/// Thin wrapper around [HapticFeedback] that gives every interaction its own
/// distinct physical signature.
///
/// Optional mechanical click audio: see the TODOs below and README.md.
abstract final class HapticService {
  /// Global switch, e.g. for a future settings toggle.
  static bool enabled = true;

  /// One crisp click per dial detent.
  static void detent() {
    if (!enabled) return;
    HapticFeedback.selectionClick();
    // TODO(audio): play a short mechanical tick, e.g.
    // SoLoud.instance.play(_clickSource, volume: 0.35);
  }

  /// Light acknowledgement for buttons and chips.
  static void tap() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
  }

  /// A heavier "clunk" when the instrument changes mode.
  static void modeSwitch() {
    if (!enabled) return;
    HapticFeedback.mediumImpact();
    // TODO(audio): play a heavier detent sound here.
  }

  /// 3-2-1 warning pulses; the final second hits hardest.
  static void countdown(int secondsLeft) {
    if (!enabled) return;
    if (secondsLeft <= 1) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.mediumImpact();
    }
  }

  /// Double knock on a WORK/REST phase change.
  static Future<void> phaseShift() async {
    if (!enabled) return;
    await HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(milliseconds: 90));
    await HapticFeedback.heavyImpact();
  }

  /// Triple knock when a session completes.
  static Future<void> completion() async {
    if (!enabled) return;
    for (var i = 0; i < 3; i++) {
      await HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
    // TODO(audio): play a soft chime here.
  }

  /// Gentle cue, e.g. when the sleep timer ends.
  static void gentle() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
  }

  // Breathwork cues.
  static void inhale() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
  }

  static void hold() {
    if (!enabled) return;
    HapticFeedback.selectionClick();
  }

  static void exhale() {
    if (!enabled) return;
    HapticFeedback.mediumImpact();
  }
}
