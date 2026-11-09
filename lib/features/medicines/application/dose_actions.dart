import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';
import '../../../core/utils/app_clock.dart';
import '../../../l10n/l10n.dart';
import '../domain/dose_log.dart';
import '../domain/dose_log_repository.dart';
import '../domain/medicines_repository.dart';
import '../domain/notification_plan.dart';

/// Action button ids on dose notifications. Only "Taken": a dose not marked
/// taken within the grace window counts as missed (no Skip any more). A
/// "dose_skip" tap from a notification shown by an older version is
/// ignored: nothing is written, and the dose becomes missed on its own.
abstract final class DoseNotificationActions {
  static const taken = 'dose_taken';

  /// Button text in the app's language when the notifications are set up.
  static String get takenLabel => currentL10n.medNotifActionTaken;

  static DoseStatus? statusFor(String? actionId) => switch (actionId) {
        taken => DoseStatus.taken,
        _ => null,
      };
}

/// The action button on one-off reminder notifications.
abstract final class ReminderNotificationActions {
  static const snooze = 'reminder_snooze';

  /// How long "Snooze 1 hour" snoozes.
  static const snoozeFor = Duration(hours: 1);

  /// Button text in the app's language when the notifications are set up.
  static String get snoozeLabel => currentL10n.medNotifActionSnooze;
}

/// A Taken tap (or a reminder's "Snooze 1 hour") that could not be
/// written to the database yet.
class PendingDoseAction {
  const PendingDoseAction({required this.payload, required DoseStatus this.status, required this.actedAt});

  /// "Snooze 1 hour" on a reminder notification ([payload]: `reminder:<id>`).
  const PendingDoseAction.snooze({required this.payload, required this.actedAt}) : status = null;

  static const _snoozeValue = 'snooze';

  final String payload;

  /// Taken; null for a reminder snooze.
  final DoseStatus? status;
  final DateTime actedAt;

  bool get isSnooze => status == null;

  Map<String, Object> toJson() => {
        'p': payload,
        's': status?.dbValue ?? _snoozeValue,
        'a': actedAt.millisecondsSinceEpoch,
      };

  static PendingDoseAction? fromJson(Object? json) {
    if (json is! Map) return null;
    final p = json['p'], s = json['s'], a = json['a'];
    if (p is! String || s is! String || a is! int) return null;
    final at = DateTime.fromMillisecondsSinceEpoch(a);
    if (s == _snoozeValue) return PendingDoseAction.snooze(payload: p, actedAt: at);
    // Only a stored Taken tap is applied. A Skip tap kept by an older
    // version (or anything unknown) is dropped: nothing is written, and the
    // dose is counted as missed once its grace window has passed.
    if (s != DoseStatus.taken.dbValue) return null;
    return PendingDoseAction(payload: p, status: DoseStatus.taken, actedAt: at);
  }
}

/// Taken taps from notifications received while the app was not
/// running, kept until the app next opens.
///
/// Why not write to the database from the background: the database is
/// SQLCipher-encrypted and owned by the app's main isolate (one drift
/// connection on its own background isolate). Opening a second connection
/// from the notification isolate would need the key, the native SQLCipher
/// library and careful locking against the running app. Instead the tap is
/// stored here, in the OS secure store (Android Keystore / iOS Keychain,
/// readable after first unlock), and applied when the app opens or comes
/// back to the foreground. Only the plan id, the dose time, Taken and
/// when it was tapped are stored; no names.
class PendingDoseActionStore {
  PendingDoseActionStore(this._store);

  static const key = 'doses.pending_actions';

  /// Older taps are dropped (keeps the entry small).
  static const maxEntries = 200;

  final SecretStore _store;

  Future<void> add(PendingDoseAction action) async {
    final all = await _readAll();
    all.add(action);
    final kept = all.length > maxEntries ? all.sublist(all.length - maxEntries) : all;
    await _store.write(key, jsonEncode([for (final a in kept) a.toJson()]));
  }

  /// Every stored tap, oldest first; the store is emptied.
  ///
  /// The background handler may add a tap at the same moment (it runs in
  /// another isolate): the entry is only deleted if it did not change
  /// while it was being read, otherwise it is read again.
  Future<List<PendingDoseAction>> takeAll() async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final raw = await _store.read(key);
      if (raw == null || raw.isEmpty) return [];
      if (await _store.read(key) != raw) continue;
      await _store.delete(key);
      return _parse(raw);
    }
    final all = await _readAll();
    if (all.isNotEmpty) await _store.delete(key);
    return all;
  }

  Future<List<PendingDoseAction>> _readAll() async => _parse(await _store.read(key));

  static List<PendingDoseAction> _parse(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return [for (final e in list) ?PendingDoseAction.fromJson(e)];
    } catch (_) {
      return [];
    }
  }
}

/// Name under which the running app listens for taps stored by the
/// background handler ([IsolateNameServer]; same process, other isolate).
const doseActionsPortName = 'medrecords.dose_actions';

