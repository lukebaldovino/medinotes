import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:provider/provider.dart';

import '../../../core/security/app_lock_service.dart';

class AppLockProvider with ChangeNotifier {
  /// How long the app may sit in the background before it locks again.
  static const Duration defaultLockAfter = Duration(seconds: 15);

  /// A skip request older than this is ignored (e.g. a picker that never left the app).
  static const Duration _skipRequestTtl = Duration(minutes: 10);

  final AppLockService _service;
  final Duration lockAfter;

  bool _isInitialized = false;
  bool _isEnabled = false;
  bool _isLocked = false;
  bool _isAuthenticating = false;
  String? _lastError;
  bool _lastAttemptCancelled = false;
  DateTime? _backgroundedAt;
  DateTime? _skipRequestedAt;

  AppLockProvider({AppLockService? service, this.lockAfter = defaultLockAfter})
      : _service = service ?? AppLockService();

  bool get isInitialized => _isInitialized;
  bool get isEnabled => _isEnabled;
  bool get isLocked => _isLocked;
  bool get isAuthenticating => _isAuthenticating;
  String? get lastError => _lastError;

  /// True when the last unlock attempt was dismissed by the user (not a failure).
  bool get lastAttemptCancelled => _lastAttemptCancelled;

  Future<void> initialize() async {
    try {
      _isEnabled = await _service.isEnabled();
    } catch (_) {
      _isEnabled = false;
    }
    // Lock on cold start when enabled.
    _isLocked = _isEnabled;
    _isInitialized = true;
    notifyListeners();
  }

  /// Call right before handing off to another app (camera, gallery, file
  /// picker, PDF viewer) so returning from it doesn't trigger the lock.
  void skipNextLock() {
    _skipRequestedAt = DateTime.now();
  }

  void onAppBackgrounded() {
    // The PIN/pattern screen of the auth prompt itself backgrounds the app; ignore that.
    if (!_isEnabled || _isAuthenticating) return;
    _backgroundedAt = DateTime.now();
  }

  void onAppResumed() {
    final backgroundedAt = _backgroundedAt;
    final skipRequestedAt = _skipRequestedAt;
    _backgroundedAt = null;
    _skipRequestedAt = null;

    if (!_isEnabled || _isLocked || backgroundedAt == null) return;

    final now = DateTime.now();
    if (skipRequestedAt != null && now.difference(skipRequestedAt) < _skipRequestTtl) {
      return;
    }

    if (now.difference(backgroundedAt) >= lockAfter) {
      _isLocked = true;
      notifyListeners();
    }
  }

  /// Clears the lock without prompting. Used when nobody is signed in, since
  /// signing in with a password already proves who the user is.
  void clearLockWithoutAuth() {
    if (!_isLocked) return;
    _isLocked = false;
    notifyListeners();
  }

  Future<bool> unlock() async {
    if (_isAuthenticating) return false;
    _isAuthenticating = true;
    _lastError = null;
    _lastAttemptCancelled = false;
    notifyListeners();

    final result = await _service.authenticate('Unlock MediNotes to view your medical records');

    _isAuthenticating = false;
    if (result.success) {
      _isLocked = false;
    } else if (result.cancelled) {
      _lastAttemptCancelled = true;
    } else {
      _lastError = result.error;
    }
    notifyListeners();
    return result.success;
  }

  /// Turns App Lock on or off. Both directions require authenticating first,
  /// so someone holding an unlocked phone can't silently disable it.
  Future<bool> setEnabled(bool enable) async {
    if (enable == _isEnabled || _isAuthenticating) return enable == _isEnabled;
    _lastError = null;

    if (enable && !await _service.isDeviceSupported()) {
      _lastError = 'Set up a screen lock (PIN, pattern, or fingerprint) on this device first.';
      notifyListeners();
      return false;
    }

    _isAuthenticating = true;
    notifyListeners();

    final result = await _service.authenticate(
      enable ? 'Confirm to turn on App Lock' : 'Confirm to turn off App Lock',
    );

    _isAuthenticating = false;
    if (!result.success) {
      // Backing out of the prompt is a change of mind, not an error: leave the
      // setting as it was and say nothing.
      _lastError = result.cancelled ? null : (result.error ?? "That didn't work. Please try again.");
      notifyListeners();
      return false;
    }

    try {
      await _service.setEnabled(enable);
    } catch (_) {
      _lastError = "Couldn't save the App Lock setting. Please try again.";
      notifyListeners();
      return false;
    }

    _isEnabled = enable;
    _isLocked = false;
    notifyListeners();
    return true;
  }
}

extension AppLockContext on BuildContext {
  /// Safe to call even where no [AppLockProvider] is in the tree (e.g. tests).
  void skipNextAppLock() => read<AppLockProvider?>()?.skipNextLock();
}
