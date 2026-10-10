import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';
import 'app_clock.dart';

/// Dates in the app's language (English, or Tamil month names). [locale]
/// defaults to the language the user picked ([currentLocaleName]).
String _format(String pattern, DateTime d, String? locale) => DateFormat(pattern, locale ?? currentLocaleName).format(d);

/// e.g. "28 September 2026"
String formatLongDate(DateTime d, {String? locale}) => _format('d MMMM y', d, locale);

/// e.g. "September 2026"
String formatMonthYear(DateTime d, {String? locale}) => _format('MMMM y', d, locale);

/// e.g. "28 Sep 2026"
String formatShortDate(DateTime d, {String? locale}) => _format('d MMM y', d, locale);

/// e.g. "28 Sep"
String formatDayMonth(DateTime d, {String? locale}) => _format('d MMM', d, locale);

/// "Today", "Yesterday", "3 days ago", "Tomorrow", "In 3 days" for dates
/// within a week of [now]; null for anything further away, where the full
/// date alone is clearer. Compares calendar days, not hours.
String? relativeDay(DateTime d, {DateTime? now, AppLocalizations? l10n}) =>
    _relative(d, now: now, past: true, future: true, l10n: l10n);

/// For things that happened (a document's date): "Today", "Yesterday",
/// "3 days ago"; null for a future date or one more than 6 days ago.
String? relativePastDay(DateTime d, {DateTime? now, AppLocalizations? l10n}) =>
    _relative(d, now: now, past: true, future: false, l10n: l10n);

/// For things to come (an appointment): "Today", "Tomorrow", "In 3 days";
/// null for a past date or one more than 6 days ahead.
String? relativeFutureDay(DateTime d, {DateTime? now, AppLocalizations? l10n}) =>
    _relative(d, now: now, past: false, future: true, l10n: l10n);

String? _relative(DateTime d, {DateTime? now, required bool past, required bool future, AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  final n = now ?? appNow();
  // UTC midnights: day differences are exact across daylight-saving changes.
  final days = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(n.year, n.month, n.day)).inDays;
  if ((days < 0 && !past) || (days > 0 && !future)) return null;
  return switch (days) {
    0 => l.relToday,
    -1 => l.relYesterday,
    1 => l.relTomorrow,
    < -1 && >= -6 => l.relDaysAgo(-days),
    > 1 && <= 6 => l.relInDays(days),
    _ => null,
  };
}
