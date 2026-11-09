import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/states.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../domain/dose_log.dart';
import '../domain/dose_trends.dart';
import '../domain/medication_plan.dart';
import 'dose_history_screen.dart';
import 'dose_widgets.dart';
import 'medicines_screen.dart' show personFilterMatches;
import '../../../l10n/l10n.dart';

/// Days the person's dose history covers.
const personDoseHistoryDays = 7;

/// Dose history of one person (the active person filter): Taken and Missed
/// totals for the last 7 days, a strip of the 7 days (tap one to see its
/// doses), that day's doses, and each medicine with its share taken.
/// Only Taken and Missed are counted; a dose still within its grace window
/// is never missed. Facts only, no chart.
class PersonDoseHistoryScreen extends StatefulWidget {
  const PersonDoseHistoryScreen({super.key, this.initialPerson});

  /// Shown first instead of the app-wide active person (null: follow it).
  final PersonFilter? initialPerson;

  @override
  State<PersonDoseHistoryScreen> createState() =>
      _PersonDoseHistoryScreenState();
}

class _PersonDoseHistoryScreenState extends State<PersonDoseHistoryScreen>
    with ActivePersonState {
  PersonFilter get _person => activePerson;
  set _person(PersonFilter value) => selectPerson(value);

  Stream<List<Person>>? _people;
  Stream<List<MedicationPlan>>? _plans;
  Stream<List<DoseEntry>>? _entries;

  /// The day whose doses are listed (null: today).
  DateTime? _selected;

  final _byMedicineKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    overridePerson(widget.initialPerson);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _people ??= scope.people?.watchAll();
    _plans ??= scope.medicines?.watchPlans();
    if (_entries == null) {
      final today = dateOnly(appNow());
      _entries = scope.doseLog?.watchBetween(
        DateTime(
          today.year,
          today.month,
          today.day - (personDoseHistoryDays - 1),
        ),
        DateTime(today.year, today.month, today.day + 1),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.medDoseHistory),
            Text(
              l.dhSubtitle(personDoseHistoryDays),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: StreamBuilder<List<Person>>(
        stream: _people,
        builder: (context, peopleSnap) => StreamBuilder<List<MedicationPlan>>(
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
              if (plans == null ||
                  entries == null ||
                  (_people != null && !peopleSnap.hasData)) {
                return const LoadingState();
              }
              final people = _people == null ? null : peopleSnap.data!;
              if (people != null && needsReconcile(people)) {
                reconcilePeople(people);
              }
              // Only medicines with reminder times have doses to count.
              final mine = plans
                  .where(
                    (p) =>
                        personFilterMatches(_person, p.personId) && !p.asNeeded,
                  )
                  .toList();
              return _body(context, people, mine, entries);
            },
          ),
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    List<Person>? people,
    List<MedicationPlan> plans,
    List<DoseEntry> entries,
  ) {
    final l = context.l10n;
    final now = appNow();
    final today = dateOnly(now);
    final days = DoseTrends.days(
      plans,
      entries,
      now,
      days: personDoseHistoryDays,
    );
    final total = DoseTrends.total(days);
    final selected = _selected ?? today;
    final history = DoseSchedule.history(
      plans,
      entries,
      now,
      days: personDoseHistoryDays,
      includeUpcoming: true,
    );
    final ofDay =
        history.where((d) => dateOnly(d.scheduledAt) == selected).toList()
          ..sort((a, b) {
            final t = a.scheduledAt.compareTo(b.scheduledAt);
            return t != 0
                ? t
                : a.plan.medicineName.toLowerCase().compareTo(
                    b.plan.medicineName.toLowerCase(),
                  );
          });
    final pastHistory = DoseSchedule.history(
      plans,
      entries,
      now,
      days: personDoseHistoryDays,
    );
    return SingleChildScrollView(
      key: const ValueKey('personDoseHistoryList'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (people != null && people.isNotEmpty)
            ActivePersonBar(
              people: people,
              selected: _person,
              onSelected: (p) => _person = p,
              padding: EdgeInsets.zero,
            ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _SummaryTile(
                  key: const ValueKey('dhTakenTile'),
                  count: total.taken,
                  label: l.medDoseStatusTaken,
                  icon: AppIcons.checkCircle,
                  color: AppColors.success,
                  fill: AppColors.successSoft,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _SummaryTile(
                  key: const ValueKey('dhMissedTile'),
                  count: total.missed,
                  label: l.medDoseStatusMissed,
                  icon: AppIcons.cancel,
                  color: AppColors.coral,
                  fill: AppColors.coralSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          _SectionRow(
            title: l.medLastDays(personDoseHistoryDays),
            trailing: TextButton(
              key: const ValueKey('dhViewByMedicine'),
              onPressed: () {
                final target = _byMedicineKey.currentContext;
                if (target != null) {
                  Scrollable.ensureVisible(
                    target,
                    duration: AppMotion.small,
                    alignment: 0.05,
                  );
                }
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(l.dhViewByMedicine, textAlign: TextAlign.end),
                  ),
                  const SizedBox(width: 4),
                  const Icon(AppIcons.arrowForward, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, d) in days.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _DayCell(
                    key: ValueKey('dhDay-$i'),
                    day: d,
                    selected: d.day == selected,
                    onTap: () => setState(() => _selected = d.day),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const _Legend(),
          const SizedBox(height: AppSpacing.lg),
          _DayCard(day: selected, doses: ofDay, now: now),
          const SizedBox(height: AppSpacing.xl),
          Row(
            key: _byMedicineKey,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Semantics(
                  header: true,
                  child: Text(
                    l.medByMedicine,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  l.dhLastDaysParen(personDoseHistoryDays),
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (plans.isEmpty)
            Text(
              l.dhNoDosesDue,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.textSecondary),
            )
          else
            for (final (i, p) in plans.indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              _MedicineRow(
                key: ValueKey('dhMedicine-${p.id}'),
                plan: p,
                counts: DoseSchedule.countsOf(
                  pastHistory.where((d) => d.plan.id == p.id),
                  now,
                ),
              ),
            ],
        ],
      ),
    );
  }
}

/// A white card with a hairline border, the app's card radius.
BoxDecoration _cardDecoration() => BoxDecoration(
  color: AppColors.card,
  borderRadius: BorderRadius.circular(AppTheme.radius),
  border: Border.all(color: AppColors.border),
);

class _SectionRow extends StatelessWidget {
  const _SectionRow({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      if (trailing case final t?) Flexible(child: t),
    ],
  );
}

/// Taken or Missed total: a soft fill, an icon, the number and the word.
class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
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
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppTheme.radius),
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(icon, color: color, size: 32, fill: 1),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One day of the 7-day strip: weekday, date, taken and missed counts
/// (a dash when nothing was due). The selected day has a blue border.
class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final DayDoses day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final c = day.counts;
    final nothing = c.isEmpty && day.due == 0;
    final weekday = DateFormat('EEE', l.localeName).format(day.day);
    final small = theme.textTheme.labelMedium;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '$weekday ${formatLongDate(day.day, locale: l.localeName)}: ${day.describe(l)}',
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.lightBlue : AppColors.card,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.sm,
              horizontal: 2,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(
                    weekday,
                    style: small?.copyWith(color: AppColors.textSecondary),
                  ),
                  Text(
                    '${day.day.day}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (nothing)
                    Text(
                      '–',
                      style: small?.copyWith(color: AppColors.textSecondary),
                    )
                  else ...[
                    Text(
                      '${c.taken}✓',
                      style: small?.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${c.missed}!',
                      style: small?.copyWith(
                        color: AppColors.coral,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the strip's marks mean.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: AppColors.textSecondary);
    Widget item(IconData icon, Color color, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color, fill: 1),
        const SizedBox(width: 4),
        Flexible(child: Text(text, style: style)),
      ],
    );
    return ExcludeSemantics(
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        children: [
          item(AppIcons.checkCircle, AppColors.success, l.dhLegendTaken),
          item(AppIcons.cancel, AppColors.coral, l.dhLegendMissed),
          item(
            AppIcons.remove,
            AppColors.textSecondary,
            l.medDayStatusNothingDue,
          ),
        ],
      ),
    );
  }
}

/// The selected day: its date, how many doses, and each dose with its
/// status (Taken / Missed, or still to come).
class _DayCard extends StatelessWidget {
  const _DayCard({required this.day, required this.doses, required this.now});

  final DateTime day;
  final List<PlannedDose> doses;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final counts = DoseSchedule.countsOf(doses, now);
    final title = DateFormat('EEEE, d MMMM', l.localeName).format(day);
    return Container(
      key: const ValueKey('dhDayCard'),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.lightBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    AppIcons.calendarToday,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        l.dhScheduledDoses(doses.length),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!counts.isEmpty) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: _Pill(
                      key: const ValueKey('dhDayPill'),
                      text: l.dhDayCounts(counts.taken, counts.missed),
                      color: counts.missed > 0
                          ? AppColors.coral
                          : AppColors.success,
                      fill: counts.missed > 0
                          ? AppColors.coralSoft
                          : AppColors.successSoft,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (doses.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Text(
                l.dhNothingWasDue,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            for (final d in doses) ...[
              const Divider(
                height: 1,
                indent: AppSpacing.lg,
                endIndent: AppSpacing.lg,
              ),
              _DoseRow(dose: d, now: now),
            ],
        ],
      ),
    );
  }
}

class _DoseRow extends StatelessWidget {
  const _DoseRow({required this.dose, required this.now});

  final PlannedDose dose;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final state = dose.stateAt(now);
    final time = formatTimeOf(context, dose.scheduledAt);
    final (
      IconData icon,
      Color color,
      Color fill,
      String chip,
    ) = switch (state) {
      DoseState.taken => (
        AppIcons.checkCircle,
        AppColors.success,
        AppColors.successSoft,
        '✓ ${l.medDoseStatusTaken}',
      ),
      DoseState.missed => (
        AppIcons.cancel,
        AppColors.coral,
        AppColors.coralSoft,
        '✕ ${l.medDoseStatusMissed}',
      ),
      // Not marked yet: still to come, or within the grace window. Never missed.
      DoseState.due => (
        AppIcons.schedule,
        AppColors.textSecondary,
        AppColors.background,
        dose.scheduledAt.isAfter(now) ? l.medDueAt(time) : l.todayDosePending,
      ),
    };
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 20),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    readablePlanName(dose.plan),
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    time,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: _Pill(
                key: ValueKey(
                  'dhDoseChip-${dose.plan.id}-${dose.scheduledAt.millisecondsSinceEpoch}',
                ),
                text: chip,
                color: color,
                fill: fill,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A status label. Not a button: no ink, no tap, read as plain text.
class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.text,
    required this.color,
    required this.fill,
  });

  final String text;
  final Color color;
  final Color fill;

  @override
  Widget build(BuildContext context) => Semantics(
    label: text,
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

/// One medicine over the last 7 days: taken out of counted doses, the
/// counts, and a bar. Opens that medicine's own dose history.
class _MedicineRow extends StatelessWidget {
  const _MedicineRow({super.key, required this.plan, required this.counts});

  final MedicationPlan plan;
  final DoseCounts counts;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final total = counts.total;
    final share = total == 0 ? 0.0 : counts.taken / total;
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        onTap: () => openDoseHistory(context, plan),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.lightBlue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  AppIcons.medication,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            readablePlanName(plan),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (total > 0) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            '${counts.taken}✓',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${counts.missed}!',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: AppColors.coral,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      total == 0
                          ? l.dhNoDosesDue
                          : l.dhTakenOfTotal(
                              counts.taken,
                              total,
                              (share * 100).round(),
                            ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (total > 0) ...[
                      const SizedBox(height: AppSpacing.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          key: ValueKey('dhBar-${plan.id}'),
                          value: share,
                          minHeight: 8,
                          color: AppColors.success,
                          backgroundColor: AppColors.hairline,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the person's dose history.
Future<void> openPersonDoseHistory(
  BuildContext context, {
  PersonFilter? person,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) => PersonDoseHistoryScreen(initialPerson: person),
  ),
);
