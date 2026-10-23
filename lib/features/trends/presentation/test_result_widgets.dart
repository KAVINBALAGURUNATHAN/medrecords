import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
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
/// [highlightLabIndex] marks that result's row there.
Future<void> openSourceReport(BuildContext context, MedicalDocument summary, {int? highlightLabIndex}) async {
  // Summaries leave out the extracted text: open the full record, only
  // while it belongs to the person whose results are shown.
  await openOwnedDocument(context, summary.id, PersonFilter.forDocument(summary), highlightLabIndex: highlightLabIndex);
}

/// Shows ONE result ([LabResultSheet]); "View full report" opens its
/// source report with the row marked. Read only: nothing is saved.
Future<void> showLabResultSheet(BuildContext context, TestResultEntry entry, {TestGroup? group}) =>
    showModalBottomSheet<void>(
      sheetAnimationStyle: AppMotion.sheetStyle,
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => LabResultSheet(
        entry: entry,
        group: group,
        onViewReport: () {
          Navigator.of(sheet).pop();
          if (context.mounted) openSourceReport(context, entry.document, highlightLabIndex: entry.index);
        },
      ),
    );

/// One measurement only: test, value and unit as written, High / Low
/// from the printed range, the range, date and its kind, specimen,
/// method, page, hospital, source report and the group the app put it
/// in (labelled as inferred, never as printed).
class LabResultSheet extends StatelessWidget {
  const LabResultSheet({super.key, required this.entry, this.group, required this.onViewReport});

  final TestResultEntry entry;

  /// The test's group in Health, or null when not known.
  final TestGroup? group;
  final VoidCallback onViewReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final muted = theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary);
    final r = entry.result;
    final doc = entry.document;
    final position = entry.position;
    final out = position == RangePosition.high || position == RangePosition.low;
    final range = r.referenceRange?.trim();
    final kind = relevantDateOfDocument(doc).kind;
    final date = entry.date == null ? l.recDateUnknown : l.trendsResultDate(dateKindLabel(kind, l), _date(context, entry.date));
    final specimen = specimenOf(r.testName);
    final method = r.method?.trim();
    final hospital = doc.hospital?.trim();
    final g = group;
    final basis = g == null ? null : groupBasisOf(r.testName, g);
    final groupText = g == null || basis == null
        ? null
        : switch (basis) {
            GroupBasis.testName => l.trendsGroupByTestName(testGroupName(l, g)),
            GroupBasis.reportPanel => l.trendsGroupByPanel(testGroupName(l, g)),
            GroupBasis.sharedTest => l.trendsGroupShared(testGroupName(l, g)),
          };
    final lines = <String>[
      if (range != null && range.isNotEmpty) l.labRangeOnReport(range),
      date,
      if (specimen != null) l.trendsSpecimen('${specimen[0].toUpperCase()}${specimen.substring(1)}'),
      if (method != null && method.isNotEmpty) l.trendsMethod(method),
      if (r.page != null) l.trendsPage(r.page!),
      if (hospital != null && hospital.isNotEmpty) l.trendsResultHospital(hospital),
      l.trendsResultFromReport(doc.type.displayTitle(doc.title)),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
        child: Column(
          key: const ValueKey('labResultSheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(displayTestName(r.testName), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  resultValueText(entry),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: out ? AppColors.coral : AppColors.navy,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (out) RangeBadge(position!),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final line in lines)
              Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(line, style: muted)),
            if (groupText != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(groupText, style: theme.textTheme.bodyLarge),
              Text(l.trendsGroupInferredNote, style: muted),
            ],
            const SizedBox(height: AppSpacing.lg),
            SecondaryButton(label: l.trendsViewFullReport, icon: AppIcons.description, onPressed: onViewReport),
          ],
        ),
      ),
    );
  }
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
/// it is from. Tapping shows only this result ([showLabResultSheet]).
class TestResultRow extends StatelessWidget {
  const TestResultRow({super.key, required this.entry, this.showName = false, this.group});

  final TestResultEntry entry;

