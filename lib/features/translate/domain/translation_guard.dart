// Safety guards for machine translation of document text (pure functions).
//
// Before translating, everything that must never change is replaced by a
// numbered placeholder "[1]", "[2]"...: numbers, units, dose patterns
// (1-0-1, ½-0-½), durations (5 days, x 5d), dates, times, and names that
// stay as written (medicines, tests, doctor, hospital, patient). After
// translating, every placeholder must come back exactly once and no other
// number may appear; otherwise the translation is rejected and not shown.

/// Text with the protected pieces replaced by placeholders.
class ProtectedText {
  const ProtectedText(this.original, this.masked, this.tokens);

  final String original;

  /// [original] with placeholders "[1]".."[n]".
  final String masked;

  /// The protected pieces as written; tokens[i] is placeholder i + 1.
  final List<String> tokens;
}

const _months = 'jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec';
const _monthWord = '(?:$_months)[a-z]*\\.?';
const _numberChars = '0-9½¼¾⅓⅔⅛';
const _units =
    r'mg/dl|g/dl|gm/dl|mmol/l|meq/l|µmol/l|umol/l|ng/ml|pg/ml|µg/ml|ug/ml|mcg/ml|mg/l|iu/l|iu/ml|miu/ml|µiu/ml|uiu/ml|u/l|'
    r'mm/hr|mm hg|mmhg|bpm|/min|cells/cumm|/cumm|/hpf|lakhs?/cumm|lakhs?|million/cumm|'
    r'mcg|µg|ug|mg|gm|g|kg|ml|l|iu|units?|u|meq|mmol|%|cm|mm|°f|°c|f|c|puffs?|drops?|tabs?|caps?';

final _patterns = <RegExp>[
  // Dates: 12/03/2026, 12-3-26, 12.03.2026
  RegExp(r'(?<![\w/.\-])\d{1,2}[/.\-]\d{1,2}[/.\-]\d{2,4}(?![\w/.\-])'),
  // 5th March 2026, 5 Mar, 5-Mar-2026
  RegExp('(?<![\\w])\\d{1,2}(?:st|nd|rd|th)?[\\s\\-]*$_monthWord(?:[\\s,\\-]*\\d{2,4})?(?![a-z0-9])', caseSensitive: false),
  // March 5, 2026 / March 2026
  RegExp('(?<![a-z])$_monthWord\\s+\\d{1,4}(?:st|nd|rd|th)?(?:,?\\s+\\d{4})?(?![a-z0-9])', caseSensitive: false),
  // Dose patterns: 1-0-1, ½-0-½, 1-1-1-1, 0-0-1
  RegExp('(?<![\\w.])[$_numberChars]+(?:\\.\\d+)?(?:\\s*-\\s*[$_numberChars]+(?:\\.\\d+)?){2,3}(?![\\w.])'),
  // Durations: x 5d, × 5 days, 5 days, 2 weeks, 3 months
  RegExp(r'(?<![a-z])[x×]\s*\d+\s*(?:d|days?|w|wks?|weeks?|m|mo|months?)?(?![a-z])', caseSensitive: false),
  RegExp(
    r'(?<![\w.])\d+(?:\.\d+)?\s*(?:days?|weeks?|wks?|months?|mths?|years?|yrs?|hours?|hrs?|minutes?|mins?)(?![a-z])',
    caseSensitive: false,
  ),
  // Times: 8 am, 9:30 PM, 21:00
  RegExp(r'(?<![\w.:])\d{1,2}(?::\d{2})?\s*(?:am|pm|a\.m\.|p\.m\.)', caseSensitive: false),
  RegExp(r'(?<![\w.:])\d{1,2}:\d{2}(?![\w:])'),
  // Numbers with units: 500 mg, 13.1 g/dL, 98.6°F, 5 ml, 130/80 mmHg
  RegExp('(?<![\\w.])[$_numberChars]+(?:[.,/][0-9]+)*\\s*(?:$_units)(?![a-z])', caseSensitive: false),
  // Units on their own
  RegExp('(?<![a-z/])(?:mg/dl|g/dl|mmol/l|mmhg|mcg|mg|ml|iu|meq)(?![a-z/])', caseSensitive: false),
  // Any other number, ratio or fraction: 130/80, 1,200, 0.5, ½
  RegExp('[$_numberChars]+(?:[.,/:][0-9]+)*'),
];

final _wordToken = RegExp(r'[A-Za-z0-9]+');

