import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../../trends/domain/lab_values.dart';
import '../../../translate/presentation/translation_widgets.dart';
import '../../domain/medical_details.dart';

/// "High" / "Low" against the printed range. Text and an arrow, not only
/// colour.
class RangeBadge extends StatelessWidget {
  const RangeBadge(this.position, {super.key});

  final RangePosition position;

  static const _highBackground = AppColors.coralSoft;

  @override
  Widget build(BuildContext context) {
    if (position == RangePosition.within) return const SizedBox.shrink();
    final high = position == RangePosition.high;
    final fg = high ? AppColors.coral : AppColors.navy;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: high ? _highBackground : AppColors.lightBlue,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(high ? AppIcons.arrowUpward : AppIcons.arrowDownward, size: 14, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              high ? context.l10n.docHigh : context.l10n.docLow,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

String _semanticsFor(AppLocalizations l, LabResult r, RangePosition? position, String? note, String? tamilName) => [
  r.testName,
  ?tamilName,
  if (r.valueWithUnit.isNotEmpty) l.labSemResult(r.valueWithUnit) else l.labSemNoResult,
  if (_has(r.referenceRange)) l.labSemRange(r.referenceRange!),
  if (position == RangePosition.high) l.labSemHigh,
  if (position == RangePosition.low) l.labSemLow,
  if (position == RangePosition.within) l.labSemWithin,
  if (_has(r.flag)) l.labSemFlag(r.flag!),
  if (_has(r.method)) l.labSemMethod(r.method!),
  ?note,
].join(', ');

bool _has(String? s) => s != null && s.trim().isNotEmpty;

/// A document's lab results, as printed. High / Low appear only when the
/// result and the reference range are both plain numbers; otherwise
/// nothing is flagged. Wide layouts get columns; narrow screens and large
/// text get one stacked block per test, so nothing is ever squeezed.
class LabResultsTable extends StatelessWidget {
  const LabResultsTable({super.key, required this.results, this.highlightIndex, this.onOpenHistory});

  final List<LabResult> results;

  /// Opens the history of the test of the row at this position in
  /// [results] (Health -> Health Insights); null: no history link (rows not
  /// in Test results, such as values left unresolved).
  final ValueChanged<int>? onOpenHistory;

  /// Position in [results] of a row to mark and scroll to (one result
  /// opened from Health), or null.
  final int? highlightIndex;

  static const _wideBreakpoint = 560.0;

  @override
  Widget build(BuildContext context) {
    final display = labRowsForDisplay(results);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth / scale >= _wideBreakpoint;
        final rows = <Widget>[
          if (wide) const _HeaderRow(),
          for (final d in display)
            _Highlight(
              key: d.index == highlightIndex ? const ValueKey('labRowHighlight') : null,
              on: d.index == highlightIndex,
              child: _withHistoryLink(
                context,
                d,
                MergeSemantics(
                  child: Semantics(
                    label: _semanticsFor(
                      context.l10n,
                      d.result,
                      rangePositionOf(d.result),
                      d.note,
                      tamilEntryFor(context, d.result.testName)?.tamil,
                    ),
                    excludeSemantics: true,
                    child: wide
                        ? _WideRow(result: d.result, index: d.index, note: d.note)
                        : _StackedRow(result: d.result, index: d.index, note: d.note),
                  ),
                ),
              ),
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, row) in rows.indexed) ...[if (i > 0) const Divider(), row],
          ],
        );
      },
    );
  }

  /// [row] with a "View history" link under it, when [onOpenHistory] is set.
  Widget _withHistoryLink(BuildContext context, LabRowDisplay d, Widget row) {
    final open = onOpenHistory;
    if (open == null) return row;
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(
            button: true,
            label: l.detTestHistorySem(displayTestName(d.result.testName)),
            excludeSemantics: true,
            child: TextButton.icon(
              key: ValueKey('testHistory-${d.index}'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48), padding: const EdgeInsets.symmetric(horizontal: 4)),
              icon: const Icon(AppIcons.showChart, size: 20),
              label: Text(l.detTestHistory),
              onPressed: () => open(d.index),
            ),
          ),
        ),
      ],
    );
  }
}

/// A tinted row, scrolled into view once when it is first shown.
class _Highlight extends StatefulWidget {
  const _Highlight({super.key, required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  State<_Highlight> createState() => _HighlightState();
}

class _HighlightState extends State<_Highlight> {
  @override
  void initState() {
    super.initState();
    if (!widget.on) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(context, alignment: 0.3, duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.small);
    });
  }

  @override
  Widget build(BuildContext context) => !widget.on
      ? widget.child
      : DecoratedBox(
          decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(8)),
          child: widget.child,
        );
}

