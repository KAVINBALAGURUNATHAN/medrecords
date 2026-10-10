import 'app_clock.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];

/// e.g. "28 September 2026"
String formatLongDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// e.g. "September 2026"
String formatMonthYear(DateTime d) => '${_months[d.month - 1]} ${d.year}';

/// e.g. "28 Sep 2026"
String formatShortDate(DateTime d) =>
    '${d.day} ${_months[d.month - 1].substring(0, 3)} ${d.year}';

/// e.g. "28 Sep"
String formatDayMonth(DateTime d) => '${d.day} ${_months[d.month - 1].substring(0, 3)}';

/// "Today", "Yesterday", "3 days ago", "Tomorrow", "In 3 days" for dates
/// within a week of [now]; null for anything further away, where the full
/// date alone is clearer. Compares calendar days, not hours.
String? relativeDay(DateTime d, {DateTime? now}) => _relative(d, now: now, past: true, future: true);

/// For things that happened (a document's date): "Today", "Yesterday",
/// "3 days ago"; null for a future date or one more than 6 days ago.
String? relativePastDay(DateTime d, {DateTime? now}) => _relative(d, now: now, past: true, future: false);

/// For things to come (an appointment): "Today", "Tomorrow", "In 3 days";
/// null for a past date or one more than 6 days ahead.
String? relativeFutureDay(DateTime d, {DateTime? now}) => _relative(d, now: now, past: false, future: true);

String? _relative(DateTime d, {DateTime? now, required bool past, required bool future}) {
  final n = now ?? appNow();
  // UTC midnights: day differences are exact across daylight-saving changes.
  final days = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(n.year, n.month, n.day)).inDays;
  if ((days < 0 && !past) || (days > 0 && !future)) return null;
  return switch (days) {
    0 => 'Today',
    -1 => 'Yesterday',
    1 => 'Tomorrow',
    < -1 && >= -6 => '${-days} days ago',
    > 1 && <= 6 => 'In $days days',
    _ => null,
  };
}