/// Phrases matched as whole words, ignoring case and punctuation between
/// words ("Dolo 650", "Dr. R. Kumar").
class ProtectedNames {
  ProtectedNames(Iterable<String> names) {
    for (final n in names) {
      final words = [for (final m in _wordToken.allMatches(n)) m[0]!.toLowerCase()];
      if (words.isEmpty) continue;
      // One- or two-letter words alone are too common to protect ("a", "in").
      if (words.length == 1 && words.single.length < 2) continue;
      _phrases.add(words.join(' '));
      if (words.length > _longest) _longest = words.length;
    }
  }

  final _phrases = <String>{};
  var _longest = 1;

  bool get isEmpty => _phrases.isEmpty;

  Iterable<(int, int)> spans(String text) sync* {
    final tokens = _wordToken.allMatches(text).toList();
    for (var i = 0; i < tokens.length; i++) {
      for (var n = _longest; n >= 1; n--) {
        if (i + n > tokens.length) continue;
        final key = [for (final t in tokens.sublist(i, i + n)) t[0]!.toLowerCase()].join(' ');
        if (_phrases.contains(key)) {
          yield (tokens[i].start, tokens[i + n - 1].end);
          break;
        }
      }
    }
  }
}

/// Replaces the pieces that must not change with placeholders.
/// [names]: names kept as written (medicines, tests, doctor, hospital...).
ProtectedText protectText(String text, {ProtectedNames? names, Iterable<String> extraNames = const []}) {
  final spans = <(int, int)>[];
  if (names != null) spans.addAll(names.spans(text));
  final extra = ProtectedNames(extraNames);
  if (!extra.isEmpty) spans.addAll(extra.spans(text));
  for (final p in _patterns) {
    for (final m in p.allMatches(text)) {
      if (m.end > m.start) spans.add((m.start, m.end));
    }
  }
  // Earliest first, longest first; overlapping spans are merged so a
  // piece is never cut in half.
  spans.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : b.$2.compareTo(a.$2));
  final merged = <(int, int)>[];
  for (final s in spans) {
    if (merged.isNotEmpty && s.$1 < merged.last.$2) {
      if (s.$2 > merged.last.$2) merged[merged.length - 1] = (merged.last.$1, s.$2);
    } else {
      merged.add(s);
    }
  }
  final out = StringBuffer();
  final tokens = <String>[];
  var pos = 0;
  for (final (start, end) in merged) {
    out.write(text.substring(pos, start));
    tokens.add(text.substring(start, end));
    out.write('[${tokens.length}]');
    pos = end;
  }
  out.write(text.substring(pos));
  return ProtectedText(text, out.toString(), tokens);
}

final _placeholder = RegExp(r'\[\s*(\d+)\s*\]');
final _anyDigit = RegExp('[0-9௦-௯$_numberChars]');

/// The translation with the protected pieces put back, or null when it is
/// not safe to show: a placeholder is missing, repeated or unknown, or the
/// translation has a number of its own.
String? restoreText(String translated, ProtectedText protectedText) {
  final n = protectedText.tokens.length;
  final counts = List<int>.filled(n, 0);
  for (final m in _placeholder.allMatches(translated)) {
    final i = int.parse(m.group(1)!);
    if (i < 1 || i > n) return null;
    counts[i - 1]++;
  }
  if (counts.any((c) => c != 1)) return null;
  if (_anyDigit.hasMatch(translated.replaceAll(_placeholder, ''))) return null;
  final restored = translated.replaceAllMapped(_placeholder, (m) => protectedText.tokens[int.parse(m.group(1)!) - 1]);
  if (restored.trim().isEmpty) return null;
  return isSafeTranslation(protectedText, restored) ? restored : null;
}

/// Every protected piece appears in [restored] as often as in the
/// original, unchanged, and no number was added.
bool isSafeTranslation(ProtectedText p, String restored) {
  for (final t in p.tokens.toSet()) {
    final inOriginal = p.tokens.where((x) => x == t).length;
    if (_count(restored, t) < inOriginal) return false;
  }
  final originalDigits = _anyDigit.allMatches(p.original).length;
  final restoredDigits = _anyDigit.allMatches(restored).length;
  return originalDigits == restoredDigits;
}

int _count(String haystack, String needle) {
  if (needle.isEmpty) return 0;
  var count = 0;
  var i = haystack.indexOf(needle);
  while (i >= 0) {
    count++;
    i = haystack.indexOf(needle, i + needle.length);
  }
  return count;
}
