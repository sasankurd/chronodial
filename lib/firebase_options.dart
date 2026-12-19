// Firebase configuration for ChronoDial.
//
// These values are filled in from your Firebase project (see APP_STORE.md,
// "Firebase setup"). Firebase API keys are public identifiers, not secrets,
// so it is normal for them to live in the repository.
//
// While [isConfigured] is false the app runs fully offline and the Settings
// account section explains that sign-in isn't set up yet.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

abstract final class DefaultFirebaseOptions {
  /// Flip to true once the values below are real.
  static const bool isConfigured = false;

  /// Web OAuth client ID (Firebase → Authentication → Google → Web SDK
  /// configuration). Android needs it to get a Google ID token.
  static const String googleWebClientId = 'REPLACE_WEB_CLIENT_ID';

  static FirebaseOptions? get currentPlatform {
    if (!isConfigured) return null;
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => ios,
      TargetPlatform.android => android,
      _ => null,
    };
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'REPLACE_WEB_API_KEY',
    appId: 'REPLACE_WEB_APP_ID',
    messagingSenderId: 'REPLACE_SENDER_ID',
    projectId: 'REPLACE_PROJECT_ID',
    authDomain: 'REPLACE_PROJECT_ID.firebaseapp.com',
    storageBucket: 'REPLACE_PROJECT_ID.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'REPLACE_IOS_API_KEY',
    appId: 'REPLACE_IOS_APP_ID',
    messagingSenderId: 'REPLACE_SENDER_ID',
    projectId: 'REPLACE_PROJECT_ID',
    storageBucket: 'REPLACE_PROJECT_ID.firebasestorage.app',
    iosBundleId: 'com.sasankurd.chronodial',
    // From GoogleService-Info.plist: CLIENT_ID. Also used by Google Sign-In.
    iosClientId: 'REPLACE_IOS_CLIENT_ID',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REPLACE_ANDROID_API_KEY',
    appId: 'REPLACE_ANDROID_APP_ID',
    messagingSenderId: 'REPLACE_SENDER_ID',
    projectId: 'REPLACE_PROJECT_ID',
    storageBucket: 'REPLACE_PROJECT_ID.firebasestorage.app',
  );
}
