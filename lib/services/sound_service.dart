import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Short sound effects. Each has a small pool of pre-loaded players so
/// rapid triggers (fast dial spins) can overlap without cutting each other.
enum Sfx {
  click('audio/click.wav', 4, 0.45),
  clunk('audio/clunk.wav', 2, 0.7),
  tick('audio/tick.wav', 2, 0.55),
  chime('audio/chime.wav', 1, 0.8);

  const Sfx(this.asset, this.voices, this.volume);

  /// Path under `assets/`.
  final String asset;
  final int voices;
  final double volume;
}

/// Plays the mechanical sound effects. All failures are swallowed: a missing
/// audio device must never break the timer.
abstract final class SoundService {
  /// User setting (Settings → Sounds).
  static bool enabled = true;

  static final Map<Sfx, List<AudioPlayer>> _pools = {};
  static final Map<Sfx, int> _next = {};
  static Future<void>? _init;
  static bool _ready = false;
  static DateTime _lastClick = DateTime.fromMillisecondsSinceEpoch(0);

  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Loads every effect once. Safe to call repeatedly.
  static Future<void> init() => _init ??= _load();

  static Future<void> _load() async {
    try {
      // Mix with the user's music instead of pausing it.
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
    } on Object catch (e) {
      debugPrint('Audio context not set: $e');
    }
    for (final sfx in Sfx.values) {
      final pool = <AudioPlayer>[];
      for (var i = 0; i < sfx.voices; i++) {
        final player = AudioPlayer();
        try {
          if (_android) await player.setPlayerMode(PlayerMode.lowLatency);
          await player.setReleaseMode(ReleaseMode.stop);
          await player.setVolume(sfx.volume);
          await player.setSource(AssetSource(sfx.asset));
        } on Object catch (e) {
          debugPrint('Could not load ${sfx.asset}: $e');
        }
        pool.add(player);
      }
      _pools[sfx] = pool;
      _next[sfx] = 0;
    }
    _ready = true;
  }

  static void play(Sfx sfx) {
    if (!enabled) return;
    if (!_ready) {
      init();
      return;
    }
    if (sfx == Sfx.click) {
      // Cap clicks at ~35 per second so a fast spin stays crisp, not a buzz.
      final now = DateTime.now();
      if (now.difference(_lastClick).inMilliseconds < 28) return;
      _lastClick = now;
    }
    final pool = _pools[sfx];
    if (pool == null || pool.isEmpty) return;
    final i = _next[sfx] ?? 0;
    _next[sfx] = (i + 1) % pool.length;
    _restart(pool[i]);
  }

  static Future<void> _restart(AudioPlayer player) async {
    try {
      await player.stop();
      await player.resume();
    } on Object catch (e) {
      debugPrint('Sound failed: $e');
    }
  }
}
