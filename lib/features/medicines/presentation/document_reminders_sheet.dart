import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/utils/app_clock.dart';
import '../../appointments/presentation/appointment_flows.dart';
import '../../appointments/presentation/follow_up_section.dart' show followUpLines;
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../documents/domain/medical_document.dart';
import '../domain/document_reminders.dart';
import '../domain/dose_time.dart';
import '../domain/medication_plan.dart';
import '../domain/medicines_repository.dart';
import 'medicines_screen.dart';
import 'plan_setup_sheet.dart';
import 'reminder_sheet.dart';
import 'reminder_widgets.dart';

/// What was created from a document, so it can be undone exactly.
class CreatedReminders {
  const CreatedReminders({this.planIds = const [], this.reminderIds = const []});
  final List<int> planIds;
  final List<int> reminderIds;
  int get count => planIds.length + reminderIds.length;
}

/// After a record is saved: offers the reminders it suggests (medicine
/// times) and, for a follow-up, [Schedule appointment] (never automatic). With "Set reminders automatically" on,
/// creates the ticked ones straight away and shows a SnackBar with
/// "Review" and "Undo" instead.
///
/// [before] is the record as it was before an edit: on edits, only a
/// changed follow-up is offered again, never medicines.
/// Does nothing when reminders are not available or nothing was found.
Future<void> offerRemindersAfterSave(
  BuildContext context,
  MedicalDocument saved, {
  MedicalDocument? before,
  DateTime Function() clock = appNow,
}) async {
  final scope = AppScope.of(context);
  final repo = scope.medicines;
  if (repo == null) return;
  if (before != null && !followUpChanged(before, saved)) return;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  List<FoundReminder> found;
  try {
    final appointments = scope.appointments;
    found = remindersFoundIn(
      saved,
      plans: await repo.watchPlans().first,
      reminders: await repo.watchReminders().first,
      now: clock(),
      canSchedule: appointments != null,
      hasAppointment: appointments != null &&
          (await appointments.watchAll().first).any((a) => a.sourceDocumentId == saved.id),
    );
  } catch (e) {
    AppLogger.error('document_reminders_find', e);
    return;
  }
  if (before != null) found = [for (final f in found) if (f.kind != FoundReminderKind.medicine) f];
  if (found.isEmpty || !context.mounted) return;

  final List<FoundReminder> chosen;
  final auto = scope.reminderSettings?.autoFromDocuments ?? false;
  if (auto) {
    // Unticked items (and the follow-up row, which only offers to schedule
    // an appointment) are never created automatically.
    chosen = [for (final f in found) if (f.ticked && !f.needsTimes) f];
    if (chosen.isEmpty) return;
  } else {
    final picked = await showDocumentRemindersSheet(context, document: saved, found: found);
    if (picked == null || picked.isEmpty || !context.mounted) return;
    chosen = picked;
  }

  final CreatedReminders created;
  try {
    created = await createFoundReminders(repo, chosen);
  } catch (e) {
    AppLogger.error('document_reminders_add', e);
    messenger.showSnackBar(const SnackBar(content: Text('Unable to set reminders. Please try again.')));
    return;
  }
  final scheduler = scope.reminderScheduler;
  final allowed = scheduler == null || await scheduler.requestPermission();
  final n = created.count;
  final what = n == 1 ? '1 reminder' : '$n reminders';
  final off = allowed ? '' : ' Notifications are off for this app, so they are only listed.';
  if (!auto) {
    messenger.showSnackBar(SnackBar(content: Text('Turned on $what.$off')));
    return;
  }
  messenger.showSnackBar(SnackBar(
    duration: const Duration(seconds: 8),
    content: Row(
      children: [
        Expanded(child: Text('$what set from this document.$off')),
        TextButton(
          onPressed: () {
            messenger.hideCurrentSnackBar();
            navigator.push(MaterialPageRoute<void>(builder: (_) => const MedicinesScreen(initialTab: 1)));
          },
          child: const Text('Review'),
        ),
      ],
    ),
    action: SnackBarAction(
      label: 'Undo',
      onPressed: () async {
        try {
          await undoCreatedReminders(repo, created);
          messenger.showSnackBar(SnackBar(content: Text(n == 1 ? 'Reminder removed.' : 'Reminders removed.')));
        } catch (e) {
          AppLogger.error('document_reminders_undo', e);
        }
      },
    ),
  ));
}

/// Saves [chosen]; returns exactly what was created.
Future<CreatedReminders> createFoundReminders(MedicinesRepository repo, List<FoundReminder> chosen) async {
  final plans = <int>[], reminders = <int>[];
  for (final f in chosen) {
    if (f.plan case final plan?) {
      if (plan.times.isEmpty && !plan.asNeeded) continue;
      plans.add((await repo.addPlan(plan)).id);
    } else if (f.reminder case final r?) {
      reminders.add((await repo.addReminder(r)).id);
    }
  }
  return CreatedReminders(planIds: plans, reminderIds: reminders);
}

