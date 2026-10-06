import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';

/// Reminder preferences. "Show medicine names in notifications" is off by
/// default: notifications can be read on the lock screen. "Set reminders
/// automatically from new documents" is off by default too: the user is
/// asked after each save instead.
class ReminderSettings extends ChangeNotifier {
  ReminderSettings(this._store);

  static const _showNamesKey = 'reminders.show_names';
  static const _autoKey = 'reminders.auto_from_documents';

  final SecretStore _store;
  bool _showNames = false;
  bool _autoFromDocuments = false;

  bool get showNames => _showNames;

  /// After a new document is saved, turn on the reminders it suggests
  /// (only the pre-ticked ones) without asking first.
  bool get autoFromDocuments => _autoFromDocuments;

  Future<void> load() async {
    try {
      _showNames = await _store.read(_showNamesKey) == 'true';
      _autoFromDocuments = await _store.read(_autoKey) == 'true';
    } catch (e) {
      AppLogger.error('reminder_settings_load', e);
      _showNames = false;
      _autoFromDocuments = false;
    }
    notifyListeners();
  }

  Future<void> setShowNames(bool value) => _set(_showNamesKey, value, () => _showNames = value);

  Future<void> setAutoFromDocuments(bool value) => _set(_autoKey, value, () => _autoFromDocuments = value);

  Future<void> _set(String key, bool value, void Function() apply) async {
    apply();
    notifyListeners();
    try {
      await _store.write(key, '$value');
    } catch (e) {
      AppLogger.error('reminder_settings_save', e);
    }
  }
}
