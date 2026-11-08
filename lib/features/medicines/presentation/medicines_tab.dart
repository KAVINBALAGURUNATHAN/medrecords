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
import '../../documents/domain/medicine_readable.dart';
import '../../people/domain/person.dart';
import '../domain/dose_log.dart';
import '../domain/dose_trends.dart';
import '../domain/medication_plan.dart';
import '../domain/prescription_prefill.dart';
import 'dose_history_screen.dart';
import 'missed_doses_screen.dart';
import 'findings_review.dart';
import 'reminder_flows.dart';
import 'reminder_widgets.dart';
import '../../../l10n/l10n.dart';

/// "As prescribed by Dr X on 16 May 2025", or null without a source.
String? prescribedByText(MedicalDocument? doc, {AppLocalizations? l10n}) {
  if (doc == null) return null;
  final l = l10n ?? currentL10n;
  final doctor = doc.doctor?.trim();
  final hasDoctor = doctor != null && doctor.isNotEmpty;
  final date = doc.documentDate == null ? null : formatLongDate(doc.documentDate!, locale: l.localeName);
  return switch ((hasDoctor, date)) {
    (true, final String d) => l.medAsPrescribedByOn(doctor!, d),
    (true, null) => l.medAsPrescribedBy(doctor!),
    (false, final String d) => l.medAsPrescribedOn(d),
    (false, null) => l.medFromPrescription,
  };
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
    final l = context.l10n;
    final now = appNow();
    final byId = {for (final d in documents) d.id: d};
    final current = plans.where((p) => p.statusOn(now) != PlanStatus.finished).toList();
    final finished = plans.where((p) => p.statusOn(now) == PlanStatus.finished).toList();
    final recent = recentlyPrescribed(documents.where(person.matches).toList(), allPlans, now: now);

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.md, AppSpacing.screen, AppSpacing.xxl),
      children: [
        Text(
          l.medTabIntro,
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        SectionHeader(l.medCurrentMedicines),
        if (doses != null && current.any((p) => !p.asNeeded && p.times.isNotEmpty))
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(AppIcons.eventBusy),
              label: Text(l.medMissedDoses),
              onPressed: () => openMissedDoses(context, person: person),
            ),
          ),
        if (current.isEmpty)
          EmptyNote(
            icon: AppIcons.medication,
            title: l.medNoRemindersYet,
            message: recent.isEmpty ? l.medNoRemindersAddHint : l.medNoRemindersSetUpHint,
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
            label: l.medAddMedicine,
            icon: AppIcons.add,
            onPressed: () => addMedicineByHand(context, personId: person.personId),
          )
        else
          SecondaryButton(
            label: l.medAddMedicine,
            icon: AppIcons.add,
            onPressed: () => addMedicineByHand(context, personId: person.personId),
          ),
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 24),
          SectionHeader(l.medRecentlyPrescribed),
          for (final r in recent) _RecentCard(item: r),
        ],
        if (finished.isNotEmpty) ...[
          const SizedBox(height: 24),
          SectionHeader(l.medFinished),
          for (final p in finished) PlanCard(plan: p, source: byId[p.documentId]),
        ],
      ],
    );
  }
}

