import 'package:flutter_test/flutter_test.dart';
import 'package:medinotes/core/security/app_lock_service.dart';
import 'package:medinotes/features/app_lock/providers/app_lock_provider.dart';

class FakeAppLockService extends AppLockService {
  bool enabled;
  bool deviceSupported;
  bool authSucceeds;
  bool authCancelled;
  int authCalls = 0;

  FakeAppLockService({
    this.enabled = false,
    this.deviceSupported = true,
    this.authSucceeds = true,
    this.authCancelled = false,
  });

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<void> setEnabled(bool value) async => enabled = value;

  @override
  Future<bool> isDeviceSupported() async => deviceSupported;

  @override
  Future<AppLockAuthResult> authenticate(String reason) async {
    authCalls++;
    if (authCancelled) return const AppLockAuthResult.cancelled();
    return authSucceeds
        ? const AppLockAuthResult.success()
        : const AppLockAuthResult.failure('cancelled');
  }
}

void main() {
  group('AppLockProvider', () {
    test('starts locked on cold start when enabled', () async {
      final provider = AppLockProvider(service: FakeAppLockService(enabled: true));
      await provider.initialize();
      expect(provider.isEnabled, isTrue);
      expect(provider.isLocked, isTrue);
    });

    test('starts unlocked when disabled', () async {
      final provider = AppLockProvider(service: FakeAppLockService());
      await provider.initialize();
      expect(provider.isLocked, isFalse);
    });

    test('locks again after returning from background past the grace period', () async {
      final provider = AppLockProvider(
        service: FakeAppLockService(enabled: true),
        lockAfter: Duration.zero,
      );
      await provider.initialize();
      await provider.unlock();
      expect(provider.isLocked, isFalse);

      provider.onAppBackgrounded();
      provider.onAppResumed();
      expect(provider.isLocked, isTrue);
    });

    test('does not lock after a quick switch inside the grace period', () async {
      final provider = AppLockProvider(
        service: FakeAppLockService(enabled: true),
        lockAfter: const Duration(minutes: 5),
      );
      await provider.initialize();
      await provider.unlock();

      provider.onAppBackgrounded();
      provider.onAppResumed();
      expect(provider.isLocked, isFalse);
    });

    test('skipNextLock covers one trip to the camera or file picker', () async {
      final provider = AppLockProvider(
        service: FakeAppLockService(enabled: true),
        lockAfter: Duration.zero,
      );
      await provider.initialize();
      await provider.unlock();

      provider.skipNextLock();
      provider.onAppBackgrounded();
      provider.onAppResumed();
      expect(provider.isLocked, isFalse);

      // The skip is used up; the next real backgrounding locks.
      provider.onAppBackgrounded();
      provider.onAppResumed();
      expect(provider.isLocked, isTrue);
    });

    test('failed unlock keeps the app locked and reports an error', () async {
      final provider = AppLockProvider(
        service: FakeAppLockService(enabled: true, authSucceeds: false),
      );
      await provider.initialize();
      final ok = await provider.unlock();
      expect(ok, isFalse);
      expect(provider.isLocked, isTrue);
      expect(provider.lastError, isNotNull);
    });

    test('enabling requires a device screen lock', () async {
      final service = FakeAppLockService(deviceSupported: false);
      final provider = AppLockProvider(service: service);
      await provider.initialize();

      final ok = await provider.setEnabled(true);
      expect(ok, isFalse);
      expect(provider.isEnabled, isFalse);
      expect(service.authCalls, 0);
    });

    test('enabling and disabling both require authentication', () async {
      final service = FakeAppLockService();
      final provider = AppLockProvider(service: service);
      await provider.initialize();

      expect(await provider.setEnabled(true), isTrue);
      expect(service.enabled, isTrue);
      expect(provider.isLocked, isFalse);

      service.authSucceeds = false;
      expect(await provider.setEnabled(false), isFalse);
      expect(service.enabled, isTrue);
      expect(service.authCalls, 2);
    });

    test('cancelling the prompt when turning App Lock off is silent and changes nothing', () async {
      final service = FakeAppLockService(enabled: true, authCancelled: true);
      final provider = AppLockProvider(service: service);
      await provider.initialize();

      expect(await provider.setEnabled(false), isFalse);
      expect(provider.lastError, isNull);
      expect(provider.isEnabled, isTrue);
      expect(service.enabled, isTrue);
    });

    test('cancelled unlock stays locked without an error message', () async {
      final provider = AppLockProvider(
        service: FakeAppLockService(enabled: true, authCancelled: true),
      );
      await provider.initialize();

      expect(await provider.unlock(), isFalse);
      expect(provider.isLocked, isTrue);
      expect(provider.lastError, isNull);
      expect(provider.lastAttemptCancelled, isTrue);
    });

    test('clearLockWithoutAuth unlocks without prompting', () async {
      final service = FakeAppLockService(enabled: true);
      final provider = AppLockProvider(service: service);
      await provider.initialize();
      provider.clearLockWithoutAuth();
      expect(provider.isLocked, isFalse);
      expect(service.authCalls, 0);
    });
  });
}
