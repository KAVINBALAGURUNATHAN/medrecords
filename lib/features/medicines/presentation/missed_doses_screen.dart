import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/option_chip.dart';
import '../../../core/widgets/states.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../domain/dose_log.dart';
import '../domain/dose_trends.dart';
import '../domain/medication_plan.dart';
import 'dose_history_screen.dart' show openDoseHistory;
import 'dose_trend_widgets.dart';
import 'dose_widgets.dart';
import 'medicines_screen.dart' show personFilterMatches;
import '../../../l10n/l10n.dart';

/// The longest range the screen shows.
const missedDosesMaxDays = 30;

/// A day with more missed doses than this shows the first
/// [missedDayPreview] and a "Show N more" button.
const missedDayCollapseOver = 6;
const missedDayPreview = 4;

/// Dose history: the one screen for a person's doses over the last 7 or 30
/// days (the per-medicine [DoseHistoryScreen] is its drill-down).
///
/// Every section uses the same range and the same records: the planned
/// doses of the person's scheduled medicines ([DoseSchedule.history], one
/// per plan and time, so never duplicated; only-when-needed medicines have
/// no planned doses and are never counted), each Taken or Missed. A dose
/// still within its 2-hour window is neither. An old "skipped" record reads
/// as Missed ([DoseStatus.fromDb]). No chart.
class MissedDosesScreen extends StatefulWidget {
  const MissedDosesScreen({super.key, this.initialPerson, this.planId, this.initialDays = 7});

  /// Shown first instead of the app-wide active person (null: follow it).
  final PersonFilter? initialPerson;

  /// Only this medicine (from its Dose tracking card); null = every medicine.
  final int? planId;

  /// 7 or 30.
  final int initialDays;

  @override
  State<MissedDosesScreen> createState() => _MissedDosesScreenState();
}

class _MissedDosesScreenState extends State<MissedDosesScreen> with ActivePersonState {
  /// Whose doses are shown: the app-wide active person.
  PersonFilter get _person => activePerson;
  set _person(PersonFilter value) => selectPerson(value);

  @override
  void initState() {
    super.initState();
    overridePerson(widget.initialPerson);
  }

  late int? _planId = widget.planId;
  late int _days = widget.initialDays;
  Stream<List<Person>>? _people;
  Stream<List<MedicationPlan>>? _plans;
  Stream<List<DoseEntry>>? _entries;

