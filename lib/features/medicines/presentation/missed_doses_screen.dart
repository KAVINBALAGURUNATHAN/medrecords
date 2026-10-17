import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/option_chip.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/states.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../domain/dose_log.dart';
import '../domain/dose_trends.dart';
import '../domain/medication_plan.dart';
import 'dose_trend_widgets.dart';
import 'dose_widgets.dart';
import 'medicines_screen.dart' show personFilterMatches;
import '../../../l10n/l10n.dart';

/// The longest range the screen shows.
const missedDosesMaxDays = 30;

/// A day with more missed / skipped doses than this shows the first
/// [missedDayPreview] and a "Show N more" button.
const missedDayCollapseOver = 6;
const missedDayPreview = 4;

/// Missed and skipped doses: counts for the range, a chart of each day,
/// counts per medicine and the doses themselves by day. Facts only.
class MissedDosesScreen extends StatefulWidget {
  const MissedDosesScreen({super.key, this.initialPerson, this.planId, this.initialDays = 7});

  /// Shown first instead of the app-wide active person (null: follow it).
  final PersonFilter? initialPerson;

  /// Only this medicine (from a medicine card); null = every medicine.
  final int? planId;

  /// 7 or 30.
  final int initialDays;

  @override
  State<MissedDosesScreen> createState() => _MissedDosesScreenState();
}

class _MissedDosesScreenState extends State<MissedDosesScreen> with ActivePersonState {
  /// Whose items are shown: the app-wide active person.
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

