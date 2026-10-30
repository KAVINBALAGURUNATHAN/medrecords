import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Space needed above an outlined text field so its floating label does not
/// touch whatever is above it.
///
/// With an [OutlineInputBorder] Flutter paints the floating label centred on
/// the top border line: half of it lies *above* the field's layout box and is
/// not part of its size. A fixed gap (8dp) is enough at normal text size, but
/// the label grows with the system text size (and Tamil glyphs are taller), so
/// at large text the label ran into the field or text above it. This returns
/// the label's overhang plus [breathing] room, and never less than [min].
double outlinedLabelClearance(BuildContext context, {double min = 16, double breathing = 8}) {
  final theme = Theme.of(context);
  final floating = theme.inputDecorationTheme.floatingLabelStyle;
  // The style InputDecorator lays the floating label out with (Material 3):
  // body text, the theme's floating label style, line height 1.
  final style = (theme.textTheme.bodyLarge ?? const TextStyle(fontSize: 16))
      .merge(floating is TextStyle ? floating : null)
      .copyWith(height: 1);
  final painter = TextPainter(
    // Latin and Tamil glyphs: whichever is taller sets the label height.
    text: TextSpan(text: 'Agகி', style: style), // l10n-ignore: measuring probe, never shown
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout();
  // The label is drawn at 3/4 size, centred on the border line.
  final overhang = painter.height * 0.75 / 2;
  painter.dispose();
  return math.max(min, (overhang + breathing).ceilToDouble());
}

/// A vertical gap between stacked outlined fields: at least [min] high,
/// taller when large text makes the next field's floating label stick out
/// further.
class FieldGap extends StatelessWidget {
  const FieldGap({super.key, this.min = 16});

  final double min;

  @override
  Widget build(BuildContext context) => SizedBox(height: outlinedLabelClearance(context, min: min));
}