  /// Days whose long list of missed doses is shown in full.
  final _expanded = <DateTime>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _people ??= scope.people?.watchAll();
    _plans ??= scope.medicines?.watchPlans();
    if (_entries == null) {
      final today = dateOnly(appNow());
      _entries = scope.doseLog?.watchBetween(
        DateTime(today.year, today.month, today.day - (missedDosesMaxDays - 1)),
        DateTime(today.year, today.month, today.day + 1),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Person>>(
      stream: _people,
      builder: (context, peopleSnap) {
        final people = _people == null ? null : peopleSnap.data;
        final l = context.l10n;
        return Scaffold(
          // Back, "Dose history" and whose doses on one row.
          appBar: AppBar(
            // The title takes the room it needs (up to 60%); the person
            // selector gets the rest, so neither "Dose history" nor the
            // name is cut on a normal phone.
            title: LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
                    child: Text(l.medDoseHistory, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  if (people != null && people.isNotEmpty)
                    Flexible(
                      child: ActivePersonBar(
                        key: const ValueKey('doseHistoryPersonChip'),
                        compact: true,
                        nameOnly: true,
                        padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                        people: people,
                        selected: _person,
                        onSelected: (p) => _person = p,
                      ),
                    ),
                ],
              ),
            ),
          ),
          body: StreamBuilder<List<MedicationPlan>>(
            stream: _plans,
            builder: (context, plansSnap) => StreamBuilder<List<DoseEntry>>(
              stream: _entries,
              builder: (context, entriesSnap) {
                if (plansSnap.hasError || entriesSnap.hasError) {
                  return ErrorState(message: l.medDoseHistoryLoadError);
                }
                if (_plans == null || _entries == null) {
                  return EmptyState(
                    icon: AppIcons.history,
                    title: l.medNoDoseHistory,
                    message: l.medNoDoseHistoryMessage,
                  );
                }
                final plans = plansSnap.data;
                final entries = entriesSnap.data;
                if (plans == null || entries == null || (_people != null && !peopleSnap.hasData)) {
                  return const LoadingState();
                }
                if (people != null && needsReconcile(people)) {
                  reconcilePeople(people);
                }
                final onlyPlan = _planId == null ? null : plans.where((p) => p.id == _planId).firstOrNull;
                final mine = plans
                    .where((p) => personFilterMatches(_person, p.personId) && (onlyPlan == null || p.id == onlyPlan.id))
                    .toList();
                return _body(context, mine, entries, onlyPlan);
              },
            ),
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, List<MedicationPlan> plans, List<DoseEntry> entries, MedicationPlan? onlyPlan) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final now = appNow();
    // One range, one set of records, for every section below.
    final total = DoseTrends.total(DoseTrends.days(plans, entries, now, days: _days));
    final missed = DoseTrends.notTaken(plans, entries, now, days: _days);
    final perPlan = DoseTrends.perPlan(plans, entries, now, days: _days);
    final byDay = <DateTime, List<PlannedDose>>{};
    for (final d in missed) {
      byDay.putIfAbsent(dateOnly(d.scheduledAt), () => []).add(d);
    }
    final rule = l.medMissedRule(DoseSchedule.graceWindow.inHours);
    return ListView(
      key: const ValueKey('doseHistoryList'),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        if (onlyPlan != null)
          Align(
            alignment: Alignment.centerLeft,
            child: ActiveFilterChip(
              label: l.medOnlyPlan(readablePlanName(onlyPlan)),
              onRemove: () => setState(() => _planId = null),
            ),
          ),
        SegmentedButton<int>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            minimumSize: const Size(48, 44),
            backgroundColor: AppColors.card,
            foregroundColor: AppColors.text,
            selectedBackgroundColor: AppColors.primary,
            selectedForegroundColor: Colors.white,
            side: const BorderSide(color: AppColors.border),
            textStyle: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          segments: [
            ButtonSegment(value: 7, label: Text(l.medDaysCount(7))),
            ButtonSegment(value: 30, label: Text(l.medDaysCount(30))),
          ],
          selected: {_days},
          onSelectionChanged: (s) => setState(() => _days = s.first),
        ),
        const SizedBox(height: AppSpacing.lg),
        _Heading(l.medTakenAndMissedLastDays(_days)),
        // The totals in one sentence for screen readers.
        Semantics(
          container: true,
          label: '${doseChartSummary(total, days: _days, l10n: l)}.',
          child: ExcludeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: _CountCard(
                    key: const ValueKey('doseTakenCard'),
                    count: total.taken,
                    label: l.medStatTaken,
                    icon: AppIcons.checkCircle,
                    color: AppColors.success,
                    fill: AppColors.successSoft,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _CountCard(
                    key: const ValueKey('doseMissedCard'),
                    count: total.missed,
                    label: l.medStatMissed,
                    icon: AppIcons.error,
                    color: AppColors.coral,
                    fill: AppColors.coralSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _Adherence(percent: takenPercent(total), rule: rule),
        const SizedBox(height: AppSpacing.xl),
        // Primary: the missed doses themselves, by day.
        _Heading(
          l.medMissedDoses,
          trailing: missed.isEmpty
              ? null
              : _CountPill(key: const ValueKey('missedCountPill'), text: l.medDoseCountPill(missed.length)),
        ),
        if (missed.isEmpty)
          _NoneMissed(key: const ValueKey('noMissedDoses'), text: noMissedLine(_days, l10n: l))
        else
          for (final MapEntry(key: day, value: list) in byDay.entries)
            _DayGroup(
              day: day,
              doses: list,
              now: now,
              expanded: _expanded.contains(day),
              onToggle: () => setState(() => _expanded.contains(day) ? _expanded.remove(day) : _expanded.add(day)),
            ),
        if (perPlan.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          // Secondary: each medicine's counts; tap for its own history.
          _Heading(
            l.medByMedicine,
            trailing: Text(
              l.medLastDays(_days),
              style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          _Surface(
            child: Column(
              children: [
                for (final (i, row) in perPlan.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                  _MedicineRow(row: row),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// A section title with an optional item at the right.
class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                ),
              ),
            ),
            // The right-hand item may shrink and wrap (large text, Tamil),
            // never push the title out.
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: Align(alignment: AlignmentDirectional.centerEnd, child: trailing!)),
            ],
          ],
        ),
      );
}

/// A white rounded surface with a hairline border.
class _Surface extends StatelessWidget {
  const _Surface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: AppColors.border),
        ),
        child: child,
      );
}

/// Taken or Missed: a compact tinted card, the number prominent.
class _CountCard extends StatelessWidget {
  const _CountCard({
    super.key,
    required this.count,
    required this.label,
    required this.icon,
    required this.color,
    required this.fill,
  });

  final int count;
  final String label;
  final IconData icon;
  final Color color;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
                    height: 1.1,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(label, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Dose adherence ⓘ  71%", a thin bar and the missed rule. Kept quiet: a
/// single line of text and a 4dp bar. "–" when nothing was due.
class _Adherence extends StatelessWidget {
  const _Adherence({required this.percent, required this.rule});

  final int? percent;
  final String rule;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                l.medDoseAdherence,
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy),
              ),
            ),
            Tooltip(
              key: const ValueKey('adherenceInfo'),
              message: rule,
              triggerMode: TooltipTriggerMode.tap,
              showDuration: const Duration(seconds: 6),
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.xs),
                child: Icon(AppIcons.info, size: 18, color: AppColors.textSecondary),
              ),
            ),
            const Spacer(),
            Text(
              percent == null ? '–' : '$percent%',
              key: const ValueKey('adherencePercent'),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: (percent ?? 0) / 100,
              minHeight: 4,
              color: AppColors.success,
              backgroundColor: AppColors.border,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(rule, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
      ],
    );
  }
}

