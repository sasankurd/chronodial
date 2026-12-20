import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../l10n/hijri_format.dart';
import '../l10n/l10n.dart';
import '../models/clock_face.dart';
import '../models/hardware_skin.dart';
import '../models/timer_mode.dart';
import '../services/ambient_audio_service.dart';
import '../services/haptic_service.dart';
import '../services/storage_service.dart';
import '../theme/chrono_theme.dart';
import '../widgets/dial_faces.dart';
import '../widgets/mode_selector_bar.dart';
import '../widgets/rotary_dial.dart';
import 'stats_screen.dart';
import 'settings_sheet.dart';

const List<String> kIntents = ['Code', 'Study', 'Read', 'Train', 'Write'];

const int _kDeepBreakSeconds = 5 * 60;
const int _kCyclesPerSet = 4;
const double _kFlowBreakRatio = 0.2;

enum FlowPhase { idle, flowing, paused, earned, breaking }

enum IntervalParam { work, rest, rounds }

enum GamePhase { ready, running, result }

enum IntervalPhase { work, rest }

enum BreathKind { inhale, holdFull, exhale, holdEmpty }

class BreathStep {
  const BreathStep(this.kind, this.seconds);

  final BreathKind kind;
  final int seconds;

  String get label => switch (kind) {
        BreathKind.inhale => L.t('inhale'),
        BreathKind.holdFull || BreathKind.holdEmpty => L.t('hold'),
        BreathKind.exhale => L.t('exhale'),
      };
}

enum BreathPreset {
  box('Box', '4-4-4-4', [
    BreathStep(BreathKind.inhale, 4),
    BreathStep(BreathKind.holdFull, 4),
    BreathStep(BreathKind.exhale, 4),
    BreathStep(BreathKind.holdEmpty, 4),
  ]),
  fourSevenEight('4-7-8', '4-7-8', [
    BreathStep(BreathKind.inhale, 4),
    BreathStep(BreathKind.holdFull, 7),
    BreathStep(BreathKind.exhale, 8),
  ]),
  resonant('Resonant', '5-5', [
    BreathStep(BreathKind.inhale, 5),
    BreathStep(BreathKind.exhale, 5),
  ]);

  const BreathPreset(this.label, this.pattern, this.steps);

  final String label;
  final String pattern;
  final List<BreathStep> steps;

  int get cycleSeconds => steps.fold(0, (sum, s) => sum + s.seconds);
}

/// Everything the dial needs to render one frame of the current mode.
class _DialView {
  const _DialView({
    required this.progress,
    required this.caption,
    required this.readout,
    required this.sub,
    this.interactive = false,
    this.value = 0,
    this.min = 0,
    this.max = 0,
    this.step = 1,
    this.perTurn = 60,
    this.ticks = 60,
    this.majorEvery = 5,
    this.numerals = const [],
    this.dots = 0,
    this.filled = 0,
    this.marker,
  });

  final double progress;
  final String caption;
  final String readout;
  final String sub;
  final bool interactive;
  final int value;
  final int min;
  final int max;
  final int step;
  final int perTurn;
  final int ticks;
  final int majorEvery;
  final List<String> numerals;
  final int dots;
  final int filled;
  final double? marker;
}