/// Taken tapped on a dose notification, handled in the plugin's
/// background isolate (also used while the app is open: buttons that do
/// not open the app always go to the background isolate). Stores the tap
/// in [store], then asks the running app, if any, to apply it now
/// ([DoseActionHandler.listenForBackgroundTaps]); otherwise the app applies
/// it when it next opens. Returns whether a tap was stored.
Future<bool> storeBackgroundDoseAction(
  PendingDoseActionStore store, {
  required String? actionId,
  required String? payload,
  required DateTime actedAt,
  void Function()? notifyApp,
}) async {
  if (payload == null) return false;
  if (actionId == ReminderNotificationActions.snooze) {
    if (ReminderPayload.tryParse(payload) == null) return false;
    await store.add(PendingDoseAction.snooze(payload: payload, actedAt: actedAt));
    (notifyApp ?? notifyRunningApp)();
    return true;
  }
  final status = DoseNotificationActions.statusFor(actionId);
  if (status == null || DosePayload.tryParse(payload) == null) return false;
  await store.add(PendingDoseAction(payload: payload, status: status, actedAt: actedAt));
  (notifyApp ?? notifyRunningApp)();
  return true;
}

/// "Snooze 1 hour" on a reminder notification: the reminder notifies
/// again an hour after the tap. Its due date is not changed.
Future<bool> snoozeReminderFromNotification(
  MedicinesRepository reminders, {
  required String payload,
  required DateTime actedAt,
}) async {
  final id = ReminderPayload.tryParse(payload);
  if (id == null) return false;
  await reminders.snoozeReminder(id, actedAt.add(ReminderNotificationActions.snoozeFor));
  return true;
}

/// Wakes the running app's [DoseActionHandler], if the app is running.
void notifyRunningApp() => IsolateNameServer.lookupPortByName(doseActionsPortName)?.send(null);

/// Records a dose from a notification payload and button.
Future<bool> recordDoseFromNotification(
  DoseLogRepository log, {
  required String payload,
  required DoseStatus status,
  required DateTime actedAt,
}) async {
  final p = DosePayload.tryParse(payload);
  if (p == null) return false;
  await log.record(
    planId: p.planId,
    scheduledAt: resolveDoseTime(p.time, day: p.day, actedAt: actedAt),
    status: status,
    actedAt: actedAt,
  );
  return true;
}

/// Handles taps on notifications in the running app:
/// - Taken: written to the dose log straight away.
/// - Tapping the notification itself: asks the home screen to show Today
///   ([openTodayRequests]).
/// - Taps stored by the background handler: applied by [replayPending]
///   (on start and whenever the app comes back to the foreground).
class DoseActionHandler {
  DoseActionHandler({required this.log, required this.pending, this.reminders, DateTime Function()? clock})
      : _clock = clock ?? appNow;

  final DoseLogRepository log;
  final PendingDoseActionStore pending;

  /// For "Snooze 1 hour" on reminder notifications; null ignores it.
  final MedicinesRepository? reminders;
  final DateTime Function() _clock;

  /// Incremented each time a notification asks to open the Today screen.
  final ValueNotifier<int> openTodayRequests = ValueNotifier(0);

  Future<void>? _replaying;
  bool _replayAgain = false;
  ReceivePort? _port;

  Future<void> handle({String? actionId, String? payload}) async {
    if (actionId == ReminderNotificationActions.snooze) {
      final repo = reminders;
      if (repo == null || payload == null) return;
      try {
        await snoozeReminderFromNotification(repo, payload: payload, actedAt: _clock());
      } catch (e) {
        AppLogger.error('reminder_snooze_action', e);
      }
      return;
    }
    final status = DoseNotificationActions.statusFor(actionId);
    if (status == null) {
      openTodayRequests.value++;
      return;
    }
    if (payload == null) return;
    try {
      await recordDoseFromNotification(log, payload: payload, status: status, actedAt: _clock());
    } catch (e) {
      AppLogger.error('dose_action', e);
    }
  }

  /// Applies Taken taps made while the app was closed. Safe to call
  /// often; calls never overlap.
  ///
  /// A call made while a replay is running runs it once more afterwards, so
  /// a tap stored meanwhile is not left waiting.
  Future<void> replayPending() {
    final running = _replaying;
    if (running != null) {
      _replayAgain = true;
      return running;
    }
    return _replaying = _replayLoop();
  }

  Future<void> _replayLoop() async {
    try {
      do {
        _replayAgain = false;
        await _replay();
      } while (_replayAgain);
    } finally {
      _replaying = null;
    }
  }

  Future<void> _replay() async {
    try {
      final actions = await pending.takeAll();
      for (final a in actions) {
        if (a.status case final status?) {
          await recordDoseFromNotification(log, payload: a.payload, status: status, actedAt: a.actedAt);
        } else if (reminders case final repo?) {
          await snoozeReminderFromNotification(repo, payload: a.payload, actedAt: a.actedAt);
        }
      }
      if (actions.isNotEmpty) AppLogger.event('dose_actions_replayed');
    } catch (e) {
      AppLogger.error('dose_actions_replay', e);
    }
  }

  /// Applies taps stored by the background handler as soon as they are
  /// stored, while the app is running (e.g. Taken tapped in the shade with
  /// Today on screen). Without this they wait for the next resume or the
  /// Today screen's one-minute refresh.
  void listenForBackgroundTaps() {
    if (_port != null) return;
    final port = _port = ReceivePort();
    IsolateNameServer.removePortNameMapping(doseActionsPortName);
    IsolateNameServer.registerPortWithName(port.sendPort, doseActionsPortName);
    port.listen((_) => replayPending());
  }

  void dispose() {
    final port = _port;
    if (port != null) {
      IsolateNameServer.removePortNameMapping(doseActionsPortName);
      port.close();
      _port = null;
    }
    openTodayRequests.dispose();
  }
}
