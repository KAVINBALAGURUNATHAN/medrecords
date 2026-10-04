import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/security/application/app_lock_controller.dart';
import 'package:medrecords/features/security/data/device_authenticator.dart';

import '../../helpers/fake_security.dart';
import '../../helpers/memory_secret_store.dart';

void main() {
  late MemorySecretStore store;
  late FakeAuthenticator auth;
  late FakeSecureWindow window;
  late DateTime now;

  AppLockController controller({bool cover = false}) => AppLockController(
        settingsStore: store,
        authenticator: auth,
        secureWindow: window,
        clock: () => now,
        coverWhenInactive: cover,
      );

  setUp(() {
    store = MemorySecretStore();
    auth = FakeAuthenticator();
    window = FakeSecureWindow();
    now = DateTime(2026, 10, 5, 12);
  });

  test('off by default: not locked, recents not hidden', () async {
    final c = controller();
    await c.load();
    expect(c.enabled, isFalse);
    expect(c.locked, isFalse);
    expect(c.delay, LockDelay.oneMinute);
    expect(window.secure, isFalse);
  });

  test('enabling requires a device lock and a successful check', () async {
    final c = controller();
    await c.load();

    auth.available = false;
    expect(await c.enable(), EnableLockResult.noDeviceLock);
    expect(c.enabled, isFalse);

    auth
      ..available = true
      ..next = DeviceAuthResult.notAvailable;
    expect(await c.enable(), EnableLockResult.noDeviceLock);

    auth.next = DeviceAuthResult.failed;
    expect(await c.enable(), EnableLockResult.cancelled);
    expect(c.enabled, isFalse);

    auth.next = DeviceAuthResult.success;
    expect(await c.enable(), EnableLockResult.enabled);
    expect(c.enabled, isTrue);
    expect(c.hideInRecents, isTrue, reason: 'default on with the lock');
    expect(window.secure, isTrue);
    expect(c.locked, isFalse, reason: 'the user just authenticated');
  });

  test('cold start locks when enabled; unlock needs success', () async {
    final first = controller();
    await first.load();
    await first.enable();

    final c = controller();
    await c.load();
    expect(c.locked, isTrue);
    expect(window.secure, isTrue);

    auth.next = DeviceAuthResult.failed;
    expect(await c.unlock(), DeviceAuthResult.failed);
    expect(c.locked, isTrue);

    auth.next = DeviceAuthResult.success;
    expect(await c.unlock(), DeviceAuthResult.success);
    expect(c.locked, isFalse);
  });

  test('locks after the chosen delay in the background', () async {
    final c = controller();
    await c.load();
    await c.enable();

    // 30 s away with the default 1 minute: stays unlocked.
    c.handleLifecycle(AppLifecycleState.inactive);
    c.handleLifecycle(AppLifecycleState.hidden);
    c.handleLifecycle(AppLifecycleState.paused);
    now = now.add(const Duration(seconds: 30));
    c.handleLifecycle(AppLifecycleState.resumed);
    expect(c.locked, isFalse);

    // 61 s away: locked.
    c.handleLifecycle(AppLifecycleState.paused);
    now = now.add(const Duration(seconds: 61));
    c.handleLifecycle(AppLifecycleState.resumed);
    expect(c.locked, isTrue);
    await c.unlock();

    await c.setDelay(LockDelay.fiveMinutes);
    c.handleLifecycle(AppLifecycleState.paused);
    now = now.add(const Duration(minutes: 4));
    c.handleLifecycle(AppLifecycleState.resumed);
    expect(c.locked, isFalse);

    await c.setDelay(LockDelay.immediately);
    c.handleLifecycle(AppLifecycleState.paused);
    c.handleLifecycle(AppLifecycleState.resumed);
    expect(c.locked, isTrue);
  });

  test('settings persist', () async {
    final c = controller();
    await c.load();
    await c.enable();
    await c.setDelay(LockDelay.fiveMinutes);
    await c.setHideInRecents(false);
    expect(window.secure, isFalse);

    final reloaded = controller();
    await reloaded.load();
    expect(reloaded.enabled, isTrue);
    expect(reloaded.delay, LockDelay.fiveMinutes);
    expect(reloaded.hideInRecents, isFalse);
  });

  test('disabling needs authentication and clears the lock', () async {
    final c = controller();
    await c.load();
    await c.enable();
    auth.next = DeviceAuthResult.failed;
    expect(await c.disable(), isFalse);
    expect(c.enabled, isTrue);
    auth.next = DeviceAuthResult.success;
    expect(await c.disable(), isTrue);
    expect(c.enabled, isFalse);
    expect(window.secure, isFalse);
  });

  test('iOS-style privacy cover while inactive', () async {
    final c = controller(cover: true);
    await c.load();
    await c.enable();
    c.handleLifecycle(AppLifecycleState.inactive);
    expect(c.obscured, isTrue);
    expect(c.locked, isFalse);
    c.handleLifecycle(AppLifecycleState.resumed);
    expect(c.obscured, isFalse);
  });
}
