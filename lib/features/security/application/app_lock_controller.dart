import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';
import '../../../core/utils/app_clock.dart';
import '../data/device_authenticator.dart';
import '../data/secure_window.dart';
import '../../../l10n/l10n.dart';

/// How long the app may stay in the background before it locks again.
enum LockDelay {
  immediately(Duration.zero),
  oneMinute(Duration(minutes: 1)),
  fiveMinutes(Duration(minutes: 5));

  const LockDelay(this.duration);
  final Duration duration;

  /// "Immediately", "After 1 minute", ... in the app's language.
  String get label => labelIn(currentL10n);

  String labelIn(AppLocalizations l) => switch (this) {
        immediately => l.lockDelayImmediately,
        oneMinute => l.lockDelayOneMinute,
        fiveMinutes => l.lockDelayFiveMinutes,
      };
}

enum EnableLockResult { enabled, noDeviceLock, cancelled, lockedOut, error }

/// App lock with the device's own biometrics / PIN / pattern.
///
/// Off by default. When on, the app is locked on a cold start and when it
/// returns from the background after [LockDelay]. Settings are kept in the
/// OS secure store (they are not secret, but this needs no extra storage).
class AppLockController extends ChangeNotifier {
  AppLockController({
    required SecretStore settingsStore,
    required DeviceAuthenticator authenticator,
    SecureWindow secureWindow = const PlatformSecureWindow(),
    DateTime Function()? clock,
    bool? coverWhenInactive,
  })  : _store = settingsStore,
        _auth = authenticator,
        _window = secureWindow,
        _clock = clock ?? appNow,
        // Android hides the recents preview with FLAG_SECURE; iOS has no such
        // flag, so the app covers itself while inactive instead.
        _coverWhenInactive = coverWhenInactive ?? defaultTargetPlatform == TargetPlatform.iOS;

  static const _enabledKey = 'app_lock.enabled';
  static const _delayKey = 'app_lock.delay';
  static const _hideKey = 'app_lock.hide_in_recents';

  final SecretStore _store;
  final DeviceAuthenticator _auth;
  final SecureWindow _window;
  final DateTime Function() _clock;
  final bool _coverWhenInactive;

  bool _enabled = false;
  LockDelay _delay = LockDelay.oneMinute;
  bool _hideInRecents = true;
  bool _locked = false;
  bool _covered = false;
  bool _authenticating = false;
  DateTime? _backgroundedAt;

  bool get enabled => _enabled;
  LockDelay get delay => _delay;
  bool get hideInRecents => _hideInRecents;

  /// The lock screen is showing.
  bool get locked => _locked;

  /// Content is hidden (lock screen, or the privacy cover while inactive).
  bool get obscured => _locked || _covered;

  bool get authenticating => _authenticating;

  /// Reads the settings; on a cold start the app is locked when enabled.
  /// If the settings cannot be read the lock stays as last known (off on
  /// first run): failing closed here would lock users out of their records.
  Future<void> load() async {
    try {
      _enabled = await _store.read(_enabledKey) == 'true';
      _delay = LockDelay.values.asNameMap()[await _store.read(_delayKey)] ?? LockDelay.oneMinute;
      _hideInRecents = (await _store.read(_hideKey)) != 'false';
    } catch (e) {
      AppLogger.error('app_lock_load', e);
    }
    _locked = _enabled;
    await _applyWindow();
    notifyListeners();
  }

  /// Turns the lock on after the user proves the device lock works.
  Future<EnableLockResult> enable() async {
    if (!await _auth.isAvailable()) return EnableLockResult.noDeviceLock;
    final result = await _authenticate(currentL10n.lockReasonEnable);
    switch (result) {
      case DeviceAuthResult.success:
        break;
      case DeviceAuthResult.notAvailable:
        return EnableLockResult.noDeviceLock;
      case DeviceAuthResult.failed:
        return EnableLockResult.cancelled;
      case DeviceAuthResult.lockedOut:
        return EnableLockResult.lockedOut;
      case DeviceAuthResult.error:
        return EnableLockResult.error;
    }
    _enabled = true;
    _hideInRecents = true;
    await _save();
    AppLogger.event('app_lock_enabled');
    return EnableLockResult.enabled;
  }

  /// Turning the lock off needs the device lock too.
  Future<bool> disable() async {
    final result = await _authenticate(currentL10n.lockReasonDisable);
    if (result != DeviceAuthResult.success) return false;
    _enabled = false;
    _locked = false;
    await _save();
    AppLogger.event('app_lock_disabled');
    return true;
  }

  Future<void> setDelay(LockDelay delay) async {
    _delay = delay;
    await _save();
  }

  Future<void> setHideInRecents(bool hide) async {
    _hideInRecents = hide;
    await _save();
  }

  Future<DeviceAuthResult> unlock() async {
    final result = await _authenticate(currentL10n.lockReasonUnlock);
    if (result == DeviceAuthResult.success) {
      _locked = false;
      _backgroundedAt = null;
      notifyListeners();
    }
    return result;
  }

  /// Feed from an AppLifecycleListener.
  void handleLifecycle(AppLifecycleState state) {
    // The OS PIN screen / biometric sheet itself sends the app to the
    // background: never lock (or arm the timer) because of our own prompt.
    if (_authenticating || !_enabled) return;
    switch (state) {
      case AppLifecycleState.inactive:
        if (_coverWhenInactive && _hideInRecents && !_covered) {
          _covered = true;
          notifyListeners();
        }
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _backgroundedAt ??= _clock();
      case AppLifecycleState.resumed:
        final since = _backgroundedAt;
        _backgroundedAt = null;
        final shouldLock = since != null && _clock().difference(since) >= _delay.duration;
        if (shouldLock || _covered) {
          _locked = _locked || shouldLock;
          _covered = false;
          notifyListeners();
        }
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<DeviceAuthResult> _authenticate(String reason) async {
    if (_authenticating) return DeviceAuthResult.failed;
    _authenticating = true;
    notifyListeners();
    try {
      return await _auth.authenticate(reason);
    } finally {
      _authenticating = false;
      _backgroundedAt = null;
      notifyListeners();
    }
  }

  Future<void> _save() async {
    notifyListeners();
    await _applyWindow();
    try {
      await _store.write(_enabledKey, '$_enabled');
      await _store.write(_delayKey, _delay.name);
      await _store.write(_hideKey, '$_hideInRecents');
    } catch (e) {
      AppLogger.error('app_lock_save', e);
    }
  }

  Future<void> _applyWindow() => _window.setSecure(_enabled && _hideInRecents);
}
