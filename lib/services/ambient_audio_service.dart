import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// The built-in ambient layers (seamless 12-second loops in assets/audio).
enum AmbientLayer {
  brownNoise('Brown Noise', 'audio/brown_noise.wav'),
  rain('Rain', 'audio/rain.wav'),
  fan('Fan', 'audio/fan.wav'),
  vinyl('Vinyl', 'audio/vinyl.wav');

  const AmbientLayer(this.label, this.assetPath);

  final String label;

  /// Path under `assets/`.
  final String assetPath;
}

/// Mixes the four looping layers under one master fader. The sleep timer
/// drives the master fader so the mix fades out over the final minutes.
class AmbientAudioService {
  final Map<AmbientLayer, double> _volumes = {
    AmbientLayer.brownNoise: 0.6,
    AmbientLayer.rain: 0.0,
    AmbientLayer.fan: 0.0,
    AmbientLayer.vinyl: 0.0,
  };
  final Map<AmbientLayer, AudioPlayer> _players = {};

  double _master = 1.0;
  bool _playing = false;
  Future<void>? _init;

  bool get isPlaying => _playing;
  double get master => _master;
  double volumeOf(AmbientLayer layer) => _volumes[layer] ?? 0;

  /// Prepares one looping player per layer. Safe to call repeatedly.
  Future<void> init() => _init ??= _load();

  Future<void> _load() async {
    for (final layer in AmbientLayer.values) {
      final player = AudioPlayer();
      try {
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(0);
        await player.setSource(AssetSource(layer.assetPath));
      } on Object catch (e) {
        debugPrint('Could not load ${layer.assetPath}: $e');
      }
      _players[layer] = player;
    }
  }

  /// Starts (or resumes) the mix. Silent layers stay paused to save battery.
  Future<void> start() async {
    await init();
    _playing = true;
    for (final layer in AmbientLayer.values) {
      await _apply(layer);
    }
  }

  Future<void> pause() async {
    _playing = false;
    for (final p in _players.values) {
      await _safe(p.pause);
    }
  }

  Future<void> stop() async {
    _playing = false;
    _master = 1.0;
    for (final p in _players.values) {
      await _safe(p.stop);
    }
  }

  void setLayerVolume(AmbientLayer layer, double volume) {
    _volumes[layer] = volume.clamp(0.0, 1.0).toDouble();
    _apply(layer);
  }

  /// 0..1 fader applied on top of every layer (driven by the fade-out timer).
  void setMaster(double value) {
    final next = value.clamp(0.0, 1.0).toDouble();
    if ((next - _master).abs() < 0.005) return;
    _master = next;
    for (final layer in AmbientLayer.values) {
      _apply(layer);
    }
  }

  void dispose() {
    for (final p in _players.values) {
      _safe(p.dispose);
    }
    _players.clear();
  }

  Future<void> _apply(AmbientLayer layer) async {
    final player = _players[layer];
    if (player == null) return;
    final volume = (_volumes[layer] ?? 0) * _master;
    await _safe(() => player.setVolume(volume));
    if (!_playing) return;
    if (volume > 0 && player.state != PlayerState.playing) {
      await _safe(player.resume);
    } else if (volume == 0 && player.state == PlayerState.playing) {
      await _safe(player.pause);
    }
  }

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (e) {
      debugPrint('Ambient audio: $e');
    }
  }
}
