import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../../documents/domain/medical_details.dart';
import '../../documents/domain/medical_document.dart';
import '../domain/medication_plan.dart';
import '../domain/prescription_prefill.dart';
import '../domain/reminder.dart';
import '../domain/schedule_suggestions.dart';
import 'plan_setup_sheet.dart';
import 'reminder_sheet.dart';
import '../../../l10n/l10n.dart';

// User flows shared by the Medicines screen and the record details screen.
// Each opens a sheet, saves what the user confirmed and shows the result.

/// Asks for notification permission after something with a notification
/// was saved, and tells the user if notifications are off.
Future<void> _saved(BuildContext context, ScaffoldMessengerState messenger, String message, {required bool notifies}) async {
  final scheduler = AppScope.of(context).reminderScheduler;
  if (notifies && scheduler != null) {
    final allowed = await scheduler.requestPermission();
    if (!allowed) {
      messenger.showSnackBar(SnackBar(
        content: Text(currentL10n.medSavedNotificationsOff(message)),
      ));
      return;
    }
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

void _failed(ScaffoldMessengerState messenger, String what, Object e) {
  AppLogger.error(what, e);
  messenger.showSnackBar(SnackBar(content: Text(currentL10n.medSaveError)));
}

/// "Set up reminders" for a medicine on a prescription.
Future<void> setUpRemindersFromPrescription(BuildContext context, MedicalDocument doc, Medicine medicine) async {
  final repo = AppScope.of(context).medicines;
  if (repo == null) return;
  final messenger = ScaffoldMessenger.of(context);
  final prefill = prefillFromPrescription(
    doc,
    medicine,
    today: appNow(),
    usual: AppScope.of(context).reminderSettings?.usualTimes ?? UsualTimes.defaults,
  );
  final draft = await showPlanSetupSheet(
    context,
    initial: prefill.draft,
    suggestion: PlanSuggestionInfo(
      writtenFrequency: medicine.frequency,
      writtenDuration: medicine.duration,
      timesSuggested: prefill.schedule.times.isNotEmpty,
      endDateSuggested: prefill.suggestedEndDate,
    ),
  );
  if (draft == null || !context.mounted) return;
  try {
    await repo.addPlan(draft);
  } catch (e) {
    _failed(messenger, 'medication_plan_add', e);
    return;
  }
  if (context.mounted) {
    await _saved(context, messenger, currentL10n.medRemindersSaved, notifies: !draft.asNeeded && draft.times.isNotEmpty);
  }
}

/// Adds a medicine by hand (not from a saved prescription).
Future<void> addMedicineByHand(BuildContext context, {int? personId}) async {
  final repo = AppScope.of(context).medicines;
  if (repo == null) return;
  final messenger = ScaffoldMessenger.of(context);
  final draft = await showPlanSetupSheet(
    context,
    initial: MedicationPlanDraft(medicineName: '', startDate: dateOnly(appNow()), personId: personId),
  );
  if (draft == null || !context.mounted) return;
  try {
    await repo.addPlan(draft);
  } catch (e) {
    _failed(messenger, 'medication_plan_add', e);
    return;
  }
  if (context.mounted) {
    await _saved(context, messenger, currentL10n.medMedicineSaved, notifies: !draft.asNeeded && draft.times.isNotEmpty);
  }
}

Future<void> editPlan(BuildContext context, MedicationPlan plan) async {
  final repo = AppScope.of(context).medicines;
  if (repo == null) return;
  final messenger = ScaffoldMessenger.of(context);
  final draft = await showPlanSetupSheet(context, initial: plan.toDraft(), editing: true);
  if (draft == null || !context.mounted) return;
  try {
    await repo.updatePlan(plan.id, draft);
  } catch (e) {
    _failed(messenger, 'medication_plan_update', e);
    return;
  }
  if (context.mounted) {
    await _saved(context, messenger, currentL10n.medChangesSaved, notifies: !draft.asNeeded && draft.times.isNotEmpty);
  }
}

/// "Remind me to repeat this report" with 1 / 3 / 6 month quick picks.
Future<void> remindRepeatTest(BuildContext context, MedicalDocument doc) async {
  final repo = AppScope.of(context).medicines;
  if (repo == null) return;
  final messenger = ScaffoldMessenger.of(context);
  final now = appNow();
  final picks = [
    for (final m in const [1, 3, 6]) ReminderQuickPick(context.l10n.medInMonths(m), monthsLaterAtNine(now, m)),
  ];
  final draft = await showReminderSheet(
    context,
    quickPicks: picks,
    note: context.l10n.medRepeatTestNote,
    initial: ReminderDraft(
      kind: ReminderKind.repeatTest,
      title: context.l10n.medRepeatTitle(doc.title),
      dueAt: picks[1].dueAt,
      personId: doc.personId,
      documentId: doc.id,
    ),
  );
  if (context.mounted) await _saveReminder(context, messenger, draft);
}

/// A reminder for anything else, from the Reminders list.
Future<void> addCustomReminder(BuildContext context, {int? personId}) async {
  final now = appNow();
  final messenger = ScaffoldMessenger.of(context);
  final draft = await showReminderSheet(
    context,
    initial: ReminderDraft(
      kind: ReminderKind.custom,
      title: '',
      dueAt: DateTime(now.year, now.month, now.day + 1, 9),
      personId: personId,
    ),
  );
  if (context.mounted) await _saveReminder(context, messenger, draft);
}

Future<void> _saveReminder(BuildContext context, ScaffoldMessengerState messenger, ReminderDraft? draft) async {
  final repo = AppScope.of(context).medicines;
  if (draft == null || repo == null) return;
  try {
    await repo.addReminder(draft);
  } catch (e) {
    _failed(messenger, 'reminder_add', e);
    return;
  }
  if (context.mounted) await _saved(context, messenger, currentL10n.medReminderSaved, notifies: draft.notify);
}
