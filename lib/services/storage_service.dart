import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Local-only persistence. Nothing leaves the device.
///
/// Stores the last selected mode/skin/intent, total focus time, and a
/// per-day focus log (used for the streak and the heatmap).
class StorageService {
  StorageService._(this._prefs);

  final SharedPreferences _prefs;

  static const _kLastMode = 'last_mode';
  static const _kLastSkin = 'last_skin';
  static const _kLastIntent = 'last_intent';
  static const _kTotalFocus = 'total_focus_seconds';
  static const _kDaily = 'daily_focus_seconds';
  static const _kIntents = 'intent_focus_seconds';
  static const _kSessions = 'session_count';
  static const _kTheme = 'theme';
  static const _kLanguage = 'language';
  static const _kHaptics = 'haptics_enabled';
  static const _kSounds = 'sounds_enabled';
  static const _kClockFace = 'clock_face';
  static const _kGameDifficulty = 'game_difficulty';
  static const _kGameTarget = 'game_target';
  static const _kGameBestMs = 'game_best_error_ms';
  static const _kGamesPlayed = 'games_played';

  /// Days of history kept for the heatmap.
  static const int historyDays = 400;

  static Future<StorageService> init() async =>
      StorageService._(await SharedPreferences.getInstance());

  // ---- Selections ---------------------------------------------------------

  String? get lastMode => _prefs.getString(_kLastMode);
  Future<void> setLastMode(String value) => _prefs.setString(_kLastMode, value);

  String? get lastSkin => _prefs.getString(_kLastSkin);
  Future<void> setLastSkin(String value) => _prefs.setString(_kLastSkin, value);

  int get lastIntent => _prefs.getInt(_kLastIntent) ?? 0;
  Future<void> setLastIntent(int value) => _prefs.setInt(_kLastIntent, value);

  String? get lastTheme => _prefs.getString(_kTheme);
  Future<void> setLastTheme(String value) => _prefs.setString(_kTheme, value);

  String? get language => _prefs.getString(_kLanguage);
  Future<void> setLanguage(String value) => _prefs.setString(_kLanguage, value);

  bool get hapticsEnabled => _prefs.getBool(_kHaptics) ?? true;
  Future<void> setHapticsEnabled(bool value) => _prefs.setBool(_kHaptics, value);

  bool get soundsEnabled => _prefs.getBool(_kSounds) ?? true;
  Future<void> setSoundsEnabled(bool value) => _prefs.setBool(_kSounds, value);

  String? get clockFace => _prefs.getString(_kClockFace);
  Future<void> setClockFace(String value) => _prefs.setString(_kClockFace, value);

  // ---- Blind Stop game ----------------------------------------------------

  String? get gameDifficulty => _prefs.getString(_kGameDifficulty);
  Future<void> setGameDifficulty(String value) => _prefs.setString(_kGameDifficulty, value);

  int get gameTarget => _prefs.getInt(_kGameTarget) ?? 10;
  Future<void> setGameTarget(int value) => _prefs.setInt(_kGameTarget, value);

  /// Smallest miss ever, in milliseconds, or null if no game played yet.
  int? get gameBestErrorMs => _prefs.getInt(_kGameBestMs);

  int get gamesPlayed => _prefs.getInt(_kGamesPlayed) ?? 0;

  /// Records a round. Returns true if it set a new best.
  Future<bool> recordGame(int errorMs) async {
    final best = gameBestErrorMs;
    final isBest = best == null || errorMs < best;
    await Future.wait([
      _prefs.setInt(_kGamesPlayed, gamesPlayed + 1),
      if (isBest) _prefs.setInt(_kGameBestMs, errorMs),
    ]);
    return isBest;
  }

  // ---- Focus stats --------------------------------------------------------

  int get totalFocusSeconds => _prefs.getInt(_kTotalFocus) ?? 0;

  int get sessionCount => _prefs.getInt(_kSessions) ?? 0;

  /// Map of `yyyy-mm-dd` to focus seconds that day.
  Map<String, int> get dailySeconds => _readIntMap(_kDaily);

  /// Map of intent label to total focus seconds.
  Map<String, int> get intentSeconds => _readIntMap(_kIntents);

  int secondsOn(DateTime day) => dailySeconds[dayKey(day)] ?? 0;

  /// Records a completed (or partially completed) focus block.
  Future<void> recordFocus(int seconds, String intent, {DateTime? at}) async {
    if (seconds <= 0) return;
    final when = at ?? DateTime.now();

    final daily = dailySeconds;
    final key = dayKey(when);
    daily[key] = (daily[key] ?? 0) + seconds;
    _prune(daily, when);

    final intents = intentSeconds;
    intents[intent] = (intents[intent] ?? 0) + seconds;

    await Future.wait([
      _prefs.setInt(_kTotalFocus, totalFocusSeconds + seconds),
      _prefs.setInt(_kSessions, sessionCount + 1),
      _prefs.setString(_kDaily, jsonEncode(daily)),
      _prefs.setString(_kIntents, jsonEncode(intents)),
    ]);
  }

  /// Consecutive days with focus, ending today (or yesterday if today is
  /// still empty, so the streak doesn't look broken first thing in the morning).
  int currentStreak({DateTime? today}) {
    final daily = dailySeconds;
    final now = today ?? DateTime.now();
    var day = DateTime(now.year, now.month, now.day);
    if ((daily[dayKey(day)] ?? 0) == 0) {
      day = DateTime(day.year, day.month, day.day - 1);
    }
    var streak = 0;
    while ((daily[dayKey(day)] ?? 0) > 0) {
      streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  // ---- Internals ----------------------------------------------------------

  Map<String, int> _readIntMap(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return <String, int>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, int>{};
      return decoded.map<String, int>(
        (k, v) => MapEntry(k.toString(), v is num ? v.toInt() : 0),
      );
    } on FormatException {
      return <String, int>{};
    }
  }

  void _prune(Map<String, int> daily, DateTime now) {
    if (daily.length <= historyDays) return;
    final cutoff = DateTime(now.year, now.month, now.day - historyDays);
    final cutoffKey = dayKey(cutoff);
    // ISO keys sort lexicographically in date order.
    daily.removeWhere((k, _) => k.compareTo(cutoffKey) < 0);
    // Hard cap in case the clock jumped around.
    while (daily.length > historyDays) {
      final oldest = daily.keys.reduce((a, b) => a.compareTo(b) < 0 ? a : b);
      daily.remove(oldest);
    }
  }
}