String formatClock(int totalSeconds) {
  final s = math.max(0, totalSeconds);
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = s % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.storage});

  final StorageService storage;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late TimerMode _mode;
  late HardwareSkin _skin;
  late int _intentIndex;

  late final Ticker _ticker;
  late final AnimationController _flash;
  final AmbientAudioService _audio = AmbientAudioService();

  // ---- Clock engine (wall-clock based so it survives backgrounding) ------
  bool _running = false;
  Duration _accumulated = Duration.zero;
  DateTime? _runStartedAt;
  int _lastWarnSecond = -1;

  // ---- Deep Work ---------------------------------------------------------
  int _focusSeconds = TimerMode.deepWork.config.defaultSeconds;
  bool _isBreak = false;
  int _cycle = 0;

  // ---- Flowtime ----------------------------------------------------------
  FlowPhase _flowPhase = FlowPhase.idle;
  Duration _earnedBreak = Duration.zero;

  // ---- Interval ----------------------------------------------------------
  int _work = 40;
  int _rest = 20;
  int _rounds = 8;
  IntervalParam _param = IntervalParam.work;
  int _round = 1;
  IntervalPhase _intervalPhase = IntervalPhase.work;

  // ---- Breathwork --------------------------------------------------------
  BreathPreset _breathPreset = BreathPreset.box;
  int _lastBreathIndex = -1;

  // ---- Sleep Mixer -------------------------------------------------------
  int _sleepSeconds = TimerMode.sleepMixer.config.defaultSeconds;

  // ---- Desk Clock --------------------------------------------------------
  bool _clockDim = false;
  ClockFace _clockFace = ClockFace.classic;

  // ---- Blind Stop game ---------------------------------------------------
  int _gameTarget = 10;
  GameDifficulty _gameDifficulty = GameDifficulty.hidden;
  GamePhase _gamePhase = GamePhase.ready;
  double _gameResult = 0;
  bool _gameNewBest = false;
  int? _gameBestMs;

  Duration get _elapsed {
    final started = _runStartedAt;
    if (started == null) return _accumulated;
    return _accumulated + DateTime.now().difference(started);
  }

  double get _elapsedSeconds => _elapsed.inMicroseconds / 1e6;

  bool get _clockIdle => !_running && _accumulated == Duration.zero;

  int get _deepTargetSeconds => _isBreak ? _kDeepBreakSeconds : _focusSeconds;

  @override
  void initState() {
    super.initState();
    _mode = TimerModeX.fromName(widget.storage.lastMode);
    _skin = HardwareSkinX.fromName(widget.storage.lastSkin);
    _intentIndex = widget.storage.lastIntent.clamp(0, kIntents.length - 1).toInt();
    _clockFace = ClockFace.fromName(widget.storage.clockFace);
    _gameDifficulty = GameDifficulty.fromName(widget.storage.gameDifficulty);
    _gameTarget = widget.storage.gameTarget.clamp(1, 60).toInt();
    _gameBestMs = widget.storage.gameBestErrorMs;

    _ticker = createTicker(_onTick);
    _flash = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _audio.init();

    if (_mode == TimerMode.deskClock) _setWakelock(true);
    _syncTicker();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _flash.dispose();
    _audio.dispose();
    _setWakelock(false);
    super.dispose();
  }

  // =========================================================================
  // Engine
  // =========================================================================

  void _onTick(Duration _) {
    if (_running) _advance();
    if (mounted) setState(() {});
  }

  /// Runs the ticker only when something on screen is moving.
  void _syncTicker() {
    final needs = _running || _mode == TimerMode.deskClock;
    if (needs && !_ticker.isActive) {
      _ticker.start();
    } else if (!needs && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _start() {
    _runStartedAt = DateTime.now();
    _running = true;
    if (_mode == TimerMode.sleepMixer) _audio.start();
    HapticService.tap();
    _syncTicker();
  }

  void _pause() {
    _accumulated = _elapsed;
    _runStartedAt = null;
    _running = false;
    if (_mode == TimerMode.sleepMixer) _audio.pause();
    HapticService.tap();
    _syncTicker();
  }

  /// Starts a fresh phase while staying in the running state.
  void _restartPhase() {
    _accumulated = Duration.zero;
    _runStartedAt = DateTime.now();
    _lastWarnSecond = -1;
  }

  void _clearClock() {
    _running = false;
    _accumulated = Duration.zero;
    _runStartedAt = null;
    _lastWarnSecond = -1;
  }

  /// 3-2-1 haptic pulses ahead of any countdown boundary.
  void _warn(double remaining) {
    final s = remaining.ceil();
    if (s >= 1 && s <= 3 && s != _lastWarnSecond) {
      _lastWarnSecond = s;
      HapticService.countdown(s);
    }
  }

  void _flashRing() => _flash.reverse(from: 1);

  void _advance() {
    final e = _elapsedSeconds;
    switch (_mode) {
      case TimerMode.deepWork:
        {
          final remaining = _deepTargetSeconds - e;
          _warn(remaining);
          if (remaining <= 0) _completeDeepPhase();
        }
      case TimerMode.flowtime:
        {
          if (_flowPhase == FlowPhase.breaking) {
            final remaining = _earnedBreak.inSeconds - e;
            _warn(remaining);
            if (remaining <= 0) {
              HapticService.completion();
              _flashRing();
              _resetSession(log: false);
            }
          }
        }
      case TimerMode.interval:
        {
          final target = _intervalPhase == IntervalPhase.work ? _work : _rest;
          final remaining = target - e;
          _warn(remaining);
          if (remaining <= 0) _advanceInterval();
        }
      case TimerMode.breathwork:
        {
          final b = _breathState();
          if (b.index != _lastBreathIndex) {
            _lastBreathIndex = b.index;
            switch (_breathPreset.steps[b.index].kind) {
              case BreathKind.inhale:
                HapticService.inhale();
              case BreathKind.exhale:
                HapticService.exhale();
              case BreathKind.holdFull:
              case BreathKind.holdEmpty:
                HapticService.hold();
            }
          }
        }
      case TimerMode.sleepMixer:
        {
          final remaining = _sleepSeconds - e;
          // Fade the master fader over the final 10 minutes (or whole timer).
          final fadeWindow = math.min(600, _sleepSeconds).toDouble();
          _audio.setMaster((remaining / fadeWindow).clamp(0.0, 1.0).toDouble());
          if (remaining <= 0) {
            HapticService.gentle();
            _resetSession(log: false);
          }
        }
      case TimerMode.deskClock:
        break;
      case TimerMode.game:
        // Auto-stop if the player waits far past the target.
        if (e > _gameTarget * 2 + 10) _finishGame();
    }
    _syncTicker();
  }

  void _finishGame() {
    final result = _elapsedSeconds;
    _clearClock();
    _gameResult = result;
    _gamePhase = GamePhase.result;
    final errorMs = ((result - _gameTarget).abs() * 1000).round();
    if (errorMs <= 50) {
      HapticService.completion();
    } else {
      HapticService.modeSwitch();
    }
    _flashRing();
    _syncTicker();
    widget.storage.recordGame(errorMs).then((isBest) {
      if (!mounted) return;
      setState(() {
        _gameNewBest = isBest;
        _gameBestMs = widget.storage.gameBestErrorMs;
      });
    });
  }

  void _completeDeepPhase() {
    HapticService.completion();
    _flashRing();
    if (!_isBreak) {
      _logFocus(_focusSeconds);
      _cycle = (_cycle % _kCyclesPerSet) + 1;
      _isBreak = true;
      _restartPhase(); // auto-transition into the 5-minute break
    } else {
      _isBreak = false;
      if (_cycle >= _kCyclesPerSet) _cycle = 0;
      _clearClock();
    }
  }

  void _advanceInterval() {
    if (_intervalPhase == IntervalPhase.work) {
      if (_round >= _rounds) {
        HapticService.completion();
        _flashRing();
        _resetSession(log: false);
        return;
      }
      _intervalPhase = IntervalPhase.rest;
    } else {
      _round++;
      _intervalPhase = IntervalPhase.work;
    }
    _restartPhase();
    HapticService.phaseShift();
    _flashRing();
  }

  ({int index, double phaseProgress, int cycle, double secondsLeft}) _breathState() {
    final steps = _breathPreset.steps;
    final total = _breathPreset.cycleSeconds;
    final t = _elapsedSeconds;
    final cycle = t ~/ total;
    var within = t - cycle * total;
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i].seconds;
      if (within < s) {
        return (index: i, phaseProgress: within / s, cycle: cycle, secondsLeft: s - within);
      }
      within -= s;
    }
    return (
      index: 0,
      phaseProgress: 0.0,
      cycle: cycle + 1,
      secondsLeft: steps.first.seconds.toDouble(),
    );
  }

  double _orbExpansion(BreathKind kind, double p) {
    final eased = Curves.easeInOutSine.transform(p.clamp(0.0, 1.0).toDouble());
    return switch (kind) {
      BreathKind.inhale => eased,
      BreathKind.holdFull => 1.0,
      BreathKind.exhale => 1.0 - eased,
      BreathKind.holdEmpty => 0.0,
    };
  }

  void _logFocus(int seconds) {
    if (seconds <= 0) return;
    widget.storage.recordFocus(seconds, kIntents[_intentIndex]);
  }

  /// Clears the running session. Focus time of at least a minute is banked.
  void _resetSession({bool log = true}) {
    final elapsed = _elapsed.inSeconds;
    if (log && elapsed >= 60) {
      final deepFocus = _mode == TimerMode.deepWork && !_isBreak;
      final flowing = _mode == TimerMode.flowtime &&
          (_flowPhase == FlowPhase.flowing || _flowPhase == FlowPhase.paused);
      if (deepFocus || flowing) _logFocus(elapsed);
    }
    if (_mode == TimerMode.sleepMixer) _audio.stop();
    _clearClock();
    _isBreak = false;
    _flowPhase = FlowPhase.idle;
    _earnedBreak = Duration.zero;
    _round = 1;
    _intervalPhase = IntervalPhase.work;
    _lastBreathIndex = -1;
    _gamePhase = GamePhase.ready;
    _gameNewBest = false;
  }

  Future<void> _setWakelock(bool on) async {
    try {
      if (on) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } on Object catch (e) {
      debugPrint('Wakelock unavailable: $e');
    }
  }

  // =========================================================================
  // Intents (user actions)
  // =========================================================================

  void _selectMode(TimerMode next) {
    if (next == _mode) return;
    _resetSession();
    if (_mode == TimerMode.deskClock) _setWakelock(false);
    setState(() => _mode = next);
    if (next == TimerMode.deskClock) _setWakelock(true);
    HapticService.modeSwitch();
    widget.storage.setLastMode(next.name);
    _syncTicker();
  }

  void _cycleSkin() {
    setState(() => _skin = _skin.next);
    HapticService.tap();
    widget.storage.setLastSkin(_skin.name);
  }

  void _cycleIntent() {
    setState(() => _intentIndex = (_intentIndex + 1) % kIntents.length);
    HapticService.tap();
    widget.storage.setLastIntent(_intentIndex);
  }

  void _onPrimary() {
    switch (_mode) {
      case TimerMode.flowtime:
        switch (_flowPhase) {
          case FlowPhase.idle:
          case FlowPhase.paused:
            _flowPhase = FlowPhase.flowing;
            _start();
          case FlowPhase.flowing:
            _flowPhase = FlowPhase.paused;
            _pause();
          case FlowPhase.earned:
            _startFlowBreak();
          case FlowPhase.breaking:
            if (_running) {
              _pause();
            } else {
              _start();
            }
        }
      case TimerMode.deskClock:
        _clockDim = !_clockDim;
        HapticService.tap();
      case TimerMode.game:
        if (_gamePhase == GamePhase.running) {
          _finishGame();
        } else {
          _gamePhase = GamePhase.running;
          _gameNewBest = false;
          _clearClock();
          _start();
        }
      case TimerMode.breathwork:
        if (_running) {
          _pause();
        } else {
          _lastBreathIndex = -1;
          _start();
        }
      case TimerMode.deepWork:
      case TimerMode.interval:
      case TimerMode.sleepMixer:
        if (_running) {
          _pause();
        } else {
          _start();
        }
    }
    setState(() {});
  }

  bool get _canReset =>
      !_clockIdle ||
      _isBreak ||
      _flowPhase != FlowPhase.idle ||
      _round > 1 ||
      _gamePhase != GamePhase.ready ||
      (_mode == TimerMode.deepWork && _cycle > 0);

  void _onReset() {
    // A second reset on an idle Deep Work dial clears the cycle dots.
    if (_mode == TimerMode.deepWork && _clockIdle && !_isBreak) _cycle = 0;
    _resetSession();
    HapticService.tap();
    _syncTicker();
    setState(() {});
  }

  void _stopFlow() {
    final elapsed = _elapsed.inSeconds;
    if (elapsed >= 60) _logFocus(elapsed);
    _clearClock();
    final earned = (elapsed * _kFlowBreakRatio).round();
    if (earned <= 0) {
      _flowPhase = FlowPhase.idle;
    } else {
      _earnedBreak = Duration(seconds: earned);
      _flowPhase = FlowPhase.earned;
      _flashRing();
    }
    HapticService.tap();
    _syncTicker();
    setState(() {});
  }

  void _startFlowBreak() {
    _flowPhase = FlowPhase.breaking;
    _clearClock();
    _start();
    setState(() {});
  }

  void _skipBreak() {
    _isBreak = false;
    if (_cycle >= _kCyclesPerSet) _cycle = 0;
    _clearClock();
    HapticService.tap();
    _syncTicker();
    setState(() {});
  }

  void _openSettings(Color accent) {
    HapticService.tap();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) => SettingsSheet(
        storage: widget.storage,
        accent: accent,
        onChanged: () {
          if (mounted) setState(() {});
        },
      ),
    );
  }

  void _setClockFace(ClockFace face) {
    if (face == _clockFace) return;
    setState(() => _clockFace = face);
    widget.storage.setClockFace(face.name);
    HapticService.tap();
  }

  void _openStats() {
    HapticService.tap();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (_) => StatsScreen(
        storage: widget.storage,
        accent: TimerMode.deepWork.config.accent,
      ),
    );
  }

  // =========================================================================
  // View model per mode
  // =========================================================================

  _DialView _dialView() {
    final cfg = _mode.config;
    final e = _elapsedSeconds;
    switch (_mode) {
      case TimerMode.deepWork:
        {
          final idle = _clockIdle && !_isBreak;
          final remaining = idle
              ? _focusSeconds.toDouble()
              : math.max(0.0, _deepTargetSeconds - e);
          return _DialView(
            progress: _isBreak ? remaining / _kDeepBreakSeconds : remaining / cfg.secondsPerTurn,
            caption: _isBreak ? L.t('break') : (idle || _running ? L.t('focus') : L.t('paused')),
            readout: formatClock(remaining.ceil()),
            sub: _isBreak
                ? L.t('recharge')
                : L.t('cycleOf', {'n': math.min(_cycle + 1, _kCyclesPerSet), 'total': _kCyclesPerSet}),
            interactive: idle,
            value: _focusSeconds,
            min: cfg.minSeconds,
            max: cfg.maxSeconds,
            step: cfg.stepSeconds,
            perTurn: cfg.secondsPerTurn,
            ticks: cfg.tickCount,
            majorEvery: cfg.majorTickEvery,
            numerals: cfg.numerals,
            dots: cfg.cycleDots,
            filled: _cycle,
          );
        }
      case TimerMode.flowtime:
        {
          final base = _DialView(
            progress: 0,
            caption: L.t('flow'),
            readout: '00:00',
            sub: L.t('tapToBegin'),
            ticks: cfg.tickCount,
            majorEvery: cfg.majorTickEvery,
            numerals: cfg.numerals,
          );
          return switch (_flowPhase) {
            FlowPhase.idle => base,
            FlowPhase.flowing || FlowPhase.paused => _DialView(
                progress: (e % 60) / 60,
                caption: _flowPhase == FlowPhase.flowing ? L.t('inFlow') : L.t('paused'),
                readout: formatClock(e.floor()),
                sub: L.t('breakPlus', {'t': formatClock((e * _kFlowBreakRatio).round())}),
                ticks: cfg.tickCount,
                majorEvery: cfg.majorTickEvery,
                numerals: cfg.numerals,
              ),
            FlowPhase.earned => _DialView(
                progress: 1,
                caption: L.t('earnedBreak'),
                readout: formatClock(_earnedBreak.inSeconds),
                sub: L.t('flowShare'),
                ticks: cfg.tickCount,
                majorEvery: cfg.majorTickEvery,
                numerals: cfg.numerals,
              ),
            FlowPhase.breaking => () {
                final total = math.max(1, _earnedBreak.inSeconds);
                final remaining = math.max(0.0, total - e);
                return _DialView(
                  progress: remaining / total,
                  caption: _running ? L.t('break') : L.t('paused'),
                  readout: formatClock(remaining.ceil()),
                  sub: L.t('recharge'),
                  ticks: cfg.tickCount,
                  majorEvery: cfg.majorTickEvery,
                  numerals: cfg.numerals,
                );
              }(),
          };
        }
      case TimerMode.interval:
        {
          final idle = _clockIdle && _round == 1 && _intervalPhase == IntervalPhase.work;
          final rounds = _param == IntervalParam.rounds;
          final dots = math.min(_rounds, 12);
          final filled = idle ? 0 : ((_round - 1) * dots / _rounds).floor();
          final ticks = rounds ? 20 : cfg.tickCount;
          final numerals = rounds ? const ['0', '5', '10', '15'] : cfg.numerals;
          if (idle) {
            final value = switch (_param) {
              IntervalParam.work => _work,
              IntervalParam.rest => _rest,
              IntervalParam.rounds => _rounds,
            };
            final perTurn = rounds ? 20 : cfg.secondsPerTurn;
            final total = _rounds * _work + (_rounds - 1) * _rest;
            return _DialView(
              progress: value / perTurn,
              caption: switch (_param) {
                IntervalParam.work => L.t('setWork'),
                IntervalParam.rest => L.t('setRest'),
                IntervalParam.rounds => L.t('setRounds'),
              },
              readout: rounds ? _rounds.toString().padLeft(2, '0') : formatClock(value),
              sub: L.t('total', {'t': formatClock(total)}),
              interactive: true,
              value: value,
              min: rounds ? 1 : cfg.minSeconds,
              max: rounds ? 30 : cfg.maxSeconds,
              step: rounds ? 1 : cfg.stepSeconds,
              perTurn: perTurn,
              ticks: ticks,
              majorEvery: 5,
              numerals: numerals,
              dots: dots,
              filled: 0,
            );
          }
          final target = _intervalPhase == IntervalPhase.work ? _work : _rest;
          final remaining = math.max(0.0, target - e);
          return _DialView(
            progress: remaining / target,
            caption: !_running
                ? L.t('paused')
                : (_intervalPhase == IntervalPhase.work ? L.t('work') : L.t('rest')),
            readout: formatClock(remaining.ceil()),
            sub: L.t('roundOf', {'n': _round, 'total': _rounds}),
            ticks: cfg.tickCount,
            majorEvery: cfg.majorTickEvery,
            numerals: cfg.numerals,
            dots: dots,
            filled: filled,
          );
        }
      case TimerMode.sleepMixer:
        {
          final idle = _clockIdle;
          final remaining = idle ? _sleepSeconds.toDouble() : math.max(0.0, _sleepSeconds - e);
          return _DialView(
            progress: remaining / cfg.secondsPerTurn,
            caption: idle ? L.t('fadeOut') : (_running ? L.t('drifting') : L.t('paused')),
            readout: formatClock(remaining.ceil()),
            sub: idle
                ? L.t('minTimer', {'n': _sleepSeconds ~/ 60})
                : L.t('volume', {'n': (_audio.master * 100).round()}),
            interactive: idle,
            value: _sleepSeconds,
            min: cfg.minSeconds,
            max: cfg.maxSeconds,
            step: cfg.stepSeconds,
            perTurn: cfg.secondsPerTurn,
            ticks: cfg.tickCount,
            majorEvery: cfg.majorTickEvery,
            numerals: cfg.numerals,
          );
        }
      case TimerMode.game:
        {
          final target = _gameTarget;
          final perTurn = cfg.secondsPerTurn;
          final best = _gameBestMs;
          final bestText =
              best == null ? L.t('noBest') : L.t('best', {'t': (best / 1000).toStringAsFixed(2)});
          String secs(double v) => v.toStringAsFixed(2).padLeft(5, '0');
          switch (_gamePhase) {
            case GamePhase.ready:
              return _DialView(
                progress: target / perTurn,
                caption: L.t('target'),
                readout: secs(target.toDouble()),
                sub: bestText,
                interactive: true,
                value: target,
                min: cfg.minSeconds,
                max: cfg.maxSeconds,
                step: cfg.stepSeconds,
                perTurn: perTurn,
                ticks: cfg.tickCount,
                majorEvery: cfg.majorTickEvery,
                numerals: cfg.numerals,
              );
            case GamePhase.running:
              {
                final visible = e < _gameDifficulty.visibleSeconds;
                final blind = _gameDifficulty == GameDifficulty.blind;
                return _DialView(
                  progress: visible ? e / perTurn : 0,
                  caption: L.t('stopAt', {'t': secs(target.toDouble())}),
                  readout: visible ? secs(e) : '??.??',
                  sub: switch (_gameDifficulty) {
                    GameDifficulty.glimpse => visible ? L.t('feelPace') : L.t('nowHidden'),
                    GameDifficulty.hidden => L.t('running'),
                    GameDifficulty.blind => L.t('trustGut'),
                  },
                  ticks: cfg.tickCount,
                  majorEvery: cfg.majorTickEvery,
                  numerals: cfg.numerals,
                  marker: blind ? null : target / perTurn,
                );
              }
            case GamePhase.result:
              {
                final diff = _gameResult - target;
                final err = diff.abs();
                final rating = L.t(err <= 0.05
                    ? 'perfect'
                    : err <= 0.15
                        ? 'great'
                        : err <= 0.4
                            ? 'good'
                            : err <= 1.0
                                ? 'close'
                                : 'miss');
                final sign = diff >= 0 ? '+' : '-';
                return _DialView(
                  progress: _gameResult / perTurn,
                  caption: _gameNewBest ? '$rating · ${L.t('newBest')}' : rating,
                  readout: secs(_gameResult),
                  sub: '$sign${err.toStringAsFixed(2)}s  ·  $bestText',
                  ticks: cfg.tickCount,
                  majorEvery: cfg.majorTickEvery,
                  numerals: cfg.numerals,
                  marker: target / perTurn,
                );
              }
          }
        }
      case TimerMode.breathwork:
      case TimerMode.deskClock:
        return const _DialView(progress: 0, caption: '', readout: '', sub: '');
    }
  }

  void _onDialChanged(int value) {
    setState(() {
      switch (_mode) {
        case TimerMode.deepWork:
          _focusSeconds = value;
        case TimerMode.sleepMixer:
          _sleepSeconds = value;
        case TimerMode.interval:
          switch (_param) {
            case IntervalParam.work:
              _work = value;
            case IntervalParam.rest:
              _rest = value;
            case IntervalParam.rounds:
              _rounds = value;
          }
        case TimerMode.game:
          _gameTarget = value;
          widget.storage.setGameTarget(value);
        case TimerMode.flowtime:
        case TimerMode.breathwork:
        case TimerMode.deskClock:
          break;
      }
    });
  }

  // =========================================================================
  // Build
  // =========================================================================

  @override
  Widget build(BuildContext context) {
    final cfg = _mode.config;
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: cfg.accent),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, color, _) {
        final accent = ChronoColors.accent(color ?? cfg.accent);
        final light = ChronoColors.palette.isLight;
        final overlay = (light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light).copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: ChronoColors.background,
        );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlay,
          child: Scaffold(
          backgroundColor: ChronoColors.background,
          // Rebuild every descendant when the theme changes; timer state
          // lives in this State object, above the key, so it survives.
          body: KeyedSubtree(
            key: ValueKey('${ChronoColors.theme.name}-${L.language.name}'),
            child: SafeArea(
            child: _burnInShift(
              Column(
                children: [
                  _Header(
                    modeLabel: L.t('mode.${_mode.name}'),
                    skinName: _skin.style.shortName,
                    accent: accent,
                    onSkin: _cycleSkin,
                    onSettings: () => _openSettings(accent),
                    onStats: _openStats,
                  ),
                  const SizedBox(height: 10),
                  _IntentChip(
                    label: L.t('intent.${kIntents[_intentIndex].toLowerCase()}'),
                    accent: accent,
                    onTap: _cycleIntent,
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final size = math
                            .min(constraints.maxWidth * 0.88, constraints.maxHeight - 16)
                            .clamp(160.0, 520.0)
                            .toDouble();
                        return Center(
                          child: SizedBox.square(
                            dimension: size,
                            child: _buildFace(accent, size),
                          ),
                        );
                      },
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _buildModeControls(accent),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildTransport(accent),
                  const SizedBox(height: 18),
                  ModeSelectorBar(
                    selected: _mode,
                    accent: accent,
                    onSelected: _selectMode,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          ),
          ),
        );
      },
    );
  }

  /// Desk Clock nudges the layout a few pixels each minute to avoid burn-in.
  Widget _burnInShift(Widget child) {
    if (_mode != TimerMode.deskClock) return child;
    final m = DateTime.now().minute;
    final dx = ((m % 5) - 2) * 1.5;
    final dy = (((m ~/ 5) % 5) - 2) * 1.5;
    return Transform.translate(offset: Offset(dx, dy), child: child);
  }

  Widget _buildFace(Color accent, double size) {
    final style = _skin.style;
    switch (_mode) {
      case TimerMode.breathwork:
        {
          final active = !_clockIdle;
          final b = _breathState();
          final step = _breathPreset.steps[b.index];
          final expansion = active ? _orbExpansion(step.kind, b.phaseProgress) : 0.35;
          return AnimatedBuilder(
            animation: _flash,
            builder: (context, _) => RepaintBoundary(
              child: CustomPaint(
                painter: BreathOrbPainter(
                  style: style,
                  accent: accent,
                  expansion: expansion,
                  spin: _elapsedSeconds * 0.12,
                  flash: _flash.value,
                ),
                child: Center(
                  child: _BreathReadout(
                    size: size,
                    accent: accent,
                    label: active ? step.label : L.t('ready'),
                    seconds: active ? b.secondsLeft.ceil().toString() : _breathPreset.pattern,
                    sub: active
                        ? (_running ? L.t('cycleN', {'n': b.cycle + 1}) : L.t('paused'))
                        : L.t('preset.${_breathPreset.name}'),
                  ),
                ),
              ),
            ),
          );
        }
      case TimerMode.deskClock:
        {
          final now = DateTime.now();
          final Widget face = switch (_clockFace) {
            ClockFace.classic => CustomPaint(
                painter: AnalogClockPainter(time: now, style: style, accent: accent),
              ),
            ClockFace.oldMoney => CustomPaint(painter: OldMoneyClockPainter(time: now)),
            ClockFace.digital => CustomPaint(
                painter: DigitalClockPainter(time: now, accent: accent),
                child: Center(
                  child: SizedBox(
                    width: size * 0.56,
                    child: FittedBox(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FlipClockReadout(
                            time: now,
                            accent: accent,
                            use24h: MediaQuery.alwaysUse24HourFormatOf(context),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            now.second.toString().padLeft(2, '0'),
                            style: ChronoType.readout.copyWith(
                              fontSize: 24,
                              color: accent,
                              letterSpacing: ChronoType.track(0),
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          };
          return AnimatedOpacity(
            opacity: _clockDim ? 0.38 : 0.9,
            duration: const Duration(milliseconds: 600),
            child: RepaintBoundary(child: face),
          );
        }
      case TimerMode.deepWork:
      case TimerMode.flowtime:
      case TimerMode.interval:
      case TimerMode.sleepMixer:
      case TimerMode.game:
        {
          final v = _dialView();
          return AnimatedBuilder(
            animation: _flash,
            builder: (context, _) => RotaryDial(
              skin: _skin,
              accent: accent,
              tickCount: v.ticks,
              majorTickEvery: v.majorEvery,
              progress: v.progress,
              value: v.value,
              minValue: v.min,
              maxValue: v.max,
              step: v.step,
              unitsPerTurn: v.perTurn,
              onChanged: v.interactive ? _onDialChanged : null,
              onDetent: HapticService.detent,
              cycleDots: v.dots,
              cycleFilled: v.filled,
              flash: _flash.value,
              numerals: v.numerals,
              marker: v.marker,
              semanticLabel: '${_mode.config.label} dial',
              semanticValue: v.readout,
              valueFormatter: _mode == TimerMode.game
                  ? (value) => '$value seconds'
                  : _mode == TimerMode.interval && _param == IntervalParam.rounds
                      ? (value) => '$value rounds'
                      : formatClock,
              child: _DialReadout(
                size: size,
                accent: accent,
                caption: v.caption,
                readout: v.readout,
                sub: v.sub,
              ),
            ),
          );
        }
    }
  }

  Widget _buildModeControls(Color accent) {
    switch (_mode) {
      case TimerMode.deepWork:
        return _CaptionLine(
          text: L.t('deepCaption', {'n': _focusSeconds ~/ 60, 'c': _cycle}),
        );
      case TimerMode.flowtime:
        if (_flowPhase == FlowPhase.earned) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                L.t('breakTime', {'t': formatClock(_earnedBreak.inSeconds)}),
                style: ChronoType.caption.copyWith(color: ChronoColors.textPrimary),
              ),
              const SizedBox(width: 14),
              _Pill(
                label: L.t('startBreak'),
                accent: accent,
                selected: true,
                onTap: _startFlowBreak,
              ),
            ],
          );
        }
        return _CaptionLine(text: L.t('flowCaption'));
      case TimerMode.interval:
        {
          final locked = !(_clockIdle && _round == 1 && _intervalPhase == IntervalPhase.work);
          void select(IntervalParam p) {
            if (locked) return;
            setState(() => _param = p);
            HapticService.tap();
          }

          return Opacity(
            opacity: locked ? 0.5 : 1.0,
            child: Row(
              children: [
                Expanded(
                  child: _Pill(
                    label: L.t('work'),
                    value: '${_work}s',
                    accent: accent,
                    selected: _param == IntervalParam.work,
                    onTap: () => select(IntervalParam.work),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Pill(
                    label: L.t('rest'),
                    value: '${_rest}s',
                    accent: accent,
                    selected: _param == IntervalParam.rest,
                    onTap: () => select(IntervalParam.rest),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Pill(
                    label: L.t('rounds'),
                    value: '$_rounds',
                    accent: accent,
                    selected: _param == IntervalParam.rounds,
                    onTap: () => select(IntervalParam.rounds),
                  ),
                ),
              ],
            ),
          );
        }
      case TimerMode.breathwork:
        return Row(
          children: [
            for (final preset in BreathPreset.values) ...[
              if (preset != BreathPreset.values.first) const SizedBox(width: 8),
              Expanded(
                child: _Pill(
                  label: L.t('preset.${preset.name}'),
                  value: preset.label == preset.pattern ? null : preset.pattern,
                  accent: accent,
                  selected: _breathPreset == preset,
                  onTap: () {
                    if (_breathPreset == preset) return;
                    _resetSession(log: false);
                    _syncTicker();
                    setState(() => _breathPreset = preset);
                    HapticService.tap();
                  },
                ),
              ),
            ],
          ],
        );
      case TimerMode.sleepMixer:
        return Column(
          children: [
            for (final layer in AmbientLayer.values)
              _MixerSlider(
                label: L.t('layer.${layer.name}'),
                value: _audio.volumeOf(layer),
                accent: accent,
                onChanged: (v) => setState(() => _audio.setLayerVolume(layer, v)),
              ),
          ],
        );
      case TimerMode.deskClock:
        {
          final now = DateTime.now();
          final days = L.list('weekdays');
          final months = L.list('months');
          return Column(
            children: [
              Row(
                children: [
                  for (final f in ClockFace.values) ...[
                    if (f != ClockFace.values.first) const SizedBox(width: 8),
                    Expanded(
                      child: _Pill(
                        label: L.t('face.${f.name}'),
                        accent: accent,
                        selected: _clockFace == f,
                        onTap: () => _setClockFace(f),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              AnimatedOpacity(
                opacity: _clockDim ? 0.4 : 0.9,
                duration: const Duration(milliseconds: 600),
                child: Text(
                  widget.storage.calendar == 'hijri'
                      ? '${days[now.weekday - 1]}  ${hijriDate(now)}'
                      : '${days[now.weekday - 1]}  ${now.day}  ${months[now.month - 1]}',
                  style: ChronoType.caption,
                ),
              ),
            ],
          );
        }
      case TimerMode.game:
        {
          final locked = _gamePhase == GamePhase.running;
          return Opacity(
            opacity: locked ? 0.5 : 1.0,
            child: Column(
              children: [
                Row(
                  children: [
                    for (final d in GameDifficulty.values) ...[
                      if (d != GameDifficulty.values.first) const SizedBox(width: 8),
                      Expanded(
                        child: _Pill(
                          label: L.t('diff.${d.name}'),
                          accent: accent,
                          selected: _gameDifficulty == d,
                          onTap: () {
                            if (locked || _gameDifficulty == d) return;
                            setState(() => _gameDifficulty = d);
                            widget.storage.setGameDifficulty(d.name);
                            HapticService.tap();
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  L.t('gameHint'),
                  textAlign: TextAlign.center,
                  style: ChronoType.caption.copyWith(fontSize: 9.5, letterSpacing: ChronoType.track(0.8)),
                ),
              ],
            ),
          );
        }
    }
  }

  Widget _buildTransport(Color accent) {
    if (_mode == TimerMode.deskClock) {
      return _RoundButton(
        icon: _clockDim ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        semanticLabel: _clockDim ? 'Brighten clock' : 'Dim clock',
        accent: accent,
        onTap: _onPrimary,
      );
    }

    final IconData primaryIcon;
    final String primaryLabel;
    if (_mode == TimerMode.game) {
      final running = _gamePhase == GamePhase.running;
      primaryIcon = running ? Icons.stop_rounded : Icons.play_arrow_rounded;
      primaryLabel = running
          ? 'Stop now'
          : (_gamePhase == GamePhase.result ? 'Play again' : 'Start round');
    } else if (_mode == TimerMode.flowtime && _flowPhase == FlowPhase.earned) {
      primaryIcon = Icons.coffee_rounded;
      primaryLabel = 'Start break';
    } else if (_running) {
      primaryIcon = Icons.pause_rounded;
      primaryLabel = 'Pause';
    } else {
      primaryIcon = Icons.play_arrow_rounded;
      primaryLabel = 'Start';
    }

    Widget? right;
    if (_mode == TimerMode.flowtime &&
        (_flowPhase == FlowPhase.flowing || _flowPhase == FlowPhase.paused)) {
      right = _RoundButton(
        icon: Icons.stop_rounded,
        semanticLabel: 'Stop and earn break',
        accent: accent,
        onTap: _stopFlow,
      );
    } else if (_mode == TimerMode.deepWork && _isBreak) {
      right = _RoundButton(
        icon: Icons.skip_next_rounded,
        semanticLabel: 'Skip break',
        accent: accent,
        onTap: _skipBreak,
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _RoundButton(
          icon: Icons.replay_rounded,
          semanticLabel: 'Reset',
          accent: accent,
          onTap: _canReset ? _onReset : null,
        ),
        const SizedBox(width: 28),
        _PrimaryButton(
          icon: primaryIcon,
          semanticLabel: primaryLabel,
          accent: accent,
          glowing: _running,
          onTap: _onPrimary,
        ),
        const SizedBox(width: 28),
        right ?? const SizedBox(width: 52, height: 52),
      ],
    );
  }
}

// ===========================================================================
// Small presentational widgets
// ===========================================================================

class _Header extends StatelessWidget {
  const _Header({
    required this.modeLabel,
    required this.skinName,
    required this.accent,
    required this.onSkin,
    required this.onSettings,
    required this.onStats,
  });

  final String modeLabel;
  final String skinName;
  final Color accent;
  final VoidCallback onSkin;
  final VoidCallback onSettings;
  final VoidCallback onStats;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CHRONODIAL',
                  style: ChronoType.caption.copyWith(
                    letterSpacing: ChronoType.track(4),
                    color: ChronoColors.textTertiary,
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    modeLabel,
                    key: ValueKey(modeLabel),
                    style: ChronoType.label.copyWith(color: accent, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Change hardware skin, current $skinName',
            child: GestureDetector(
              onTap: onSkin,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: ChronoColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: ChronoColors.hairline),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.blur_circular, size: 16, color: ChronoColors.textSecondary),
                    const SizedBox(width: 6),
                    ExcludeSemantics(
                      child: Text(
                        skinName,
                        style: ChronoType.caption.copyWith(fontSize: 10, letterSpacing: ChronoType.track(1.6)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: onSettings,
            tooltip: L.t('tip.settings'),
            icon: Icon(Icons.settings_outlined, color: ChronoColors.textSecondary, size: 20),
          ),
          IconButton(
            onPressed: onStats,
            tooltip: L.t('tip.stats'),
            icon: Icon(Icons.grid_view_rounded, color: ChronoColors.textSecondary, size: 20),
          ),
        ],
      ),
    );
  }
}

class _IntentChip extends StatelessWidget {
  const _IntentChip({required this.label, required this.accent, required this.onTap});

  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Intent: $label. Tap to change.',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 32, minWidth: 96),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: ChronoColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ChronoColors.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.6), blurRadius: 6)],
                ),
              ),
              const SizedBox(width: 8),
              ExcludeSemantics(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.4),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Text(
                    label.toUpperCase(),
                    key: ValueKey(label),
                    style: ChronoType.caption.copyWith(color: ChronoColors.textPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialReadout extends StatelessWidget {
  const _DialReadout({
    required this.size,
    required this.accent,
    required this.caption,
    required this.readout,
    required this.sub,
  });

  final double size;
  final Color accent;
  final String caption;
  final String readout;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final long = readout.length > 5;
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            caption,
            style: ChronoType.caption.copyWith(color: accent, fontSize: size * 0.032),
          ),
          SizedBox(height: size * 0.018),
          Text(
            readout,
            maxLines: 1,
            style: ChronoType.readout.copyWith(fontSize: size * (long ? 0.13 : 0.17)),
          ),
          SizedBox(height: size * 0.018),
          Text(
            sub,
            style: ChronoType.caption.copyWith(fontSize: size * 0.027, letterSpacing: ChronoType.track(1.8)),
          ),
        ],
      ),
    );
  }
}

class _BreathReadout extends StatelessWidget {
  const _BreathReadout({
    required this.size,
    required this.accent,
    required this.label,
    required this.seconds,
    required this.sub,
  });

  final double size;
  final Color accent;
  final String label;
  final String seconds;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: '$label $seconds',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: Text(
                label,
                key: ValueKey(label),
                style: ChronoType.caption.copyWith(
                  color: ChronoColors.textPrimary,
                  fontSize: size * 0.06,
                  fontWeight: FontWeight.w300,
                  letterSpacing: ChronoType.track(size * 0.02),
                ),
              ),
            ),
            SizedBox(height: size * 0.02),
            Text(
              seconds,
              style: ChronoType.readout.copyWith(
                fontSize: size * 0.08,
                color: accent,
                letterSpacing: ChronoType.track(0),
              ),
            ),
            SizedBox(height: size * 0.02),
            Text(sub, style: ChronoType.caption.copyWith(fontSize: size * 0.027)),
          ],
        ),
      ),
    );
  }
}

class _CaptionLine extends StatelessWidget {
  const _CaptionLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: ChronoType.caption.copyWith(fontSize: 10, letterSpacing: ChronoType.track(1.8)),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.accent,
    required this.selected,
    required this.onTap,
    this.value,
  });

  final String label;
  final String? value;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: value == null ? label : '$label $value',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.12) : ChronoColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? accent.withValues(alpha: 0.7) : ChronoColors.hairline,
            ),
          ),
          child: ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: ChronoType.caption.copyWith(
                      fontSize: 9.5,
                      letterSpacing: ChronoType.track(1.4),
                      color: selected ? accent : ChronoColors.textSecondary,
                    ),
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    value!,
                    style: ChronoType.label.copyWith(fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MixerSlider extends StatelessWidget {
  const _MixerSlider({
    required this.label,
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  final String label;
  final double value;
  final Color accent;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label.toUpperCase(),
              style: ChronoType.caption.copyWith(fontSize: 9.5, letterSpacing: ChronoType.track(1.6)),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                activeTrackColor: accent,
                inactiveTrackColor: ChronoColors.hairline,
                thumbColor: ChronoColors.textPrimary,
                overlayColor: accent.withValues(alpha: 0.15),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              ),
              child: Slider(
                value: value,
                onChanged: onChanged,
                semanticFormatterCallback: (v) => '$label ${(v * 100).round()} percent',
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              '${(value * 100).round()}',
              textAlign: TextAlign.right,
              style: ChronoType.caption.copyWith(color: ChronoColors.textPrimary, letterSpacing: ChronoType.track(0)),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.icon,
    required this.semanticLabel,
    required this.accent,
    required this.glowing,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final Color accent;
  final bool glowing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.3, -0.4),
              colors: [ChronoColors.surfaceHigh, ChronoColors.surface],
            ),
            border: Border.all(color: accent.withValues(alpha: 0.8), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: glowing ? 0.35 : 0.12),
                blurRadius: glowing ? 24 : 12,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: ChronoColors.palette.shadowAlpha * 0.8),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
            child: Icon(icon, key: ValueKey(icon), color: accent, size: 34),
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.semanticLabel,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: enabled ? 1.0 : 0.3,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ChronoColors.surface,
              border: Border.all(color: ChronoColors.hairline),
            ),
            child: Icon(icon, color: ChronoColors.textSecondary, size: 22),
          ),
        ),
      ),
    );
  }
}
