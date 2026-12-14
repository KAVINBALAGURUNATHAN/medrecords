import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/domain/medicine_readable.dart';
import '../../documents/presentation/document_viewer_screen.dart';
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
    this.dosesFailed = false,
    this.people = const [],
  });

  final PersonFilter person;

  /// Dose log of the last 7 days; null while loading or without a log.
  final List<DoseEntry>? doses;

  /// The dose log could not be loaded: the tracking card says so (never a
  /// success line).
  final bool dosesFailed;
  final List<MedicalDocument> documents;

  /// Plans for [person].
  final List<MedicationPlan> plans;

  /// Every plan (a prescription already set up for anyone is not offered).
  final List<MedicationPlan> allPlans;

  /// Family members, to name whose medicine it is when everyone is shown.
  final List<Person> people;

  /// Room at the end of the list so the last item clears the "Add a
  /// medicine" button and the bottom navigation.
  static const bottomClearance = 96.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final now = appNow();
    final byId = {for (final d in documents) d.id: d};
    final current = plans.where((p) => p.statusOn(now) != PlanStatus.finished).toList();
    final finished = plans.where((p) => p.statusOn(now) == PlanStatus.finished).toList();
    final recent = recentlyPrescribed(documents.where(person.matches).toList(), allPlans, now: now);
    // Doses are tracked for medicines with reminder times (not "only when
    // needed"), and only when the app keeps a dose log.
    final tracked = current.where((p) => !p.asNeeded && p.times.isNotEmpty).toList();
    final hasLog = AppScope.of(context).doseLog != null;
    final showOwner = person.isAll;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        bottomClearance + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        // What the reading found in documents, to check before anything is
        // set up (never automatic). Its own section, only when n > 0.
        FindingsReviewBanner(person: person),
        _SectionTitle(
          l.medCurrentMedicines,
          trailing: hasLog && tracked.isNotEmpty
              ? TextButton.icon(
                  key: const ValueKey('doseHistoryAction'),
                  icon: const Icon(AppIcons.history, size: 20),
                  label: Text(l.medDoseHistory, maxLines: 1, overflow: TextOverflow.ellipsis),
                  // The person's Dose history (every medicine, 7 or 30 days).
                  onPressed: () => openMissedDoses(context, person: person),
                )
              : null,
        ),
        if (current.isEmpty)
          EmptyNote(
            icon: AppIcons.medication,
            title: l.medNoRemindersYet,
            message: recent.isEmpty ? l.medNoRemindersAddHint : l.medNoRemindersSetUpHint,
          ),
        for (final (i, p) in current.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          PlanCard(plan: p, source: byId[p.documentId], people: people, showOwner: showOwner),
        ],
        if (hasLog && tracked.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          _SectionTitle(l.medDoseTrackingSection),
          _DoseTrackingCard(person: person, plans: tracked, doses: doses, failed: dosesFailed),
        ],
        if (recent.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          _SectionTitle(l.medRecentlyPrescribed),
          for (final r in recent) _RecentCard(item: r),
        ],
        if (finished.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          _SectionTitle(l.medFinished),
          for (final (i, p) in finished.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.md),
            PlanCard(plan: p, source: byId[p.documentId], people: people, showOwner: showOwner),
          ],
        ],
        const SizedBox(height: AppSpacing.xl),
        Text(l.medTabIntro, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
      ],
    );
  }
}

/// A section title (titleMedium) with an optional action on the same row,
/// 8dp above its content.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.navy)),
            ),
          ),
          if (trailing case final t?) Flexible(child: t),
        ],
      ),
    ),
  );
}

/// The look shared by the cards on this tab: white (or [color]), a subtle
/// border and the app's card radius. Never nested.
BoxDecoration medicinesCardDecoration({Color color = AppColors.card, Color border = AppColors.border}) => BoxDecoration(
  color: color,
  borderRadius: BorderRadius.circular(AppTheme.radius),
  border: Border.all(color: border),
);

/// A round light-blue icon at the start of a card.
class MedicinesCardIcon extends StatelessWidget {
  const MedicinesCardIcon(this.icon, {super.key, this.size = 40, this.iconSize = 22, this.color = AppColors.lightBlue});

  final IconData icon;
  final double size;
  final double iconSize;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Icon(icon, size: iconSize, color: AppColors.primary),
  );
}

