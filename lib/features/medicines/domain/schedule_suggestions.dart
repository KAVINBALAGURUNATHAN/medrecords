import 'dose_time.dart';

// Suggestions read from what is written on a prescription. They are only
// ever shown as editable suggestions: the user confirms every time and date.
// When the text is not clearly understood, nothing is suggested.

/// Default clock times for the parts of the day. Suggestions only.
abstract final class DaySlots {
  static const morning = DoseTime(8, 0);
  static const afternoon = DoseTime(13, 0);
  static const evening = DoseTime(18, 0);
  static const night = DoseTime(21, 0);

  /// QID / four times a day: spread over the waking day.
  static const fourTimes = [DoseTime(8, 0), DoseTime(12, 0), DoseTime(16, 0), DoseTime(20, 0)];
}

/// The user's usual clock times for the four parts of the day (Settings →
/// Reminders → Usual times). Used for new plans only: saved plans keep
/// their exact times.
class UsualTimes {
  const UsualTimes({
    this.morning = DaySlots.morning,
    this.afternoon = DaySlots.afternoon,
    this.evening = DaySlots.evening,
    this.night = DaySlots.night,
  });

  static const defaults = UsualTimes();

  final DoseTime morning;
  final DoseTime afternoon;
  final DoseTime evening;
  final DoseTime night;

  /// Morning, afternoon, evening, night.
  List<DoseTime> get all => [morning, afternoon, evening, night];

  /// The time for part [index] (0 morning … 3 night).
  DoseTime at(int index) => all[index];

  UsualTimes withAt(int index, DoseTime t) => UsualTimes(
        morning: index == 0 ? t : morning,
        afternoon: index == 1 ? t : afternoon,
        evening: index == 2 ? t : evening,
        night: index == 3 ? t : night,
      );

  /// "08:00,13:00,18:00,21:00"
  String encode() => all.map((t) => t.format()).join(',');

  /// Reads [encode]d text; the defaults when it is missing or invalid.
  static UsualTimes decode(String? text) {
    final parts = text?.split(',') ?? const [];
    if (parts.length != 4) return defaults;
    final times = [for (final p in parts) DoseTime.tryParse(p)];
    if (times.any((t) => t == null)) return defaults;
    return UsualTimes(morning: times[0]!, afternoon: times[1]!, evening: times[2]!, night: times[3]!);
  }

  /// A suggested time ([DaySlots] default) moved to the user's usual time
  /// for that part of the day; any other time unchanged.
  DoseTime remap(DoseTime t) {
    if (t == DaySlots.morning) return morning;
    if (t == DaySlots.afternoon) return afternoon;
    if (t == DaySlots.evening) return evening;
    if (t == DaySlots.night) return night;
    return t;
  }

  @override
  bool operator ==(Object other) => other is UsualTimes && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}

/// Suggested reminder times for one medicine.
class ScheduleSuggestion {
  const ScheduleSuggestion({required this.times, required this.asNeeded, this.basis});

  /// Nothing recognised: the user chooses the times (or none).
  static const none = ScheduleSuggestion(times: [], asNeeded: false);

  final List<DoseTime> times;

  /// SOS / PRN: taken only when needed, so no reminders.
  final bool asNeeded;

  /// The text the suggestion was read from, as written ("1-0-1", "BD").
  final String? basis;

  bool get hasSuggestion => asNeeded || times.isNotEmpty;
}

final _asNeeded = RegExp(
  r'\b(sos|prn|as needed|as required|when needed|when required|if needed|if required|if necessary|as and when|on demand)\b',
);

/// Schedules that are not once-or-more every day. Daily reminders would be
/// wrong for them, so nothing is suggested.
final _notDaily = RegExp(
  r'\b(weekly|monthly|fortnightly|alternate|every other|stat|q\s?\d+\s?h|hourly)\b'
  r'|\bevery\s+\d+\s*(hours?|hrs?|h|days?|weeks?|months?)\b'
  r'|\b(once|twice|thrice|times?)\s+(a|per|in a|each|every)\s+(week|month)\b'
  r'|\bper\s+(week|month)\b'
  r'|\b(on|every)\s+(mon|tues|wednes|thurs|fri|satur|sun)days?\b',
);

const _dashPart = r'(\d(?:[./]\d)?|½|¼|¾)';
final _dashPattern = RegExp(
  '(?<![\\d.])$_dashPart\\s*-\\s*$_dashPart\\s*-\\s*$_dashPart(?:\\s*-\\s*$_dashPart)?(?![\\d])',
);

/// The parts of the first dose pattern written in [text] ("1-0-1" ->
/// ["1", "0", "1"], "½-0-½-1" -> four parts), or null when there is none.
List<String>? dosePatternParts(String text) {
  final m = _dashPattern.firstMatch(text);
  if (m == null) return null;
  return [for (var i = 1; i <= 4; i++) ?m.group(i)];
}

