import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Outcome of a device authentication attempt.
class AppLockAuthResult {
  final bool success;
  final String? error;

  const AppLockAuthResult.success()
      : success = true,
        error = null;

  const AppLockAuthResult.failure([this.error]) : success = false;
}

/// Wraps device authentication (fingerprint, face, PIN, pattern) and the
/// persisted on/off setting for App Lock. The setting is per device, not per account.
class AppLockService {
  static const String keyAppLockEnabled = 'medinotes_app_lock_enabled';

  final FlutterSecureStorage _storage;
  final LocalAuthentication _auth;

  AppLockService({
    FlutterSecureStorage? storage,
    LocalAuthentication? auth,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _auth = auth ?? LocalAuthentication();

  Future<bool> isEnabled() async {
    final value = await _storage.read(key: keyAppLockEnabled);
    return value == 'true';
  }

  Future<void> setEnabled(bool enabled) async {
    if (enabled) {
      await _storage.write(key: keyAppLockEnabled, value: 'true');
    } else {
      await _storage.delete(key: keyAppLockEnabled);
    }
  }

  /// True when the device has biometrics or a screen lock (PIN/pattern/password).
  Future<bool> isDeviceSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  /// Prompts for biometrics, falling back to the device PIN/pattern/password.
  Future<AppLockAuthResult> authenticate(String reason) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
      return ok
          ? const AppLockAuthResult.success()
          : const AppLockAuthResult.failure('Authentication was cancelled.');
    } catch (e) {
      return AppLockAuthResult.failure('Authentication unavailable: $e');
    }
  }
}
