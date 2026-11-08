import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../domain/dose_time.dart';
import '../domain/medication_plan.dart';
import '../domain/medicines_repository.dart';
import '../domain/reminder.dart';

class DriftMedicinesRepository implements MedicinesRepository {
  DriftMedicinesRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<MedicationPlan>> watchPlans() {
    final q = _db.select(_db.medicationPlans)
      ..orderBy([(p) => OrderingTerm.asc(p.createdAt), (p) => OrderingTerm.asc(p.id)]);
    return q.watch().map((rows) => [for (final r in rows) _plan(r)]);
  }

  @override
  Future<MedicationPlan> addPlan(MedicationPlanDraft draft) async {
    final id = await _db.into(_db.medicationPlans).insert(MedicationPlansCompanion.insert(
          personId: Value(draft.personId),
          documentId: Value(draft.documentId),
          medicineName: _required(draft.medicineName),
          dosage: Value(_blankToNull(draft.dosage)),
          instructions: Value(_blankToNull(draft.instructions)),
          startDate: dateOnly(draft.startDate),
          endDate: Value(draft.endDate == null ? null : dateOnly(draft.endDate!)),
          times: Value(_times(draft)),
          asNeeded: Value(draft.asNeeded),
          doseLogFrom: Value(appNow()),
          sourceFindingId: Value(draft.sourceFindingId),
          sourcePage: Value(draft.sourcePage),
        ));
    AppLogger.event('medication_plan_added');
    return _plan(await (_db.select(_db.medicationPlans)..where((p) => p.id.equals(id))).getSingle());
  }

  @override
  Future<void> updatePlan(int id, MedicationPlanDraft draft) async {
    await (_db.update(_db.medicationPlans)..where((p) => p.id.equals(id))).write(MedicationPlansCompanion(
      personId: Value(draft.personId),
      documentId: Value(draft.documentId),
      medicineName: Value(_required(draft.medicineName)),
      dosage: Value(_blankToNull(draft.dosage)),
      instructions: Value(_blankToNull(draft.instructions)),
      startDate: Value(dateOnly(draft.startDate)),
      endDate: Value(draft.endDate == null ? null : dateOnly(draft.endDate!)),
      times: Value(_times(draft)),
      asNeeded: Value(draft.asNeeded),
    ));
    AppLogger.event('medication_plan_updated');
  }

  @override
  Future<void> setPlanActive(int id, bool active) async {
    // Resuming counts doses from now on: the paused days are not "missed".
    final q = _db.update(_db.medicationPlans)..where((p) => p.id.equals(id));
    if (active) q.where((p) => p.active.equals(false));
    await q.write(MedicationPlansCompanion(
      active: Value(active),
      doseLogFrom: active ? Value(appNow()) : const Value.absent(),
    ));
    AppLogger.event(active ? 'medication_plan_resumed' : 'medication_plan_paused');
  }

  @override
  Future<void> finishPlan(int id, {required DateTime today}) async {
    await (_db.update(_db.medicationPlans)..where((p) => p.id.equals(id))).write(MedicationPlansCompanion(
      active: const Value(false),
      endDate: Value(dateOnly(today)),
    ));
    AppLogger.event('medication_plan_finished');
  }

  @override
  Future<void> deletePlan(int id) async {
    await (_db.delete(_db.medicationPlans)..where((p) => p.id.equals(id))).go();
    AppLogger.event('medication_plan_deleted');
  }

  @override
  Stream<List<Reminder>> watchReminders() {
    final q = _db.select(_db.reminders)
      ..orderBy([(r) => OrderingTerm.asc(r.dueAt), (r) => OrderingTerm.asc(r.id)]);
    return q.watch().map((rows) => [for (final r in rows) _reminder(r)]);
  }

  @override
  Future<Reminder> addReminder(ReminderDraft draft) async {
    final id = await _db.into(_db.reminders).insert(RemindersCompanion.insert(
          personId: Value(draft.personId),
          documentId: Value(draft.documentId),
          kind: draft.kind.dbValue,
          title: _title(draft.title),
          dueAt: _dueAt(draft),
          notify: Value(draft.notify),
          done: Value(draft.done),
          description: Value(_description(draft.description)),
          hasTime: Value(draft.hasTime),
          hospitalId: Value(draft.hospitalId),
        ));
    AppLogger.event('reminder_added');
    return _reminder(await (_db.select(_db.reminders)..where((r) => r.id.equals(id))).getSingle());
  }

