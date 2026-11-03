import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../documents/presentation/widgets/lab_results_table.dart';
import '../domain/lab_values.dart';
import '../domain/test_summary.dart';
import 'test_result_widgets.dart';
import '../../../l10n/l10n.dart';

// Health -> Health Insights: the person's measurements as data (counts,
// latest values, changes, results outside their own report's range), not
// as documents. Whole reports are in Records. Nothing is interpreted:
// High / Low only from a plain number against the range printed on the
// same report, and changes are listed without "better" or "worse".

String _shortDate(BuildContext context, DateTime? d) =>
    d == null ? context.l10n.recDateUnknown : formatShortDate(d, locale: context.l10n.localeName);

/// A dashboard section title, with an optional one-line hint under it.
class InsightsSectionTitle extends StatelessWidget {
  const InsightsSectionTitle(this.title, {super.key, this.hint});

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, AppSpacing.lg, 4, AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: 2),
            Text(hint!, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ],
        ],
      ),
    );
  }
}

/// White card holding [children] separated by hairlines.
class InsightsCard extends StatelessWidget {
  const InsightsCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, c) in children.indexed) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, color: AppColors.hairline, indent: AppSpacing.lg),
            c,
          ],
        ],
      ),
    );
  }
}

/// Compact strip: lab reports, different tests, latest report date and
/// tests outside their own report's printed range. Two columns on a
/// phone, four on a wide screen.
class InsightsOverview extends StatelessWidget {
  const InsightsOverview({super.key, required this.overview});

