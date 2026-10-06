import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../documents/domain/medical_details.dart';
import '../../documents/domain/medical_document.dart';
import '../domain/medication_plan.dart';
import '../domain/prescription_prefill.dart';
import '../domain/reminder.dart';
import 'reminder_flows.dart';
import 'reminder_widgets.dart';

/// Rebuilds with the saved plans and reminders. Builds nothing when the
/// medicines feature is not available.
class MedicinesWatcher extends StatefulWidget {
  const MedicinesWatcher({super.key, required this.builder});

  final Widget Function(BuildContext context, List<MedicationPlan> plans, List<Reminder> reminders) builder;

  @override
  State<MedicinesWatcher> createState() => _MedicinesWatcherState();
}

class _MedicinesWatcherState extends State<MedicinesWatcher> {
  Stream<List<MedicationPlan>>? _plans;
  Stream<List<Reminder>>? _reminders;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repo = AppScope.of(context).medicines;
    _plans ??= repo?.watchPlans();
    _reminders ??= repo?.watchReminders();
  }

  @override
  Widget build(BuildContext context) {
    if (_plans == null) return const SizedBox.shrink();
    return StreamBuilder<List<MedicationPlan>>(
      stream: _plans,
      builder: (context, plans) => StreamBuilder<List<Reminder>>(
        stream: _reminders,
        builder: (context, reminders) =>
            widget.builder(context, plans.data ?? const [], reminders.data ?? const []),
      ),
    );
  }
}

/// Under a medicine on a prescription: "Set up reminders", or the times
/// already set.
class MedicineReminderAction extends StatelessWidget {
  const MedicineReminderAction({super.key, required this.document, required this.medicine, required this.plans});

  final MedicalDocument document;
  final Medicine medicine;
  final List<MedicationPlan> plans;

  @override
  Widget build(BuildContext context) {
    final plan = plans
        .where((p) => p.documentId == document.id && sameMedicine(p.medicineName, medicine.name))
        .firstOrNull;
    if (plan != null) {
      final status = plan.statusOn(DateTime.now());
      final text = switch (status) {
        PlanStatus.finished => 'Course finished',
        PlanStatus.paused => 'Reminders paused',
        PlanStatus.active when plan.asNeeded => 'Listed as needed — no reminders',
        PlanStatus.active => 'Reminders: ${plan.times.map((t) => formatDoseTime(context, t)).join(', ')}',
      };
      return Row(
        children: [
          const ExcludeSemantics(child: Icon(Icons.alarm_on, size: 18, color: AppColors.primary)),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
          TextButton(
            onPressed: () => editPlan(context, plan),
            child: Semantics(label: 'Edit reminders for ${medicine.name}', excludeSemantics: true, child: const Text('Edit')),
          ),
        ],
      );
    }
    // Outlined, so it clearly looks like a button and not a link.
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
        icon: const Icon(Icons.alarm_add_outlined),
        label: Semantics(
          label: 'Set up reminders for ${medicine.name}',
          excludeSemantics: true,
          child: const Text('Set up reminders'),
        ),
        onPressed: () => setUpRemindersFromPrescription(context, document, medicine),
      ),
    );
  }
}

/// In the Follow-up section: "Remind me" (or the reminder already set),
/// with a suggested date when only instructions were written.
class FollowUpReminderAction extends StatelessWidget {
  const FollowUpReminderAction({super.key, required this.document, required this.reminders});

  final MedicalDocument document;
  final List<Reminder> reminders;

  @override
  Widget build(BuildContext context) {
    final visit = followUpVisitDate(document);
    if (visit == null) return const SizedBox.shrink();
    final existing = reminders
        .where((r) => r.documentId == document.id && r.kind == ReminderKind.followUp && !r.done)
        .firstOrNull;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (visit.fromInstructions) ...[
            SuggestionNote(
              text: 'Suggested follow-up date: ${formatLongDate(visit.date)} '
                  '(from “${document.followUpInstructions!.trim()}”, counted from the document date). '
                  'Check with your doctor.',
            ),
            const SizedBox(height: 8),
          ],
          if (existing != null)
            _SetText('Reminder set for ${formatDueAt(context, existing.dueAt)}')
          else
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.alarm_add_outlined),
                label: const Text('Remind me'),
                onPressed: () => remindFollowUp(context, document),
              ),
            ),
        ],
      ),
    );
  }
}

/// Below a lab report's results: one reminder to repeat the whole report.
class RepeatTestReminderAction extends StatelessWidget {
  const RepeatTestReminderAction({super.key, required this.document, required this.reminders});

  final MedicalDocument document;
  final List<Reminder> reminders;

  @override
  Widget build(BuildContext context) {
    final existing = reminders
        .where((r) => r.documentId == document.id && r.kind == ReminderKind.repeatTest && !r.done)
        .firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: existing != null
          ? _SetText('Repeat-test reminder set for ${formatDueAt(context, existing.dueAt)}')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _repeatHint(document.labResults.length),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.alarm_add_outlined),
                  label: const Text('Remind me to repeat this report'),
                  onPressed: () => remindRepeatTest(context, document),
                ),
              ],
            ),
    );
  }
}

String _repeatHint(int tests) => tests == 1
    ? 'One reminder to get this test done again, for example in 3 months.'
    : 'One reminder to get all $tests tests in this report done again, for example in 3 months.';

class _SetText extends StatelessWidget {
  const _SetText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const ExcludeSemantics(child: Icon(Icons.alarm_on, color: AppColors.primary)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
        ],
      );
}
