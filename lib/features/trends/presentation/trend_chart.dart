import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../domain/lab_trends.dart';
import '../domain/lab_values.dart';
import '../../../l10n/l10n.dart';

/// Line chart of one test across report dates, drawn with a
/// CustomPainter. Axis labels are only real values: the lowest and
/// highest results as written, and the first and last report dates. The
/// latest report's numeric reference range is shaded when there is one.
class TrendChart extends StatelessWidget {
  const TrendChart({super.key, required this.trend});

  final LabTrend trend;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final scale = (scaler.scale(14) / 14).clamp(1.0, 2.0);
    final first = trend.points.first.date;
    final last = trend.points.last.date;
    final unit = trend.unit == null ? '' : ' ${trend.unit}';
    return Semantics(
      label: context.l10n.trendsChartSemantics(
        trend.name,
        trend.points.length,
        formatLongDate(first, locale: context.l10n.localeName),
        formatLongDate(last, locale: context.l10n.localeName),
      ),
      image: true,
      excludeSemantics: true,
      child: SizedBox(
        height: 180 + 40 * scale,
        width: double.infinity,
        child: CustomPaint(
          painter: TrendChartPainter(
            trend: trend,
            range: trend.latestRange,
            textStyle: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.text),
            textScaler: scaler,
            unitSuffix: unit,
          ),
        ),
      ),
    );
  }
}

class TrendChartPainter extends CustomPainter {
  TrendChartPainter({
    required this.trend,
    required this.range,
    required this.textStyle,
    required this.textScaler,
    required this.unitSuffix,
  });

  final LabTrend trend;
  final ReferenceRange? range;
  final TextStyle textStyle;
  final TextScaler textScaler;
  final String unitSuffix;

  TextPainter _label(String text, {double? maxWidth}) => TextPainter(
        text: TextSpan(text: text, style: textStyle),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth ?? double.infinity);

  @override
  void paint(Canvas canvas, Size size) {
    final points = trend.points;
    if (points.length < 2) return;

    // Real values only: the points holding the lowest and highest result.
    final minPoint = points.reduce((a, b) => b.value < a.value ? b : a);
    final maxPoint = points.reduce((a, b) => b.value > a.value ? b : a);
    final maxLabelWidth = size.width * 0.4;
    final topLabel = _label('${maxPoint.valueText}$unitSuffix', maxWidth: maxLabelWidth);
    final bottomLabel = _label('${minPoint.valueText}$unitSuffix', maxWidth: maxLabelWidth);
    final firstDate = _label(formatShortDate(points.first.date), maxWidth: size.width / 2 - 4);
    final lastDate = _label(formatShortDate(points.last.date), maxWidth: size.width / 2 - 4);

    final left = math.max(topLabel.width, bottomLabel.width) + 12;
    const right = 12.0;
    final top = topLabel.height / 2 + 4;
    final bottom = size.height - firstDate.height - 10;
    final plot = Rect.fromLTRB(left, top, size.width - right, bottom);
    if (plot.width <= 0 || plot.height <= 0) return;

    // Value domain: data plus the shaded range bounds, with breathing room.
    var lo = minPoint.value;
    var hi = maxPoint.value;
    final r = range;
    if (r?.low != null) lo = math.min(lo, r!.low!);
    if (r?.high != null) hi = math.max(hi, r!.high!);
    var span = hi - lo;
    if (span == 0) span = hi.abs() == 0 ? 1 : hi.abs() * 0.2;
    lo -= span * 0.12;
    hi += span * 0.12;

    final t0 = points.first.date.millisecondsSinceEpoch.toDouble();
    final t1 = points.last.date.millisecondsSinceEpoch.toDouble();
    double xOf(int i) {
      if (t1 == t0) return plot.left + plot.width * i / (points.length - 1);
      final t = points[i].date.millisecondsSinceEpoch.toDouble();
      return plot.left + plot.width * (t - t0) / (t1 - t0);
    }

    double yOf(double v) => plot.bottom - plot.height * (v - lo) / (hi - lo);

    // Reference band.
    if (r != null) {
      final bandTop = r.high == null ? plot.top : yOf(r.high!);
      final bandBottom = r.low == null ? plot.bottom : yOf(r.low!);
      canvas.drawRect(
        Rect.fromLTRB(plot.left, bandTop, plot.right, bandBottom),
        Paint()..color = const Color(0xFFDDF1E4),
      );
    }

    // Axes.
    final axis = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    canvas.drawLine(plot.bottomLeft, plot.bottomRight, axis);
    canvas.drawLine(plot.topLeft, plot.bottomLeft, axis);

    // Guide lines at the labelled (real) values.
    final guide = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    final yMax = yOf(maxPoint.value);
    final yMin = yOf(minPoint.value);
    canvas.drawLine(Offset(plot.left, yMax), Offset(plot.right, yMax), guide);
    canvas.drawLine(Offset(plot.left, yMin), Offset(plot.right, yMin), guide);

    // Y labels (skip the second if they would overlap).
    topLabel.paint(canvas, Offset(left - 8 - topLabel.width, yMax - topLabel.height / 2));
    if (maxPoint.value != minPoint.value &&
        (yMin - yMax).abs() >= topLabel.height) {
      bottomLabel.paint(
          canvas, Offset(left - 8 - bottomLabel.width, yMin - bottomLabel.height / 2));
    }

    // X labels: first and last report date.
    firstDate.paint(canvas, Offset(plot.left, bottom + 6));
    if (points.last.date != points.first.date &&
        firstDate.width + lastDate.width + 8 <= plot.width) {
      lastDate.paint(canvas, Offset(plot.right - lastDate.width, bottom + 6));
    }

    // Line and points.
    final path = Path()..moveTo(xOf(0), yOf(points[0].value));
    for (var i = 1; i < points.length; i++) {
      path.lineTo(xOf(i), yOf(points[i].value));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < points.length; i++) {
      final c = Offset(xOf(i), yOf(points[i].value));
      canvas.drawCircle(c, 5, Paint()..color = AppColors.primary);
      canvas.drawCircle(c, 2.5, Paint()..color = AppColors.card);
    }
  }

  @override
  bool shouldRepaint(TrendChartPainter old) =>
      old.trend != trend || old.textStyle != textStyle || old.textScaler != textScaler;
}
