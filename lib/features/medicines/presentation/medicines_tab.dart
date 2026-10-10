import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/medical_document.dart';
import '../../people/domain/person.dart';
import '../domain/dose_log.dart';
import '../domain/dose_trends.dart';
import '../domain/medication_plan.dart';
import '../domain/prescription_prefill.dart';
import 'dose_history_screen.dart';
import 'missed_doses_screen.dart';
import 'reminder_flows.dart';
import 'reminder_widgets.dart';

/// "As prescribed by Dr X on 16 May 2025", or null without a source.
String? prescribedByText(MedicalDocument? doc) {
  if (doc == null) return null;
  final doctor = doc.doctor?.trim();
  final by = doctor == null || doctor.isEmpty ? '' : ' by $doctor';
  final on = doc.documentDate == null ? '' : ' on ${formatLongDate(doc.documentDate!)}';
  return by.isEmpty && on.isEmpty ? 'From a prescription' : 'As prescribed$by$on';
}

class MedicinesTab extends StatelessWidget {
  const MedicinesTab({
    super.key,
    required this.person,
    required this.documents,
    required this.plans,
    required this.allPlans,
    this.doses,
  });

  final PersonFilter person;

  /// Dose log of the last 7 days; null while loading or without a log.
  final List<DoseEntry>? doses;
  final List<MedicalDocument> documents;

  /// Plans for [person].
  final List<MedicationPlan> plans;

  /// Every plan (a prescription already set up for anyone is not offered).
  final List<MedicationPlan> allPlans;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = appNow();
    final byId = {for (final d in documents) d.id: d};
    final current = plans.where((p) => p.statusOn(now) != PlanStatus.finished).toList();
    final finished = plans.where((p) => p.statusOn(now) == PlanStatus.finished).toList();
    final recent = recentlyPrescribed(documents.where(person.matches).toList(), allPlans, now: now);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text(
          'Reminders repeat what is written on the prescription and what you confirm. '
          'They are not medical advice.',
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        const SectionHeader('Current medicines'),
        if (doses != null && current.any((p) => !p.asNeeded && p.times.isNotEmpty))
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(Icons.event_busy_outlined),
              label: const Text('Missed doses'),
              onPressed: () => openMissedDoses(context, person: person),
            ),
          ),
        if (current.isEmpty)
          EmptyNote(
            icon: Icons.medication_outlined,
            title: 'No medicine reminders yet',
            message: recent.isEmpty
                ? 'Add a medicine to get a reminder when it is time to take it.'
                : 'Tap “Set up reminders” on a recently prescribed medicine below, or add one yourself.',
          ),
        for (final p in current)
          PlanCard(
            plan: p,
            source: byId[p.documentId],
            week: doses == null || p.asNeeded || p.times.isEmpty ? null : DoseTrends.days([p], doses!, now),
          ),
        const SizedBox(height: 8),
        // The main action when there is nothing yet.
        if (current.isEmpty && recent.isEmpty)
          PrimaryButton(
            label: 'Add a medicine',
            icon: Icons.add,
            onPressed: () => addMedicineByHand(context, personId: person.personId),
          )
        else
          SecondaryButton(
            label: 'Add a medicine',
            icon: Icons.add,
            onPressed: () => addMedicineByHand(context, personId: person.personId),
          ),
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 24),
          const SectionHeader('Recently prescribed'),
          for (final r in recent) _RecentCard(item: r),
        ],
        if (finished.isNotEmpty) ...[
          const SizedBox(height: 24),
          const SectionHeader('Finished'),
          for (final p in finished) PlanCard(plan: p, source: byId[p.documentId]),
        ],
      ],
    );
  }
}

enum _PlanAction { pause, resume, edit, finish, delete }

/// One medicine plan with its times, dates and actions.
class PlanCard extends StatelessWidget {
  const PlanCard({super.key, required this.plan, this.source, this.week});

  final MedicationPlan plan;
  final MedicalDocument? source;

  /// The last 7 days of this medicine, for the dot row; null = not shown.
  final List<DayDoses>? week;

