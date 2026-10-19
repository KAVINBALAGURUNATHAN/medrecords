import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/domain/appointment_catch_up.dart';
import '../domain/dose_time.dart';
import '../domain/medication_plan.dart';
import '../domain/notification_plan.dart';
import '../domain/reminder.dart';
import 'caught_up_alert_store.dart';

/// Keeps the phone's scheduled notifications in line with the saved plans
/// and reminders. Behind an interface so tests use a fake.
abstract interface class ReminderScheduler {
  /// Replaces all scheduled notifications with those for [plans],
  /// [reminders] and [appointments] (called on app start and after every
  /// change). A deleted appointment's notification is cancelled here.
  /// [missedNudge]: the 9 PM "Missed doses today" notification.
  /// [untimedAlertTime]: when reminders without a time notify (none when null).
  Future<void> reschedule({
    required List<MedicationPlan> plans,
    required List<Reminder> reminders,
    required bool showNames,
    Map<int, PrescriptionSource> sources = const {},
    Map<int, VisitSource> visits = const {},
    List<Appointment> appointments = const [],
    Set<(int, DateTime)> markedDoses = const {},
    bool alarmMode = false,
    bool missedNudge = false,
    DoseTime? untimedAlertTime,
  });

  /// Shows, once and straight away, appointment alerts missed while the
  /// phone was off (see [missedAppointmentAlerts]): "Appointment today."
  /// Names only with [showNames]. Returns how many were shown.
  Future<int> catchUpMissedAppointments({required List<Appointment> appointments, required bool showNames});

  /// Asks for permission to show notifications (Android 13+, iOS).
  /// True when notifications are allowed.
  Future<bool> requestPermission();

  /// Alarm mode: asks for notifications and, on Android 14+, for showing
  /// full-screen alerts. Called only when the user turns alarm mode on.
  /// True when dose alarms can ring.
  Future<bool> requestAlarmPermission();
}

/// The platform notification API, reduced to what the scheduler needs.
abstract interface class NotificationGateway {
  Future<void> initialize();
  Future<Set<int>> pendingIds();
  Future<void> cancel(int id);
  /// [alarm]: a dose notification in alarm mode (full-screen, alarm
  /// sound repeating until Taken / Skip).
  Future<void> schedule(PlannedNotification n, {bool alarm = false});

  /// Shows [n] now (a late alert).
  Future<void> show(PlannedNotification n);
  Future<bool> requestPermission();
  Future<bool> requestFullScreenPermission();
}

/// [ReminderScheduler] on top of a [NotificationGateway]: cancels pending
/// notifications that are no longer wanted and (re)schedules the rest.
/// Scheduling the same id again replaces it, so ids stay stable.
class NotificationReminderScheduler implements ReminderScheduler {
  NotificationReminderScheduler(
    this._gateway, {
    DateTime Function()? clock,
    this.caughtUp,
    this.bootedAt,
  }) : _clock = clock ?? appNow;

  final NotificationGateway _gateway;
  final DateTime Function() _clock;

  /// Late alerts already shown; null turns the catch-up off.
  final CaughtUpAlertStore? caughtUp;

  /// When the phone last started (null result: unknown); null turns the
  /// catch-up off.
  final Future<DateTime?> Function()? bootedAt;
  Future<void>? _init;
  Future<void> _last = Future.value();

  Future<void> _ready() => _init ??= _gateway.initialize();

  @override
  Future<void> reschedule({
    required List<MedicationPlan> plans,
    required List<Reminder> reminders,
    required bool showNames,
    Map<int, PrescriptionSource> sources = const {},
    Map<int, VisitSource> visits = const {},
    List<Appointment> appointments = const [],
    Set<(int, DateTime)> markedDoses = const {},
    bool alarmMode = false,
    bool missedNudge = false,
    DoseTime? untimedAlertTime,
  }) {
    // Runs one after another so two quick changes never interleave.
    final run = _last.then(
      (_) => _apply(plans, reminders, showNames, sources, visits, appointments, markedDoses, alarmMode, missedNudge, untimedAlertTime),
    );
    _last = run.catchError((Object e) => AppLogger.error('reminders_reschedule', e));
    return _last;
  }

  Future<void> _apply(
    List<MedicationPlan> plans,
    List<Reminder> reminders,
    bool showNames,
    Map<int, PrescriptionSource> sources,
    Map<int, VisitSource> visits,
    List<Appointment> appointments,
    Set<(int, DateTime)> markedDoses,
    bool alarmMode,
    bool missedNudge,
    DoseTime? untimedAlertTime,
  ) async {
    await _ready();
    final wanted = NotificationPlanner.plan(
      plans: plans,
      reminders: reminders,
      now: _clock(),
      showNames: showNames,
      sources: sources,
      visits: visits,
      appointments: appointments,
      markedDoses: markedDoses,
      missedNudge: missedNudge,
      untimedAlertTime: untimedAlertTime,
    );
    final wantedIds = {for (final n in wanted) n.id};
    for (final id in await _gateway.pendingIds()) {
      if (!wantedIds.contains(id)) await _gateway.cancel(id);
    }
    for (final n in wanted) {
      await _gateway.schedule(n, alarm: alarmMode && n.isDose);
    }
    AppLogger.event('reminders_rescheduled');
  }

  @override
  Future<int> catchUpMissedAppointments({required List<Appointment> appointments, required bool showNames}) {
    final store = caughtUp;
    final boot = bootedAt;
    if (store == null || boot == null) return Future.value(0);
    // In line with rescheduling, so two runs never show the same alert.
    final run = _last.then((_) => _catchUp(store, boot, appointments, showNames));
    _last = run.then((_) {}, onError: (Object e) => AppLogger.error('reminders_catch_up', e));
    return run.catchError((Object _) => 0);
  }

  Future<int> _catchUp(
    CaughtUpAlertStore store,
    Future<DateTime?> Function() boot,
    List<Appointment> appointments,
    bool showNames,
  ) async {
    final now = _clock();
    final missed = missedAppointmentAlerts(
      appointments: appointments,
      now: now,
      bootedAt: await boot(),
      delivered: await store.read(),
    );
    if (missed.isEmpty) return 0;
    await _ready();
    for (final m in missed) {
      final a = m.appointment;
      if (a.id > NotificationIds.maxAppointmentId) continue;
      await _gateway.show(PlannedNotification(
        id: NotificationIds.appointment(a.id),
        at: now,
        title: NotificationText.appointmentTitle,
        // Said from now: "Appointment today." / "Appointment tomorrow at 10:00 AM."
        body: appointmentNotificationBody(a.toDraft(), now, showNames: showNames),
      ));
    }
    await store.add([for (final m in missed) ...m.keys], now: now);
    AppLogger.event('appointment_alerts_caught_up');
    return missed.length;
  }

  @override
  Future<bool> requestPermission() async {
    try {
      await _ready();
      return await _gateway.requestPermission();
    } catch (e) {
      AppLogger.error('reminders_permission', e);
      return false;
    }
  }

  @override
  Future<bool> requestAlarmPermission() async {
    try {
      await _ready();
      final notifications = await _gateway.requestPermission();
      final fullScreen = await _gateway.requestFullScreenPermission();
      return notifications && fullScreen;
    } catch (e) {
      AppLogger.error('alarm_permission', e);
      return false;
    }
  }
}