  /// Days whose long list of doses is shown in full.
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
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.medMissedDoses)),
      body: StreamBuilder<List<Person>>(
        stream: _people,
        builder: (context, peopleSnap) => StreamBuilder<List<MedicationPlan>>(
          stream: _plans,
          builder: (context, plansSnap) => StreamBuilder<List<DoseEntry>>(
            stream: _entries,
            builder: (context, entriesSnap) {
              if (plansSnap.hasError || entriesSnap.hasError) {
                return ErrorState(message: context.l10n.medDoseHistoryLoadError);
              }
              final plans = plansSnap.data;
              final entries = entriesSnap.data;
              if (_plans == null || _entries == null) {
                return EmptyState(
                  icon: AppIcons.history,
                  title: context.l10n.medNoDoseHistory,
                  message: context.l10n.medNoDoseHistoryMessage,
                );
              }
              if (plans == null || entries == null || (_people != null && !peopleSnap.hasData)) {
                return const LoadingState();
              }
              final people = _people == null ? null : peopleSnap.data!;
              if (people != null && _person.personId != null && !people.any((p) => p.id == _person.personId)) {
                reconcilePeople(people);
              }
              final onlyPlan = _planId == null ? null : plans.where((p) => p.id == _planId).firstOrNull;
              final mine = plans
                  .where((p) => personFilterMatches(_person, p.personId) && (onlyPlan == null || p.id == onlyPlan.id))
                  .toList();
              return _body(context, people, mine, entries, onlyPlan);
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
    MedicationPlan? onlyPlan,
  ) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final now = appNow();
    final days = DoseTrends.days(plans, entries, now, days: _days);
    final total = DoseTrends.total(days);
    final notTaken = DoseTrends.notTaken(plans, entries, now, days: _days);
    final perPlan = DoseTrends.perPlan(plans, entries, now, days: _days);
    final byDay = <DateTime, List<PlannedDose>>{};
    for (final d in notTaken) {
      byDay.putIfAbsent(dateOnly(d.scheduledAt), () => []).add(d);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, AppSpacing.xxl),
      children: [
        if (people != null && people.isNotEmpty)
          ActivePersonBar(people: people, selected: _person, onSelected: (p) => _person = p, padding: EdgeInsets.zero),
        if (onlyPlan != null)
          Align(
            alignment: Alignment.centerLeft,
            child: ActiveFilterChip(
              label: l.medOnlyPlan(readablePlanName(onlyPlan)),
              onRemove: () => setState(() => _planId = null),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<int>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            minimumSize: const Size(48, 48),
            backgroundColor: AppColors.card,
            foregroundColor: AppColors.text,
            selectedBackgroundColor: AppColors.lightBlue,
            selectedForegroundColor: AppColors.primary,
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
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(l.medTakenAndMissedLastDays(_days)),
        if (total.isEmpty)
          _InlineEmpty(icon: AppIcons.insertChart, text: l.medAdherenceNoneYet(_days))
        else ...[
          DoseStatTiles(counts: total),
          const SizedBox(height: AppSpacing.md),
          if (takenPercent(total) case final percent?)
            Text(
              l.medPercentTaken(percent),
              style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy),
            ),
          const SizedBox(height: AppSpacing.sm),
          const DoseMeaningNote(),
          const SizedBox(height: AppSpacing.lg),
          _Surface(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.lg, AppSpacing.md, AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DoseBarChart(key: ValueKey(_days), days: days, now: now),
                const SizedBox(height: AppSpacing.md),
                DoseLegend(showNothingDue: days.any((d) => d.counts.isEmpty && d.due == 0)),
                const SizedBox(height: AppSpacing.sm),
                Text(l.medTapBarHint, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
        if (perPlan.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(l.medByMedicine),
          _Surface(
            child: Column(
              children: [
                for (final (i, row) in perPlan.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _PlanRow(row: row),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(l.medMissedAndSkipped),
        if (notTaken.isEmpty)
          _InlineEmpty(icon: AppIcons.taskAlt, text: noMissedLine(_days, l10n: l))
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final layout = _RowLayout.of(context, notTaken, constraints.maxWidth);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final MapEntry(key: day, value: list) in byDay.entries)
                    _DayGroup(
                      day: day,
                      doses: list,
                      now: now,
                      layout: layout,
                      expanded: _expanded.contains(day),
                      onToggle: () => setState(() => _expanded.contains(day) ? _expanded.remove(day) : _expanded.add(day)),
                    ),
                ],
              );
            },
          ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l.medMissedExplanation(DoseSchedule.graceWindow.inHours),
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// A white rounded surface with a hairline border.
class _Surface extends StatelessWidget {
  const _Surface({required this.child, this.padding = EdgeInsets.zero});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          boxShadow: AppShadows.card,
        ),
        child: child,
      );
}

/// An icon in a soft circle and one sentence.
class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => _Surface(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xl),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle),
                child: Icon(icon, size: 32, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.text),
            ),
          ],
        ),
      );
}

/// Taken / Missed / Skipped counts as three tiles: the number large, the
/// word under it and an icon. When a word would not fit a third of the
/// width (large text, Tamil), the tiles stack as full-width rows instead.
class DoseStatTiles extends StatelessWidget {
  const DoseStatTiles({super.key, required this.counts});

  final DoseCounts counts;

  static const _gap = AppSpacing.sm;
  static const _pad = AppSpacing.md;

  static String _label(DoseKind k, AppLocalizations l) => switch (k) {
        DoseKind.taken => l.medStatTaken,
        DoseKind.missed => l.medStatMissed,
        DoseKind.skipped => l.medStatSkipped,
      };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scaler = MediaQuery.textScalerOf(context);
    final labelStyle = Theme.of(context).textTheme.bodyMedium!.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
          height: 1.25,
        );
    return LayoutBuilder(builder: (context, constraints) {
      final inner = (constraints.maxWidth - 2 * _gap) / 3 - 2 * _pad;
      bool fits(String label) {
        for (final word in label.split(' ')) {
          final t = TextPainter(
            text: TextSpan(text: word, style: labelStyle),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          if (t.width > inner) return false;
        }
        final all = TextPainter(
          text: TextSpan(text: label, style: labelStyle),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 2,
        )..layout(maxWidth: inner);
        return !all.didExceedMaxLines;
      }

      final numberFits = TextPainter(
        text: TextSpan(text: '${counts.total}', style: _numberStyle),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final row = numberFits.width + 28 <= inner && DoseKind.values.every((k) => fits(_label(k, l)));
      final tiles = [
        for (final k in DoseKind.values)
          _StatTile(kind: k, count: doseKindCount(k, counts), label: _label(k, l), labelStyle: labelStyle, wide: !row),
      ];
      if (row) {
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, t) in tiles.indexed) ...[
                if (i > 0) const SizedBox(width: _gap),
                Expanded(child: t),
              ],
            ],
          ),
        );
      }
      return Column(
        children: [
          for (final (i, t) in tiles.indexed) ...[
            if (i > 0) const SizedBox(height: _gap),
            t,
          ],
        ],
      );
    });
  }

  static const _numberStyle = TextStyle(
    fontFamily: appFontFamily,
    fontFamilyFallback: appFontFallback,
    fontSize: 30,
    height: 1.1,
    letterSpacing: 0,
    fontWeight: FontWeight.w700,
    color: AppColors.navy,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.kind,
    required this.count,
    required this.label,
    required this.labelStyle,
    required this.wide,
  });

  final DoseKind kind;
  final int count;
  final String label;
  final TextStyle labelStyle;

  /// A full-width row (icon, word, number) instead of a tile.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final color = kind == DoseKind.skipped ? AppColors.textSecondary : doseKindColor(kind);
    final icon = ExcludeSemantics(child: Icon(doseKindIcon(kind), color: color, size: 22));
    final number = Text('$count', style: DoseStatTiles._numberStyle);
    return Semantics(
      container: true,
      label: '$label: $count',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(DoseStatTiles._pad),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          boxShadow: AppShadows.card,
        ),
        child: wide
            ? Row(
                children: [
                  icon,
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(label, style: labelStyle.copyWith(color: AppColors.text))),
                  const SizedBox(width: AppSpacing.md),
                  number,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  icon,
                  const SizedBox(height: AppSpacing.sm),
                  number,
                  const SizedBox(height: 2),
                  Text(label, style: labelStyle, maxLines: 2),
                ],
              ),
      ),
    );
  }
}

