import 'dart:io';

import 'package:flutter/services.dart';

import '../../../core/security/app_logger.dart';

/// Hides the app's content from the recent-apps screen and blocks
/// screenshots (Android FLAG_SECURE, set in MainActivity.kt).
///
/// iOS has no equivalent flag: there the lock overlay covers the content
/// when the app becomes inactive, and screenshots are not blocked.
abstract interface class SecureWindow {
  Future<void> setSecure(bool secure);
}

class PlatformSecureWindow implements SecureWindow {
  const PlatformSecureWindow();

  static const _channel = MethodChannel('medrecords/secure_window');

  @override
  Future<void> setSecure(bool secure) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('setSecure', secure);
    } catch (e) {
      AppLogger.error('secure_window', e);
    }
  }
}
