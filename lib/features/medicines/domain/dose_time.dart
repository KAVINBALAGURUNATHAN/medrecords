/// A time of day for a reminder (local wall-clock time). Plain Dart so the
/// domain does not depend on Flutter.
class DoseTime implements Comparable<DoseTime> {
  const DoseTime(this.hour, this.minute)
      : assert(hour >= 0 && hour < 24),
        assert(minute >= 0 && minute < 60);

  final int hour;
  final int minute;

  int get minutesOfDay => hour * 60 + minute;

  /// "08:00"
  String format() => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Parses "8:00" / "08:00"; null when not a valid time.
  static DoseTime? tryParse(String text) {
    final m = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*$').firstMatch(text);
    if (m == null) return null;
    final h = int.parse(m.group(1)!);
    final min = int.parse(m.group(2)!);
    if (h > 23 || min > 59) return null;
    return DoseTime(h, min);
  }

  /// "08:00,21:00" -> sorted, without duplicates or invalid entries.
  static List<DoseTime> parseList(String? text) {
    if (text == null || text.trim().isEmpty) return const [];
    return normalize([for (final part in text.split(',')) ?tryParse(part)]);
  }

  /// Sorted, duplicates removed.
  static List<DoseTime> normalize(Iterable<DoseTime> times) {
    final byMinute = {for (final t in times) t.minutesOfDay: t};
    final keys = byMinute.keys.toList()..sort();
    return [for (final k in keys) byMinute[k]!];
  }

  static String formatList(Iterable<DoseTime> times) => normalize(times).map((t) => t.format()).join(',');

  @override
  int compareTo(DoseTime other) => minutesOfDay.compareTo(other.minutesOfDay);

  @override
  bool operator ==(Object other) => other is DoseTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => format();
}
