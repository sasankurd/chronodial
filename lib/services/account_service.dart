import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../firebase_options.dart';
import 'storage_service.dart';

enum AccountProvider { apple, google }

enum AccountError { notConfigured, cancelled, failed }

/// Optional sign-in (Apple / Google) that backs up and syncs stats through
/// Firebase. The app works fully without it; nothing is sent anywhere
/// unless the person signs in.
///
/// Data lives in one Firestore document per person: `users/{uid}`.
class AccountService extends ChangeNotifier {
  AccountService(this._storage);

  /// Set once in main(). Null in tests and before startup.
  static AccountService? instance;

  final StorageService _storage;
  bool _available = false;
  bool _syncing = false;
  bool _lastSyncFailed = false;
  User? _user;
  StreamSubscription<User?>? _authSub;
  Timer? _debounce;

  /// False until Firebase is configured and reachable.
  bool get available => _available;
  bool get syncing => _syncing;
  bool get lastSyncFailed => _lastSyncFailed;
  User? get user => _user;
  DateTime? get lastSync => _storage.lastSync;

  /// Which provider the signed-in person used.
  AccountProvider? get provider {
    final ids = _user?.providerData.map((p) => p.providerId) ?? const <String>[];
    if (ids.contains('apple.com')) return AccountProvider.apple;
    if (ids.contains('google.com')) return AccountProvider.google;
    return null;
  }

  Future<void> init() async {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (options == null) return; // not configured: stay offline
    try {
      await Firebase.initializeApp(options: options);
      _available = true;
      _user = FirebaseAuth.instance.currentUser;
      _authSub = FirebaseAuth.instance.authStateChanges().listen((u) {
        _user = u;
        notifyListeners();
      });
      _storage.onDataChanged = _scheduleSync;
      notifyListeners();
      if (_user != null) unawaited(sync());
    } on Object catch (e) {
      debugPrint('Firebase unavailable: $e');
    }
  }

  // ---- Sign in / out --------------------------------------------------------

  Future<AccountError?> signIn(AccountProvider provider) async {
    if (!_available) return AccountError.notConfigured;
    try {
      final credential = await _signInWith(provider);
      if (credential == null) return AccountError.cancelled;
      await sync();
      return null;
    } on FirebaseAuthException catch (e) {
      return _isCancel(e.code) ? AccountError.cancelled : AccountError.failed;
    } on Object catch (e) {
      debugPrint('Sign-in failed: $e');
      return AccountError.failed;
    }
  }

  Future<void> signOut() async {
    _debounce?.cancel();
    try {
      await FirebaseAuth.instance.signOut();
      if (!kIsWeb) await _google.signOut();
    } on Object catch (e) {
      debugPrint('Sign-out: $e');
    }
    await _storage.setLastSync(null);
    notifyListeners();
  }

  /// Deletes the online backup and the account itself (App Store rule 5.1.1).
  /// Local stats on this device are kept.
  Future<AccountError?> deleteAccount() async {
    final user = _user;
    if (!_available || user == null) return null;
    try {
      // Apple requires revoking the Sign in with Apple token on deletion,
      // which needs a fresh authorization code.
      if (provider == AccountProvider.apple) {
        final apple = AppleAuthProvider();
        final cred = kIsWeb
            ? await user.reauthenticateWithPopup(apple)
            : await user.reauthenticateWithProvider(apple);
        final code = cred.additionalUserInfo?.authorizationCode;
        if (code != null) {
          await FirebaseAuth.instance.revokeTokenWithAuthorizationCode(code);
        }
      }
      await _doc(user.uid).delete();
      await _deleteUser(user);
    } on FirebaseAuthException catch (e) {
      if (_isCancel(e.code)) return AccountError.cancelled;
      debugPrint('Delete failed: ${e.code}');
      return AccountError.failed;
    } on Object catch (e) {
      debugPrint('Delete failed: $e');
      return AccountError.failed;
    }
    await signOut();
    return null;
  }

  Future<void> _deleteUser(User user) async {
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code != 'requires-recent-login') rethrow;
      // Google sessions can be too old to delete: sign in again, then retry.
      final p = provider;
      if (p == null) rethrow;
      final again = await _signInWith(p);
      if (again == null) throw FirebaseAuthException(code: 'cancelled');
      await FirebaseAuth.instance.currentUser?.delete();
    }
  }

  // ---- Sync -----------------------------------------------------------------

  /// Pulls the backup, merges it into this device, and pushes the result.
  Future<bool> sync() async {
    final user = _user;
    if (!_available || user == null || _syncing) return false;
    _syncing = true;
    notifyListeners();
    try {
      final doc = _doc(user.uid);
      final remote = (await doc.get()).data();
      if (remote != null) await _storage.mergeSnapshot(remote);
      await doc.set({
        ..._storage.exportSnapshot(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _storage.setLastSync(DateTime.now());
      _lastSyncFailed = false;
      return true;
    } on Object catch (e) {
      debugPrint('Sync failed: $e');
      _lastSyncFailed = true;
      return false;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  void _scheduleSync() {
    if (_user == null) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 3), sync);
  }

  // ---- Internals ------------------------------------------------------------

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  GoogleSignIn get _google => GoogleSignIn(
        scopes: const ['email'],
        clientId: defaultTargetPlatform == TargetPlatform.iOS
            ? DefaultFirebaseOptions.ios.iosClientId
            : null,
        serverClientId: defaultTargetPlatform == TargetPlatform.android
            ? DefaultFirebaseOptions.googleWebClientId
            : null,
      );

  Future<UserCredential?> _signInWith(AccountProvider provider) async {
    final auth = FirebaseAuth.instance;
    switch (provider) {
      case AccountProvider.apple:
        final apple = AppleAuthProvider()
          ..addScope('email')
          ..addScope('name');
        return kIsWeb ? auth.signInWithPopup(apple) : auth.signInWithProvider(apple);
      case AccountProvider.google:
        if (kIsWeb) return auth.signInWithPopup(GoogleAuthProvider());
        final account = await _google.signIn();
        if (account == null) return null; // closed the Google sheet
        final tokens = await account.authentication;
        return auth.signInWithCredential(
          GoogleAuthProvider.credential(
            idToken: tokens.idToken,
            accessToken: tokens.accessToken,
          ),
        );
    }
  }

  bool _isCancel(String code) => const {
        'cancelled',
        'canceled',
        'popup-closed-by-user',
        'cancelled-popup-request',
        'web-context-canceled',
        'user-cancelled',
      }.contains(code);

  @override
  void dispose() {
    _authSub?.cancel();
    _debounce?.cancel();
    super.dispose();
  }
}
