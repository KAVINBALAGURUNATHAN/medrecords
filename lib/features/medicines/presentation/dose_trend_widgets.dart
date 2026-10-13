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
      DayDoseStatus.allTaken => AppIcons.checkCircle,
      DayDoseStatus.noneMissed => AppIcons.checkCircle,
      DayDoseStatus.someMissed => AppIcons.error,
      DayDoseStatus.allMissed => AppIcons.cancel,
      DayDoseStatus.nothingDue => AppIcons.remove,
      DayDoseStatus.inProgress => AppIcons.moreHoriz,
    };

Color dayStatusColor(DayDoseStatus s) => switch (s) {
      DayDoseStatus.allTaken || DayDoseStatus.noneMissed => AppColors.success,
      DayDoseStatus.someMissed || DayDoseStatus.allMissed => AppColors.coral,
      DayDoseStatus.nothingDue => AppColors.textSecondary,
      DayDoseStatus.inProgress => AppColors.navy,
    };

/// Finished days are drawn as solid symbols (easier to tell apart when
/// small); "nothing due" and "today, in progress" stay light.
bool _filled(DayDoseStatus s) => s != DayDoseStatus.nothingDue && s != DayDoseStatus.inProgress;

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
                  Icon(dayStatusIcon(d.status), color: dayStatusColor(d.status), size: iconSize, fill: _filled(d.status) ? 1 : 0),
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

/// Chart colours of the three dose outcomes. Each also has its own word
/// (legend, tiles, list chips) and the missed part a dotted fill, so colour
/// is never the only signal.
abstract final class DoseColors {
  static const taken = AppColors.primary;

  /// Light blue-grey: clearly lighter than [taken].
  static const skipped = Color(0xFFA7B6C8);

  /// Muted coral (3.3:1 on white): calm, but plainly not blue.
  static const missed = Color(0xFFDB6B5E);

  /// Status chip backgrounds; chip text uses [missedText] / textSecondary.
  static const missedChip = Color(0xFFFCECE9);
  static const skippedChip = Color(0xFFEEF2F6);

  /// Coral text on [missedChip] (5:1).
  static const missedText = AppColors.coral;
}

/// The three counted outcomes of a dose.
enum DoseKind { taken, missed, skipped }

Color doseKindColor(DoseKind k) => switch (k) {
      DoseKind.taken => DoseColors.taken,
      DoseKind.missed => DoseColors.missed,
      DoseKind.skipped => DoseColors.skipped,
    };

IconData doseKindIcon(DoseKind k) => switch (k) {
      DoseKind.taken => AppIcons.checkCircle,
      DoseKind.missed => AppIcons.error,
      DoseKind.skipped => AppIcons.skipCircle,
    };

String doseKindLabel(DoseKind k, AppLocalizations l) => switch (k) {
      DoseKind.taken => l.medDoseStatusTaken,
      DoseKind.missed => l.medDoseStatusMissed,
      DoseKind.skipped => l.medDoseStatusSkipped,
    };

int doseKindCount(DoseKind k, DoseCounts c) => switch (k) {
      DoseKind.taken => c.taken,
      DoseKind.missed => c.missed,
      DoseKind.skipped => c.skipped,
    };

/// Share of counted doses that were taken, as a whole percentage; null
/// when nothing was counted.
int? takenPercent(DoseCounts c) => c.total == 0 ? null : (c.taken * 100 / c.total).round();

/// A "nice" gridline step for a y axis going up to [max] (1, 2, 5, 10, 20,
/// 25, 50, ...), with at most [maxLines] lines above zero.
int niceGridStep(int max, {int maxLines = 4}) {
  if (max <= maxLines) return 1;
  for (var magnitude = 1;; magnitude *= 10) {
    for (final m in const [1, 2, 5]) {
      final step = m * magnitude;
      if ((max / step).ceil() <= maxLines) return step;
    }
  }
}

/// Doses taken, skipped and missed per day as rounded stacked columns, one
/// per day with its day label underneath. Days with nothing due show a
/// faint dash; today has a light background. Tapping a day opens its
/// counts. Bars grow in briefly unless animations are turned off.
class DoseBarChart extends StatefulWidget {
  const DoseBarChart({super.key, required this.days, required this.now});

  final List<DayDoses> days;
  final DateTime now;

  /// Height of the plot area (bars), without the labels.
  static const plotHeight = 168.0;

  @override
  State<DoseBarChart> createState() => _DoseBarChartState();
}

