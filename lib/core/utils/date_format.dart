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