/// A small coral count pill ("1 dose"), not a button.
class _CountPill extends StatelessWidget {
  const _CountPill({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: AppColors.coralSoft, borderRadius: BorderRadius.circular(999)),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.coral, fontWeight: FontWeight.w600),
        ),
      );
}

/// No missed doses in the range: a calm check and one sentence.
class _NoneMissed extends StatelessWidget {
  const _NoneMissed({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => _Surface(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              const ExcludeSemantics(child: Icon(AppIcons.taskAlt, size: 28, color: AppColors.success)),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
            ],
          ),
        ),
      );
}

/// One day of missed doses: a date header ("Today · Monday, 9 November",
/// "2 missed") and compact rows, on one surface.
class _DayGroup extends StatelessWidget {
  const _DayGroup({
    required this.day,
    required this.doses,
    required this.now,
    required this.expanded,
    required this.onToggle,
  });

  final DateTime day;
  final List<PlannedDose> doses;
  final DateTime now;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final relative = switch (relativePastDay(day, now: now, l10n: l)) {
      final r? when r == l.relToday || r == l.relYesterday => r,
      _ => null,
    };
    final date = DateFormat('EEEE, d MMMM', l.localeName).format(day);
    final collapsible = doses.length > missedDayCollapseOver;
    final shown = collapsible && !expanded ? doses.take(missedDayPreview).toList() : doses;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: _Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: AppColors.background,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm + 2),
              child: Row(
                children: [
                  const ExcludeSemantics(child: Icon(AppIcons.calendarToday, size: 18, color: AppColors.primary)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        [?relative, date].join(' · '),
                        key: ValueKey('missedDay-${day.year}-${day.month}-${day.day}'),
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                      ),
                    ),
                  ),
                  if (doses.length > 1) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      l.medCountMissed(doses.length),
                      style: theme.textTheme.bodySmall?.copyWith(color: AppColors.coral, fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ),
            for (final (i, d) in shown.indexed) ...[
              if (i > 0) const Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg),
              _MissedRow(dose: d),
            ],
            if (collapsible) ...[
              const Divider(height: 1),
              TextButton.icon(
                onPressed: onToggle,
                style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44), shape: const RoundedRectangleBorder()),
                icon: Icon(expanded ? AppIcons.expandLess : AppIcons.expandMore),
                label: Text(expanded ? l.medShowFewer : l.medShowMoreCount(doses.length - missedDayPreview)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One missed dose: medicine, its time, and a "Missed" status (not a button).
class _MissedRow extends StatelessWidget {
  const _MissedRow({required this.dose});

  final PlannedDose dose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm + 2),
        child: Row(
          children: [
            const _RoundIcon(icon: AppIcons.medication),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    readablePlanName(dose.plan),
                    style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text),
                  ),
                  Text(
                    formatTimeOf(context, dose.scheduledAt),
                    style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            const MissedStatusChip(),
          ],
        ),
      ),
    );
  }
}

/// The non-interactive "Missed" status: coral, with its own icon. A status,
/// not a button: no ink, no tap, read as plain text.
class MissedStatusChip extends StatelessWidget {
  const MissedStatusChip({super.key});

  @override
  Widget build(BuildContext context) {
    const fg = DoseColors.missedText;
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 3, 9, 3),
      decoration: BoxDecoration(color: DoseColors.missedChip, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ExcludeSemantics(child: Icon(AppIcons.error, size: 16, color: fg)),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              context.l10n.medDoseStatusMissed,
              style: Theme.of(context).textTheme.labelMedium!.copyWith(fontWeight: FontWeight.w600, height: 1.2, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle),
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
      );
}

/// One medicine: "0 Taken · 1 Missed", a thin share bar, and a chevron to
/// its own dose history.
class _MedicineRow extends StatelessWidget {
  const _MedicineRow({required this.row});

  final PlanDoses row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = row.counts;
    return InkWell(
      key: ValueKey('doseByMedicine-${row.plan.id}'),
      onTap: () => openDoseHistory(context, row.plan),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.sm, AppSpacing.md),
        child: Row(
          children: [
            const _RoundIcon(icon: AppIcons.medication),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    readablePlanName(row.plan),
                    style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text),
                  ),
                  Text(
                    context.l10n.dhDayCounts(c.taken, c.missed),
                    style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: c.total == 0 ? 0 : c.taken / c.total,
                        minHeight: 3,
                        color: AppColors.success,
                        backgroundColor: AppColors.coralSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            const Icon(AppIcons.chevronRight, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}

/// Opens the person's Dose history ([MissedDosesScreen]); [planId] limits
/// it to one medicine (a chip removes the limit).
Future<void> openMissedDoses(BuildContext context, {PersonFilter? person, int? planId}) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => MissedDosesScreen(initialPerson: person, planId: planId)),
    );