/// What "Skipped" and "Missed" mean, in two short lines.
class DoseMeaningNote extends StatelessWidget {
  const DoseMeaningNote({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.text, height: 1.35);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(12)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ExcludeSemantics(child: Icon(AppIcons.info, color: AppColors.primary, size: 22)),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.medSkippedMeaning, style: style),
                  const SizedBox(height: 2),
                  Text(l.medMissedMeaning(DoseSchedule.graceWindow.inHours), style: style),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One medicine: its name, a thin bar of the taken share and the counts.
class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.row});

  final PlanDoses row;

  @override
  Widget build(BuildContext context) {
    final c = row.counts;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(readablePlanName(row.plan), style: AppTheme.fieldValue),
            const SizedBox(height: AppSpacing.sm),
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: c.total == 0 ? 0 : c.taken / c.total,
                  minHeight: 6,
                  color: DoseColors.taken,
                  backgroundColor: AppColors.lightBlue,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              planCountsDotText(c, l10n: context.l10n),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widths shared by every row of the list, so times line up.
class _RowLayout {
  const _RowLayout({required this.timeWidth, required this.stacked});

  final double timeWidth;

  /// Time and status on one line, the medicine under them (when the three
  /// do not fit one line: large text, Tamil times).
  final bool stacked;

  static TextStyle timeStyle(BuildContext context) => Theme.of(context).textTheme.bodyMedium!.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.navy,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static _RowLayout of(BuildContext context, List<PlannedDose> doses, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    final l = context.l10n;
    double measure(String s, TextStyle style) => (TextPainter(
          text: TextSpan(text: s, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 1,
        )..layout())
            .width;
    final style = timeStyle(context);
    var time = 0.0;
    for (final d in doses) {
      time = math.max(time, measure(formatTimeOf(context, d.scheduledAt), style));
    }
    final chipStyle = _StatusChip.textStyle(context);
    final chip = math.max(measure(l.medDoseStatusMissed, chipStyle), measure(l.medDoseStatusSkipped, chipStyle)) + 36;
    final inner = width - 2 * 14;
    return _RowLayout(timeWidth: time.ceilToDouble() + 2, stacked: time + chip + 2 * 10 + 96 > inner);
  }
}

/// One day of the missed / skipped list: a header ("Yesterday", "Tue,
/// 29 Sep") with the day's counts, then its doses on one surface.
class _DayGroup extends StatelessWidget {
  const _DayGroup({
    required this.day,
    required this.doses,
    required this.now,
    required this.layout,
    required this.expanded,
    required this.onToggle,
  });

  final DateTime day;
  final List<PlannedDose> doses;
  final DateTime now;
  final _RowLayout layout;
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
    final shortDate = DateFormat('EEE, d MMM', l.localeName).format(day);
    final longDate = '${DateFormat('EEEE', l.localeName).format(day)}, ${formatLongDate(day, locale: l.localeName)}';
    final missed = doses.where((d) => d.stateAt(now) == DoseState.missed).length;
    final skipped = doses.length - missed;
    final collapsible = doses.length > missedDayCollapseOver;
    final shown = collapsible && !expanded ? doses.take(missedDayPreview).toList() : doses;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xs, 0, AppSpacing.xs, AppSpacing.sm),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: AppSpacing.md,
              children: [
                Semantics(
                  container: true,
                  header: true,
                  label: [?relative, longDate].join(', '),
                  excludeSemantics: true,
                  child: Text(
                    [?relative, shortDate].join(' · '),
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                  ),
                ),
                Text(
                  [if (missed > 0) keepTogether(l.medCountMissed(missed)), if (skipped > 0) keepTogether(l.medCountSkipped(skipped))].join(' · '),
                  style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          _Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, d) in shown.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg),
                  _NotTakenRow(dose: d, now: now, layout: layout),
                ],
                if (collapsible) ...[
                  const Divider(height: 1),
                  TextButton.icon(
                    onPressed: onToggle,
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      shape: const RoundedRectangleBorder(),
                    ),
                    icon: Icon(expanded ? AppIcons.expandLess : AppIcons.expandMore),
                    label: Text(expanded ? l.medShowFewer : l.medShowMoreCount(doses.length - missedDayPreview)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotTakenRow extends StatelessWidget {
  const _NotTakenRow({required this.dose, required this.now, required this.layout});

  final PlannedDose dose;
  final DateTime now;
  final _RowLayout layout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final time = Text(formatTimeOf(context, dose.scheduledAt), style: _RowLayout.timeStyle(context));
    final name = Text(
      readablePlanName(dose.plan),
      style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.text, fontWeight: FontWeight.w500),
    );
    final chip = _StatusChip(missed: dose.stateAt(now) == DoseState.missed);
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: layout.stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [time, chip],
                    ),
                    const SizedBox(height: 2),
                    name,
                  ],
                )
              : Row(
                  children: [
                    SizedBox(width: layout.timeWidth, child: time),
                    const SizedBox(width: 10),
                    Expanded(child: name),
                    const SizedBox(width: 10),
                    chip,
                  ],
                ),
        ),
      ),
    );
  }
}

/// "Missed" (coral) or "Skipped" (grey), with its own icon.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.missed});

  final bool missed;

  static TextStyle textStyle(BuildContext context) =>
      Theme.of(context).textTheme.labelMedium!.copyWith(fontWeight: FontWeight.w600, height: 1.2);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final fg = missed ? DoseColors.missedText : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 3, 9, 3),
      decoration: BoxDecoration(
        color: missed ? DoseColors.missedChip : DoseColors.skippedChip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(missed ? AppIcons.error : AppIcons.skipCircle, size: 16, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(missed ? l.medDoseStatusMissed : l.medDoseStatusSkipped, style: textStyle(context).copyWith(color: fg)),
          ),
        ],
      ),
    );
  }
}

/// Opens [MissedDosesScreen].
Future<void> openMissedDoses(BuildContext context, {PersonFilter? person, int? planId}) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => MissedDosesScreen(initialPerson: person, planId: planId)),
    );
