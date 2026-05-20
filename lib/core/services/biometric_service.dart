import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
// NOTE: Do NOT import local_auth_android or local_auth_darwin directly here.
// They are native-only federated plugin packages with NO web implementation.
// Importing them on web causes compile/runtime failures (white screen in Chrome).
// Flutter auto-registers them on Android/iOS via the plugin system — no manual
// import is needed. If you want custom auth messages on mobile, add them inside
// a dart:io-guarded block or a separate mobile-only file.
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BiometricService {
  // Lazy init: LocalAuthentication must NOT be instantiated on web because
  // its underlying platform channel doesn't exist in the browser runtime.
  LocalAuthentication? _authInstance;
  LocalAuthentication get _auth => _authInstance ??= LocalAuthentication();

  static const String _appLockKey = 'app_lock_enabled';

  Future<bool> isAppLockEnabled() async {
    // App lock is a native-only feature (fingerprint/face-id).
    // On web we always return false so the lock screen never appears.
    if (kIsWeb) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_appLockKey) ?? false;
  }

  Future<void> setAppLockEnabled(bool enabled) async {
    if (kIsWeb) return; // no-op on web
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_appLockKey, enabled);
  }

  Future<bool> hasBiometrics() async {
    if (kIsWeb) return false;
    try {
      return await _auth.canCheckBiometrics || await _auth.isDeviceSupported();
    } on PlatformException {
      return false;
    }
  }

  Future<bool> authenticate() async {
    // Web: skip auth entirely — no biometrics available in a browser.
    if (kIsWeb) return true;

    final isAvailable = await hasBiometrics();
    if (!isAvailable) return true; // device has no biometrics → allow through

    try {
      // local_auth 3.0.1 public API — direct named params on authenticate().
      // Confirmed from package source: biometricOnly and persistAcrossBackgrounding
      // are top-level params. AuthenticationOptions is internal platform-interface only.
      return await _auth.authenticate(
        localizedReason: 'Please authenticate to access HazeCloset',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } on PlatformException catch (e) {
      debugPrint('Biometric Error: $e');
      return false;
    }
  }
}
