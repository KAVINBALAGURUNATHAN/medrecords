import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../domain/dose_log.dart';
import '../domain/dose_trends.dart';
import '../domain/medication_plan.dart';
import '../../../l10n/l10n.dart';


/// Icon per day status: a different shape for each, so colour is never
/// the only signal.
IconData dayStatusIcon(DayDoseStatus s) => switch (s) {
      DayDoseStatus.allTaken => Icons.check_circle,
      DayDoseStatus.noneMissed => Icons.check_circle_outline,
      DayDoseStatus.someMissed => Icons.error,
      DayDoseStatus.allMissed => Icons.cancel,
      DayDoseStatus.nothingDue => Icons.remove,
      DayDoseStatus.inProgress => Icons.more_horiz,
    };

Color dayStatusColor(DayDoseStatus s) => switch (s) {
      DayDoseStatus.allTaken || DayDoseStatus.noneMissed => AppColors.primary,
      DayDoseStatus.someMissed || DayDoseStatus.allMissed => AppColors.errorStrong,
      DayDoseStatus.nothingDue => AppColors.textSecondary,
      DayDoseStatus.inProgress => AppColors.navy,
    };

/// "Friday, 2 October 2026: All taken: 2 taken" (screen readers, one per day).
String daySemantics(DayDoses d, {required DateTime now, AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  final date = '${DateFormat('EEEE', l.localeName).format(d.day)}, ${formatLongDate(d.day, locale: l.localeName)}';
  final day = dateOnly(now) == d.day ? l.medTodayPrefix(date) : date;
  return l.medLabelWithDetails(day, d.describe(l));
}

/// Seven (or more) day columns: day initial, date and a status icon.
class DayDotsRow extends StatelessWidget {
  const DayDotsRow({super.key, required this.days, required this.now, this.iconSize = 30});

  final List<DayDoses> days;
  final DateTime now;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final today = dateOnly(now);
    return Row(
      children: [
        for (final d in days)
          Expanded(
            child: Semantics(
              container: true,
              label: daySemantics(d, now: now, l10n: l),
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      DateFormat('EEEEE', l.localeName).format(d.day),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: d.day == today ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${d.day.day}',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.navy,
                        fontWeight: d.day == today ? FontWeight.w800 : FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Icon(dayStatusIcon(d.status), color: dayStatusColor(d.status), size: iconSize),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// What the icons mean, in words.
class DayStatusLegend extends StatelessWidget {
  const DayStatusLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return ExcludeSemantics(
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          for (final s in DayDoseStatus.values)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(dayStatusIcon(s), size: 18, color: dayStatusColor(s)),
                const SizedBox(width: 4),
                Text(s.label, style: style),
              ],
            ),
        ],
      ),
    );
  }
}

/// Doses taken, missed and skipped per day as stacked bars. Taken is a
/// solid bar, missed is striped and skipped is an outline, so the parts
/// differ by pattern as well as colour; the legend says which is which.
class DoseBarChart extends StatelessWidget {
  const DoseBarChart({super.key, required this.days});

  final List<DayDoses> days;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final scale = (scaler.scale(14) / 14).clamp(1.0, 2.0);
    final total = DoseTrends.total(days);
    final theme = Theme.of(context);
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: '${doseChartSummary(total, days: days.length, l10n: l)}.',
          image: true,
          excludeSemantics: true,
          child: SizedBox(
            height: 150 + 24 * scale,
            width: double.infinity,
            child: CustomPaint(
              painter: DoseBarChartPainter(
                days: days,
                textStyle: theme.textTheme.bodySmall!.copyWith(color: AppColors.text),
                textScaler: scaler,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _LegendItem(kind: _BarKind.taken, label: l.medDoseStatusTaken),
              _LegendItem(kind: _BarKind.missed, label: l.medDoseStatusMissed),
              _LegendItem(kind: _BarKind.skipped, label: l.medDoseStatusSkipped),
            ],
          ),
        ),
      ],
    );
  }
}

enum _BarKind { taken, missed, skipped }

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.kind, required this.label});

  final _BarKind kind;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(size: const Size(18, 18), painter: _SwatchPainter(kind)),
          const SizedBox(width: 6),
          // Long words (Tamil at large text sizes) wrap instead of overflowing.
          Flexible(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
        ],
      );
}

class _SwatchPainter extends CustomPainter {
  _SwatchPainter(this.kind);

  final _BarKind kind;

  @override
  void paint(Canvas canvas, Size size) => _paintSegment(canvas, Offset.zero & size, kind);

  @override
  bool shouldRepaint(_SwatchPainter old) => old.kind != kind;
}

