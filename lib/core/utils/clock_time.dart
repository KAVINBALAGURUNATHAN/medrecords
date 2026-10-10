// Time of day stored as text "HH:mm" (24-hour), e.g. a visit time.

import '../../l10n/l10n.dart';
import 'date_format.dart';

/// "9:05" / "09:05" / " 9:05 " -> "09:05"; null when blank or not a valid
/// 24-hour time.
String? normalizeClockTime(String? text) {
  final m = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*$').firstMatch(text ?? '');
  if (m == null) return null;
  final h = int.parse(m.group(1)!);
  final min = int.parse(m.group(2)!);
  if (h > 23 || min > 59) return null;
  return '${h.toString().padLeft(2, '0')}:${m.group(2)}';
}

/// "HH:mm" -> (hour, minute); null when not valid.
({int hour, int minute})? parseClockTime(String? text) {
  final t = normalizeClockTime(text);
  if (t == null) return null;
  return (hour: int.parse(t.substring(0, 2)), minute: int.parse(t.substring(3)));
}

/// "16:30" -> "4:30 PM", "09:00" -> "9:00 AM" (Tamil: "பிற்பகல் 4:30").
/// Returns [text] unchanged when it is not a valid time.
String formatClockTime12(String text, {AppLocalizations? l10n}) {
  final t = parseClockTime(text);
  if (t == null) return text;
  final l = l10n ?? currentL10n;
  final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final hm = '$h12:${t.minute.toString().padLeft(2, '0')}';
  return t.hour < 12 ? l.clockAm(hm) : l.clockPm(hm);
}

/// [date] at the "HH:mm" [time]; the date alone (midnight) when [time] is
/// null or invalid.
DateTime atClockTime(DateTime date, String? time) {
  final t = parseClockTime(time);
  return DateTime(date.year, date.month, date.day, t?.hour ?? 0, t?.minute ?? 0);
}

/// "12 Oct 2026, 10:30 AM"; just the date when there is no time.
String formatVisitDateTime(DateTime date, String? time, {AppLocalizations? l10n}) {
  final t = normalizeClockTime(time);
  return t == null
      ? formatShortDate(date, locale: l10n?.localeName)
      : '${formatShortDate(date, locale: l10n?.localeName)}, ${formatClockTime12(t, l10n: l10n)}';
}
