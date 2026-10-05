import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';

/// Reminder preferences. "Show medicine names in notifications" is off by
/// default: notifications can be read on the lock screen.
class ReminderSettings extends ChangeNotifier {
  ReminderSettings(this._store);

  static const _showNamesKey = 'reminders.show_names';

  final SecretStore _store;
  bool _showNames = false;

  bool get showNames => _showNames;

  Future<void> load() async {
    try {
      _showNames = await _store.read(_showNamesKey) == 'true';
    } catch (e) {
      AppLogger.error('reminder_settings_load', e);
      _showNames = false;
    }
    notifyListeners();
  }

  Future<void> setShowNames(bool value) async {
    _showNames = value;
    notifyListeners();
    try {
      await _store.write(_showNamesKey, '$value');
    } catch (e) {
      AppLogger.error('reminder_settings_save', e);
    }
  }
}
