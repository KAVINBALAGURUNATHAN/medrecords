import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/section_header.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../documents/presentation/widgets/lab_results_table.dart';
import '../../people/domain/person.dart';
import '../../records/domain/record_category.dart';
import '../../records/presentation/record_labels.dart' show dateKindLabel;
import '../domain/lab_values.dart';
import '../domain/test_groups.dart';
import '../domain/test_summary.dart';
import 'trend_chart.dart';
import '../../../l10n/l10n.dart';

/// Opens the source report of a result in Records (document details);
/// [highlightLabIndex] marks that result's row there and [page] (the page
/// it was read from, when known) is where "View original" opens.
Future<void> openSourceReport(BuildContext context, MedicalDocument summary, {int? highlightLabIndex, int? page}) async {
  // Summaries leave out the extracted text: open the full record, only
  // while it belongs to the person whose results are shown.
  await openOwnedDocument(
    context,
    summary.id,
    PersonFilter.forDocument(summary),
    highlightLabIndex: highlightLabIndex,
    page: page,
  );
}

/// "0.8 mg/dL": the value as written, with its unit.
String resultValueText(TestResultEntry r) {
  final value = r.result.value?.trim() ?? '';
  final unit = r.result.unit?.trim() ?? '';
  if (value.isEmpty) return '—';
  return unit.isEmpty ? value : '$value $unit';
}

String _date(BuildContext context, DateTime? d) =>
    d == null ? context.l10n.recDateUnknown : formatLongDate(d, locale: context.l10n.localeName);

/// "Specimen: Urine", or the unit, saying which of two tests with the same
/// name this is; null for a urine-free test without a unit.
String? _whichText(AppLocalizations l, TestSummary t) => t.specimen != null
    ? l.trendsSpecimen('${t.specimen![0].toUpperCase()}${t.specimen!.substring(1)}')
    : t.unit == null
        ? null
        : l.trendsUnit(t.unit!);

/// The value as written, coloured and badged High / Low only from a plain
/// number against a plain printed range ([rangePositionOf]).
class _ResultValue extends StatelessWidget {
  const _ResultValue({required this.entry, required this.style});

  final TestResultEntry entry;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final position = entry.position;
    final out = position == RangePosition.high || position == RangePosition.low;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          resultValueText(entry),
          style: style?.copyWith(
            fontWeight: FontWeight.w700,
            color: out ? AppColors.coral : AppColors.navy,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (out) RangeBadge(position!),
      ],
    );
  }
}

/// One test: name, latest value and unit, its report date ("Date not
/// known" without one), "Within range" / High / Low only when the latest
/// value and its own report's printed range are plain numbers
/// ([rangePositionOf]), and how many results there are. Tapping opens its
/// history. Nothing else is compared or interpreted here.
class TestSummaryCard extends StatelessWidget {
  const TestSummaryCard({super.key, required this.summary, required this.onOpen, this.showWhich = false});

  final TestSummary summary;
  final VoidCallback onOpen;

