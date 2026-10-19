import 'dart:async';

import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/medicines/application/reminder_scheduler.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_log_repository.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/medicines_repository.dart';
import 'package:medrecords/features/medicines/domain/notification_plan.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';

/// In-memory plans and reminders. Synthetic data only.
class FakeMedicinesRepository implements MedicinesRepository {
  FakeMedicinesRepository({List<MedicationPlan>? plans, List<Reminder>? reminders})
      : plans = plans ?? [],
        reminders = reminders ?? [];

  final List<MedicationPlan> plans;
  final List<Reminder> reminders;
  final _changes = StreamController<void>.broadcast();
  int _nextId = 100;

  void _changed() => _changes.add(null);

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  @override
  Stream<List<MedicationPlan>> watchPlans() => _watch(() => List.of(plans));

  @override
  Stream<List<Reminder>> watchReminders() =>
      _watch(() => List.of(reminders)..sort((a, b) => a.dueAt.compareTo(b.dueAt)));

  MedicationPlan _fromDraft(int id, MedicationPlanDraft d, {bool active = true}) => MedicationPlan(
        id: id,
        personId: d.personId,
        documentId: d.documentId,
        medicineName: d.medicineName,
        dosage: d.dosage,
        instructions: d.instructions,
        startDate: d.startDate,
        endDate: d.endDate,
        times: d.asNeeded ? const [] : DoseTime.normalize(d.times),
        asNeeded: d.asNeeded,
        active: active,
        createdAt: DateTime(2026, 10, 1),
      );

  @override
  Future<MedicationPlan> addPlan(MedicationPlanDraft draft) async {
    final p = _fromDraft(_nextId++, draft);
    plans.add(p);
    _changed();
    return p;
  }

  @override
  Future<void> updatePlan(int id, MedicationPlanDraft draft) async {
    final i = plans.indexWhere((p) => p.id == id);
    plans[i] = _fromDraft(id, draft, active: plans[i].active);
    _changed();
  }

  @override
  Future<void> setPlanActive(int id, bool active) async {
    final i = plans.indexWhere((p) => p.id == id);
    plans[i] = _fromDraft(id, plans[i].toDraft(), active: active);
    _changed();
  }

  @override
  Future<void> finishPlan(int id, {required DateTime today}) async {
    final i = plans.indexWhere((p) => p.id == id);
    final d = plans[i].toDraft();
    plans[i] = _fromDraft(
      id,
      MedicationPlanDraft(
        medicineName: d.medicineName,
        startDate: d.startDate,
        endDate: dateOnly(today),
        times: d.times,
        personId: d.personId,
        documentId: d.documentId,
      ),
      active: false,
    );
    _changed();
  }

  @override
  Future<void> deletePlan(int id) async {
    plans.removeWhere((p) => p.id == id);
    _changed();
  }

  Reminder _reminderFrom(int id, ReminderDraft d, {DateTime? snoozedUntil, DateTime? createdAt}) => Reminder(
        id: id,
        kind: d.kind,
        title: d.title.trim(),
        dueAt: d.hasTime ? d.dueAt : dateOnly(d.dueAt),
        notify: d.notify,
        done: d.done,
        personId: d.personId,
        documentId: d.documentId,
        description: d.description?.trim().isEmpty ?? true ? null : d.description!.trim(),
        hasTime: d.hasTime,
        hospitalId: d.hospitalId,
        snoozedUntil: snoozedUntil,
        createdAt: createdAt ?? DateTime(2026, 10, 1),
      );

  @override
  Future<Reminder> addReminder(ReminderDraft d) async {
    final r = _reminderFrom(_nextId++, d);
    reminders.add(r);
    _changed();
    return r;
  }

