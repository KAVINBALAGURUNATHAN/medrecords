import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/option_chip.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/states.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/person_widgets.dart';
import '../domain/dose_log.dart';
import '../domain/dose_trends.dart';
import '../domain/medication_plan.dart';
import 'dose_trend_widgets.dart';
import 'dose_widgets.dart';
import 'medicines_screen.dart' show personFilterMatches;

/// The longest range the screen shows.
const missedDosesMaxDays = 30;

/// Missed and skipped doses, newest first, with a chart of taken / missed
/// per day and counts per medicine. Facts only.
class MissedDosesScreen extends StatefulWidget {
  const MissedDosesScreen({super.key, this.initialPerson = PersonFilter.all, this.planId, this.initialDays = 7});

  final PersonFilter initialPerson;

  /// Only this medicine (from a medicine card); null = every medicine.
  final int? planId;

  /// 7 or 30.
  final int initialDays;

  @override
  State<MissedDosesScreen> createState() => _MissedDosesScreenState();
}

class _MissedDosesScreenState extends State<MissedDosesScreen> {
  late PersonFilter _person = widget.initialPerson;
  late int? _planId = widget.planId;
  late int _days = widget.initialDays;
  Stream<List<Person>>? _people;
  Stream<List<MedicationPlan>>? _plans;
  Stream<List<DoseEntry>>? _entries;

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
      appBar: AppBar(title: const Text('Missed doses')),
      body: StreamBuilder<List<Person>>(
        stream: _people,
        builder: (context, peopleSnap) => StreamBuilder<List<MedicationPlan>>(
          stream: _plans,
          builder: (context, plansSnap) => StreamBuilder<List<DoseEntry>>(
            stream: _entries,
            builder: (context, entriesSnap) {
              if (plansSnap.hasError || entriesSnap.hasError) {
                return const ErrorState(message: 'Unable to load the dose history.');
              }
              final plans = plansSnap.data;
              final entries = entriesSnap.data;
              if (_plans == null || _entries == null) {
                return const EmptyState(
                  icon: Icons.history,
                  title: 'No dose history',
                  message: 'Doses marked in medicine reminders appear here.',
                );
              }
              if (plans == null || entries == null || (_people != null && !peopleSnap.hasData)) {
                return const LoadingState();
              }
              final people = _people == null ? null : peopleSnap.data!;
              if (people != null && _person.personId != null && !people.any((p) => p.id == _person.personId)) {
                _person = PersonFilter.all;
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (people != null && people.isNotEmpty)
          PersonSwitcher(
            people: people,
            selected: _person,
            allLabel: 'Everyone',
            onSelected: (p) => setState(() => _person = p),
          ),
        if (onlyPlan != null)
          Align(
            alignment: Alignment.centerLeft,
            child: ActiveFilterChip(
              label: 'Only ${readablePlanName(onlyPlan)}',
              onRemove: () => setState(() => _planId = null),
            ),
          ),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          style: SegmentedButton.styleFrom(minimumSize: const Size(48, 48)),
          segments: const [
            ButtonSegment(value: 7, label: Text('7 days')),
            ButtonSegment(value: 30, label: Text('30 days')),
          ],
          selected: {_days},
          onSelectionChanged: (s) => setState(() => _days = s.first),
        ),
        const SizedBox(height: 16),
        SectionHeader('Taken and missed, last $_days days'),
        if (total.isEmpty)
          Text('No doses to count in the last $_days days yet.', style: theme.textTheme.bodyLarge)
        else ...[
          DoseBarChart(days: days),
          const SizedBox(height: 8),
          Text(doseChartSummary(total, days: _days), style: AppTheme.fieldValue),
        ],
        if (perPlan.isNotEmpty) ...[
          const SizedBox(height: 20),
          const SectionHeader('By medicine'),
          for (final row in perPlan)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(readablePlanName(row.plan), style: AppTheme.fieldValue),
                    Text(planCountsText(row.counts), style: theme.textTheme.bodyLarge),
                  ],
                ),
              ),
            ),
        ],
        const SizedBox(height: 20),
        const SectionHeader('Missed and skipped'),
        if (notTaken.isEmpty)
          EmptyNote(
            icon: Icons.check_circle_outline,
            title: noMissedLine(_days),
            message: 'Doses that were missed or skipped will be listed here by day.',
          ),
        for (final MapEntry(key: day, value: list) in byDay.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Semantics(
              header: true,
              child: Text(
                [?relativePastDay(day, now: now), formatLongDate(day)].join(', '),
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, d) in list.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                  _NotTakenRow(dose: d, now: now),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'Missed means the dose was not marked within ${DoseSchedule.graceWindow.inHours} hours of its time. '
          'Days before reminders were set up or while they were paused are not counted.',
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _NotTakenRow extends StatelessWidget {
  const _NotTakenRow({required this.dose, required this.now});

  final PlannedDose dose;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = dose.stateAt(now);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              formatTimeOf(context, dose.scheduledAt),
              style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
            ),
            Text(readablePlanName(dose.plan), style: AppTheme.fieldValue),
            const SizedBox(height: 2),
            DoseStateLine(dose: dose, state: state, now: now),
          ],
        ),
      ),
    );
  }
}

/// Opens [MissedDosesScreen].
Future<void> openMissedDoses(BuildContext context, {PersonFilter person = PersonFilter.all, int? planId}) =>
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => MissedDosesScreen(initialPerson: person, planId: planId)),
    );
