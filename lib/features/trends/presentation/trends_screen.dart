import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/medical_disclaimer.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/add_record_flow.dart';
import '../../documents/presentation/widgets/lab_results_table.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../domain/lab_trends.dart';
import '../domain/lab_values.dart';
import 'medicines_taken_view.dart';
import 'trend_chart.dart';
import '../../../l10n/l10n.dart';


/// Tests that appear in two or more dated reports of one person, each with
/// a chart and the values as written. Values are shown, never interpreted.
class TrendsScreen extends StatefulWidget {
  const TrendsScreen({super.key, this.initialPerson});

  /// Whose trends to show first (null: the app-wide active person).
  /// "Everyone" picks the first person (or Unassigned): results of
  /// different people are never mixed.
  final PersonFilter? initialPerson;

  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends State<TrendsScreen> with ActivePersonState {
  PersonFilter get _selected => activePerson;

  @override
  void initState() {
    super.initState();
    overridePerson(widget.initialPerson);
  }

  Stream<List<MedicalDocument>>? _documents;
  Stream<List<Person>>? _people;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _documents ??= scope.documents.watchSummaries();
    _people ??= scope.people?.watchAll();
  }

  // Trends of the last (documents, person) pair: rebuilds without new data
  // (e.g. a person chip tap that selects the same person) reuse them.
  List<MedicalDocument>? _trendsDocs;
  PersonFilter? _trendsFilter;
  List<LabTrend> _trends = const [];

  List<LabTrend> _trendsFor(List<MedicalDocument> all, PersonFilter filter) {
    if (!identical(all, _trendsDocs) || filter != _trendsFilter) {
      _trendsDocs = all;
      _trendsFilter = filter;
      _trends = buildLabTrends(all.where(filter.matches).toList());
    }
    return _trends;
  }

  /// The person actually shown.
  PersonFilter _effective(List<Person>? people) {
    if (people == null) return PersonFilter.all; // no family members feature
    final exists = _selected.isUnassigned ||
        people.any((p) => _selected.personId == p.id);
    if (!_selected.isAll && exists) return _selected;
    return people.isNotEmpty ? PersonFilter.person(people.first.id) : PersonFilter.unassigned;
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    if (scope.doseLog == null || scope.medicines == null) {
      return Scaffold(appBar: AppBar(title: Text(context.l10n.trendsTitle)), body: _labBody(context));
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.trendsTitle),
          bottom: TabBar(
            tabs: [
              Tab(icon: const Icon(AppIcons.showChart), text: context.l10n.trendsTestResultsTab, iconMargin: const EdgeInsets.only(bottom: 2)),
              Tab(
                icon: const Icon(AppIcons.medication),
                text: context.l10n.trendsMedicinesTakenTab,
                iconMargin: const EdgeInsets.only(bottom: 2),
              ),
            ],
          ),
        ),
        body: TabBarView(children: [_labBody(context), const MedicinesTakenView()]),
      ),
    );
  }

  Widget _labBody(BuildContext context) {
    return StreamBuilder<List<Person>>(
        stream: _people,
        builder: (context, peopleSnap) {
          final people = _people == null ? null : peopleSnap.data;
          if (_people != null && people == null) return const LoadingState();
          final filter = _effective(people);
          return StreamBuilder<List<MedicalDocument>>(
            stream: _documents,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                AppLogger.error('trends_load', snapshot.error!);
                return ErrorState(message: context.l10n.trendsLoadError);
              }
              final all = snapshot.data;
              if (all == null) return const LoadingState();
              final trends = _trendsFor(all, filter);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (people != null)
                    ActivePersonBar(
                      people: people,
                      selected: filter,
                      onSelected: selectPerson,
                      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 4, AppSpacing.screen, 8),
                    ),
                  Expanded(
                    child: trends.isEmpty
                        ? EmptyState(
                            icon: AppIcons.showChart,
                            title: context.l10n.trendsEmptyTitle,
                            message: context.l10n.trendsEmptyMessage,
                            action: PrimaryButton(
                              label: context.l10n.trendsAddRecord,
                              icon: AppIcons.add,
                              onPressed: () => startAddRecordFlow(context),
                            ),
                          )
                        // Built lazily: each card draws a chart.
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(
                                AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xxl),
                            itemCount: trends.length + 1,
                            itemBuilder: (context, i) => i == trends.length
                                ? const _Footnote()
                                : Padding(
                                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                                    child: _TrendCard(trend: trends[i]),
                                  ),
                          ),
                  ),
                  const SafeArea(
                    top: false,
                    child: MedicalDisclaimer(padding: EdgeInsets.fromLTRB(16, 4, 16, 8)),
                  ),
                ],
              );
            },
          );
        },
      );
  }
}

class _Footnote extends StatelessWidget {
  const _Footnote();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.trendsFootnote,
            style: style,
          ),
          const SizedBox(height: 8),
          Text(context.l10n.trendsDiscussWithDoctor,
              style: style?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text)),
        ],
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.trend});

  final LabTrend trend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final rangeText = trend.latestRangeText;
    final range = trend.latestRange;
    final l = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                trend.unit == null ? trend.name : '${trend.name} (${trend.unit})',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Text(l.trendsResultsCount(trend.points.length), style: muted),
            const SizedBox(height: 12),
            TrendChart(trend: trend),
            const SizedBox(height: 8),
            if (range != null)
              Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDDF1E4),
                        border: Border.all(color: AppColors.border),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l.trendsShadedRange(rangeText ?? ''), style: muted),
                  ),
                ],
              )
            else if (rangeText != null)
              Text(l.trendsLatestRange(rangeText), style: muted),
            const SizedBox(height: 8),
            const Divider(),
            for (final p in trend.points.reversed) _PointRow(point: p, unit: trend.unit),
          ],
        ),
      ),
    );
  }
}

class _PointRow extends StatelessWidget {
  const _PointRow({required this.point, required this.unit});

  final TrendPoint point;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final position = ReferenceRange.parse(point.referenceRange)?.positionOf(point.value);
    final value = unit == null ? point.valueText : '${point.valueText} $unit';
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Wrap(
          spacing: 12,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(formatLongDate(point.date, locale: context.l10n.localeName), style: theme.textTheme.bodyMedium),
            Text(value, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
            if (position != null && position != RangePosition.within) RangeBadge(position),
          ],
        ),
      ),
    );
  }
}