const _flex = [4, 2, 2, 3, 3];

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w700);
    final l10n = context.l10n;
    final labels = [l10n.labColTest, l10n.labColResult, l10n.labColUnit, l10n.labColRange, l10n.labColMethod];
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            for (final (i, l) in labels.indexed)
              Expanded(
                flex: _flex[i],
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(l, style: style),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NameCell extends StatelessWidget {
  const _NameCell({required this.result, required this.note});

  final LabResult result;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final readable = displayTestName(result.testName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(readable, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
        TamilTestName(printedName: result.testName),
        // The exact printed name, for checking against the original.
        if (readable != result.testName.trim())
          Text(
            context.l10n.labOnReport(result.testName.trim()),
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        if (note != null)
          Text(
            note!,
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }
}

class _ValueCell extends StatelessWidget {
  const _ValueCell({required this.result, required this.text});

  final LabResult result;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final position = rangePositionOf(result);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text.isEmpty ? '—' : text, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
        if (position != null && position != RangePosition.within) ...[const SizedBox(height: 4), RangeBadge(position)],
        if (_has(result.flag))
          Text(
            context.l10n.labFlagOnReport(result.flag!.trim()),
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }
}

class _WideRow extends StatelessWidget {
  const _WideRow({required this.result, required this.index, required this.note});

  final LabResult result;
  final int index;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyLarge;
    Widget cell(int i, Widget child) => Expanded(
      flex: _flex[i],
      child: Padding(padding: const EdgeInsets.only(right: 8), child: child),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          cell(0, _NameCell(result: result, note: note)),
          cell(1, _ValueCell(result: result, text: result.value?.trim() ?? '')),
          cell(2, Text(result.unit?.trim() ?? '', style: body)),
          cell(3, Text(result.referenceRange?.trim() ?? '', style: body)),
          cell(4, Text(result.method?.trim() ?? '', style: body?.copyWith(color: AppColors.textSecondary))),
        ],
      ),
    );
  }
}

/// One test on a phone: name and result on the first line, the printed
/// range and High / Low on the second. The checking details (exact
/// printed name, method, where the result sits in the range) open on tap.
class _StackedRow extends StatefulWidget {
  const _StackedRow({required this.result, required this.index, required this.note});

  final LabResult result;
  final int index;
  final String? note;

  @override
  State<_StackedRow> createState() => _StackedRowState();
}

class _StackedRowState extends State<_StackedRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final note = widget.note;
    final theme = Theme.of(context);
    final small = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final readable = displayTestName(result.testName);
    final position = rangePositionOf(result);
    final out = position == RangePosition.high || position == RangePosition.low;
    final value = result.valueWithUnit;
    final range = ReferenceRange.parse(result.referenceRange);
    final number = parseLabNumber(result.value);
    final bar = number != null && range?.low != null && range?.high != null && range!.high! > range.low!;
    // Details for checking against the paper, shown on tap.
    final printed = [
      if (readable != result.testName.trim()) context.l10n.labOnReport(result.testName.trim()),
      if (_has(result.method)) context.l10n.labMethodLine(result.method!.trim()),
    ];
    final hasDetails = printed.isNotEmpty || bar;
    final status = out
        ? RangeBadge(position!)
        : position == RangePosition.within
            // In words too, so a value without a badge is not a puzzle.
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(AppIcons.check, size: 18, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Flexible(child: Text(context.l10n.labWithinRange, style: small)),
                ],
              )
            : null;
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Test name and result on one line: what people look for first.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 2,
            children: [
              Text(readable, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text)),
              Text(
                value.isEmpty ? '—' : value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: out ? AppColors.coral : AppColors.navy,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          // Tamil mode: the Tamil name, tap for its meaning.
          Align(alignment: Alignment.centerLeft, child: TamilTestName(printedName: result.testName)),
          if (_has(result.referenceRange) || status != null || hasDetails) ...[
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: _has(result.referenceRange)
                      ? Text(
                          context.l10n.labRangeOnReport('${result.referenceRange!.trim()}${_has(result.unit) ? ' ${result.unit!.trim()}' : ''}'),
                          style: small,
                        )
                      : const SizedBox.shrink(),
                ),
                // Flexible: long words (Tamil) wrap instead of overflowing.
                if (status != null) ...[const SizedBox(width: 8), Flexible(child: status)],
                if (hasDetails)
                  ExcludeSemantics(
                    child: Icon(
                      _open ? AppIcons.expandLess : AppIcons.expandMore,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ],
          if (_has(result.flag)) Text(context.l10n.labFlagOnReport(result.flag!.trim()), style: small),
          if (note != null) Text(note, style: small),
          if (_open) ...[
            if (bar) ...[
              const SizedBox(height: 10),
              _RangeBar(value: number, low: range.low!, high: range.high!, out: out),
            ],
            if (printed.isNotEmpty) ...[const SizedBox(height: 6), Text(printed.join(' · '), style: small)],
          ],
        ],
      ),
    );
    if (!hasDetails) return content;
    return InkWell(onTap: () => setState(() => _open = !_open), child: content);
  }
}

/// Where the result sits against the printed range: the range is the
/// shaded middle, the dot is the result. Drawn only for plain numeric
/// ranges with both ends; the words above carry the meaning.
class _RangeBar extends StatelessWidget {
  const _RangeBar({required this.value, required this.low, required this.high, required this.out});

  final double value;
  final double low;
  final double high;
  final bool out;

  @override
  Widget build(BuildContext context) {
    // Range fills 20%-80%; outside values move toward the ends.
    final t = (0.2 + (value - low) / (high - low) * 0.6).clamp(0.03, 0.97);
    final dot = out ? AppColors.coral : AppColors.navy;
    return ExcludeSemantics(
      child: SizedBox(
        height: 14,
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(3)),
                ),
                Positioned(
                  left: w * 0.2,
                  width: w * 0.6,
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Positioned(
                  left: w * t - 7,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: dot,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