final _count4 = RegExp(r'\b(qid|qds|four times|4 times|4\s?x)\b');
final _count3 = RegExp(r'\b(tds|tid|thrice|three times|3 times|3\s?x)\b');
final _count2 = RegExp(r'\b(bd|bid|twice|two times|2 times|2\s?x)\b');
final _count1 = RegExp(r'\b(od|qd|once|one time|1 time|1\s?x)\b');
final _daily = RegExp(r'\b(daily|every day|a day|per day)\b');

final _morning = RegExp(r'\b(morning|mane|breakfast time)\b');
final _afternoon = RegExp(r'\b(afternoon|noon|lunch time)\b');
final _evening = RegExp(r'\b(evening)\b');
final _night = RegExp(r'\b(night|nightly|bedtime|bed time|hs|nocte)\b');

/// Suggests reminder times from a written frequency (and, for a dose
/// pattern such as "1-0-1", the dosage when the frequency is empty).
///
/// OD -> morning; BD -> morning + night; TDS -> morning, afternoon, night;
/// QID -> four times; HS -> night; 1-0-1 -> morning + night (and other
/// dose patterns); SOS / PRN -> as needed (no reminders); anything not
/// clearly understood -> no suggestion.
ScheduleSuggestion suggestSchedule(String? frequency, {String? dosage}) {
  final written = frequency?.trim() ?? '';
  final fromFrequency = written.isEmpty ? null : _suggestFrom(written);
  if (fromFrequency != null) return fromFrequency;
  // Dose patterns are sometimes written in the dosage column.
  final dose = dosage?.trim() ?? '';
  if (dose.isNotEmpty && _dashPattern.hasMatch(dose)) {
    final s = _fromDashes(_dashPattern.firstMatch(dose)!, dose);
    if (s != null) return s;
  }
  return ScheduleSuggestion.none;
}

ScheduleSuggestion? _suggestFrom(String written) {
  final text = _normalize(written);
  if (_asNeeded.hasMatch(text)) {
    return ScheduleSuggestion(times: const [], asNeeded: true, basis: written);
  }
  if (_notDaily.hasMatch(text)) return null;

  final dashes = _dashPattern.firstMatch(written);
  if (dashes != null) return _fromDashes(dashes, written);

  final slots = <DoseTime>[
    if (_morning.hasMatch(text)) DaySlots.morning,
    if (_afternoon.hasMatch(text)) DaySlots.afternoon,
    if (_evening.hasMatch(text)) DaySlots.evening,
    if (_night.hasMatch(text)) DaySlots.night,
  ];
  final counts = [
    if (_count4.hasMatch(text)) 4,
    if (_count3.hasMatch(text)) 3,
    if (_count2.hasMatch(text)) 2,
    if (_count1.hasMatch(text)) 1,
  ];
  // Two different counts ("once or twice") are unclear: no suggestion.
  final count = switch (counts) {
    // "Daily" alone means once a day; with parts of the day named, those decide.
    [] => slots.isEmpty && _daily.hasMatch(text) ? 1 : null,
    [final c] => c,
    _ => -1,
  };
  if (count == -1) return null;

  if (slots.isNotEmpty && (count == null || count == slots.length)) {
    return ScheduleSuggestion(times: slots, asNeeded: false, basis: written);
  }
  final times = switch (count) {
    1 => [DaySlots.morning],
    2 => [DaySlots.morning, DaySlots.night],
    3 => [DaySlots.morning, DaySlots.afternoon, DaySlots.night],
    4 => DaySlots.fourTimes,
    _ => const <DoseTime>[],
  };
  if (times.isEmpty) return null;
  return ScheduleSuggestion(times: times, asNeeded: false, basis: written);
}

ScheduleSuggestion? _fromDashes(RegExpMatch m, String written) {
  final parts = [for (var i = 1; i <= 4; i++) ?m.group(i)];
  final slotTimes = parts.length == 4
      ? const [DaySlots.morning, DaySlots.afternoon, DaySlots.evening, DaySlots.night]
      : const [DaySlots.morning, DaySlots.afternoon, DaySlots.night];
  final times = [
    for (final (i, p) in parts.indexed)
      if (_isNonZero(p)) slotTimes[i],
  ];
  if (times.isEmpty) return null;
  return ScheduleSuggestion(times: times, asNeeded: false, basis: written);
}

bool _isNonZero(String part) {
  if (part == '½' || part == '¼' || part == '¾') return true;
  return RegExp(r'[1-9]').hasMatch(part);
}

/// Lower case, abbreviation dots removed ("B.D." -> "bd"), words for
/// small numbers turned into digits for period parsing.
String _normalize(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'(?<=[a-z])\.(?=[a-z]|\s|$)'), '').replaceAll(RegExp(r'\s+'), ' ').trim();