class _DoseBarChartState extends State<DoseBarChart> with SingleTickerProviderStateMixin {
  late final AnimationController _grow = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
  late final Animation<double> _curve = CurvedAnimation(parent: _grow, curve: AppMotion.enter);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _run();
    }
  }

  @override
  void didUpdateWidget(DoseBarChart old) {
    super.didUpdateWidget(old);
    if (old.days.length != widget.days.length) _run();
  }

  void _run() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _grow.value = 1;
    } else {
      _grow.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _grow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final days = widget.days;
    final labelStyle = theme.textTheme.bodySmall!.copyWith(color: AppColors.textSecondary, height: 1.25);
    final geometry = DoseChartGeometry(days: days, labelStyle: labelStyle, textScaler: scaler);
    final total = DoseTrends.total(days);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '${doseChartSummary(total, days: days.length, l10n: l)}.',
      child: SizedBox(
        height: geometry.height,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: DoseBarChartPainter(
                    days: days,
                    today: dateOnly(widget.now),
                    geometry: geometry,
                    localeName: l.localeName,
                    progress: _curve,
                  ),
                ),
              ),
            ),
            Positioned(
              left: geometry.plotLeft,
              top: 0,
              right: 0,
              bottom: 0,
              child: Row(
                children: [
                  for (final d in days)
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: daySemantics(d, now: widget.now, l10n: l),
                        onTapHint: l.medDayDetailsHint,
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => showDoseDayDetails(context, d, now: widget.now),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Up to this many days the chart labels every bar; above it, every 7th.
const doseChartDailyLabelsUpTo = 14;

/// Indexes of the [days] chart columns that get a day label: every one for
/// a week, else every 7th counting back from the last (today).
List<int> doseChartLabelDays(int days) => [
      for (var i = 0; i < days; i++)
        if (days <= doseChartDailyLabelsUpTo || (days - 1 - i) % 7 == 0) i,
    ];

/// Sizes shared by the chart widget (tap columns) and its painter.
class DoseChartGeometry {
  DoseChartGeometry({required this.days, required this.labelStyle, required this.textScaler}) {
    final maxTotal = days.map((d) => d.counts.total).fold(0, math.max);
    step = niceGridStep(math.max(maxTotal, 1));
    axisMax = step * (math.max(maxTotal, 1) / step).ceil();
    final widest = label('$axisMax');
    lineHeight = widest.height;
    plotLeft = widest.width + 10;
    plotTop = lineHeight / 2 + 2;
    height = plotTop + DoseBarChart.plotHeight + 8 + 2 * lineHeight + 6;
  }

  final List<DayDoses> days;
  final TextStyle labelStyle;
  final TextScaler textScaler;
  late final int step;
  late final int axisMax;
  late final double lineHeight;
  late final double plotLeft;
  late final double plotTop;
  late final double height;

  /// Weekly ticks (every 7th day back from today) when there are too many
  /// days for a label under every bar.
  bool get weeklyTicks => days.length > doseChartDailyLabelsUpTo;

  TextPainter label(String text, {TextStyle? style}) => TextPainter(
        text: TextSpan(text: text, style: style ?? labelStyle),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
}

/// Paints [DoseBarChart]: gridlines with count labels, rounded stacked
/// columns (taken at the bottom, then skipped, then missed), a dash for
/// days with nothing due and the day labels.
class DoseBarChartPainter extends CustomPainter {
  DoseBarChartPainter({
    required this.days,
    required this.today,
    required this.geometry,
    required this.localeName,
    required this.progress,
  }) : super(repaint: progress);

  final List<DayDoses> days;
  final DateTime today;
  final DoseChartGeometry geometry;
  final String localeName;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    final g = geometry;
    final plot = Rect.fromLTRB(g.plotLeft, g.plotTop, size.width, g.plotTop + DoseBarChart.plotHeight);
    if (plot.width <= 0) return;
    final slot = plot.width / days.length;
    final todayIndex = days.indexWhere((d) => d.day == today);

    // Today: a soft column behind its bar and label.
    if (todayIndex >= 0) {
      final x = plot.left + slot * todayIndex;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(x + 1, plot.top - 4, x + slot - 1, size.height),
          Radius.circular(math.min(10, slot / 3)),
        ),
        Paint()..color = AppColors.lightBlue,
      );
    }

    // Gridlines and count labels.
    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    final unit = plot.height / g.axisMax;
    for (var v = 0; v <= g.axisMax; v += g.step) {
      final y = plot.bottom - unit * v;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid..color = v == 0 ? const Color(0xFFB9C8D8) : AppColors.border);
      final t = g.label('$v');
      t.paint(canvas, Offset(plot.left - 8 - t.width, y - t.height / 2));
    }

    // Bars.
    final t = progress.value;
    final barWidth = math.max(3.0, math.min(26.0, slot * 0.6));
    final radius = math.min(6.0, barWidth / 2);
    for (final (i, d) in days.indexed) {
      final cx = plot.left + slot * i + slot / 2;
      if (d.counts.isEmpty) {
        final half = math.min(barWidth, 12.0) / 2;
        canvas.drawLine(
          Offset(cx - half, plot.bottom - 3),
          Offset(cx + half, plot.bottom - 3),
          Paint()
            ..color = AppColors.textSecondary.withValues(alpha: 0.45)
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round,
        );
        continue;
      }
      final barH = unit * d.counts.total * t;
      if (barH <= 0) continue;
      final bar = Rect.fromLTWH(cx - barWidth / 2, plot.bottom - barH, barWidth, barH);
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndCorners(bar, topLeft: Radius.circular(radius), topRight: Radius.circular(radius)));
      var y = plot.bottom;
      for (final kind in const [DoseKind.taken, DoseKind.skipped, DoseKind.missed]) {
        final n = doseKindCount(kind, d.counts);
        if (n == 0) continue;
        final h = unit * n * t;
        final r = Rect.fromLTRB(bar.left, y - h, bar.right, y);
        paintDoseSegment(canvas, r, kind);
        if (y < plot.bottom) {
          // A thin gap between parts, so they separate without colour.
          canvas.drawLine(Offset(bar.left, y), Offset(bar.right, y), Paint()
            ..color = AppColors.card
            ..strokeWidth = 1.5);
        }
        y -= h;
      }
      canvas.restore();
    }

    // Day labels: weekday initial and date under every bar, or the date
    // and month under every 7th day (counting back from the last day).
    var lastRight = double.negativeInfinity;
    // Under every bar, the labels shrink (down to 70%) when the widest
    // would not fit its column (large text, Tamil day initials).
    var fit = 1.0;
    if (!g.weeklyTicks) {
      final widest = days
          .map((d) => math.max(g.label(DateFormat('EEEEE', localeName).format(d.day)).width, g.label('${d.day.day}').width))
          .fold(0.0, math.max);
      if (widest > slot - 4) fit = math.max(0.7, (slot - 4) / widest);
    }
    final labelScaler = TextScaler.linear(g.textScaler.scale(100) / 100 * fit);
    TextPainter dayLabel(String s, TextStyle style) => TextPainter(
          text: TextSpan(text: s, style: style),
          textDirection: TextDirection.ltr,
          textScaler: labelScaler,
          maxLines: 1,
        )..layout();
    for (final i in doseChartLabelDays(days.length)) {
      final d = days[i];
      final isToday = i == todayIndex;
      final style = g.labelStyle.copyWith(
        color: isToday ? AppColors.primary : AppColors.textSecondary,
        fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
      );
      final strong = style.copyWith(
        color: isToday ? AppColors.primary : AppColors.navy,
        fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
      final cx = plot.left + slot * i + slot / 2;
      final (top, bottom) = g.weeklyTicks
          ? (dayLabel('${d.day.day}', strong), dayLabel(DateFormat('MMM', localeName).format(d.day), style))
          : (dayLabel(DateFormat('EEEEE', localeName).format(d.day), style), dayLabel('${d.day.day}', strong));
      final w = math.max(top.width, bottom.width);
      var left = cx - w / 2;
      left = left.clamp(0.0, size.width - w);
      if (g.weeklyTicks && left < lastRight + 4) continue;
      lastRight = left + w;
      if (g.weeklyTicks) {
        canvas.drawLine(Offset(cx, plot.bottom), Offset(cx, plot.bottom + 4), grid..color = const Color(0xFFB9C8D8));
      }
      top.paint(canvas, Offset(left + (w - top.width) / 2, plot.bottom + 8));
      bottom.paint(canvas, Offset(left + (w - bottom.width) / 2, plot.bottom + 8 + g.lineHeight));
    }
  }

  @override
  bool shouldRepaint(DoseBarChartPainter old) =>
      old.days != days || old.today != today || old.localeName != localeName || old.geometry.labelStyle != geometry.labelStyle ||
      old.geometry.textScaler != geometry.textScaler;
}

