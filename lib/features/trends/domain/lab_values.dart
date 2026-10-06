// Strict, conservative reading of lab values and reference ranges as
// printed. Anything that is not clearly a plain number or a plain numeric
// range returns null: no flag is shown and nothing is guessed.

import '../../documents/domain/medical_details.dart';

final _number = RegExp(r'^[+-]?(\d+(\.\d+)?|\.\d+)$');
final _thousands = RegExp(r'^\d{1,3}(,\d{3})+(\.\d+)?$');
const _num = r'(\d+(?:\.\d+)?|\.\d+)';
final _between = RegExp('^$_num\\s*(?:-|–|—|to)\\s*$_num\$', caseSensitive: false);
final _below = RegExp('^(<=?|≤|less than|upto|up to)\\s*$_num\$', caseSensitive: false);
final _above = RegExp('^(>=?|≥|more than|greater than)\\s*$_num\$', caseSensitive: false);

/// The value as a number, only when it is written as a plain number
/// ("0.66", "1,200", "13"). "<5", "Positive", "12-14" give null.
double? parseLabNumber(String? text) {
  final t = text?.trim();
  if (t == null || t.isEmpty) return null;
  if (_number.hasMatch(t)) return double.parse(t);
  if (_thousands.hasMatch(t)) return double.parse(t.replaceAll(',', ''));
  return null;
}

/// A numeric reference range as printed: `a - b`, `<x` or `>x`.
class ReferenceRange {
  const ReferenceRange({this.low, this.high, this.lowInclusive = true, this.highInclusive = true})
    : assert(low != null || high != null);

  /// Null when the range has no lower bound ("<x").
  final double? low;

  /// Null when the range has no upper bound (">x").
  final double? high;
  final bool lowInclusive;
  final bool highInclusive;

  /// Parses only plain numeric ranges; anything else (units in the range,
  /// text, several ranges) gives null.
  static ReferenceRange? parse(String? text) {
    final t = text?.trim();
    if (t == null || t.isEmpty) return null;
    final between = _between.firstMatch(t);
    if (between != null) {
      final a = double.parse(between.group(1)!);
      final b = double.parse(between.group(2)!);
      if (a > b) return null;
      return ReferenceRange(low: a, high: b);
    }
    final below = _below.firstMatch(t);
    if (below != null) {
      final op = below.group(1)!.toLowerCase();
      return ReferenceRange(high: double.parse(below.group(2)!), highInclusive: op != '<' && op != 'less than');
    }
    final above = _above.firstMatch(t);
    if (above != null) {
      final op = above.group(1)!.toLowerCase();
      return ReferenceRange(
        low: double.parse(above.group(2)!),
        lowInclusive: op != '>' && op != 'more than' && op != 'greater than',
      );
    }
    return null;
  }

  RangePosition positionOf(double value) {
    final lo = low;
    final hi = high;
    if (lo != null && (lowInclusive ? value < lo : value <= lo)) return RangePosition.low;
    if (hi != null && (highInclusive ? value > hi : value >= hi)) return RangePosition.high;
    return RangePosition.within;
  }
}

enum RangePosition { low, within, high }

/// High / Low against the printed reference range, only when both the
/// value and the range are plainly numeric. Null otherwise (no flag).
RangePosition? rangePositionOf(LabResult result) {
  final value = parseLabNumber(result.value);
  if (value == null) return null;
  final range = ReferenceRange.parse(result.referenceRange);
  if (range == null) return null;
  return range.positionOf(value);
}

/// Key for matching the same test across reports: case and punctuation
/// ignored, and a trailing specimen such as ", SERUM" dropped.
String normalizeTestName(String name) {
  final lower = name.toLowerCase().trim();
  final stripped = lower.replaceFirst(_trailingSpecimen, '');
  final key = stripped.replaceAll(_nonAlnum, '');
  return key.isEmpty ? lower.replaceAll(_nonAlnum, '') : key;
}

// Compiled once: these run for every lab row of every card and chart.
final _trailingSpecimen = RegExp(r'(^|[\s,(\-]+)(whole blood|serum|plasma|blood|urine)\)?\s*$');
final _nonAlnum = RegExp(r'[^a-z0-9]+');
final _leadingPunct = RegExp(r'^[.\-:,\s]+');
final _displaySpecimen = RegExp(r'[\s,(\-]+(whole blood|serum|plasma|blood|urine)\)?\s*$', caseSensitive: false);
final _spaceBeforePunct = RegExp(r'\s+(?=[.,])');
final _dotBeforeCommaOrEnd = RegExp(r'\.(?=,|$)');
final _shortNameDash = RegExp(r'^(\S{2,7})\s+-\s+');
final _nonLetters = RegExp('[^A-Za-z]');
final _nonCaps = RegExp('[^A-Z]');
final _word = RegExp(r'[A-Za-z][A-Za-z0-9/]*');
final _digit = RegExp(r'\d');

/// For each lab row, the index of an earlier row with the same test,
/// result and unit (reports often repeat a test in several panels), or
/// null. Rows without a result are never marked as repeats.
List<int?> repeatedRowIndexes(List<LabResult> results) {
  String key(LabResult r) =>
      [normalizeTestName(r.testName), (r.value ?? '').trim(), (r.unit ?? '').trim().toLowerCase()].join('|');
  final firstSeen = <String, int>{};
  final out = <int?>[];
  for (final (i, r) in results.indexed) {
    if ((r.value ?? '').trim().isEmpty) {
      out.add(null);
      continue;
    }
    final k = key(r);
    out.add(firstSeen[k]);
    firstSeen.putIfAbsent(k, () => i);
  }
  return out;
}

/// A test name as printed ("UREA. , SERUM", ".eGFR - ESTIMATED GLOMERULAR
/// FILTRATION RATE") made readable for a card ("Urea", "eGFR"). Display
/// only: the saved value is never changed.
String displayTestName(String name) {
  var n = name.trim().replaceFirst(_leadingPunct, '');
  n = n.replaceFirst(_displaySpecimen, '');
  n = n.replaceAll(_spaceBeforePunct, '').replaceAll(_dotBeforeCommaOrEnd, '').trim();
  // "eGFR - ESTIMATED ..." -> the short name before the dash.
  final dash = _shortNameDash.firstMatch(n);
  if (dash != null) n = dash[1]!;
  final letters = n.replaceAll(_nonLetters, '');
  final caps = letters.replaceAll(_nonCaps, '').length;
  if (letters.isEmpty || caps / letters.length <= 0.8) return n;
  // Title-case shouted names, keeping short codes (BUN, TSH, A/G, HDL).
  return n.splitMapJoin(
    _word,
    onMatch: (m) {
      final w = m[0]!;
      if (w.length <= 3 || w.contains('/') || _digit.hasMatch(w)) return w;
      return w[0] + w.substring(1).toLowerCase();
    },
  );
}
