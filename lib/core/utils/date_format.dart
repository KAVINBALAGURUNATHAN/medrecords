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

/// "Today", "Yesterday", "3 days ago", "Tomorrow", "In 3 days" for dates
/// within a week of [now]; null for anything further away, where the full
/// date alone is clearer. Compares calendar days, not hours.
String? relativeDay(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  // UTC midnights: day differences are exact across daylight-saving changes.
  final days = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(n.year, n.month, n.day)).inDays;
  return switch (days) {
    0 => 'Today',
    -1 => 'Yesterday',
    1 => 'Tomorrow',
    < -1 && >= -6 => '${-days} days ago',
    > 1 && <= 6 => 'In $days days',
    _ => null,
  };
}
