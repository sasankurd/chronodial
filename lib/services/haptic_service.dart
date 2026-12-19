import 'package:flutter/services.dart';

import 'sound_service.dart';

/// Gives every interaction its own physical signature: a vibration
/// (when [enabled]) plus a matching mechanical sound (when sounds are on).
abstract final class HapticService {
  /// User setting (Settings → Vibration).
  static bool enabled = true;

  /// One crisp click per dial detent.
  static void detent() {
    if (enabled) HapticFeedback.selectionClick();
    SoundService.play(Sfx.click);
  }

  /// Light acknowledgement for buttons and chips.
  static void tap() {
    if (enabled) HapticFeedback.lightImpact();
  }

  /// A heavier "clunk" when the instrument changes mode.
  static void modeSwitch() {
    if (enabled) HapticFeedback.mediumImpact();
    SoundService.play(Sfx.clunk);
  }

  /// 3-2-1 warning pulses; the final second hits hardest.
  static void countdown(int secondsLeft) {
    if (enabled) {
      if (secondsLeft <= 1) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.mediumImpact();
      }
    }
    SoundService.play(Sfx.tick);
  }

  /// Double knock on a WORK/REST phase change.
  static Future<void> phaseShift() async {
    SoundService.play(Sfx.clunk);
    if (!enabled) return;
    await HapticFeedback.heavyImpact();
    await Future<void>.delayed(const Duration(milliseconds: 90));
    await HapticFeedback.heavyImpact();
  }

  /// Triple knock and a chime when a session completes.
  static Future<void> completion() async {
    SoundService.play(Sfx.chime);
    if (!enabled) return;
    for (var i = 0; i < 3; i++) {
      await HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }

  /// Gentle cue, e.g. when the sleep timer ends.
  static void gentle() {
    if (enabled) HapticFeedback.lightImpact();
  }

  // Breathwork cues: soft tick on each phase so you can breathe eyes-closed.
  static void inhale() {
    if (enabled) HapticFeedback.lightImpact();
    SoundService.play(Sfx.tick);
  }

  static void hold() {
    if (enabled) HapticFeedback.selectionClick();
    SoundService.play(Sfx.click);
  }

  static void exhale() {
    if (enabled) HapticFeedback.mediumImpact();
    SoundService.play(Sfx.tick);
  }
}