  Future<void> _act(BuildContext context, _PlanAction action) async {
    final repo = AppScope.of(context).medicines;
    if (repo == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      switch (action) {
        case _PlanAction.pause:
          await repo.setPlanActive(plan.id, false);
          messenger.showSnackBar(SnackBar(content: Text('Reminders paused for ${plan.medicineName}.')));
        case _PlanAction.resume:
          await repo.setPlanActive(plan.id, true);
          messenger.showSnackBar(SnackBar(content: Text('Reminders resumed for ${plan.medicineName}.')));
        case _PlanAction.edit:
          await editPlan(context, plan);
        case _PlanAction.finish:
          final ok = await showConfirmationDialog(
            context,
            title: 'Course finished?',
            message: 'Reminders for ${plan.medicineName} stop. It moves to Finished.',
            confirmLabel: 'Course finished',
          );
          if (ok) await repo.finishPlan(plan.id, today: appNow());
        case _PlanAction.delete:
          final ok = await showConfirmationDialog(
            context,
            title: 'Delete ${plan.medicineName}?',
            message: 'Its reminders are removed. Your records are not changed.',
            confirmLabel: 'Delete',
            destructive: true,
          );
          if (ok) await repo.deletePlan(plan.id);
      }
    } catch (e) {
      AppLogger.error('medication_plan_action', e);
      messenger.showSnackBar(const SnackBar(content: Text('Unable to change this medicine. Please try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = plan.statusOn(appNow());
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final schedule = plan.asNeeded
        ? 'As needed — no reminders'
        : plan.times.isEmpty
        ? 'No reminder times'
        : null;
    // Times grouped by part of the day; a time never breaks across lines.
    final byPart = <DayPart, List<String>>{};
    if (!plan.asNeeded) {
      for (final t in [...plan.times]..sort()) {
        byPart.putIfAbsent(DayPart.of(t.hour), () => []).add(formatDoseTime(context, t).replaceAll(' ', ' '));
      }
    }
    final perDay = plan.times.length == 1 ? 'Once a day' : '${plan.times.length} times a day';
    final dates = plan.endDate == null
        ? 'Since ${formatLongDate(plan.startDate)}'
        : '${formatLongDate(plan.startDate)} to ${formatLongDate(plan.endDate!)}';
    final origin = prescribedByText(source);
    // Doses can be marked for plans with reminder times.
    final hasHistory = AppScope.of(context).doseLog != null && !plan.asNeeded && plan.times.isNotEmpty;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          plan.medicineName,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                        ),
                        if (plan.dosage case final d? when d.isNotEmpty) Text(d, style: theme.textTheme.bodyLarge),
                        const SizedBox(height: 4),
                        if (schedule != null)
                          Text(
                            schedule,
                            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text),
                          )
                        else ...[
                          for (final MapEntry(key: part, value: times) in byPart.entries)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 96,
                                    child: Text(part.label, style: muted),
                                  ),
                                  Expanded(
                                    child: Text(
                                      times.join(', '),
                                      style: theme.textTheme.bodyLarge?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.text,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text('$perDay · $dates', style: muted),
                        ],
                        if (schedule != null) Text(dates, style: muted),
                        if (plan.instructions case final i? when i.isNotEmpty) Text(i, style: muted),
                        if (origin != null) Text(origin, style: muted),
                        if (status == PlanStatus.paused)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Paused — no reminders',
                              style: theme.textTheme.labelLarge?.copyWith(color: AppColors.errorStrong),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (week case final days?) ...[
                    const SizedBox(height: 6),
                    Semantics(
                      button: true,
                      label: '${plan.medicineName}: ${missedInLastDaysLine(DoseTrends.total(days).missed)}. Open missed doses',
                      excludeSemantics: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => openMissedDoses(context, person: PersonFilter.all, planId: plan.id),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  missedInLastDaysLine(DoseTrends.total(days).missed),
                                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text),
                                ),
                              ),
                              const Icon(Icons.chevron_right, color: AppColors.primary),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (hasHistory)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Semantics(
                        button: true,
                        label: 'Dose history for ${plan.medicineName}, last 30 days',
                        excludeSemantics: true,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                          icon: const Icon(Icons.history),
                          label: const Text('Dose history'),
                          onPressed: () => openDoseHistory(context, plan),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            PopupMenuButton<_PlanAction>(
              tooltip: 'Options for ${plan.medicineName}',
              onSelected: (a) => _act(context, a),
              itemBuilder: (_) => [
                if (status == PlanStatus.active)
                  const PopupMenuItem(value: _PlanAction.pause, child: Text('Pause reminders')),
                if (status == PlanStatus.paused)
                  const PopupMenuItem(value: _PlanAction.resume, child: Text('Resume reminders')),
                const PopupMenuItem(value: _PlanAction.edit, child: Text('Edit')),
                if (status != PlanStatus.finished)
                  const PopupMenuItem(value: _PlanAction.finish, child: Text('Course finished')),
                const PopupMenuItem(value: _PlanAction.delete, child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({required this.item});

  final RecentPrescribedMedicine item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = item.medicine;
    final written = [?m.dosage, ?m.frequency, ?m.duration].where((s) => s.trim().isNotEmpty).join(' · ');
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy)),
                  if (written.isNotEmpty) Text(written, style: theme.textTheme.bodyLarge),
                  Text(
                    prescribedByText(item.document)!,
                    style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                label: 'Set up reminders for ${m.name}',
                button: true,
                excludeSemantics: true,
                child: TextButton.icon(
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                  icon: const Icon(Icons.alarm_add_outlined),
                  label: const Text('Set up reminders'),
                  onPressed: () => setUpRemindersFromPrescription(context, item.document, m),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
