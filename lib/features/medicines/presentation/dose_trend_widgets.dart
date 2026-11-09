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
      DayDoseStatus.someMissed => AppIcons.error,
      DayDoseStatus.allMissed => AppIcons.cancel,
      DayDoseStatus.nothingDue => AppIcons.remove,
      DayDoseStatus.inProgress => AppIcons.moreHoriz,
    };

Color dayStatusColor(DayDoseStatus s) => switch (s) {
      DayDoseStatus.allTaken => AppColors.success,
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

/// Chart colours of the two dose outcomes. Each also has its own word
/// (legend, tiles, list chips) and the missed part a dotted fill, so colour
/// is never the only signal.
abstract final class DoseColors {
  static const taken = AppColors.primary;

  /// Muted coral (3.3:1 on white): calm, but plainly not blue.
  static const missed = Color(0xFFDB6B5E);

  /// Status chip background; chip text uses [missedText].
  static const missedChip = Color(0xFFFCECE9);

  /// Coral text on [missedChip] (5:1).
  static const missedText = AppColors.coral;
}

/// The two counted outcomes of a dose.
enum DoseKind { taken, missed }

Color doseKindColor(DoseKind k) => switch (k) {
      DoseKind.taken => DoseColors.taken,
      DoseKind.missed => DoseColors.missed,
    };

IconData doseKindIcon(DoseKind k) => switch (k) {
      DoseKind.taken => AppIcons.checkCircle,
      DoseKind.missed => AppIcons.error,
    };

String doseKindLabel(DoseKind k, AppLocalizations l) => switch (k) {
      DoseKind.taken => l.medDoseStatusTaken,
      DoseKind.missed => l.medDoseStatusMissed,
    };

int doseKindCount(DoseKind k, DoseCounts c) => switch (k) {
      DoseKind.taken => c.taken,
      DoseKind.missed => c.missed,
    };

/// Share of counted doses that were taken, as a whole percentage; null
/// when nothing was counted.
int? takenPercent(DoseCounts c) => c.total == 0 ? null : (c.taken * 100 / c.total).round();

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

/// "9 of 13 taken · 3 missed" (by-medicine rows; zero counts
/// left out).
String planCountsDotText(DoseCounts c, {AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  return [
    keepTogether(l.medTakenOfTotal(c.taken, c.total)),
    if (c.missed > 0) keepTogether(l.medCountMissed(c.missed)),
  ].join(' · ');
}

/// [DoseCounts] text for a plan row: "Name — 12 of 14 taken (2 missed)".
String planSummaryLine(String name, DoseCounts c, {AppLocalizations? l10n}) =>
    '$name — ${planCountsText(c, l10n: l10n)}';