  @override
  Future<void> updateReminder(int id, ReminderDraft d) async {
    final i = reminders.indexWhere((r) => r.id == id);
    final old = reminders[i];
    final updated = _reminderFrom(id, d, createdAt: old.createdAt);
    final dueChanged = old.dueAt != updated.dueAt || old.hasTime != updated.hasTime;
    reminders[i] = _reminderFrom(
      id,
      d,
      createdAt: old.createdAt,
      snoozedUntil: dueChanged || d.done ? null : old.snoozedUntil,
    );
    _changed();
  }

  @override
  Future<void> setReminderDone(int id, bool done) async {
    final i = reminders.indexWhere((r) => r.id == id);
    final r = reminders[i];
    final d = r.toDraft();
    reminders[i] = _reminderFrom(
      id,
      ReminderDraft(
        kind: d.kind,
        title: d.title,
        dueAt: d.dueAt,
        personId: d.personId,
        documentId: d.documentId,
        notify: d.notify,
        description: d.description,
        hasTime: d.hasTime,
        hospitalId: d.hospitalId,
        done: done,
      ),
      createdAt: r.createdAt,
      snoozedUntil: done ? null : r.snoozedUntil,
    );
    _changed();
  }

  @override
  Future<void> snoozeReminder(int id, DateTime until) async {
    final i = reminders.indexWhere((r) => r.id == id);
    if (i < 0 || reminders[i].done) return;
    final r = reminders[i];
    reminders[i] = _reminderFrom(id, r.toDraft(), createdAt: r.createdAt, snoozedUntil: until);
    _changed();
  }

  @override
  Future<void> deleteReminder(int id) async {
    reminders.removeWhere((r) => r.id == id);
    _changed();
  }
}

/// Counts reschedules and permission requests; schedules nothing.
class FakeReminderScheduler implements ReminderScheduler {
  int reschedules = 0;
  int permissionRequests = 0;
  int alarmPermissionRequests = 0;
  bool allow = true;
  bool lastAlarmMode = false;
  bool lastMissedNudge = false;
  DoseTime? lastUntimedAlertTime;
  List<Reminder> lastReminders = const [];
  Set<(int, DateTime)> lastMarkedDoses = const {};
  Map<int, VisitSource> lastVisits = const {};
  List<Appointment> lastAppointments = const [];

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
  }) async {
    reschedules++;
    lastAlarmMode = alarmMode;
    lastMissedNudge = missedNudge;
    lastUntimedAlertTime = untimedAlertTime;
    lastMarkedDoses = markedDoses;
    lastVisits = visits;
    lastAppointments = appointments;
    lastReminders = reminders;
  }

  int catchUps = 0;

  @override
  Future<int> catchUpMissedAppointments({required List<Appointment> appointments, required bool showNames}) async {
    catchUps++;
    return 0;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return allow;
  }

  @override
  Future<bool> requestAlarmPermission() async {
    alarmPermissionRequests++;
    return allow;
  }
}

/// In-memory dose log. Synthetic data only.
class FakeDoseLogRepository implements DoseLogRepository {
  FakeDoseLogRepository([List<DoseEntry>? entries]) : entries = entries ?? [];

  final List<DoseEntry> entries;
  final _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  @override
  Stream<List<DoseEntry>> watchBetween(DateTime from, DateTime to) async* {
    List<DoseEntry> read() => [
          for (final e in entries)
            if (!e.scheduledAt.isBefore(from) && e.scheduledAt.isBefore(to)) e,
        ]..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  @override
  Future<void> record({
    required int planId,
    required DateTime scheduledAt,
    required DoseStatus status,
    required DateTime actedAt,
  }) async {
    entries.removeWhere((e) => e.planId == planId && e.scheduledAt == scheduledAt);
    entries.add(DoseEntry(id: _nextId++, planId: planId, scheduledAt: scheduledAt, status: status, actedAt: actedAt));
    _changes.add(null);
  }

  @override
  Future<void> undo({required int planId, required DateTime scheduledAt}) async {
    entries.removeWhere((e) => e.planId == planId && e.scheduledAt == scheduledAt);
    _changes.add(null);
  }
}