/// One part of a stacked bar (also the legend swatches). Missed has a
/// subtle dotted fill so it differs by more than colour.
void paintDoseSegment(Canvas canvas, Rect r, DoseKind kind) {
  canvas.drawRect(r, Paint()..color = doseKindColor(kind));
  if (kind == DoseKind.missed && r.width >= 6 && r.height >= 4) {
    canvas.save();
    canvas.clipRect(r);
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.42);
    var row = 0;
    for (var y = r.bottom - 3; y > r.top - 4; y -= 4, row++) {
      for (var x = r.left + (row.isEven ? 2.0 : 4.0); x < r.right; x += 4) {
        canvas.drawCircle(Offset(x, y), 0.9, dot);
      }
    }
    canvas.restore();
  }
}

/// Bottom sheet with one day's counts (from a tap on its bar).
Future<void> showDoseDayDetails(BuildContext context, DayDoses d, {required DateTime now}) =>
    showModalBottomSheet<void>(sheetAnimationStyle: AppMotion.sheetStyle, 
      context: context,
      builder: (context) => DoseDayDetails(day: d, now: now),
    );

/// The counts of one day, each with an icon and a word.
class DoseDayDetails extends StatelessWidget {
  const DoseDayDetails({super.key, required this.day, required this.now});

  final DayDoses day;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final date = '${DateFormat('EEEE', l.localeName).format(day.day)}, ${formatLongDate(day.day, locale: l.localeName)}';
    final title = dateOnly(now) == day.day ? l.medTodayPrefix(date) : date;
    final c = day.counts;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
            const SizedBox(height: AppSpacing.md),
            if (c.isEmpty && day.due == 0)
              Row(
                children: [
                  const Icon(AppIcons.remove, color: AppColors.textSecondary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(l.medDayStatusNothingDue, style: theme.textTheme.bodyLarge)),
                ],
              )
            else ...[
              for (final k in DoseKind.values)
                _CountRow(icon: doseKindIcon(k), color: doseKindColor(k), label: doseKindLabel(k, l), count: doseKindCount(k, c)),
              if (day.due > 0)
                _CountRow(icon: AppIcons.schedule, color: AppColors.navy, label: l.medStillDue, count: day.due),
            ],
          ],
        ),
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow({required this.icon, required this.color, required this.label, required this.count});

  final IconData icon;
  final Color color;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              ExcludeSemantics(child: Icon(icon, color: color == DoseColors.skipped ? AppColors.textSecondary : color)),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyLarge)),
              Text(
                '$count',
                style: AppTheme.fieldValue.copyWith(fontSize: 20, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
        ),
      );
}

