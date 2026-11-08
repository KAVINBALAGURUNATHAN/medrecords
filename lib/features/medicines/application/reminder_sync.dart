import '../../../core/config/app_features.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/domain/appointment_repository.dart';
import '../../documents/domain/document_repository.dart';
import '../../people/domain/person.dart';
import '../domain/dose_log_repository.dart';
import '../domain/medication_plan.dart';
import '../domain/medicines_repository.dart';
import '../domain/notification_plan.dart';
import '../domain/reminder.dart';
import 'reminder_scheduler.dart';
import 'reminder_settings.dart';

/// Reschedules notifications on app start, when the app comes back to the
/// foreground ([resumed]) and after every change to plans,
/// reminders, appointments (including a backup restore) or the
/// notification setting, or the app's language (notification texts are
/// written in the language chosen when they are scheduled).
class ReminderSync {
  ReminderSync({
    required this.medicines,
    required this.documents,
    required this.scheduler,
    required this.settings,
    this.appointments,
    this.doseLog,
    this.language,
    this.debounce = const Duration(milliseconds: 300),
    DateTime Function()? clock,
  }) : _clock = clock ?? appNow;

  final MedicinesRepository medicines;
  final DocumentRepository documents;
  final ReminderScheduler scheduler;
  final ReminderSettings settings;

  /// Appointment reminders; null when appointments are not available.
  final AppointmentRepository? appointments;

  /// Doses already marked taken / skipped are not notified again; null
  /// when the dose log is not available.
  final DoseLogRepository? doseLog;

  /// The language setting; a change reschedules everything in the new
  /// language. Null keeps the texts in the current language.
  final Listenable? language;
  final Duration debounce;
  final DateTime Function() _clock;

  List<MedicationPlan>? _plans;
  List<Reminder>? _reminders;
  List<Appointment>? _appointments;
  Set<(int, DateTime)>? _marked;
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
    if (doseLog case final log?) {
      final today = dateOnly(_clock());
      final to = DateTime(today.year, today.month, today.day + NotificationPlanner.windowDays + 1);
      _subs.add(log.watchBetween(today, to).listen((entries) {
        _marked = {for (final e in entries) (e.planId, e.scheduledAt)};
        _schedule();
      }, onError: (Object e) => AppLogger.error('reminders_watch_doses', e)));
    } else {
      _marked = const {};
    }
    settings.addListener(_schedule);
    language?.addListener(_schedule);
  }

  void _schedule() {
    if (_plans == null || _reminders == null || _appointments == null || _marked == null) return;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(_run()));
  }

  Future<void> _run() async {
    final plans = _plans!;
    final sources = <int, PrescriptionSource>{};
    // A source record is read only while it belongs to the plan's person
    // (never another person's doctor or date in a notification).
    final planOwners = <int, int?>{};
    for (final p in plans) {
      if (p.documentId case final id?) planOwners.putIfAbsent(id, () => p.personId);
    }
    for (final MapEntry(key: id, value: owner) in planOwners.entries) {
      try {
        final doc = await documents.findOwned(id, PersonFilter.ofOwner(owner));
        if (doc != null && !AppFeatures.fileOnlyRecords) sources[id] = PrescriptionSource(doctor: doc.doctor, date: doc.documentDate);
      } catch (e) {
        AppLogger.error('reminders_source', e);
      }
    }
    // Follow-up reminders name the visit's day and time ("Doctor visit
    // tomorrow at 10:30 AM"), read from their record.
    final visits = <int, VisitSource>{};
    final reminders = _reminders!;
    final reminderOwners = <int, int?>{};
    for (final r in reminders) {
      if (r.kind == ReminderKind.followUp && !r.done && r.documentId != null) {
        reminderOwners.putIfAbsent(r.documentId!, () => r.personId);
      }
    }
    for (final MapEntry(key: id, value: owner) in reminderOwners.entries) {
      try {
        final doc = await documents.findOwned(id, PersonFilter.ofOwner(owner));
        if (doc?.followUpDate case final date?) {
          visits[id] = VisitSource(date: date, time: doc!.followUpTime,
              doctor: AppFeatures.fileOnlyRecords ? null : doc.doctor,
              hospital: AppFeatures.fileOnlyRecords ? null : doc.hospital);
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
      markedDoses: _marked!,
      alarmMode: settings.alarmMode,
      missedNudge: settings.missedNudge,
      untimedAlertTime: settings.untimedAlertTime,
    );
    // Appointment alerts missed while the phone was off are shown now,
    // once (Android drops scheduled notifications whose time passed while
    // it was off, and does not run the app on start).
    await scheduler.catchUpMissedAppointments(appointments: _appointments!, showNames: settings.showNames);
  }

  /// The app came back to the foreground: reschedules (moving the window
  /// forward) and shows any missed appointment alert.
  void resumed() => _schedule();

  Future<void> dispose() async {
    _timer?.cancel();
    settings.removeListener(_schedule);
    language?.removeListener(_schedule);
    for (final s in _subs) {
      await s.cancel();
    }
  }
}
