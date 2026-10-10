import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../../appointments/domain/appointment.dart';
import '../domain/medication_plan.dart';
import '../domain/notification_plan.dart';
import '../domain/reminder.dart';

/// Keeps the phone's scheduled notifications in line with the saved plans
/// and reminders. Behind an interface so tests use a fake.
abstract interface class ReminderScheduler {
  /// Replaces all scheduled notifications with those for [plans],
  /// [reminders] and [appointments] (called on app start and after every
  /// change). A deleted appointment's notification is cancelled here.
  /// [missedNudge]: the 9 PM "Missed doses today" notification.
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
  });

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
  Future<bool> requestPermission();
  Future<bool> requestFullScreenPermission();
}

/// [ReminderScheduler] on top of a [NotificationGateway]: cancels pending
/// notifications that are no longer wanted and (re)schedules the rest.
/// Scheduling the same id again replaces it, so ids stay stable.
class NotificationReminderScheduler implements ReminderScheduler {
  NotificationReminderScheduler(this._gateway, {DateTime Function()? clock}) : _clock = clock ?? appNow;

  final NotificationGateway _gateway;
  final DateTime Function() _clock;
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
  }) {
    // Runs one after another so two quick changes never interleave.
    final run = _last.then(
      (_) => _apply(plans, reminders, showNames, sources, visits, appointments, markedDoses, alarmMode, missedNudge),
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