  @override
  Future<void> updateReminder(int id, ReminderDraft draft) async {
    await _db.transaction(() async {
      final old = await (_db.select(_db.reminders)..where((r) => r.id.equals(id))).getSingleOrNull();
      if (old == null) return;
      final dueAt = _dueAt(draft);
      final dueChanged = old.dueAt != dueAt || old.hasTime != draft.hasTime;
      await (_db.update(_db.reminders)..where((r) => r.id.equals(id))).write(RemindersCompanion(
        personId: Value(draft.personId),
        kind: Value(draft.kind.dbValue),
        title: Value(_title(draft.title)),
        dueAt: Value(dueAt),
        notify: Value(draft.notify),
        done: Value(draft.done),
        description: Value(_description(draft.description)),
        hasTime: Value(draft.hasTime),
        hospitalId: Value(draft.hospitalId),
        snoozedUntil: dueChanged || draft.done ? const Value(null) : const Value.absent(),
      ));
    });
    AppLogger.event('reminder_updated');
  }

  @override
  Future<void> setReminderDone(int id, bool done) async {
    await (_db.update(_db.reminders)..where((r) => r.id.equals(id))).write(RemindersCompanion(
      done: Value(done),
      snoozedUntil: done ? const Value(null) : const Value.absent(),
    ));
    AppLogger.event('reminder_done_changed');
  }

  @override
  Future<void> snoozeReminder(int id, DateTime until) async {
    await (_db.update(_db.reminders)..where((r) => r.id.equals(id) & r.done.equals(false)))
        .write(RemindersCompanion(snoozedUntil: Value(until)));
    AppLogger.event('reminder_snoozed');
  }

  @override
  Future<void> deleteReminder(int id) async {
    await (_db.delete(_db.reminders)..where((r) => r.id.equals(id))).go();
    AppLogger.event('reminder_deleted');
  }

  static String _times(MedicationPlanDraft d) => d.asNeeded ? '' : DoseTime.formatList(d.times);

  static MedicationPlan _plan(MedicationPlanRow r) => MedicationPlan(
        id: r.id,
        personId: r.personId,
        documentId: r.documentId,
        medicineName: r.medicineName,
        dosage: r.dosage,
        instructions: r.instructions,
        startDate: r.startDate,
        endDate: r.endDate,
        times: DoseTime.parseList(r.times),
        asNeeded: r.asNeeded,
        active: r.active,
        createdAt: r.createdAt,
        doseLogFrom: r.doseLogFrom,
        sourceFindingId: r.sourceFindingId,
        sourcePage: r.sourcePage,
      );

  static Reminder _reminder(ReminderRow r) => Reminder(
        id: r.id,
        personId: r.personId,
        documentId: r.documentId,
        kind: ReminderKind.fromDb(r.kind),
        title: r.title,
        dueAt: r.dueAt,
        notify: r.notify,
        done: r.done,
        createdAt: r.createdAt,
        description: r.description,
        hasTime: r.hasTime,
        hospitalId: r.hospitalId,
        snoozedUntil: r.snoozedUntil,
      );

  /// Without a time only the date is kept (start of the day).
  static DateTime _dueAt(ReminderDraft d) => d.hasTime ? d.dueAt : dateOnly(d.dueAt);

  static String _title(String s) {
    final t = _required(s);
    if (t.length > ReminderLimits.title) throw ArgumentError.value(s, 'title', 'too long');
    return t;
  }

  static String? _description(String? s) {
    final t = _blankToNull(s);
    if (t != null && t.length > ReminderLimits.description) throw ArgumentError.value(s, 'description', 'too long');
    return t;
  }

  static String _required(String s) {
    final t = s.trim();
    if (t.isEmpty) throw ArgumentError.value(s, 'name', 'must not be blank');
    return t;
  }

  static String? _blankToNull(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}
