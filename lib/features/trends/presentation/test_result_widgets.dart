import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/section_header.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../documents/presentation/widgets/lab_results_table.dart';
import '../domain/lab_values.dart';
import '../domain/test_summary.dart';
import 'trend_chart.dart';
import '../../../l10n/l10n.dart';

/// Opens the source report of a result in Records (document details).
Future<void> openSourceReport(BuildContext context, MedicalDocument summary) async {
  // Summaries leave out the extracted text: open the full record.
  final doc = await AppScope.of(context).documents.findById(summary.id);
  if (doc == null || !context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DocumentDetailsScreen(document: doc)));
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

String? _directionText(AppLocalizations l, TestDirection? d) => switch (d) {
      TestDirection.up => l.trendsHigherThanPrevious,
      TestDirection.down => l.trendsLowerThanPrevious,
      TestDirection.same => l.trendsSameAsPrevious,
      null => null,
    };

IconData _directionIcon(TestDirection d) => switch (d) {
      TestDirection.up => AppIcons.arrowUpward,
      TestDirection.down => AppIcons.arrowDownward,
      TestDirection.same => AppIcons.remove,
    };

/// One test: latest value and date, previous value and date, direction
/// and High / Low from the printed range. Tapping opens its history.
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
    final previous = summary.previous;
    final position = latest.position;
    final out = position == RangePosition.high || position == RangePosition.low;
    final direction = summary.direction;
    final directionText = _directionText(l, direction);
    final which = !showWhich
        ? null
        : summary.specimen != null
            ? l.trendsSpecimen('${summary.specimen![0].toUpperCase()}${summary.specimen!.substring(1)}')
            : summary.unit;
    final previousText = previous == null ? null : l.trendsPreviousValue(resultValueText(previous), _date(context, previous.date));
    final countText = l.trendsSeeAllResults(summary.results.length);
    final semantics = [
      summary.name,
      ?which,
      l.labSemResult(resultValueText(latest)),
      _date(context, latest.date),
      if (position == RangePosition.high) l.labSemHigh,
      if (position == RangePosition.low) l.labSemLow,
      ?previousText,
      ?directionText,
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
                            Text(
                              resultValueText(latest),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: out ? AppColors.coral : AppColors.navy,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        if (which != null) Text(which, style: muted),
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(_date(context, latest.date), style: muted),
                            if (out) RangeBadge(position!),
                          ],
                        ),
                        if (previousText != null) ...[
                          const SizedBox(height: 4),
                          Text(previousText, style: muted),
                        ],
                        if (direction != null) ...[
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(_directionIcon(direction), size: 18, color: AppColors.text),
                              const SizedBox(width: 4),
                              Expanded(child: Text(directionText!, style: theme.textTheme.bodyMedium)),
                            ],
                          ),
                        ],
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

/// One result row: date (or test name), value, High / Low and the report
/// it is from. Tapping opens that report.
class TestResultRow extends StatelessWidget {
  const TestResultRow({super.key, required this.entry, this.showName = false});

  final TestResultEntry entry;

  /// Lead with the test name instead of the date (undated list).
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final position = entry.position;
    final out = position == RangePosition.high || position == RangePosition.low;
    final doc = entry.document;
    final report = doc.type.displayTitle(doc.title);
    final lead = showName ? displayTestName(entry.result.testName) : _date(context, entry.date);
    final range = entry.result.referenceRange?.trim();
    final rangeText = range == null || range.isEmpty ? null : l.labRangeOnReport(range);
    final semantics = [
      lead,
      l.labSemResult(resultValueText(entry)),
      if (position == RangePosition.high) l.labSemHigh,
      if (position == RangePosition.low) l.labSemLow,
      ?rangeText,
      report,
    ].join(', ');
    return Semantics(
      button: true,
      label: semantics,
      onTapHint: l.trendsOpenReport,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => openSourceReport(context, doc),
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
                          Text(lead, style: theme.textTheme.bodyLarge),
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                resultValueText(entry),
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: out ? AppColors.coral : AppColors.navy,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                              if (out) RangeBadge(position!),
                            ],
                          ),
                        ],
                      ),
                      if (rangeText != null) Text(rangeText, style: muted),
                      Text(report, style: muted),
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

/// "N results without a date": opens to list them, each opening its report.
class UndatedResultsCard extends StatelessWidget {
  const UndatedResultsCard({super.key, required this.results, required this.open, required this.onToggle});

  final List<TestResultEntry> results;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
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
                            Text(
                              l.trendsUndatedCount(results.length),
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            Text(l.trendsDateUnknownHint,
                                style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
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
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.sm, AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, r) in results.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    TestResultRow(entry: r, showName: true),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A test's chart (when there is one) and every result, each opening its
/// report.
class TestHistoryList extends StatelessWidget {
  const TestHistoryList({super.key, required this.summary, required this.undated});

  final TestSummary? summary;
  final List<TestResultEntry> undated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final s = summary;
    final trend = s?.trend;
    final range = trend?.latestRange;
    final rangeText = trend?.latestRangeText;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.md, AppSpacing.screen, AppSpacing.xxl),
      children: [
        if (s != null) ...[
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
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(l.trendsAllResultsOfTest),
          for (final (i, r) in s.results.indexed) ...[
            if (i > 0) const Divider(height: 1),
            TestResultRow(entry: r),
          ],
        ],
        if (undated.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(l.trendsUndatedCount(undated.length)),
          Text(l.trendsDateUnknownHint, style: muted),
          for (final (i, r) in undated.indexed) ...[
            if (i > 0) const Divider(height: 1),
            TestResultRow(entry: r),
          ],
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
