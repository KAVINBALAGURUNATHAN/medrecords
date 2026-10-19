import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/medical_disclaimer.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/add_record_flow.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../documents/presentation/widgets/lab_results_table.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../../records/domain/hospital.dart';
import '../../records/presentation/record_labels.dart';
import '../domain/lab_result_list.dart';
import '../domain/lab_trends.dart';
import '../domain/lab_values.dart';
import 'medicines_taken_view.dart';
import 'trend_chart.dart';
import '../../../l10n/l10n.dart';

/// Health -> Test results: every lab result of one person, grouped by the
/// report's date (newest first, "Date not known" last), each report linked
/// to its record. Tests with numeric results on two or more dates also get
/// a chart in a compact "Changes over time" section above the list.
/// Values are shown as written, never interpreted.
class TrendsScreen extends StatefulWidget {
  const TrendsScreen({super.key, this.initialPerson});

  /// Whose results to show first (null: the app-wide active person).
  /// "Everyone" picks the first person (or Unassigned): results of
  /// different people are never mixed.
  final PersonFilter? initialPerson;

  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}

/// Results and trends of one person, worked out once per data change.
class _LabView {
  const _LabView(this.groups, this.trends);

  final List<LabResultDateGroup> groups;
  final List<LabTrend> trends;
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
  Stream<List<Hospital>>? _hospitals;

  /// Trend charts the user opened (by [_trendKey]).
  final _openTrends = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _documents ??= scope.documents.watchSummaries();
    _people ??= scope.people?.watchAll();
    _hospitals ??= scope.hospitals?.watchAll();
  }

  // View of the last (documents, person) pair: rebuilds without new data
  // (e.g. a person chip tap that selects the same person) reuse it.
  List<MedicalDocument>? _viewDocs;
  PersonFilter? _viewFilter;
  _LabView _view = const _LabView([], []);

  _LabView _viewFor(List<MedicalDocument> all, PersonFilter filter) {
    if (!identical(all, _viewDocs) || filter != _viewFilter) {
      _viewDocs = all;
      _viewFilter = filter;
      final mine = all.where(filter.matches).toList();
      _view = _LabView(groupLabResultsByDate(mine), buildLabTrends(mine));
    }
    return _view;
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
          return StreamBuilder<List<Hospital>>(
            stream: _hospitals,
            builder: (context, hospitalSnap) {
              // Until hospitals load, the name printed on the report is used.
              final hospitals = {for (final h in hospitalSnap.data ?? const <Hospital>[]) h.id: h};
              return StreamBuilder<List<MedicalDocument>>(
                stream: _documents,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    AppLogger.error('trends_load', snapshot.error!);
                    return ErrorState(message: context.l10n.trendsLoadError);
                  }
                  final all = snapshot.data;
                  if (all == null) return const LoadingState();
                  final view = _viewFor(all, filter);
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
                        child: view.groups.isEmpty
                            ? EmptyState(
                                icon: AppIcons.science,
                                title: context.l10n.trendsEmptyTitle,
                                message: context.l10n.trendsEmptyMessage,
                                action: PrimaryButton(
                                  label: context.l10n.trendsAddRecord,
                                  icon: AppIcons.add,
                                  onPressed: () => startAddRecordFlow(context),
                                ),
                              )
                            : _resultsList(context, view, hospitals),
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
        },
      );
  }

  Widget _resultsList(BuildContext context, _LabView view, Map<int, Hospital> hospitals) {
    final l = context.l10n;
    // One builder per list item, built lazily: open trend cards draw a chart.
    final items = <WidgetBuilder>[
      if (view.trends.isNotEmpty) ...[
        (_) => SectionHeader(l.trendsChartsHeading),
        for (final t in view.trends)
          (_) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _TrendCard(
                  key: ValueKey('trend-${_trendKey(t)}'),
                  trend: t,
                  open: _openTrends.contains(_trendKey(t)),
                  onToggle: () => setState(() {
                    final k = _trendKey(t);
                    if (!_openTrends.remove(k)) _openTrends.add(k);
                  }),
                ),
              ),
        (_) => const SizedBox(height: AppSpacing.lg),
      ],
      (_) => SectionHeader(l.trendsAllResultsHeading),
      for (final g in view.groups) ...[
        (_) => _DateHeader(date: g.date),
        for (final r in g.reports)
          (_) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _ReportResultsCard(
                  key: ValueKey('labReport-${r.document.id}'),
                  report: r,
                  date: g.date,
                  hospital: _hospitalOf(r.document, hospitals),
                ),
              ),
      ],
      (_) => const _Footnote(),
    ];
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xxl),
      itemCount: items.length,
      itemBuilder: (context, i) => items[i](context),
    );
  }
}

