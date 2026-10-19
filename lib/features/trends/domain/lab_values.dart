// Strict, conservative reading of lab values and reference ranges as
// printed. Anything that is not clearly a plain number or a plain numeric
// range returns null: no flag is shown and nothing is guessed.

import '../../documents/domain/medical_details.dart';
import '../../../l10n/l10n.dart';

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

/// The specimen written with a test name ("Glucose, Urine" -> "urine"),
/// or null.
String? specimenOf(String name) {
  final lower = name.toLowerCase();
  final trailing = _trailingSpecimen.firstMatch(lower.trim());
  if (trailing != null) return trailing.group(2);
  return _leadingSpecimen.firstMatch(lower)?.group(1);
}

// "Blood" in "Blood Urea (Nitrogen)" is part of the test's name, not the
// specimen: "BLOOD UREA NITROGEN" and "BLOOD UREA NITROGEN, SERUM" are the
// same test.
final _leadingSpecimen = RegExp(r'^\s*(serum|plasma|whole blood|blood|urine)\b(?!\s+urea\b)');

String _plain(String? s) => (s ?? '').toLowerCase().replaceAll(_nonAlnumKeepDot, '');
final _nonAlnumKeepDot = RegExp(r'[^a-z0-9.%<>]+');

/// True when [b] is the same result as [a] printed again: same test (and
/// specimen), same result and same unit, and the same reference range and
/// method when both rows print one. A different value, unit, specimen,
/// range or method is a different measurement, never a repeat. Rows
/// without a result are never repeats.
bool isSameLabResult(LabResult a, LabResult b) {
  if (_plain(a.value).isEmpty || _plain(b.value).isEmpty) return false;
  if (normalizeTestName(a.testName) != normalizeTestName(b.testName)) return false;
  final sa = specimenOf(a.testName), sb = specimenOf(b.testName);
  if (sa != null && sb != null && sa != sb) return false;
  if (_plain(a.value) != _plain(b.value) || _plain(a.unit) != _plain(b.unit)) return false;
  bool differs(String? x, String? y) => _plain(x).isNotEmpty && _plain(y).isNotEmpty && _plain(x) != _plain(y);
  return !differs(a.referenceRange, b.referenceRange) && !differs(a.method, b.method);
}

/// For each lab row, the index of the earlier row it repeats exactly
/// ([isSameLabResult]; reports often print a test in several panels), or
/// null. All rows stay stored; this only drives display and counting.
List<int?> repeatedRowIndexes(List<LabResult> results) {
  final out = <int?>[];
  for (final (i, r) in results.indexed) {
    int? first;
    for (var j = 0; j < i && first == null; j++) {
      if (out[j] == null && isSameLabResult(results[j], r)) first = j;
    }
    out.add(first);
  }
  return out;
}

/// One row of a document's lab results as shown on the details screen.
class LabRowDisplay {
  const LabRowDisplay({required this.result, required this.index, this.note});

  final LabResult result;

  /// Position of [result] in the stored rows.
  final int index;

  /// Provenance / distinguishing note ("Page 2 · Also printed on page 4"),
  /// or null.
  final String? note;
}

/// The rows to show for [results]: exact repeats ([isSameLabResult]) are
/// collapsed into the first row with a note saying where they were printed
/// again; tests with the same name but a different result, unit, specimen,
/// range or method are shown separately with what tells them apart. Page
/// numbers are mentioned only when the rows come from more than one page.
List<LabRowDisplay> labRowsForDisplay(List<LabResult> results, {AppLocalizations? l10n}) {
  final l = l10n ?? currentL10n;
  final repeats = repeatedRowIndexes(results);
  final pages = {for (final r in results) ?r.page};
  final multiPage = pages.length > 1;
  final shown = [
    for (var i = 0; i < results.length; i++)
      if (repeats[i] == null) i,
  ];
  final out = <LabRowDisplay>[];
  for (final i in shown) {
    final r = results[i];
    final parts = <String>[];
    if (multiPage && r.page != null) parts.add(l.trendsPage(r.page!));
    // Same test shown more than once: say what differs.
    final others = [
      for (final j in shown)
        if (j != i && normalizeTestName(results[j].testName) == normalizeTestName(r.testName)) results[j],
    ];
    if (others.isNotEmpty) {
      final specimen = specimenOf(r.testName);
      if (specimen != null && others.any((o) => specimenOf(o.testName) != null && specimenOf(o.testName) != specimen)) {
        parts.add(l.trendsSpecimen('${specimen[0].toUpperCase()}${specimen.substring(1)}'));
      } else if (_plain(r.method).isNotEmpty && others.any((o) => _plain(o.method) != _plain(r.method))) {
        parts.add(l.trendsMethod(r.method!.trim()));
      } else if (!(multiPage && r.page != null && others.any((o) => o.page != r.page))) {
        parts.add(l.trendsAnotherResult);
      }
    }
    final copies = [
      for (final (j, rep) in repeats.indexed)
        if (rep == i) results[j],
    ];
    if (copies.isNotEmpty) {
      final otherPages = {
        for (final c in copies)
          if (c.page != null && c.page != r.page) c.page!,
      }.toList()..sort();
      if (otherPages.isNotEmpty) {
        parts.add(l.trendsAlsoPrintedOn(otherPages.length, otherPages.join(', ')));
      } else {
        parts.add(
          l.trendsPrintedTimes(copies.length + 1),
        );
      }
    }
    out.add(LabRowDisplay(result: r, index: i, note: parts.isEmpty ? null : parts.join(' · ')));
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