  /// Another test has the same name (other unit or specimen): say which.
  final bool showWhich;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final latest = summary.latest;
    final position = latest.position;
    final which = showWhich ? _whichText(l, summary) : null;
    final countText = l.trendsSeeAllResults(summary.results.length);
    final semantics = [
      summary.name,
      ?which,
      l.labSemResult(resultValueText(latest)),
      _date(context, latest.date),
      if (position == RangePosition.high) l.labSemHigh,
      if (position == RangePosition.low) l.labSemLow,
      if (position == RangePosition.within) l.labSemWithin,
      countText,
    ].join(', ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        label: semantics,
        excludeSemantics: true,
        child: InkWell(
          onTap: onOpen,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.sm, AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 2,
                          children: [
                            Text(summary.name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                            _ResultValue(entry: latest, style: theme.textTheme.titleMedium),
                          ],
                        ),
                        if (which != null) Text(which, style: muted),
                        const SizedBox(height: 2),
                        Text(_date(context, latest.date), style: muted),
                        if (position == RangePosition.within)
                          Row(
                            key: const ValueKey('withinRange'),
                            children: [
                              const Icon(AppIcons.check, size: 18, color: AppColors.textSecondary),
                              const SizedBox(width: 4),
                              Flexible(child: Text(l.labWithinRange, style: muted)),
                            ],
                          ),
                        const SizedBox(height: 4),
                        Text(
                          countText,
                          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const Icon(AppIcons.chevronRight, color: AppColors.textSecondary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One result in a test's history: report date ("Date not known" without
/// one), value and unit as written, the reference range exactly as printed
/// (or that none was printed), method, hospital, report and page. Tapping
/// opens the source report with this row marked.
class TestResultRow extends StatelessWidget {
  const TestResultRow({super.key, required this.entry});

  final TestResultEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final position = entry.position;
    final r = entry.result;
    final doc = entry.document;
    final range = r.referenceRange?.trim();
    // "No range printed" is never the same as within range.
    final rangeText = range == null || range.isEmpty ? l.trendsNoRangePrinted : l.labRangeOnReport(range);
    final method = r.method?.trim();
    final hospital = doc.hospital?.trim();
    final report = [
      l.trendsResultFromReport(doc.type.displayTitle(doc.title)),
      if (r.page != null) l.trendsPage(r.page!),
    ].join(' · ');
    final lines = [
      rangeText,
      if (method != null && method.isNotEmpty) l.trendsMethod(method),
      if (hospital != null && hospital.isNotEmpty) l.trendsResultHospital(hospital),
      report,
    ];
    final date = _date(context, entry.date);
    final semantics = [
      date,
      l.labSemResult(resultValueText(entry)),
      if (position == RangePosition.high) l.labSemHigh,
      if (position == RangePosition.low) l.labSemLow,
      ...lines,
    ].join(', ');
    return Semantics(
      button: true,
      label: semantics,
      onTapHint: l.trendsOpenReport,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => openSourceReport(context, doc, highlightLabIndex: entry.index, page: r.page),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 2,
                        children: [
                          Text(date, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                          _ResultValue(entry: entry, style: theme.textTheme.bodyLarge),
                        ],
                      ),
                      for (final line in lines) Text(line, style: muted),
                    ],
                  ),
                ),
                const Icon(AppIcons.chevronRight, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A test's history: name, latest result, the chart (numeric results in
/// this one unit on two or more dates), every result newest first (undated
/// last, labelled), and the same test in other units, listed apart.
class TestHistoryList extends StatelessWidget {
  const TestHistoryList({
    super.key,
    required this.summary,
    this.group,
    this.otherUnits = const [],
    this.onOpenOther,
  });

  final TestSummary summary;

  /// The test's group in Health (said to be added by the app).
  final TestGroup? group;

  /// The same test written in other units ([TestResultsView.otherUnitsOf]).
  final List<TestSummary> otherUnits;
  final ValueChanged<TestSummary>? onOpenOther;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final s = summary;
    final latest = s.latest;
    final trend = s.trend;
    final range = trend?.latestRange;
    final rangeText = trend?.latestRangeText;
    final which = otherUnits.isEmpty && s.specimen == null ? null : _whichText(l, s);
    final g = group ?? s.group;
    final basis = groupBasisOf(latest.result.testName, g);
    final groupText = basis == null
        ? null
        : switch (basis) {
            GroupBasis.testName => l.trendsGroupByTestName(testGroupName(l, g)),
            GroupBasis.reportPanel => l.trendsGroupByPanel(testGroupName(l, g)),
            GroupBasis.sharedTest => l.trendsGroupShared(testGroupName(l, g)),
          };
    final latestDate = latest.date == null
        ? l.recDateUnknown
        : l.trendsResultDate(dateKindLabel(relevantDateOfDocument(latest.document).kind, l), _date(context, latest.date));
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.md, AppSpacing.screen, AppSpacing.xxl),
      children: [
        Semantics(
          header: true,
          child: Text(s.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
        ),
        if (which != null) Text(which, style: muted),
        const SizedBox(height: AppSpacing.md),
        MergeSemantics(
          child: Column(
            key: const ValueKey('latestResult'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.trendsLatestResult, style: AppTheme.fieldLabel),
              _ResultValue(entry: latest, style: theme.textTheme.titleLarge),
              Text(latestDate, style: muted),
            ],
          ),
        ),
        if (groupText != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(groupText, style: theme.textTheme.bodyMedium),
          Text(l.trendsGroupInferredNote, style: muted),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (trend != null) ...[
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
                Expanded(child: Text(l.trendsShadedRange(rangeText ?? ''), style: muted)),
              ],
            )
          else if (rangeText != null)
            Text(l.trendsLatestRange(rangeText), style: muted),
        ] else
          Text(l.trendsChartNeedsTwoDates, style: muted),
        if (s.undated.isNotEmpty) Text(l.trendsDateUnknownHint, style: muted),
        const SizedBox(height: AppSpacing.lg),
        SectionHeader(l.trendsAllResultsOfTest),
        for (final (i, r) in s.results.indexed) ...[
          if (i > 0) const Divider(height: 1),
          TestResultRow(key: ValueKey('result-${r.document.id}-${r.index}'), entry: r),
        ],
        if (otherUnits.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(l.trendsOtherUnitsTitle),
          Text(l.trendsOtherUnitsHint, style: muted),
          const SizedBox(height: 4),
          for (final t in otherUnits)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: TestSummaryCard(
                key: ValueKey('otherUnit-${t.key}'),
                summary: t,
                showWhich: true,
                onOpen: () => onOpenOther?.call(t),
              ),
            ),
        ],
        const TrendsFootnote(),
      ],
    );
  }
}