  /// The test's group in Health (shown in the sheet as inferred).
  final TestGroup? group;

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
      onTapHint: l.trendsOpenResult,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => showLabResultSheet(context, entry, group: group),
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
  const UndatedResultsCard({
    super.key,
    required this.results,
    required this.open,
    required this.onToggle,
    this.groupOf = const {},
  });

  final List<TestResultEntry> results;

  /// Group of each test ([TestResultsView.groupOf]).
  final Map<String, TestGroup> groupOf;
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
                    TestResultRow(entry: r, showName: true, group: groupOf[r.key]),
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
  const TestHistoryList({super.key, required this.summary, required this.undated, this.title, this.group});

  final TestSummary? summary;

  /// The test's group in Health (shown in each result's sheet as inferred).
  final TestGroup? group;
  final List<TestResultEntry> undated;

  /// The test's name, shown in full (wrapped) above its results.
  final String? title;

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
        if (title != null) ...[
          Semantics(
            header: true,
            child: Text(title!, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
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
            TestResultRow(entry: r, group: group ?? s.group),
          ],
        ],
        if (undated.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(l.trendsUndatedCount(undated.length)),
          Text(l.trendsDateUnknownHint, style: muted),
          for (final (i, r) in undated.indexed) ...[
            if (i > 0) const Divider(height: 1),
            TestResultRow(entry: r, group: group ?? s?.group),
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

/// A body-area group's name as shown (and searched).
String testGroupName(AppLocalizations l, TestGroup g) => switch (g) {
      TestGroup.bloodCount => l.trendsGroupBloodCount,
      TestGroup.sugar => l.trendsGroupSugar,
      TestGroup.kidney => l.trendsGroupKidney,
      TestGroup.liver => l.trendsGroupLiver,
      TestGroup.thyroid => l.trendsGroupThyroid,
      TestGroup.cholesterol => l.trendsGroupCholesterol,
      TestGroup.urine => l.trendsGroupUrine,
      TestGroup.vitaminsMinerals => l.trendsGroupVitaminsMinerals,
      TestGroup.bloodChemistry => l.trendsGroupBloodChemistry,
      TestGroup.other => l.trendsGroupOther,
    };

/// "Outside the report's range": one compact row per test whose latest
/// result is High or Low against its printed range. A shortcut to the
/// test's details; the tests stay in their groups as well.
class OutOfRangeSection extends StatelessWidget {
  const OutOfRangeSection({super.key, required this.tests, required this.onOpen});

  final List<TestSummary> tests;
  final ValueChanged<TestSummary> onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.sm, AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(l.trendsOutOfRangeTitle, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            ),
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Text(l.trendsOutOfRangeHint, style: muted),
            ),
            const SizedBox(height: 4),
            for (final (i, t) in tests.indexed) ...[
              if (i > 0) const Divider(height: 1),
              _OutOfRangeRow(key: ValueKey('outOfRange-${t.key}'), summary: t, onOpen: () => onOpen(t)),
            ],
          ],
        ),
      ),
    );
  }
}

class _OutOfRangeRow extends StatelessWidget {
  const _OutOfRangeRow({super.key, required this.summary, required this.onOpen});

  final TestSummary summary;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final latest = summary.latest;
    final position = summary.latestOutOfRange!;
    final date = _date(context, latest.date);
    final semantics = [
      summary.name,
      l.labSemResult(resultValueText(latest)),
      position == RangePosition.high ? l.labSemHigh : l.labSemLow,
      date,
    ].join(', ');
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: InkWell(
        onTap: onOpen,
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
                          Text(summary.name, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                resultValueText(latest),
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.coral,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                              RangeBadge(position),
                            ],
                          ),
                        ],
                      ),
                      Text(date, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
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
          label: [name, count, if (section.group == TestGroup.bloodChemistry) l.trendsGroupBloodChemistryHint].join(', '),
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
                          if (section.group == TestGroup.bloodChemistry)
                            SizedBox(
                              width: double.infinity,
                              child: Text(l.trendsGroupBloodChemistryHint,
                                  style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                            ),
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
