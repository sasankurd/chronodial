// Ambient audio for the Sleep Mixer.
//
// This file compiles and runs with NO audio packages and NO asset files: every
// method only tracks state. Follow the TODO(audio) comments to wire real
// playback with flutter_soloud (see README.md for the full steps).

// TODO(audio): uncomment after adding flutter_soloud to pubspec.yaml.
// import 'package:flutter_soloud/flutter_soloud.dart';

/// The built-in ambient layers.
enum AmbientLayer {
  brownNoise('Brown Noise', 'assets/audio/brown_noise.wav'),
  rain('Rain', 'assets/audio/rain.wav'),
  fan('Fan', 'assets/audio/fan.wav'),
  vinyl('Vinyl', 'assets/audio/vinyl.wav');

  const AmbientLayer(this.label, this.assetPath);

  final String label;

  /// Where the loop file is expected once you add it.
  final String assetPath;
}

/// Mixes up to four looping layers under one master fader.
///
/// The master fader is driven by the sleep timer so the mix fades out
/// smoothly over the final minutes.
class AmbientAudioService {
  final Map<AmbientLayer, double> _volumes = {
    AmbientLayer.brownNoise: 0.6,
    AmbientLayer.rain: 0.0,
    AmbientLayer.fan: 0.0,
    AmbientLayer.vinyl: 0.0,
  };

  double _master = 1.0;
  bool _playing = false;
  bool _ready = false;

  // TODO(audio): keep loaded sources and active handles.
  // final Map<AmbientLayer, AudioSource> _sources = {};
  // final Map<AmbientLayer, SoundHandle> _handles = {};

  bool get isPlaying => _playing;
  double get master => _master;
  double volumeOf(AmbientLayer layer) => _volumes[layer] ?? 0;

  /// Loads the audio engine and loop files. Safe to call when nothing is wired.
  Future<void> init() async {
    if (_ready) return;
    // TODO(audio):
    // await SoLoud.instance.init();
    // for (final layer in AmbientLayer.values) {
    //   _sources[layer] = await SoLoud.instance.loadAsset(layer.assetPath);
    // }
    _ready = true;
  }

  /// Starts (or resumes) every layer, looping, at its current mix level.
  Future<void> start() async {
    if (!_ready) await init();
    _playing = true;
    // TODO(audio):
    // for (final layer in AmbientLayer.values) {
    //   final existing = _handles[layer];
    //   if (existing != null) {
    //     SoLoud.instance.setPause(existing, false);
    //     continue;
    //   }
    //   final source = _sources[layer];
    //   if (source == null) continue;
    //   _handles[layer] = await SoLoud.instance.play(
    //     source,
    //     looping: true,
    //     volume: _effective(layer),
    //   );
    // }
  }

  Future<void> pause() async {
    _playing = false;
    // TODO(audio):
    // for (final h in _handles.values) {
    //   SoLoud.instance.setPause(h, true);
    // }
  }

  Future<void> stop() async {
    _playing = false;
    _master = 1.0;
    // TODO(audio):
    // for (final h in _handles.values) {
    //   await SoLoud.instance.stop(h);
    // }
    // _handles.clear();
  }

  void setLayerVolume(AmbientLayer layer, double volume) {
    _volumes[layer] = volume.clamp(0.0, 1.0).toDouble();
    _apply(layer);
  }

  /// 0..1 fader applied on top of every layer (driven by the fade-out timer).
  void setMaster(double value) {
    final next = value.clamp(0.0, 1.0).toDouble();
    if ((next - _master).abs() < 0.002) return;
    _master = next;
    for (final layer in AmbientLayer.values) {
      _apply(layer);
    }
  }

  void dispose() {
    stop();
    // TODO(audio):
    // for (final s in _sources.values) {
    //   SoLoud.instance.disposeSource(s);
    // }
    // SoLoud.instance.deinit();
  }

  double _effective(AmbientLayer layer) => (_volumes[layer] ?? 0) * _master;

  void _apply(AmbientLayer layer) {
    final volume = _effective(layer);
    // TODO(audio):
    // final h = _handles[layer];
    // if (h != null) SoLoud.instance.setVolume(h, volume);
    assert(volume >= 0 && volume <= 1);
  }
}
