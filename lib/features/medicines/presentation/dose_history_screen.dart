import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/states.dart';
import '../domain/dose_log.dart';
import '../domain/medication_plan.dart';
import 'dose_widgets.dart';
import '../../../l10n/l10n.dart';

/// Days shown in a medicine's dose history.
const doseHistoryDays = 30;

/// The last 30 days of one medicine: how many doses were taken, skipped
/// or missed, and every dose by day (newest first). Facts only.
class DoseHistoryScreen extends StatefulWidget {
  const DoseHistoryScreen({super.key, required this.plan});

  final MedicationPlan plan;

  @override
  State<DoseHistoryScreen> createState() => _DoseHistoryScreenState();
}

class _DoseHistoryScreenState extends State<DoseHistoryScreen> {
  Stream<List<DoseEntry>>? _entries;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entries != null) return;
    final today = dateOnly(appNow());
    _entries = AppScope.of(context).doseLog?.watchBetween(
          DateTime(today.year, today.month, today.day - (doseHistoryDays - 1)),
          DateTime(today.year, today.month, today.day + 1),
        );
  }

  @override
  Widget build(BuildContext context) {
    final name = readablePlanName(widget.plan);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.medDoseHistoryTitle(name))),
      body: StreamBuilder<List<DoseEntry>>(
        stream: _entries,
        builder: (context, snap) {
          if (snap.hasError) return ErrorState(message: context.l10n.medDoseHistoryLoadError);
          final entries = snap.data;
          if (entries == null) return const LoadingState();
          final now = appNow();
          final doses = DoseSchedule.history([widget.plan], entries, now, days: doseHistoryDays)
              .where((d) => d.stateAt(now) != DoseState.due)
              .toList();
          return _HistoryList(doses: doses, now: now);
        },
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({required this.doses, required this.now});

  final List<PlannedDose> doses;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final counts = DoseSchedule.countsOf(doses, now);
    final l = context.l10n;
    final byDay = <DateTime, List<PlannedDose>>{};
    for (final d in doses.reversed) {
      byDay.putIfAbsent(dateOnly(d.scheduledAt), () => []).add(d);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(l.medLastDays(doseHistoryDays), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _CountChip(state: DoseState.taken, label: l.medDoseStatusTaken, count: counts.taken),
            _CountChip(state: DoseState.skipped, label: l.medDoseStatusSkipped, count: counts.skipped),
            _CountChip(state: DoseState.missed, label: l.medDoseStatusMissed, count: counts.missed),
          ],
        ),
        const SizedBox(height: 8),
        Text(adherenceLine(counts, days: doseHistoryDays, l10n: l), style: theme.textTheme.bodyLarge),
        const SizedBox(height: 4),
        Text(
          l.medMissedExplanation(DoseSchedule.graceWindow.inHours),
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        if (doses.isEmpty)
          EmptyNote(
            icon: AppIcons.history,
            title: l.medNoDosesYet,
            message: l.medNoDosesYetMessage,
          ),
        for (final MapEntry(key: day, value: list) in byDay.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Semantics(
              header: true,
              child: Text(
                [?relativePastDay(day, now: now, l10n: l), formatLongDate(day, locale: l.localeName)].join(', '),
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          for (final d in list)
            Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: MergeSemantics(
                  child: Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: Text(formatTimeOf(context, d.scheduledAt),
                            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      Expanded(child: DoseStateLine(dose: d, state: d.stateAt(now), now: now)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.state, required this.label, required this.count});

  final DoseState state;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final color = doseStateColor(state);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(doseStateIcon(state), color: color)),
          const SizedBox(width: 6),
          Text(context.l10n.medLabelWithDetails(label, '$count'), style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Opens [DoseHistoryScreen] for [plan].
Future<void> openDoseHistory(BuildContext context, MedicationPlan plan) => Navigator.of(context)
    .push<void>(MaterialPageRoute(builder: (_) => DoseHistoryScreen(plan: plan)));
