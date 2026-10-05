import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../trends/domain/lab_values.dart';
import '../../domain/medical_details.dart';

/// "High" / "Low" against the printed range. Text and an arrow, not only
/// colour.
class RangeBadge extends StatelessWidget {
  const RangeBadge(this.position, {super.key});

  final RangePosition position;

  static const _highBackground = Color(0xFFFDECEC);

  @override
  Widget build(BuildContext context) {
    if (position == RangePosition.within) return const SizedBox.shrink();
    final high = position == RangePosition.high;
    final fg = high ? AppColors.errorStrong : AppColors.navy;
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
          Icon(high ? Icons.arrow_upward : Icons.arrow_downward, size: 14, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              high ? 'High' : 'Low',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

String _semanticsFor(LabResult r, RangePosition? position, int? repeatOf) => [
  r.testName,
  if (r.valueWithUnit.isNotEmpty) 'result ${r.valueWithUnit}' else 'no result',
  if (_has(r.referenceRange)) 'reference range ${r.referenceRange}',
  if (position == RangePosition.high) 'High compared with the printed range',
  if (position == RangePosition.low) 'Low compared with the printed range',
  if (_has(r.flag)) 'flag on report ${r.flag}',
  if (_has(r.method)) 'method ${r.method}',
  if (repeatOf != null) 'repeated, same as test ${repeatOf + 1}',
].join(', ');

bool _has(String? s) => s != null && s.trim().isNotEmpty;

/// A document's lab results, as printed. High / Low appear only when the
/// result and the reference range are both plain numbers; otherwise
/// nothing is flagged. Wide layouts get columns; narrow screens and large
/// text get one stacked block per test, so nothing is ever squeezed.
class LabResultsTable extends StatelessWidget {
  const LabResultsTable({super.key, required this.results});

  final List<LabResult> results;

  static const _wideBreakpoint = 560.0;

  @override
  Widget build(BuildContext context) {
    final repeats = repeatedRowIndexes(results);
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth / scale >= _wideBreakpoint;
        final rows = <Widget>[
          if (wide) const _HeaderRow(),
          for (final (i, r) in results.indexed)
            MergeSemantics(
              child: Semantics(
                label: _semanticsFor(r, rangePositionOf(r), repeats[i]),
                excludeSemantics: true,
                child: wide
                    ? _WideRow(result: r, index: i, repeatOf: repeats[i])
                    : _StackedRow(result: r, index: i, repeatOf: repeats[i]),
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
}

const _flex = [4, 2, 2, 3, 3];

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w700);
    const labels = ['Test', 'Result', 'Unit', 'Reference range', 'Method'];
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
  const _NameCell({required this.result, required this.repeatOf});

  final LabResult result;
  final int? repeatOf;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final readable = displayTestName(result.testName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(readable, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
        // The exact printed name, for checking against the original.
        if (readable != result.testName.trim())
          Text(
            'On report: ${result.testName.trim()}',
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        if (repeatOf != null)
          Text(
            'Repeated (same as test ${repeatOf! + 1})',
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
            'Flag on report: ${result.flag!.trim()}',
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }
}

class _WideRow extends StatelessWidget {
  const _WideRow({required this.result, required this.index, required this.repeatOf});

  final LabResult result;
  final int index;
  final int? repeatOf;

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
          cell(0, _NameCell(result: result, repeatOf: repeatOf)),
          cell(1, _ValueCell(result: result, text: result.value?.trim() ?? '')),
          cell(2, Text(result.unit?.trim() ?? '', style: body)),
          cell(3, Text(result.referenceRange?.trim() ?? '', style: body)),
          cell(4, Text(result.method?.trim() ?? '', style: body?.copyWith(color: AppColors.textSecondary))),
        ],
      ),
    );
  }
}

class _StackedRow extends StatelessWidget {
  const _StackedRow({required this.result, required this.index, required this.repeatOf});

  final LabResult result;
  final int index;
  final int? repeatOf;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _NameCell(result: result, repeatOf: repeatOf),
          const SizedBox(height: 4),
          _ValueCell(result: result, text: result.valueWithUnit),
          if (_has(result.referenceRange)) Text('Reference range: ${result.referenceRange!.trim()}', style: muted),
          if (_has(result.method)) Text('Method: ${result.method!.trim()}', style: muted),
        ],
      ),
    );
  }
}