/// A compact one-line card (≈64–72dp): icon, title, one-line status and a
/// chevron. Used for "Items to review" and "Missed doses".
class CompactNavCard extends StatelessWidget {
  const CompactNavCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.fill = AppColors.card,
    this.iconFill = AppColors.lightBlue,
    this.titleColor = AppColors.navy,
    this.subtitleColor = AppColors.textSecondary,
    this.subtitleKey,
    this.semanticsLabel,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color fill;
  final Color iconFill;
  final Color titleColor;
  final Color subtitleColor;
  final Key? subtitleKey;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: semanticsLabel ?? '$title. $subtitle',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: onTap,
          child: Ink(
            decoration: medicinesCardDecoration(
              color: fill,
              border: fill == AppColors.card ? AppColors.border : AppColors.primary.withValues(alpha: 0.2),
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            child: Row(
              children: [
                MedicinesCardIcon(icon, size: 36, iconSize: 20, color: iconFill),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(color: titleColor, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        key: subtitleKey,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: subtitleColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(AppIcons.chevronRight, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Recent dose tracking for [person]: missed doses in the last 7 days from
/// the real dose log. Opens Missed doses. Says "No doses due" when nothing
/// was due and shows an error line when the log can't be read: never a
/// success line without data.
class _DoseTrackingCard extends StatelessWidget {
  const _DoseTrackingCard({required this.person, required this.plans, required this.doses, required this.failed});

  final PersonFilter person;
  final List<MedicationPlan> plans;
  final List<DoseEntry>? doses;
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final entries = doses;
    final String line;
    var error = false;
    if (failed) {
      line = l.medDoseTrackingError;
      error = true;
    } else if (entries == null) {
      line = l.medDoseTrackingLoading;
    } else {
      final counts = DoseTrends.total(DoseTrends.days(plans, entries, appNow()));
      line = counts.total == 0 ? l.medNoDosesDueLastDays(7) : missedInLastDaysLine(counts.missed, l10n: l);
    }
    // One medicine: open its own missed doses.
    final planId = plans.length == 1 ? plans.single.id : null;
    return CompactNavCard(
      key: const ValueKey('doseTrackingCard'),
      icon: error ? AppIcons.error : AppIcons.eventBusy,
      title: l.medMissedDoses,
      subtitle: line,
      subtitleKey: const ValueKey('doseTrackingLine'),
      subtitleColor: error ? AppColors.errorStrong : AppColors.text,
      onTap: () => openMissedDoses(context, person: person, planId: planId),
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

enum _PlanAction { pause, resume, edit, history, finish, delete }

/// One medicine reminder in a single clean card: icon, name and status;
/// the times and how often on one line; when it started; and, for a
/// reminder set up from a record, one compact source row with "View PDF".
/// The card (or its arrow) opens its actions: edit, dose history, pause or
/// resume, course finished, delete.
class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.plan,
    this.source,
    this.week,
    this.people = const [],
    this.showOwner = false,
  });

  final MedicationPlan plan;
  final MedicalDocument? source;

  /// Kept for callers; the 7-day tracking has its own card.
  final List<DayDoses>? week;

  /// Family members, to name whose medicine it is when [showOwner].
  final List<Person> people;

  /// Everyone is shown: the source row also names the person.
  final bool showOwner;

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
        case _PlanAction.history:
          await openDoseHistory(context, plan);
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

  Future<void> _openActions(BuildContext context) async {
    final l = context.l10n;
    final status = plan.statusOn(appNow());
    final hasHistory = AppScope.of(context).doseLog != null && !plan.asNeeded && plan.times.isNotEmpty;
    final action = await showModalBottomSheet<_PlanAction>(
      context: context,
      showDragHandle: true,
      builder: (sheet) {
        Widget item(_PlanAction a, IconData icon, String label, {bool destructive = false}) => ListTile(
          leading: Icon(icon, color: destructive ? AppColors.errorStrong : AppColors.primary),
          title: Text(label, style: destructive ? const TextStyle(color: AppColors.errorStrong) : null),
          onTap: () => Navigator.of(sheet).pop(a),
        );
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
                child: Text(plan.medicineName, style: Theme.of(sheet).textTheme.titleMedium),
              ),
              item(_PlanAction.edit, AppIcons.edit, l.edit),
              if (hasHistory) item(_PlanAction.history, AppIcons.history, l.medDoseHistory),
              if (status == PlanStatus.active) item(_PlanAction.pause, AppIcons.pause, l.medPauseReminders),
              if (status == PlanStatus.paused) item(_PlanAction.resume, AppIcons.play, l.medResumeReminders),
              if (status != PlanStatus.finished) item(_PlanAction.finish, AppIcons.checkCircle, l.medCourseFinished),
              item(_PlanAction.delete, AppIcons.delete, l.delete, destructive: true),
            ],
          ),
        );
      },
    );
    if (action != null && context.mounted) await _act(context, action);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = plan.statusOn(appNow());
    final l = context.l10n;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    // "8:00 AM, 8:00 PM · 2 times a day" (a time never breaks across lines).
    final times = [
      for (final t in [...plan.times]..sort()) formatDoseTime(context, t).replaceAll(' ', ' '),
    ];
    final schedule = plan.asNeeded
        ? l.medAsNeededNoReminders
        : times.isEmpty
        ? l.medNoReminderTimes
        : '${times.join(', ')} · ${l.medPlanTimesADay(times.length)}';
    final started = l.medStartedOn(formatShortDate(plan.startDate, locale: l.localeName));
    final dates = plan.endDate == null
        ? started
        : '$started · ${l.medEndsOn(formatShortDate(plan.endDate!, locale: l.localeName))}';
    final owner = showOwner ? people.where((p) => p.id == plan.personId).firstOrNull?.displayName : null;
    // Active or Paused; a finished course is already under "Finished".
    final (String? statusLabel, statusFg, statusBg) = switch (status) {
      PlanStatus.paused => (l.medStatusPaused, AppColors.coral, AppColors.coralSoft),
      PlanStatus.finished => (null, AppColors.textSecondary, AppColors.background),
      _ => (l.medStatusActive, AppColors.primary, AppColors.lightBlue),
    };
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('planCard-${plan.id}'),
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: () => _openActions(context),
        child: Ink(
          decoration: medicinesCardDecoration(),
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.xs, AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const MedicinesCardIcon(AppIcons.medication),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  plan.medicineName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              if (statusLabel != null) ...[
                                const SizedBox(width: AppSpacing.sm),
                                Container(
                                  key: ValueKey('planStatus-${plan.id}'),
                                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                                  decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(12)),
                                  child: Text(
                                    statusLabel,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: statusFg,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            [?plan.dosage, schedule].where((s) => s.trim().isNotEmpty).join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.text,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(dates, style: muted),
                          if (planInstructionsText(plan.instructions, l) case final i?) Text(i, style: muted),
                          if (status == PlanStatus.paused)
                            Text(
                              l.medPausedNoReminders,
                              style: theme.textTheme.bodySmall?.copyWith(color: AppColors.coral),
                            ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l.medOptionsFor(plan.medicineName),
                    icon: const Icon(AppIcons.chevronRight, color: AppColors.primary),
                    onPressed: () => _openActions(context),
                  ),
                ],
              ),
              if (plan.documentId case final docId?)
                _PlanSourceRow(planId: plan.id, documentId: docId, page: plan.sourcePage, owner: owner, known: source),
            ],
          ),
        ),
      ),
    );
  }
}