  final TestResultsOverview overview;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final o = overview;
    final cells = [
      (key: 'ov-reports', value: '${o.reports}', label: l.trendsOvReports, alert: false),
      (key: 'ov-tests', value: '${o.tests}', label: l.trendsOvTests, alert: false),
      (
        key: 'ov-latest',
        value: o.latestDate == null ? '—' : formatShortDate(o.latestDate!, locale: l.localeName),
        label: l.trendsOvLatest,
        alert: false,
      ),
      (key: 'ov-outside', value: '${o.outsideRange}', label: l.trendsOvOutside, alert: o.outsideRange > 0),
    ];
    return Semantics(
      container: true,
      label: l.trendsOverviewSemantics,
      child: Card(
        key: const ValueKey('insightsOverview'),
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: LayoutBuilder(
            builder: (context, box) {
              const gap = AppSpacing.md;
              final columns = box.maxWidth >= 520 ? 4 : 2;
              final width = (box.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: AppSpacing.md,
                children: [
                  for (final c in cells)
                    SizedBox(
                      width: width,
                      child: _Stat(key: ValueKey(c.key), value: c.value, label: c.label, alert: c.alert),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({super.key, required this.value, required this.label, required this.alert});

  final String value;
  final String label;

  /// Coloured as well as counted; the label says what it is.
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: alert ? AppColors.coral : AppColors.navy,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(label, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

/// A short note in a light blue box (e.g. why there are no comparisons).
class InsightsNote extends StatelessWidget {
  const InsightsNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(AppTheme.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: Icon(AppIcons.info, size: 20, color: AppColors.primary)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.text))),
        ],
      ),
    );
  }
}

/// "Within range" (tick and words) or High / Low badge; nothing when the
/// value or its printed range is not a plain number.
class _RangeStatus extends StatelessWidget {
  const _RangeStatus(this.position);

  final RangePosition? position;

  @override
  Widget build(BuildContext context) {
    final p = position;
    if (p == null) return const SizedBox.shrink();
    if (p != RangePosition.within) return RangeBadge(p);
    return Row(
      key: const ValueKey('withinRange'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(AppIcons.check, size: 16, color: AppColors.success),
        const SizedBox(width: 2),
        Flexible(
          child: Text(
            context.l10n.labWithinRange,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.success, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// One test in "Latest results": name, its date, latest value and unit,
/// range status from its own report, and "N results" when there are two
/// or more. Tapping opens its history (a single result and its report
/// when there is only one).
class LatestResultRow extends StatelessWidget {
  const LatestResultRow({super.key, required this.summary, required this.onOpen, this.showWhich = false});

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
    final out = position == RangePosition.high || position == RangePosition.low;
    final which = showWhich ? whichTestText(l, summary) : null;
    final count = summary.results.length;
    final countText = count >= 2 ? l.trendsResultsCount(count) : null;
    final date = _shortDate(context, latest.date);
    final semantics = [
      summary.name,
      ?which,
      l.labSemResult(resultValueText(latest)),
      date,
      if (position == RangePosition.high) l.labSemHigh,
      if (position == RangePosition.low) l.labSemLow,
      if (position == RangePosition.within) l.labSemWithin,
      ?countText,
    ].join(', ');
    return Semantics(
      button: true,
      label: semantics,
      onTapHint: l.trendsOpenHistory,
      excludeSemantics: true,
      child: InkWell(
        onTap: onOpen,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.xs, AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(summary.name, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy)),
                      if (which != null) Text(which, style: muted),
                      Text(date, style: muted),
                      if (countText != null)
                        Text(
                          countText,
                          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        resultValueText(latest),
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: out ? AppColors.coral : AppColors.navy,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (position != null) ...[
                        const SizedBox(height: 2),
                        _RangeStatus(position),
                      ],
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

/// A test whose latest result is outside the range printed on its own
/// report: which way in words and an arrow, the value, the range as
/// printed and the date. Tapping opens the test's history.
class OutsideRangeRow extends StatelessWidget {
  const OutsideRangeRow({super.key, required this.summary, required this.onOpen});

  final TestSummary summary;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final latest = summary.latest;
    final high = latest.position == RangePosition.high;
    final direction = high ? l.trendsAboveRange : l.trendsBelowRange;
    final color = high ? AppColors.coral : AppColors.navy;
    final range = latest.result.referenceRange?.trim() ?? '';
    final rangeText = l.labRangeOnReport(range);
    final date = _shortDate(context, latest.date);
    return Semantics(
      button: true,
      label: [summary.name, l.labSemResult(resultValueText(latest)), direction, rangeText, date].join(', '),
      onTapHint: l.trendsOpenHistory,
      excludeSemantics: true,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.xs, AppSpacing.sm),
          child: Row(
            children: [
              Icon(high ? AppIcons.arrowUpward : AppIcons.arrowDownward, size: 20, color: color),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 2,
                      children: [
                        Text(summary.name, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy)),
                        Text(
                          resultValueText(latest),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: color,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Text(direction, style: theme.textTheme.bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w600)),
                    Text('$rangeText · $date', style: muted),
                  ],
                ),
              ),
              const Icon(AppIcons.chevronRight, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// A test with numeric results on two or more dates: name, a small line
/// of its values (oldest to newest) and the latest and previous values
/// with their dates. The heading opens the history; each value line opens
/// the report it came from. No judgement of the change is made.
class ChangeOverTimeTile extends StatelessWidget {
  const ChangeOverTimeTile({super.key, required this.summary, required this.onOpen});

  final TestSummary summary;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final points = summary.comparable;
    final latest = points.last;
    final previous = points.lastWhere((p) => p.date!.isBefore(latest.date!), orElse: () => points[points.length - 2]);
    final which = summary.specimen == null ? null : whichTestText(l, summary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: [summary.name, ?which, l.trendsResultsCount(summary.results.length)].join(', '),
          onTapHint: l.trendsOpenHistory,
          excludeSemantics: true,
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.xs, AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(summary.name, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy)),
                        if (which != null)
                          Text(which, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ExcludeSemantics(
                    child: Sparkline(
                      key: ValueKey('sparkline-${summary.key}'),
                      values: [for (final p in points) p.number!],
                    ),
                  ),
                  const Icon(AppIcons.chevronRight, color: AppColors.textSecondary),
                ],
              ),
            ),
          ),
        ),
        _SourceLine(
          key: ValueKey('change-latest-${summary.key}'),
          entry: latest,
          text: l.trendsLatestLine(resultValueText(latest), _shortDate(context, latest.date)),
          strong: true,
        ),
        _SourceLine(
          key: ValueKey('change-previous-${summary.key}'),
          entry: previous,
          text: l.trendsPreviousLine(resultValueText(previous), _shortDate(context, previous.date)),
        ),
        const SizedBox(height: AppSpacing.xs),
      ],
    );
  }
}

/// One value with its date; opens its source report with the row marked.
class _SourceLine extends StatelessWidget {
  const _SourceLine({super.key, required this.entry, required this.text, this.strong = false});

  final TestResultEntry entry;
  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: text,
      onTapHint: context.l10n.trendsOpenReport,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => openSourceReport(context, entry.document, highlightLabIndex: entry.index, page: entry.result.page),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 2, AppSpacing.xs, 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: strong ? AppColors.text : AppColors.textSecondary,
                      fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const Icon(AppIcons.chevronRight, size: 18, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small line of [values] (oldest first, two or more), the latest point
/// marked. No axes: the values are written next to it.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: 88, height: 32, child: CustomPaint(painter: SparklinePainter(values)));
}

class SparklinePainter extends CustomPainter {
  SparklinePainter(this.values);

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    const pad = 4.0;
    final lo = values.reduce((a, b) => a < b ? a : b);
    final hi = values.reduce((a, b) => a > b ? a : b);
    final span = hi - lo;
    Offset at(int i) {
      final x = pad + (size.width - 2 * pad) * i / (values.length - 1);
      final y = span == 0 ? size.height / 2 : pad + (size.height - 2 * pad) * (1 - (values[i] - lo) / span);
      return Offset(x, y);
    }

    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    final dot = Paint()..color = AppColors.primary;
    for (var i = 0; i < values.length - 1; i++) {
      canvas.drawCircle(at(i), 2.5, dot);
    }
    canvas.drawCircle(at(values.length - 1), 4, dot);
    canvas.drawCircle(at(values.length - 1), 2, Paint()..color = AppColors.card);
  }

  @override
  bool shouldRepaint(SparklinePainter old) => !_same(old.values, values);

  static bool _same(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
