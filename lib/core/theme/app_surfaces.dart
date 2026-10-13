import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

/// Radius scale: cards 20, sheets 28, small controls 14; buttons and chips
/// are pills (StadiumBorder).
abstract final class AppRadius {
  static const card = 20.0;
  static const sheet = 28.0;
  static const control = 14.0;

  /// Inner radius of a nested ("double bezel") hero card.
  static const inner = 14.0;
}

/// Soft, very diffused ambient shadows in the app's navy, never grey-black.
abstract final class AppShadows {
  static const _ink = Color(0xFF12304A);

  /// Resting cards: a contact shadow plus a wide, faint ambient one.
  static final card = [
    BoxShadow(color: _ink.withValues(alpha: 0.04), offset: const Offset(0, 1), blurRadius: 2),
    BoxShadow(color: _ink.withValues(alpha: 0.06), offset: const Offset(0, 8), blurRadius: 24),
  ];

  /// Floating elements (bottom navigation, floating button).
  static final raised = [
    BoxShadow(color: _ink.withValues(alpha: 0.05), offset: const Offset(0, 1), blurRadius: 3),
    BoxShadow(color: _ink.withValues(alpha: 0.10), offset: const Offset(0, 12), blurRadius: 32),
  ];
}

/// A rounded rectangle that also paints soft [shadows] outside itself.
///
/// Used as the Card shape so every Card in the app (and every test that
/// finds a Card) keeps working, while cards lose their grey outline and
/// float gently on the tinted background instead. The shadows are clipped
/// to the outside of the shape, so they never tint the card's content.
class SoftShadowBorder extends RoundedRectangleBorder {
  const SoftShadowBorder({super.borderRadius, super.side, this.shadows = const []});

  final List<BoxShadow> shadows;

  @override
  SoftShadowBorder copyWith({BorderSide? side, BorderRadiusGeometry? borderRadius}) =>
      SoftShadowBorder(side: side ?? this.side, borderRadius: borderRadius ?? this.borderRadius, shadows: shadows);

  @override
  SoftShadowBorder scale(double t) => SoftShadowBorder(
    side: side.scale(t),
    borderRadius: borderRadius * t,
    shadows: [for (final s in shadows) s.scale(t)],
  );

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (shadows.isNotEmpty && !rect.isEmpty) {
      final rrect = borderRadius.resolve(textDirection).toRRect(rect);
      canvas.save();
      // Only outside the card.
      canvas.clipPath(
        Path()
          ..fillType = ui.PathFillType.evenOdd
          ..addRect(rect.inflate(80))
          ..addRRect(rrect),
      );
      for (final s in shadows) {
        canvas.drawRRect(rrect.shift(s.offset).inflate(s.spreadRadius), s.toPaint());
      }
      canvas.restore();
    }
    super.paint(canvas, rect, textDirection: textDirection);
  }

  @override
  bool operator ==(Object other) => other is SoftShadowBorder && super == other && listEquals(other.shadows, shadows);

  @override
  int get hashCode => Object.hash(super.hashCode, Object.hashAll(shadows));
}
