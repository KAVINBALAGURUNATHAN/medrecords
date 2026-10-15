import 'dart:io';

import 'package:flutter/services.dart';

import '../security/app_logger.dart';
import 'app_clock.dart';

/// When the phone last started. Used to tell that a scheduled appointment
/// alert was missed because the phone was off: Android drops scheduled
/// notifications whose time passed while it was off.
abstract final class DeviceBootClock {
  static const _channel = MethodChannel('medrecords/device_clock');

  /// Null when not known (not Android, or the call failed): then no late
  /// notification is shown.
  static Future<DateTime?> lastBoot() async {
    if (!Platform.isAndroid) return null;
    try {
      // Milliseconds since the phone started (SystemClock.elapsedRealtime).
      final ms = await _channel.invokeMethod<int>('elapsedRealtime');
      return ms == null ? null : appNow().subtract(Duration(milliseconds: ms));
    } catch (e) {
      AppLogger.error('boot_clock', e);
      return null;
    }
  }
}