void _paintSegment(Canvas canvas, Rect r, _BarKind kind) {
  switch (kind) {
    case _BarKind.taken:
      canvas.drawRect(r, Paint()..color = AppColors.primary);
    case _BarKind.missed:
      canvas.drawRect(r, Paint()..color = const Color(0xFFFBE4E4));
      canvas.save();
      canvas.clipRect(r);
      final stripe = Paint()
        ..color = AppColors.errorStrong
        ..strokeWidth = 2;
      for (var x = r.left - r.height; x < r.right; x += 6) {
        canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), stripe);
      }
      canvas.restore();
      canvas.drawRect(
        r.deflate(0.75),
        Paint()
          ..color = AppColors.errorStrong
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    case _BarKind.skipped:
      canvas.drawRect(r, Paint()..color = AppColors.card);
      canvas.drawRect(
        r.deflate(1),
        Paint()
          ..color = AppColors.textSecondary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }
}

/// Same drawing approach as the lab trend chart: real values only on the
/// axis (0 and the highest day total), first and last dates below.
class DoseBarChartPainter extends CustomPainter {
  DoseBarChartPainter({required this.days, required this.textStyle, required this.textScaler});

  final List<DayDoses> days;
  final TextStyle textStyle;
  final TextScaler textScaler;

  TextPainter _label(String text, {double? maxWidth}) => TextPainter(
        text: TextSpan(text: text, style: textStyle),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth ?? double.infinity);

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    final maxTotal = days.map((d) => d.counts.total).fold(0, math.max);
    final top = _label('${math.max(maxTotal, 1)}');
    final zero = _label('0');
    final first = _label(formatDayMonth(days.first.day), maxWidth: size.width / 2 - 4);
    final last = _label(formatDayMonth(days.last.day), maxWidth: size.width / 2 - 4);
    final left = math.max(top.width, zero.width) + 10;
    final plot = Rect.fromLTRB(left, top.height / 2 + 2, size.width - 4, size.height - first.height - 8);
    if (plot.width <= 0 || plot.height <= 0) return;

    final axis = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    canvas.drawLine(plot.bottomLeft, plot.bottomRight, axis);
    canvas.drawLine(plot.topLeft, plot.bottomLeft, axis);
    canvas.drawLine(plot.topLeft, plot.topRight, axis);
    top.paint(canvas, Offset(left - 6 - top.width, plot.top - top.height / 2));
    zero.paint(canvas, Offset(left - 6 - zero.width, plot.bottom - zero.height / 2));
    first.paint(canvas, Offset(plot.left, plot.bottom + 6));
    if (days.length > 1 && first.width + last.width + 8 <= plot.width) {
      last.paint(canvas, Offset(plot.right - last.width, plot.bottom + 6));
    }

    final slot = plot.width / days.length;
    final barWidth = math.max(2.0, math.min(28.0, slot * 0.7));
    final unit = plot.height / math.max(maxTotal, 1);
    for (final (i, d) in days.indexed) {
      final x = plot.left + slot * i + (slot - barWidth) / 2;
      var y = plot.bottom;
      for (final (kind, n) in [
        (_BarKind.taken, d.counts.taken),
        (_BarKind.missed, d.counts.missed),
        (_BarKind.skipped, d.counts.skipped),
      ]) {
        if (n == 0) continue;
        final h = unit * n;
        _paintSegment(canvas, Rect.fromLTWH(x, y - h, barWidth, h), kind);
        y -= h;
      }
    }
  }

  @override
  bool shouldRepaint(DoseBarChartPainter old) =>
      old.days != days || old.textStyle != textStyle || old.textScaler != textScaler;
}

/// Taken share per week as bars with the plain numbers beside them:
/// "Week of 28 Sep: 13 of 14".
class WeeklyTakenList extends StatelessWidget {
  const WeeklyTakenList({super.key, required this.weeks});

  final List<WeekDoses> weeks;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final w in weeks.reversed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Semantics(
              label: [
                l.medWeekTakenSemantics(weekCountsLine(w, l10n: l)),
                if (w.counts.missed > 0) l.medCountMissed(w.counts.missed),
                if (w.counts.skipped > 0) l.medCountSkipped(w.counts.skipped),
              ].join(', '),
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: l.medWeekOf(formatDayMonth(w.weekStart, locale: l.localeName)),
                        style: AppTheme.fieldLabel,
                      ),
                      TextSpan(
                        text: l.medCountOfTotal(w.counts.taken, w.counts.total),
                        style: AppTheme.fieldValue,
                      ),
                    ]),
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 12,
                      child: LinearProgressIndicator(
                        value: w.takenShare,
                        color: AppColors.primary,
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// [DoseCounts] text for a plan row: "Name — 12 of 14 taken (2 missed)".
String planSummaryLine(String name, DoseCounts c, {AppLocalizations? l10n}) =>
    '$name — ${planCountsText(c, l10n: l10n)}';
