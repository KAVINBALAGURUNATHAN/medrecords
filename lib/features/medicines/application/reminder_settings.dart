import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';
import '../domain/dose_time.dart';
import '../domain/schedule_suggestions.dart';

/// Reminder preferences. "Show medicine names in notifications" is off by
/// default: notifications can be read on the lock screen. "Set reminders
/// automatically from new documents" is off by default too: the user is
/// asked after each save instead.
class ReminderSettings extends ChangeNotifier {
  ReminderSettings(this._store);

  static const _showNamesKey = 'reminders.show_names';
  static const _autoKey = 'reminders.auto_from_documents';
  static const _alarmKey = 'reminders.alarm_mode';
  static const _missedNudgeKey = 'reminders.missed_nudge';
  static const _usualTimesKey = 'reminders.usual_times';
  static const _untimedAlertKey = 'reminders.untimed_alert_time';

  final SecretStore _store;
  bool _showNames = false;
  bool _autoFromDocuments = false;
  bool _alarmMode = false;
  bool _missedNudge = false;
  UsualTimes _usualTimes = UsualTimes.defaults;
  DoseTime? _untimedAlertTime;

  /// When reminders without a time notify on their day. Empty by default:
  /// no notification for them until the user chooses a time.
  DoseTime? get untimedAlertTime => _untimedAlertTime;

  /// The clock times for morning, afternoon, evening and night used when a
  /// new medicine plan is set up. Saved plans keep their own times.
  UsualTimes get usualTimes => _usualTimes;

  bool get showNames => _showNames;

  /// Medicine doses ring like an alarm (full screen, repeating sound until
  /// Taken or Skip). Off by default; applies to every medicine.
  bool get alarmMode => _alarmMode;

  /// A "Missed doses today" notification at 9 PM when a dose of the day
  /// was not marked. Off by default.
  bool get missedNudge => _missedNudge;

  /// After a new document is saved, turn on the reminders it suggests
  /// (only the pre-ticked ones) without asking first.
  bool get autoFromDocuments => _autoFromDocuments;

  Future<void> load() async {
    try {
      _showNames = await _store.read(_showNamesKey) == 'true';
      _autoFromDocuments = await _store.read(_autoKey) == 'true';
      _alarmMode = await _store.read(_alarmKey) == 'true';
      _missedNudge = await _store.read(_missedNudgeKey) == 'true';
      _usualTimes = UsualTimes.decode(await _store.read(_usualTimesKey));
      final untimed = await _store.read(_untimedAlertKey);
      _untimedAlertTime = untimed == null ? null : DoseTime.tryParse(untimed);
    } catch (e) {
      AppLogger.error('reminder_settings_load', e);
      _showNames = false;
      _autoFromDocuments = false;
      _alarmMode = false;
      _missedNudge = false;
      _usualTimes = UsualTimes.defaults;
      _untimedAlertTime = null;
    }
    notifyListeners();
  }

  Future<void> setShowNames(bool value) => _set(_showNamesKey, value, () => _showNames = value);

  Future<void> setAutoFromDocuments(bool value) => _set(_autoKey, value, () => _autoFromDocuments = value);

  Future<void> setAlarmMode(bool value) => _set(_alarmKey, value, () => _alarmMode = value);

  Future<void> setMissedNudge(bool value) => _set(_missedNudgeKey, value, () => _missedNudge = value);

  Future<void> setUsualTimes(UsualTimes value) async {
    _usualTimes = value;
    notifyListeners();
    try {
      await _store.write(_usualTimesKey, value.encode());
    } catch (e) {
      AppLogger.error('reminder_settings_save', e);
    }
  }

  /// Null clears it (no notification for reminders without a time).
  Future<void> setUntimedAlertTime(DoseTime? value) async {
    _untimedAlertTime = value;
    notifyListeners();
    try {
      if (value == null) {
        await _store.delete(_untimedAlertKey);
      } else {
        await _store.write(_untimedAlertKey, value.format());
      }
    } catch (e) {
      AppLogger.error('reminder_settings_save', e);
    }
  }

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
