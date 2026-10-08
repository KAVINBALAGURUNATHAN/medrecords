import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/utils/date_format.dart';

/// WCAG 2.x relative luminance of an opaque colour.
double _luminance(Color c) {
  double channel(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// WCAG contrast ratio between two opaque colours (1 to 21).
double contrastRatio(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('type scale for older readers', () {
    // As screens see it: Theme.of() merges in the platform's type geometry.
    final text = ThemeData.localize(AppTheme.light(), Typography.englishLike2021).textTheme;

    test('body text is at least 16sp with a comfortable line height', () {
      for (final (name, style) in [('bodyLarge', text.bodyLarge), ('bodyMedium', text.bodyMedium)]) {
        expect(style!.fontSize, greaterThanOrEqualTo(16), reason: name);
        expect(style.height, greaterThanOrEqualTo(1.35), reason: name);
      }
    });

    test('secondary text is at least 14sp and nothing is below 12sp', () {
      expect(text.bodySmall!.fontSize, greaterThanOrEqualTo(14));
      expect(text.labelMedium!.fontSize, greaterThanOrEqualTo(14));
      for (final style in [
        text.displayLarge, text.displayMedium, text.displaySmall, //
        text.headlineLarge, text.headlineMedium, text.headlineSmall,
        text.titleLarge, text.titleMedium, text.titleSmall,
        text.bodyLarge, text.bodyMedium, text.bodySmall,
        text.labelLarge, text.labelMedium, text.labelSmall,
      ]) {
        expect(style!.fontSize, greaterThanOrEqualTo(12));
      }
    });

    test('titles are clearly bigger than body text', () {
      expect(text.titleMedium!.fontSize, greaterThan(text.bodyMedium!.fontSize!));
      expect(text.titleLarge!.fontSize, greaterThan(text.titleMedium!.fontSize!));
      expect(text.headlineSmall!.fontSize, greaterThan(text.titleLarge!.fontSize!));
    });

    test('buttons are at least 48dp tall; main buttons 56dp', () {
      final theme = AppTheme.light();
      Size? min(ButtonStyle? s) => s?.minimumSize?.resolve({});
      expect(min(theme.filledButtonTheme.style)!.height, greaterThanOrEqualTo(56));
      expect(min(theme.outlinedButtonTheme.style)!.height, greaterThanOrEqualTo(56));
      expect(min(theme.textButtonTheme.style)!.height, greaterThanOrEqualTo(48));
    });
  });

  group('contrast (WCAG AA, 4.5:1 for text)', () {
    const surfaces = {
      'card': AppColors.card,
      'background': AppColors.background,
      'lightBlue': AppColors.lightBlue,
    };
    const texts = {
      'text': AppColors.text,
      'textSecondary': AppColors.textSecondary,
      'navy': AppColors.navy,
      'primary': AppColors.primary,
      'errorStrong': AppColors.errorStrong,
    };

    for (final MapEntry(key: textName, value: fg) in texts.entries) {
      for (final MapEntry(key: surfaceName, value: bg) in surfaces.entries) {
        test('$textName on $surfaceName', () {
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(4.5));
        });
      }
    }

    test('white on filled buttons', () {
      expect(contrastRatio(Colors.white, AppColors.primary), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(Colors.white, AppColors.errorStrong), greaterThanOrEqualTo(4.5));
    });

    test('the ratio helper matches known values', () {
      expect(contrastRatio(Colors.black, Colors.white), closeTo(21, 0.01));
      expect(contrastRatio(Colors.white, Colors.white), closeTo(1, 0.01));
    });
  });

  group('relative dates', () {
    final now = DateTime(2026, 10, 6, 15, 30);

    test('within a week', () {
      expect(relativeDay(DateTime(2026, 10, 6, 8), now: now), 'Today');
      expect(relativeDay(DateTime(2026, 10, 5, 23), now: now), 'Yesterday');
      expect(relativeDay(DateTime(2026, 10, 3), now: now), '3 days ago');
      expect(relativeDay(DateTime(2026, 9, 30), now: now), '6 days ago');
      expect(relativeDay(DateTime(2026, 10, 7), now: now), 'Tomorrow');
      expect(relativeDay(DateTime(2026, 10, 9), now: now), 'In 3 days');
    });

    test('further away there is no relative label', () {
      expect(relativeDay(DateTime(2026, 9, 29), now: now), isNull);
      expect(relativeDay(DateTime(2026, 10, 13), now: now), isNull);
      expect(relativeDay(DateTime(2025, 10, 6), now: now), isNull);
      // Documents: past only. Appointments: coming days only.
      expect(relativePastDay(DateTime(2026, 10, 6, 8), now: now), 'Today');
      expect(relativePastDay(DateTime(2026, 10, 5), now: now), 'Yesterday');
      expect(relativePastDay(DateTime(2026, 10, 3), now: now), '3 days ago');
      expect(relativePastDay(DateTime(2026, 10, 7), now: now), isNull);
      expect(relativeFutureDay(DateTime(2026, 10, 6, 23), now: now), 'Today');
      expect(relativeFutureDay(DateTime(2026, 10, 7), now: now), 'Tomorrow');
      expect(relativeFutureDay(DateTime(2026, 10, 9), now: now), 'In 3 days');
      expect(relativeFutureDay(DateTime(2026, 10, 5), now: now), isNull);
      expect(relativeFutureDay(DateTime(2026, 10, 13), now: now), isNull);
    });
  });
}
