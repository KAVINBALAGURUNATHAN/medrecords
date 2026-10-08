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
  Future<void> reschedule({
    required List<MedicationPlan> plans,
    required List<Reminder> reminders,
    required bool showNames,
    Map<int, PrescriptionSource> sources = const {},
    Map<int, VisitSource> visits = const {},
    List<Appointment> appointments = const [],
  });

  /// Asks for permission to show notifications (Android 13+, iOS).
  /// True when notifications are allowed.
  Future<bool> requestPermission();
}

/// The platform notification API, reduced to what the scheduler needs.
abstract interface class NotificationGateway {
  Future<void> initialize();
  Future<Set<int>> pendingIds();
  Future<void> cancel(int id);
  Future<void> schedule(PlannedNotification n);
  Future<bool> requestPermission();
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
  }) {
    // Runs one after another so two quick changes never interleave.
    final run = _last.then((_) => _apply(plans, reminders, showNames, sources, visits, appointments));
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
    );
    final wantedIds = {for (final n in wanted) n.id};
    for (final id in await _gateway.pendingIds()) {
      if (!wantedIds.contains(id)) await _gateway.cancel(id);
    }
    for (final n in wanted) {
      await _gateway.schedule(n);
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
}