/// What the chart's colours mean, as small chips with a swatch and a word.
class DoseLegend extends StatelessWidget {
  const DoseLegend({super.key, this.showNothingDue = true});

  /// Include the "Nothing due" dash (only when the chart has such a day).
  final bool showNothingDue;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ExcludeSemantics(
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final k in DoseKind.values) _LegendChip(swatch: _SwatchPainter(k), label: doseKindLabel(k, l)),
          if (showNothingDue) _LegendChip(swatch: const _DashPainter(), label: l.medDayStatusNothingDue),
        ],
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({required this.swatch, required this.label});

  final CustomPainter swatch;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(size: const Size(12, 12), painter: swatch),
            const SizedBox(width: 6),
            // Long words (Tamil at large text sizes) wrap instead of overflowing.
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, color: AppColors.text),
              ),
            ),
          ],
        ),
      );
}

class _SwatchPainter extends CustomPainter {
  _SwatchPainter(this.kind);

  final DoseKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(3)));
    paintDoseSegment(canvas, Offset.zero & size, kind);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.kind != kind;
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawLine(
        Offset(1, size.height / 2),
        Offset(size.width - 1, size.height / 2),
        Paint()
          ..color = AppColors.textSecondary.withValues(alpha: 0.6)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );

  @override
  bool shouldRepaint(_DashPainter old) => false;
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

/// [s] with a number kept on the same line as the word after it ("6
/// missed") and a Tamil suffix with its number ("7-இல்").
String keepTogether(String s) => s
    .replaceAllMapped(RegExp(r'([0-9]) '),(m) => '${m[1]}${String.fromCharCode(0xA0)}')
    .replaceAll('-', '-${String.fromCharCode(0x2060)}');

/// "9 of 13 taken · 3 missed · 1 skipped" (by-medicine rows; zero counts
/// left out).
String planCountsDotText(DoseCounts c, {AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  return [
    keepTogether(l.medTakenOfTotal(c.taken, c.total)),
    if (c.missed > 0) keepTogether(l.medCountMissed(c.missed)),
    if (c.skipped > 0) keepTogether(l.medCountSkipped(c.skipped)),
  ].join(' · ');
}

/// [DoseCounts] text for a plan row: "Name — 12 of 14 taken (2 missed)".
String planSummaryLine(String name, DoseCounts c, {AppLocalizations? l10n}) =>
    '$name — ${planCountsText(c, l10n: l10n)}';
