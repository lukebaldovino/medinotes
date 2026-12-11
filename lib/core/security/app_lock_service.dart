import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Outcome of a device authentication attempt.
class AppLockAuthResult {
  final bool success;
  final String? error;
  final bool cancelled;

  const AppLockAuthResult.success()
      : success = true,
        error = null,
        cancelled = false;

  const AppLockAuthResult.failure([this.error])
      : success = false,
        cancelled = false;

  /// The user backed out of the prompt on purpose. Not an error, so there is
  /// no message to show.
  const AppLockAuthResult.cancelled()
      : success = false,
        error = null,
        cancelled = true;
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
          : const AppLockAuthResult.failure(
              "That didn't work. Please try again.",
            );
    } on LocalAuthException catch (e) {
      return _resultForException(e);
    } catch (e) {
      debugPrint('App Lock auth error: $e');
      return const AppLockAuthResult.failure(
        "Couldn't verify it's you. Please try again.",
      );
    }
  }

  /// Turns a raw platform error into something a normal person can act on.
  /// Matches on the code name so a newer local_auth adding codes can't break the build.
  AppLockAuthResult _resultForException(LocalAuthException e) {
    switch (e.code.name) {
      case 'userCanceled':
      case 'systemCanceled':
      case 'userRequestedFallback':
        return const AppLockAuthResult.cancelled();
      case 'timeout':
        return const AppLockAuthResult.failure(
          'That took too long. Please try again.',
        );
      case 'noCredentialsSet':
        return const AppLockAuthResult.failure(
          'Set up a screen lock (PIN, pattern, or password) in your phone settings to use App Lock.',
        );
      case 'noBiometricsEnrolled':
      case 'noBiometricHardware':
        return const AppLockAuthResult.failure(
          'No fingerprint or face is set up on this phone. Use your screen lock instead, or add one in your phone settings.',
        );
      case 'temporaryLockout':
        return const AppLockAuthResult.failure(
          'Too many attempts. Please wait a moment and try again.',
        );
      case 'biometricLockout':
        return const AppLockAuthResult.failure(
          'Fingerprint and face unlock are paused after too many attempts. Use your screen lock, or try again later.',
        );
      case 'authInProgress':
        return const AppLockAuthResult.failure(
          'An unlock prompt is already open.',
        );
      case 'uiUnavailable':
        return const AppLockAuthResult.failure(
          "Couldn't show the unlock prompt. Please try again.",
        );
      default:
        debugPrint('App Lock auth error: $e');
        return const AppLockAuthResult.failure(
          "Couldn't verify it's you. Please try again.",
        );
    }
  }
}