class TrendsFootnote extends StatelessWidget {
  const TrendsFootnote({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.trendsFootnote, style: style),
          const SizedBox(height: 8),
          Text(context.l10n.trendsDiscussWithDoctor, style: style?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text)),
        ],
      ),
    );
  }
}

/// A body-area group's name as shown (and searched).
String testGroupName(AppLocalizations l, TestGroup g) => switch (g) {
      TestGroup.kidney => l.trendsGroupKidney,
      TestGroup.liver => l.trendsGroupLiver,
      TestGroup.bloodCount => l.trendsGroupBloodCount,
      TestGroup.electrolytes => l.trendsGroupElectrolytes,
      TestGroup.thyroid => l.trendsGroupThyroid,
      TestGroup.cholesterol => l.trendsGroupCholesterol,
      TestGroup.sugar => l.trendsGroupSugar,
      // Not shown as groups of their own ([shownTestGroup]).
      TestGroup.urine || TestGroup.vitaminsMinerals || TestGroup.bloodChemistry || TestGroup.other =>
        l.trendsGroupOther,
    };

/// A collapsible body-area group: header with its name and number of
/// tests, then its test cards when open. The open / close animation is
/// skipped with reduced motion.
class TestGroupView extends StatelessWidget {
  const TestGroupView({
    super.key,
    required this.section,
    required this.expanded,
    required this.onToggle,
    required this.cardBuilder,
  });

  final TestGroupSection section;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget Function(BuildContext context, TestSummary test) cardBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final name = testGroupName(l, section.group);
    final count = l.trendsGroupTestCount(section.tests.length);
    final reduced = AppMotion.reduced(context);
    final body = !expanded
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final t in section.tests)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: cardBuilder(context, t),
                  ),
              ],
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          header: true,
          expanded: expanded,
          label: [name, count].join(', '),
          excludeSemantics: true,
          child: InkWell(
            key: ValueKey('group-${section.group.name}'),
            onTap: onToggle,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, AppSpacing.sm, 4, AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                          Text(count, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    Icon(expanded ? AppIcons.expandLess : AppIcons.expandMore, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Reduced motion: no size animation, the cards appear at once.
        if (reduced)
          body
        else
          AnimatedSize(
            duration: AppMotion.small,
            curve: AppMotion.enter,
            alignment: Alignment.topCenter,
            child: body,
          ),
      ],
    );
  }
}