/// Deletes exactly what [createFoundReminders] created.
Future<void> undoCreatedReminders(MedicinesRepository repo, CreatedReminders created) async {
  for (final id in created.planIds) {
    await repo.deletePlan(id);
  }
  for (final id in created.reminderIds) {
    await repo.deleteReminder(id);
  }
}

/// The "Set reminders" sheet. Resolves to the ticked items as edited, or
/// null for "Not now". Nothing is saved here.
Future<List<FoundReminder>?> showDocumentRemindersSheet(
  BuildContext context, {
  required MedicalDocument document,
  required List<FoundReminder> found,
}) {
  return showModalBottomSheet<List<FoundReminder>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => DocumentRemindersSheet(document: document, found: found),
  );
}

class DocumentRemindersSheet extends StatefulWidget {
  const DocumentRemindersSheet({super.key, required this.document, required this.found});

  final MedicalDocument document;
  final List<FoundReminder> found;

  @override
  State<DocumentRemindersSheet> createState() => _DocumentRemindersSheetState();
}

class _DocumentRemindersSheetState extends State<DocumentRemindersSheet> {
  late final List<FoundReminder> _items = List.of(widget.found);
  late final List<bool> _ticked = [for (final f in widget.found) f.ticked && !f.needsTimes];

  int get _count => _ticked.where((t) => t).length;

  Future<void> _edit(int i) async {
    final f = _items[i];
    if (f.plan case final plan?) {
      final m = f.medicine;
      final draft = await showPlanSetupSheet(
        context,
        initial: plan,
        suggestion: PlanSuggestionInfo(
          writtenFrequency: m?.frequency,
          writtenDuration: m?.duration,
          timesSuggested: !f.needsTimes,
          endDateSuggested: plan.endDate != null,
        ),
      );
      if (draft == null || !mounted) return;
      setState(() {
        _items[i] = f.copyWith(plan: draft, needsTimes: draft.times.isEmpty && !draft.asNeeded);
        _ticked[i] = !_items[i].needsTimes;
      });
    } else if (f.kind == FoundReminderKind.followUp) {
      await scheduleAppointmentFromDocument(context, widget.document);
    } else if (f.reminder case final r?) {
      final draft = await showReminderSheet(context, initial: r);
      if (draft == null || !mounted) return;
      setState(() {
        _items[i] = f.copyWith(reminder: draft);
        _ticked[i] = true;
      });
    }
  }

  String _times(MedicationPlanDraft p) {
    final times = DoseTime.normalize(p.times).map((t) => formatDoseTime(context, t)).join(', ');
    final until = p.endDate == null ? '' : ' · until ${formatShortDate(p.endDate!)}';
    return '$times$until';
  }

  (String, String) _text(FoundReminder f) {
    return switch (f.kind) {
      FoundReminderKind.medicine => (
          [f.plan!.medicineName, if (f.plan!.dosage?.trim().isNotEmpty ?? false) f.plan!.dosage!.trim()].join(' '),
          f.needsTimes ? 'Times are not clear from the prescription. Tap “Set times”.' : _times(f.plan!),
        ),
      FoundReminderKind.followUp => ('Follow-up', followUpLines(widget.document).main),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final n = _count;
    // Only the follow-up row: nothing to turn on here.
    final hasReminders = _items.any((f) => f.kind != FoundReminderKind.followUp);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(hasReminders ? 'Set reminders' : 'Follow-up', style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: 4),
            Text(
              hasReminders
                  ? 'Found in this record. Untick anything you do not want; tap an item to change it.'
                  : 'Found in this record. You can schedule an appointment for it.',
              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            for (final (i, f) in _items.indexed) _row(i, f),
            const SizedBox(height: 16),
            if (hasReminders) ...[
              PrimaryButton(
                label: n == 1 ? 'Turn on 1 reminder' : 'Turn on $n reminders',
                icon: Icons.alarm_on,
                onPressed: n == 0
                    ? null
                    : () => Navigator.of(context).pop([
                          for (final (i, f) in _items.indexed)
                            if (_ticked[i]) f,
                        ]),
              ),
              const SizedBox(height: 8),
            ],
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(hasReminders ? 'Not now' : 'Done'),
            ),
          ],
        ),
      ),
    );
  }

  /// "Follow-up" with [Schedule appointment]: no tick box, nothing is
  /// created unless the user saves an appointment.
  Widget _followUpRow(String title, String subtitle) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(subtitle, style: theme.textTheme.bodyMedium),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.event_available_outlined),
              label: const Text('Schedule appointment'),
              onPressed: () => scheduleAppointmentFromDocument(context, widget.document),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(int i, FoundReminder f) {
    final theme = Theme.of(context);
    final (title, subtitle) = _text(f);
    if (f.kind == FoundReminderKind.followUp) return _followUpRow(title, subtitle);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Checkbox(
              value: _ticked[i],
              semanticLabel: title,
              onChanged: f.needsTimes ? null : (v) => setState(() => _ticked[i] = v ?? false),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => _edit(i),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(subtitle, style: theme.textTheme.bodyMedium),
                    if (f.needsTimes)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          icon: const Icon(Icons.schedule_outlined),
                          label: const Text('Set times'),
                          onPressed: () => _edit(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