// ---------------------------------------------------------------------------
// Periods: "x 5 days", "for 2 weeks", "30d", "3 months", "2/52".

enum _Unit { day, week, month }

const _numberWords = {
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, 'six': 6, 'seven': 7, //
  'eight': 8, 'nine': 9, 'ten': 10, 'eleven': 11, 'twelve': 12, 'fourteen': 14, 'fifteen': 15,
  'twenty': 20, 'thirty': 30, 'a': 1, 'an': 1,
};

final _period = RegExp(
  r'(\d+)\s*(days?|d|weeks?|wks?|w|months?|mths?|mos?|m)\b',
);
final _medicalNotation = RegExp(r'\b(\d+)\s*/\s*(52|12|7)\b');

/// The single period written in [text], or null when there is none or
/// more than one (then the meaning is unclear).
(int, _Unit)? _parsePeriod(String text) {
  var s = text.toLowerCase();
  s = s.replaceAllMapped(
    RegExp(r'\b(one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|fourteen|fifteen|twenty|thirty|an?)\s+(?=(days?|weeks?|months?)\b)'),
    (m) => '${_numberWords[m.group(1)]} ',
  );
  final found = <(int, _Unit)>[];
  for (final m in _medicalNotation.allMatches(s)) {
    final unit = switch (m.group(2)) { '52' => _Unit.week, '12' => _Unit.month, _ => _Unit.day };
    found.add((int.parse(m.group(1)!), unit));
  }
  final rest = s.replaceAll(_medicalNotation, ' ');
  for (final m in _period.allMatches(rest)) {
    final u = m.group(2)!;
    final unit = u.startsWith('d')
        ? _Unit.day
        : u.startsWith('w')
            ? _Unit.week
            : _Unit.month;
    found.add((int.parse(m.group(1)!), unit));
  }
  if (found.length != 1) return null;
  final (n, unit) = found.single;
  final days = switch (unit) { _Unit.day => n, _Unit.week => n * 7, _Unit.month => n * 31 };
  if (n <= 0 || days > 3660) return null;
  return found.single;
}

/// Unit of a course length.
enum CourseUnit { day, week, month }

/// The single course length written in [text] ("x 5 days" -> (5, day),
/// "2/52" -> (2, week)), or null when there is none or more than one.
(int, CourseUnit)? coursePeriod(String text) {
  final p = _parsePeriod(text);
  if (p == null) return null;
  final (n, unit) = p;
  return (n, switch (unit) { _Unit.day => CourseUnit.day, _Unit.week => CourseUnit.week, _Unit.month => CourseUnit.month });
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _addPeriod(DateTime start, (int, _Unit) period) {
  final (n, unit) = period;
  final d = _dateOnly(start);
  return switch (unit) {
    _Unit.day => DateTime(d.year, d.month, d.day + n),
    _Unit.week => DateTime(d.year, d.month, d.day + 7 * n),
    _Unit.month => _addMonths(d, n),
  };
}

/// Same day of month n months later, clamped to the month's last day.
DateTime _addMonths(DateTime d, int n) {
  final firstOfTarget = DateTime(d.year, d.month + n, 1);
  final lastDay = DateTime(firstOfTarget.year, firstOfTarget.month + 1, 0).day;
  return DateTime(firstOfTarget.year, firstOfTarget.month, d.day > lastDay ? lastDay : d.day);
}

final _openEnded = RegExp(r'\b(continue|continuous|long term|long-term|lifelong|life long|ongoing|till|until|indefinite)\b');

/// Suggested last day of a course: [duration] counted from [start] (the
/// prescription date), so "x 5 days" from 16 May ends on 20 May. Null when
/// [start] is unknown or the duration is not clearly a single period.
DateTime? suggestEndDate(String? duration, DateTime? start) {
  if (start == null || duration == null || duration.trim().isEmpty) return null;
  if (_openEnded.hasMatch(duration.toLowerCase())) return null;
  final period = _parsePeriod(duration);
  if (period == null) return null;
  final after = _addPeriod(start, period);
  return DateTime(after.year, after.month, after.day - 1);
}

/// Suggested follow-up date from instructions such as "review after 2
/// weeks" or "4 wks", counted from the document date [from]. Null when
/// either is missing or the text has no single clear period.
DateTime? suggestFollowUpDate(String? instructions, DateTime? from) {
  if (from == null || instructions == null || instructions.trim().isEmpty) return null;
  final period = _parsePeriod(instructions);
  if (period == null) return null;
  return _addPeriod(from, period);
}

/// [months] after [from] at 9:00 (repeat-test quick picks).
DateTime monthsLaterAtNine(DateTime from, int months) {
  final d = _addMonths(_dateOnly(from), months);
  return DateTime(d.year, d.month, d.day, 9);
}
