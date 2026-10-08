import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';
import '../../../core/utils/app_clock.dart';
import '../domain/dose_log.dart';
import '../domain/dose_log_repository.dart';
import '../domain/notification_plan.dart';

/// Action button ids on dose notifications.
abstract final class DoseNotificationActions {
  static const taken = 'dose_taken';
  static const skip = 'dose_skip';

  static const takenLabel = 'Taken';
  static const skipLabel = 'Skip';

  static DoseStatus? statusFor(String? actionId) => switch (actionId) {
        taken => DoseStatus.taken,
        skip => DoseStatus.skipped,
        _ => null,
      };
}

/// A Taken / Skip tap that could not be written to the database yet.
class PendingDoseAction {
  const PendingDoseAction({required this.payload, required this.status, required this.actedAt});

  final String payload;
  final DoseStatus status;
  final DateTime actedAt;

  Map<String, Object> toJson() => {
        'p': payload,
        's': status.dbValue,
        'a': actedAt.millisecondsSinceEpoch,
      };

  static PendingDoseAction? fromJson(Object? json) {
    if (json is! Map) return null;
    final p = json['p'], s = json['s'], a = json['a'];
    if (p is! String || s is! String || a is! int) return null;
    return PendingDoseAction(
      payload: p,
      status: DoseStatus.fromDb(s),
      actedAt: DateTime.fromMillisecondsSinceEpoch(a),
    );
  }
}

/// Taken / Skip taps from notifications received while the app was not
/// running, kept until the app next opens.
///
/// Why not write to the database from the background: the database is
/// SQLCipher-encrypted and owned by the app's main isolate (one drift
/// connection on its own background isolate). Opening a second connection
/// from the notification isolate would need the key, the native SQLCipher
/// library and careful locking against the running app. Instead the tap is
/// stored here, in the OS secure store (Android Keystore / iOS Keychain,
/// readable after first unlock), and applied when the app opens or comes
/// back to the foreground. Only the plan id, the dose time, Taken/Skip and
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
  Future<List<PendingDoseAction>> takeAll() async {
    final all = await _readAll();
    if (all.isNotEmpty) await _store.delete(key);
    return all;
  }

  Future<List<PendingDoseAction>> _readAll() async {
    final raw = await _store.read(key);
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
/// - Taken / Skip: written to the dose log straight away.
/// - Tapping the notification itself: asks the home screen to show Today
///   ([openTodayRequests]).
/// - Taps stored by the background handler: applied by [replayPending]
///   (on start and whenever the app comes back to the foreground).
class DoseActionHandler {
  DoseActionHandler({required this.log, required this.pending, DateTime Function()? clock})
      : _clock = clock ?? appNow;

  final DoseLogRepository log;
  final PendingDoseActionStore pending;
  final DateTime Function() _clock;

  /// Incremented each time a notification asks to open the Today screen.
  final ValueNotifier<int> openTodayRequests = ValueNotifier(0);

  Future<void>? _replaying;

  Future<void> handle({String? actionId, String? payload}) async {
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

  /// Applies Taken / Skip taps made while the app was closed. Safe to call
  /// often; calls never overlap.
  Future<void> replayPending() => _replaying ??= _replay().whenComplete(() => _replaying = null);

  Future<void> _replay() async {
    try {
      final actions = await pending.takeAll();
      for (final a in actions) {
        await recordDoseFromNotification(log, payload: a.payload, status: a.status, actedAt: a.actedAt);
      }
      if (actions.isNotEmpty) AppLogger.event('dose_actions_replayed');
    } catch (e) {
      AppLogger.error('dose_actions_replay', e);
    }
  }

  void dispose() => openTodayRequests.dispose();
}
