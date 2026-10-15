import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';

/// Which missed appointment alerts were already shown late, so a late
/// notification appears once, not on every app start. Kept in the OS
/// secure store as "appointmentId@alertSeconds" keys (no names, no dates
/// in clear beyond the alert time); keys older than [keep] are dropped.
class CaughtUpAlertStore {
  CaughtUpAlertStore(this._store, {this.keep = const Duration(days: 7)});

  static const _key = 'reminders.caught_up';

  final SecretStore _store;
  final Duration keep;

  Future<Set<String>> read() async {
    try {
      final raw = await _store.read(_key);
      if (raw == null || raw.isEmpty) return {};
      return raw.split(',').where((k) => k.isNotEmpty).toSet();
    } catch (e) {
      AppLogger.error('caught_up_read', e);
      return {};
    }
  }

  /// Adds [keys] and drops those whose alert time is before [now] - [keep].
  Future<void> add(Iterable<String> keys, {required DateTime now}) async {
    final cutoff = now.subtract(keep).millisecondsSinceEpoch ~/ 1000;
    final all = {...await read(), ...keys}.where((k) {
      final seconds = int.tryParse(k.split('@').last);
      return seconds != null && seconds >= cutoff;
    }).toList()
      ..sort();
    try {
      await _store.write(_key, all.join(','));
    } catch (e) {
      AppLogger.error('caught_up_write', e);
    }
  }
}
