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
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import 'plan_setup_sheet.dart';
import 'reminder_form_screen.dart';
import 'reminder_sheet.dart';
import 'reminder_widgets.dart';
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

/// A general reminder, from the Reminders list (full form).
Future<void> addCustomReminder(BuildContext context, {int? personId}) async {
  final messenger = ScaffoldMessenger.of(context);
  final draft = await Navigator.of(context).push<ReminderDraft>(
    MaterialPageRoute(builder: (_) => ReminderFormScreen(personId: personId)),
  );
  if (context.mounted) await _saveReminder(context, messenger, draft);
}

/// Edits a reminder (including marking it completed).
Future<void> editReminder(BuildContext context, Reminder reminder) async {
  final repo = AppScope.of(context).medicines;
  if (repo == null) return;
  final messenger = ScaffoldMessenger.of(context);
  final draft = await Navigator.of(context).push<ReminderDraft>(
    MaterialPageRoute(builder: (_) => ReminderFormScreen(existing: reminder)),
  );
  if (draft == null || !context.mounted) return;
  try {
    await repo.updateReminder(reminder.id, draft);
  } catch (e) {
    _failed(messenger, 'reminder_update', e);
    return;
  }
  if (context.mounted) {
    await _saved(context, messenger, currentL10n.medChangesSaved, notifies: draft.notify && !draft.done);
  }
}

/// "Snooze": 1 hour, tomorrow (same time; for a reminder without a time,
/// the alert-time setting) or a picked date and time in the future. The
/// due date is not changed.
Future<void> snoozeReminder(BuildContext context, Reminder reminder) async {
  final scope = AppScope.of(context);
  final repo = scope.medicines;
  if (repo == null) return;
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final now = appNow();
  final tomorrow = snoozeTomorrow(reminder, now, scope.reminderSettings?.untimedAlertTime);
  final choice = await showModalBottomSheet<int>(
    sheetAnimationStyle: AppMotion.sheetStyle,
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Semantics(
              header: true,
              child: Text(l.medSnoozeTitle, style: Theme.of(sheet).textTheme.titleLarge),
            ),
          ),
          ListTile(
            key: const ValueKey('snoozeHour'),
            minTileHeight: 56,
            leading: const Icon(AppIcons.schedule, color: AppColors.primary),
            title: Text(l.medSnoozeOneHour),
            onTap: () => Navigator.pop(sheet, 0),
          ),
          ListTile(
            key: const ValueKey('snoozeTomorrow'),
            minTileHeight: 56,
            leading: const Icon(AppIcons.today, color: AppColors.primary),
            title: Text(l.medSnoozeTomorrow),
            subtitle: Text(tomorrow == null ? l.medSnoozeNeedsSetting : formatDueAt(sheet, tomorrow)),
            enabled: tomorrow != null,
            onTap: () => Navigator.pop(sheet, 1),
          ),
          ListTile(
            key: const ValueKey('snoozePick'),
            minTileHeight: 56,
            leading: const Icon(AppIcons.event, color: AppColors.primary),
            title: Text(l.medSnoozePick),
            onTap: () => Navigator.pop(sheet, 2),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SecondaryButton(label: l.cancel, onPressed: () => Navigator.pop(sheet)),
          ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  DateTime? until;
  switch (choice) {
    case 0:
      until = snoozeOneHour(appNow());
    case 1:
      until = tomorrow;
    case 2:
      until = await _pickSnoozeTime(context, reminder);
  }
  if (until == null || !context.mounted) return;
  if (!until.isAfter(appNow())) {
    messenger.showSnackBar(SnackBar(content: Text(l.medSnoozePastError)));
    return;
  }
  try {
    await repo.snoozeReminder(reminder.id, until);
  } catch (e) {
    AppLogger.error('reminder_snooze', e);
    messenger.showSnackBar(SnackBar(content: Text(currentL10n.medReminderChangeError)));
    return;
  }
  if (context.mounted) {
    await _saved(context, messenger, '${l.medSnoozedUntil(formatDueAt(context, until))}.', notifies: reminder.notify);
  }
}

Future<DateTime?> _pickSnoozeTime(BuildContext context, Reminder reminder) async {
  final now = appNow();
  final day = await showDatePicker(
    context: context,
    initialDate: DateTime(now.year, now.month, now.day),
    firstDate: DateTime(now.year, now.month, now.day),
    lastDate: DateTime(2100),
    helpText: context.l10n.medSnoozeTitle,
  );
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: now.hour, minute: now.minute),
    helpText: context.l10n.medSnoozeTitle,
  );
  if (time == null) return null;
  return DateTime(day.year, day.month, day.day, time.hour, time.minute);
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
