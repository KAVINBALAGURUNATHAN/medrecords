import 'dart:async';

import '../../../core/security/app_logger.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/domain/appointment_repository.dart';
import '../../documents/domain/document_repository.dart';
import '../domain/medication_plan.dart';
import '../domain/medicines_repository.dart';
import '../domain/notification_plan.dart';
import '../domain/reminder.dart';
import 'reminder_scheduler.dart';
import 'reminder_settings.dart';

/// Reschedules notifications on app start and after every change to plans,
/// reminders, appointments (including a backup restore) or the
/// notification setting.
class ReminderSync {
  ReminderSync({
    required this.medicines,
    required this.documents,
    required this.scheduler,
    required this.settings,
    this.appointments,
    this.debounce = const Duration(milliseconds: 300),
  });

  final MedicinesRepository medicines;
  final DocumentRepository documents;
  final ReminderScheduler scheduler;
  final ReminderSettings settings;

  /// Appointment reminders; null when appointments are not available.
  final AppointmentRepository? appointments;
  final Duration debounce;

  List<MedicationPlan>? _plans;
  List<Reminder>? _reminders;
  List<Appointment>? _appointments;
  final _subs = <StreamSubscription<Object?>>[];
  Timer? _timer;

  void start() {
    _subs.add(medicines.watchPlans().listen((p) {
      _plans = p;
      _schedule();
    }, onError: (Object e) => AppLogger.error('reminders_watch_plans', e)));
    _subs.add(medicines.watchReminders().listen((r) {
      _reminders = r;
      _schedule();
    }, onError: (Object e) => AppLogger.error('reminders_watch', e)));
    if (appointments case final repo?) {
      _subs.add(repo.watchAll().listen((a) {
        _appointments = a;
        _schedule();
      }, onError: (Object e) => AppLogger.error('reminders_watch_appointments', e)));
    } else {
      _appointments = const [];
    }
    settings.addListener(_schedule);
  }

  void _schedule() {
    if (_plans == null || _reminders == null || _appointments == null) return;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(_run()));
  }

  Future<void> _run() async {
    final plans = _plans!;
    final sources = <int, PrescriptionSource>{};
    for (final id in {for (final p in plans) ?p.documentId}) {
      try {
        final doc = await documents.findById(id);
        if (doc != null) sources[id] = PrescriptionSource(doctor: doc.doctor, date: doc.documentDate);
      } catch (e) {
        AppLogger.error('reminders_source', e);
      }
    }
    // Follow-up reminders name the visit's day and time ("Doctor visit
    // tomorrow at 10:30 AM"), read from their record.
    final visits = <int, VisitSource>{};
    final reminders = _reminders!;
    for (final id in {
      for (final r in reminders)
        if (r.kind == ReminderKind.followUp && !r.done) ?r.documentId,
    }) {
      try {
        final doc = await documents.findById(id);
        if (doc?.followUpDate case final date?) {
          visits[id] = VisitSource(date: date, time: doc!.followUpTime, doctor: doc.doctor, hospital: doc.hospital);
        }
      } catch (e) {
        AppLogger.error('reminders_visit', e);
      }
    }
    await scheduler.reschedule(
      plans: plans,
      reminders: reminders,
      showNames: settings.showNames,
      sources: sources,
      visits: visits,
      appointments: _appointments!,
    );
  }

  Future<void> dispose() async {
    _timer?.cancel();
    settings.removeListener(_schedule);
    for (final s in _subs) {
      await s.cancel();
    }
  }
}