/// A thin divider, then "Prescription · 25 Nov 2025 · Page 1" and "View
/// PDF" (the original at that page). Loads the record when it isn't in the
/// list (file-only records aren't); nothing when it no longer exists.
class _PlanSourceRow extends StatefulWidget {
  const _PlanSourceRow({
    required this.planId,
    required this.documentId,
    required this.page,
    required this.owner,
    this.known,
  });

  final int planId;
  final int documentId;
  final int? page;
  final String? owner;
  final MedicalDocument? known;

  @override
  State<_PlanSourceRow> createState() => _PlanSourceRowState();
}

class _PlanSourceRowState extends State<_PlanSourceRow> {
  Future<MedicalDocument?>? _doc;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _doc ??= widget.known != null
        ? Future.value(widget.known)
        : AppScope.of(context).documents.findById(widget.documentId);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return FutureBuilder<MedicalDocument?>(
      future: _doc,
      builder: (context, snap) {
        final doc = snap.data;
        if (doc == null) return const SizedBox.shrink();
        final date = doc.documentDate == null
            ? l.fndDateUnknown
            : formatShortDate(doc.documentDate!, locale: l.localeName);
        final page = widget.page;
        final parts = [doc.type.displayLabel, date, if (page != null) l.medSourcePage(page), ?widget.owner];
        return Padding(
          padding: const EdgeInsets.only(right: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Divider(height: AppSpacing.lg),
              // With large text the button goes under the source line, so
              // "View original" never squeezes or overflows the row.
              Builder(builder: (context) {
                final line = Text(
                  parts.join(' · '),
                  key: ValueKey('planSourceLine-${widget.planId}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                );
                final button = TextButton(
                  key: ValueKey('planViewSource-${widget.planId}'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 40),
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DocumentViewerScreen(document: doc, page: page),
                    ),
                  ),
                  child: Text(l.medViewPdf),
                );
                final source = Row(
                  children: [
                    const Icon(AppIcons.description, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: line),
                  ],
                );
                if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [source, Align(alignment: Alignment.centerRight, child: button)],
                  );
                }
                return Row(children: [Expanded(child: source), button]);
              }),
            ],
          ),
        );
      },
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
                  Text(
                    m.name,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                  ),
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