String _trendKey(LabTrend t) => '${normalizeTestName(t.name)}|${(t.unit ?? '').toLowerCase()}';

/// The hospital the record is filed under, else the name printed on it.
String? _hospitalOf(MedicalDocument d, Map<int, Hospital> hospitals) {
  final h = d.hospitalId == null ? null : hospitals[d.hospitalId];
  if (h != null) return hospitalDisplayName(h);
  final printed = d.hospital?.trim();
  return printed == null || printed.isEmpty ? null : printed;
}

String _dateText(BuildContext context, DateTime? date) =>
    date == null ? context.l10n.recDateUnknown : formatLongDate(date, locale: context.l10n.localeName);

Future<void> _openReport(BuildContext context, MedicalDocument summary) async {
  // Summaries leave out the extracted text: open the full record.
  final doc = await AppScope.of(context).documents.findById(summary.id);
  if (doc == null || !context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DocumentDetailsScreen(document: doc)));
}

class _DateHeader extends StatelessWidget {
  const _DateHeader({required this.date});

  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              _dateText(context, date),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
            ),
          ),
          if (date == null)
            Text(
              context.l10n.trendsDateUnknownHint,
              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}

/// One report's results; tapping anywhere opens the report.
class _ReportResultsCard extends StatelessWidget {
  const _ReportResultsCard({super.key, required this.report, required this.date, required this.hospital});

  final LabReportResults report;
  final DateTime? date;
  final String? hospital;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final doc = report.document;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        onTapHint: context.l10n.trendsOpenReport,
        child: InkWell(
          onTap: () => _openReport(context, doc),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.sm, AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doc.type.displayTitle(doc.title),
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            if (hospital != null) Text(hospital!, style: muted),
                          ],
                        ),
                      ),
                      const ExcludeSemantics(child: Icon(AppIcons.chevronRight, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                const Divider(),
                for (final (i, item) in report.results.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _ResultRow(item: item, date: date),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.item, required this.date});

  final LabResultItem item;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final r = item.result;
    final name = displayTestName(r.testName);
    final value = r.value?.trim() ?? '';
    final unit = r.unit?.trim() ?? '';
    final valueText = [if (value.isNotEmpty) value, if (unit.isNotEmpty && value.isNotEmpty) unit].join(' ');
    final range = r.referenceRange?.trim() ?? '';
    // The unit is added unless the range already prints it.
    final rangeText = range.isEmpty
        ? null
        : (unit.isEmpty || range.toLowerCase().contains(unit.toLowerCase()) ? range : '$range $unit');
    final position = item.position;
    final out = position == RangePosition.high || position == RangePosition.low;
    final printedNote = item.timesPrinted > 1 ? l.trendsPrintedTimes(item.timesPrinted) : null;
    final semantics = [
      name,
      if (valueText.isNotEmpty) l.labSemResult(valueText) else l.labSemNoResult,
      _dateText(context, date),
      if (rangeText != null) l.labSemRange(rangeText),
      if (position == RangePosition.high) l.labSemHigh,
      if (position == RangePosition.low) l.labSemLow,
      ?printedNote,
    ].join(', ');
    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.sm, right: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 2,
              children: [
                Text(name, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                Text(
                  valueText.isEmpty ? '—' : valueText,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: out ? AppColors.coral : AppColors.navy,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            if (rangeText != null || out) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (rangeText != null)
                    Text(l.labRangeOnReport(rangeText),
                        style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                  if (out) RangeBadge(position!),
                ],
              ),
            ],
            if (printedNote != null) ...[
              const SizedBox(height: 2),
              Text(printedNote, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            ],
          ],
        ),
      ),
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

/// A test with numeric results on two or more dates: name and count, and
/// on tap the chart with each value as written.
class _TrendCard extends StatelessWidget {
  const _TrendCard({super.key, required this.trend, required this.open, required this.onToggle});

  final LabTrend trend;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final rangeText = trend.latestRangeText;
    final range = trend.latestRange;
    final l = context.l10n;
    final title = trend.unit == null ? trend.name : '${trend.name} (${trend.unit})';
    final toggleLabel = open ? l.trendsHideChart : l.trendsShowChart;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.md, AppSpacing.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                            Text(l.trendsResultsCount(trend.points.length), style: muted),
                            Text(
                              toggleLabel,
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      ExcludeSemantics(
                        child: Icon(open ? AppIcons.expandLess : AppIcons.expandMore, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
        ],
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
