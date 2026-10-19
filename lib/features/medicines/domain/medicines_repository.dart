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

  /// Replaces what the user can edit (including done). The snooze is
  /// cleared when the due date/time changes or the reminder is completed.
  Future<void> updateReminder(int id, ReminderDraft draft);

  /// Completing clears any snooze.
  Future<void> setReminderDone(int id, bool done);

  /// The notification fires at [until] instead; the due date is kept.
  Future<void> snoozeReminder(int id, DateTime until);

  Future<void> deleteReminder(int id);
}
