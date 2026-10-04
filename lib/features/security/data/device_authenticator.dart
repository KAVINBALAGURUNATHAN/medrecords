import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../../../core/security/app_logger.dart';

enum DeviceAuthResult {
  success,

  /// Cancelled or not recognised; the user can try again.
  failed,

  /// The device has no screen lock (PIN, pattern, password, biometrics).
  notAvailable,

  /// Too many attempts; the OS blocks authentication for a while.
  lockedOut,

  error,
}

/// The device's own lock: biometrics with fallback to the device PIN,
/// pattern or password. The app never sees or stores any of these.
abstract interface class DeviceAuthenticator {
  /// True when the device has a screen lock or usable biometrics.
  Future<bool> isAvailable();

  Future<DeviceAuthResult> authenticate(String reason);
}

class LocalAuthAuthenticator implements DeviceAuthenticator {
  LocalAuthAuthenticator([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (e) {
      AppLogger.error('device_auth_supported', e);
      return false;
    }
  }

  @override
  Future<DeviceAuthResult> authenticate(String reason) async {
    try {
      // biometricOnly false: the device PIN / pattern / password is offered
      // as well, so the app can always be unlocked.
      final ok = await _auth.authenticate(localizedReason: reason, biometricOnly: false);
      return ok ? DeviceAuthResult.success : DeviceAuthResult.failed;
    } on LocalAuthException catch (e) {
      AppLogger.event('device_auth_${e.code.name}');
      return switch (e.code) {
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.noBiometricsEnrolled =>
          DeviceAuthResult.notAvailable,
        LocalAuthExceptionCode.temporaryLockout || LocalAuthExceptionCode.biometricLockout => DeviceAuthResult.lockedOut,
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout ||
        LocalAuthExceptionCode.authInProgress ||
        LocalAuthExceptionCode.userRequestedFallback =>
          DeviceAuthResult.failed,
        _ => DeviceAuthResult.error,
      };
    } on PlatformException catch (e) {
      AppLogger.error('device_auth', e);
      return DeviceAuthResult.error;
    }
  }
}
