import 'medication_plan.dart';
import 'reminder.dart';

/// Medicine plans and one-off reminders. Screens use only this interface.
abstract interface class MedicinesRepository {
  /// All plans, oldest first. Emits again on every change.
  Stream<List<MedicationPlan>> watchPlans();

  Future<MedicationPlan> addPlan(MedicationPlanDraft draft);

  /// Replaces what the user can edit; the active/paused state is kept.
  Future<void> updatePlan(int id, MedicationPlanDraft draft);

  /// Pause (false) or resume (true).
  Future<void> setPlanActive(int id, bool active);

  /// "Course finished": stops reminders and sets the end date to [today].
  Future<void> finishPlan(int id, {required DateTime today});

  Future<void> deletePlan(int id);

  /// All one-off reminders, soonest first. Emits again on every change.
  Stream<List<Reminder>> watchReminders();

  Future<Reminder> addReminder(ReminderDraft draft);

  Future<void> setReminderDone(int id, bool done);

  Future<void> deleteReminder(int id);
}
