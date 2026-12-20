import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Talks to the native Android home screen widgets (see MainActivity.kt).
/// Every call is a no-op on iOS and the web.
abstract final class WidgetBridge {
  static const MethodChannel _channel = MethodChannel('chronodial/widgets');

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// [numerals]: "latin" or "arabic". [calendar]: "gregorian" or "hijri".
  static Future<void> setPrefs({String? numerals, String? calendar}) async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<bool>('setPrefs', {
        if (numerals != null) 'numerals': numerals,
        if (calendar != null) 'calendar': calendar,
      });
    } on Object catch (e) {
      debugPrint('Widget prefs not sent: $e');
    }
  }

  /// Copies the photo into the app for the Photo Clock widget.
  static Future<bool> setPhoto(String path) async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('setPhoto', {'path': path}) ?? false;
    } on Object catch (e) {
      debugPrint('Widget photo not set: $e');
      return false;
    }
  }

  static Future<void> clearPhoto() async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<bool>('clearPhoto');
    } on Object catch (e) {
      debugPrint('Widget photo not cleared: $e');
    }
  }

  static Future<bool> hasPhoto() async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('hasPhoto') ?? false;
    } on Object {
      return false;
    }
  }
}