/// A plan's instructions for its card: the food timing in the user's
/// language ("After food"), then anything else as typed.
String? planInstructionsText(String? instructions, AppLocalizations l) {
  final written = instructions?.trim() ?? '';
  if (written.isEmpty) return null;
  final food = foodTimingIn(written);
  if (food == null) return written;
  final label = switch (food) {
    FoodTiming.before => l.medBeforeFood,
    FoodTiming.after => l.medAfterFood,
    FoodTiming.withFood => l.medWithFood,
  };
  final rest = setFoodTiming(written, null);
  return rest.isEmpty ? label : '$label · $rest';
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
    final l = context.l10n;
    try {
      switch (action) {
        case _PlanAction.pause:
          await repo.setPlanActive(plan.id, false);
          messenger.showSnackBar(SnackBar(content: Text(l.medRemindersPausedFor(plan.medicineName))));
        case _PlanAction.resume:
          await repo.setPlanActive(plan.id, true);
          messenger.showSnackBar(SnackBar(content: Text(l.medRemindersResumedFor(plan.medicineName))));
        case _PlanAction.edit:
          await editPlan(context, plan);
        case _PlanAction.finish:
          final ok = await showConfirmationDialog(
            context,
            title: l.medCourseFinishedQuestion,
            message: l.medCourseFinishedMessage(plan.medicineName),
            confirmLabel: l.medCourseFinished,
          );
          if (ok) await repo.finishPlan(plan.id, today: appNow());
        case _PlanAction.delete:
          final ok = await showConfirmationDialog(
            context,
            title: l.medDeletePlanTitle(plan.medicineName),
            message: l.medDeletePlanMessage,
            confirmLabel: l.delete,
            destructive: true,
          );
          if (ok) await repo.deletePlan(plan.id);
      }
    } catch (e) {
      AppLogger.error('medication_plan_action', e);
      messenger.showSnackBar(SnackBar(content: Text(l.medChangeError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = plan.statusOn(appNow());
    final l = context.l10n;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final schedule = plan.asNeeded
        ? l.medAsNeededNoReminders
        : plan.times.isEmpty
        ? l.medNoReminderTimes
        : null;
    // Times grouped by part of the day; a time never breaks across lines.
    final byPart = <DayPart, List<String>>{};
    if (!plan.asNeeded) {
      for (final t in [...plan.times]..sort()) {
        byPart.putIfAbsent(DayPart.of(t.hour), () => []).add(formatDoseTime(context, t).replaceAll(' ', ' '));
      }
    }
    final perDay = l.medPlanTimesADay(plan.times.length);
    final dates = plan.endDate == null
        ? l.medSinceDate(formatLongDate(plan.startDate, locale: l.localeName))
        : l.medDateRange(
            formatLongDate(plan.startDate, locale: l.localeName),
            formatLongDate(plan.endDate!, locale: l.localeName),
          );
    final origin = prescribedByText(source, l10n: l);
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
                                    child: Text(part.labelIn(l), style: muted),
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
                        if (planInstructionsText(plan.instructions, l) case final i?) Text(i, style: muted),
                        if (origin != null) Text(origin, style: muted),
                        // Set up from a confirmed reading: the record and page.
                        if ((plan.sourceFindingId, plan.documentId) case (_?, final docId?))
                          StoredFindingSourceLink(documentId: docId, page: plan.sourcePage),
                        if (status == PlanStatus.paused)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              l.medPausedNoReminders,
                              style: theme.textTheme.labelLarge?.copyWith(color: AppColors.coral),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (week case final days?) ...[
                    const SizedBox(height: 6),
                    Semantics(
                      button: true,
                      label: l.medPlanMissedSemantics(plan.medicineName, missedInLastDaysLine(DoseTrends.total(days).missed, l10n: l)),
                      excludeSemantics: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => openMissedDoses(context, person: PersonFilter.ofOwner(plan.personId), planId: plan.id),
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
                              const Icon(AppIcons.chevronRight, color: AppColors.primary),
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
                        label: l.medDoseHistoryFor(plan.medicineName),
                        excludeSemantics: true,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                          icon: const Icon(AppIcons.history),
                          label: Text(l.medDoseHistory),
                          onPressed: () => openDoseHistory(context, plan),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            PopupMenuButton<_PlanAction>(
              tooltip: l.medOptionsFor(plan.medicineName),
              onSelected: (a) => _act(context, a),
              itemBuilder: (_) => [
                if (status == PlanStatus.active)
                  PopupMenuItem(value: _PlanAction.pause, child: Text(l.medPauseReminders)),
                if (status == PlanStatus.paused)
                  PopupMenuItem(value: _PlanAction.resume, child: Text(l.medResumeReminders)),
                PopupMenuItem(value: _PlanAction.edit, child: Text(l.edit)),
                if (status != PlanStatus.finished)
                  PopupMenuItem(value: _PlanAction.finish, child: Text(l.medCourseFinished)),
                PopupMenuItem(value: _PlanAction.delete, child: Text(l.delete)),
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
    final l = context.l10n;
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
                    prescribedByText(item.document, l10n: l)!,
                    style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                label: l.medSetUpRemindersFor(m.name),
                button: true,
                excludeSemantics: true,
                child: TextButton.icon(
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                  icon: const Icon(AppIcons.alarmAdd),
                  label: Text(l.medSetUpReminders),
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
