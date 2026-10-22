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
/// ignored, and a specimen such as ", SERUM" or "Serum " / "S." dropped
/// (a urine test is told apart by [testKeyOf]).
///
/// A known abbreviation and its full form ([knownTestOf]: "eGFR", "eGFR -
/// ESTIMATED GLOMERULAR FILTRATION RATE", "Estimated Glomerular Filtration
/// Rate (eGFR)" and a name cut off where it wrapped, "eGFR - ESTIMATED
/// GLOMERULAR") give one key.
String normalizeTestName(String name) {
  final key = _rawTestKey(name);
  return _knownTestOfKey(key)?.id ?? key;
}

String _rawTestKey(String name) {
  final lower = name.toLowerCase().trim();
  final stripped = lower.replaceFirst(_trailingSpecimen, '').replaceFirst(_leadingSerum, '');
  final key = stripped.replaceAll(_nonAlnum, '');
  return key.isEmpty ? lower.replaceAll(_nonAlnum, '') : key;
}

/// A common test written as an abbreviation and/or its full form.
class KnownTest {
  const KnownTest(this.display, this.abbreviations, this.fullForms);

  /// The readable name, abbreviation with its full form once
  /// ("eGFR (Estimated Glomerular Filtration Rate)").
  final String display;

  /// Normalised abbreviations; the first is the matching key.
  final List<String> abbreviations;

  /// Normalised full forms.
  final List<String> fullForms;

  String get id => abbreviations.first;
}

// The one alias table of test names (cards, charts, groups, repeats and the
// AI / rules cross-check all use it). Only exact abbreviation / full-form
// pairs that name one test. Related but different tests (Urea vs BUN,
// Haematocrit vs PCV, direct vs calculated LDL, TLC vs WBC) are not merged.
const knownTests = <KnownTest>[
  KnownTest('eGFR (Estimated Glomerular Filtration Rate)', ['egfr'], ['estimatedglomerularfiltrationrate']),
  KnownTest('BUN (Blood Urea Nitrogen)', ['bun'], ['bloodureanitrogen', 'ureanitrogen']),
  // "AG" alone is not taken as the ratio (also used for the anion gap).
  KnownTest('A/G Ratio (Albumin/Globulin Ratio)', ['agratio'],
      ['albuminglobulinratio', 'albumintoglobulinratio', 'albuminglobulinratioag']),
  KnownTest('HbA1c (Glycated Haemoglobin)', ['hba1c'],
      ['glycatedhaemoglobin', 'glycatedhemoglobin', 'glycosylatedhaemoglobin', 'glycosylatedhemoglobin']),
  KnownTest('TSH (Thyroid Stimulating Hormone)', ['tsh'], ['thyroidstimulatinghormone']),
  KnownTest('SGPT / ALT (Alanine Aminotransferase)', ['sgpt', 'alt'], ['alanineaminotransferase', 'alaninetransaminase']),
  KnownTest('SGOT / AST (Aspartate Aminotransferase)', ['sgot', 'ast'],
      ['aspartateaminotransferase', 'aspartatetransaminase']),
  KnownTest('ALP (Alkaline Phosphatase)', ['alp'], ['alkalinephosphatase']),
  KnownTest('GGT (Gamma Glutamyl Transferase)', ['ggt', 'ggtp', 'gammagt'],
      ['gammaglutamyltransferase', 'gammaglutamyltranspeptidase']),
  KnownTest('LDL (Low-Density Lipoprotein) Cholesterol', ['ldl', 'ldlc', 'ldlcholesterol', 'cholesterolldl'],
      ['lowdensitylipoprotein', 'lowdensitylipoproteincholesterol']),
  KnownTest('HDL (High-Density Lipoprotein) Cholesterol', ['hdl', 'hdlc', 'hdlcholesterol', 'cholesterolhdl'],
      ['highdensitylipoprotein', 'highdensitylipoproteincholesterol']),
  KnownTest('VLDL (Very Low-Density Lipoprotein) Cholesterol', ['vldl', 'vldlc', 'vldlcholesterol', 'cholesterolvldl'],
      ['verylowdensitylipoprotein', 'verylowdensitylipoproteincholesterol']),
  KnownTest('MCV (Mean Corpuscular Volume)', ['mcv'], ['meancorpuscularvolume']),
  KnownTest('MCH (Mean Corpuscular Haemoglobin)', ['mch'], ['meancorpuscularhaemoglobin', 'meancorpuscularhemoglobin']),
  KnownTest('MCHC (Mean Corpuscular Haemoglobin Concentration)', ['mchc'],
      ['meancorpuscularhaemoglobinconcentration', 'meancorpuscularhemoglobinconcentration']),
  KnownTest('PCV (Packed Cell Volume)', ['pcv'], ['packedcellvolume']),
  KnownTest('RBC (Red Blood Cell) Count', ['rbc', 'rbccount', 'totalrbccount'],
      ['redbloodcellcount', 'redbloodcells', 'redbloodcell']),
  KnownTest('WBC (White Blood Cell) Count', ['wbc', 'wbccount', 'totalwbccount'],
      ['whitebloodcellcount', 'whitebloodcells', 'whitebloodcell']),
  KnownTest('ESR (Erythrocyte Sedimentation Rate)', ['esr'], ['erythrocytesedimentationrate']),
  KnownTest('FBS (Fasting Blood Sugar)', ['fbs'], ['fastingbloodsugar', 'bloodsugarfasting']),
  KnownTest('PPBS (Post Prandial Blood Sugar)', ['ppbs'], ['postprandialbloodsugar', 'bloodsugarpostprandial']),
];

final Map<String, KnownTest> _knownByKey = () {
  final out = <String, KnownTest>{};
  for (final t in knownTests) {
    for (final a in t.abbreviations) {
      out[a] = t;
      for (final f in t.fullForms) {
        out[f] = t;
        out['$a$f'] = t; // "eGFR - Estimated Glomerular Filtration Rate"
        out['$f$a'] = t; // "Estimated Glomerular Filtration Rate (eGFR)"
      }
      for (final b in t.abbreviations) {
        if (a != b) out['$a$b'] = t; // "SGPT (ALT)"
      }
    }
  }
  return out;
}();

KnownTest? _knownTestOfKey(String key) {
  final hit = _knownByKey[key];
  if (hit != null) return hit;
  // An abbreviation followed by its full form cut off where the name
  // wrapped ("eGFR - ESTIMATED GLOMERULAR").
  for (final t in knownTests) {
    final a = t.abbreviations.first;
    if (!key.startsWith(a)) continue;
    final rest = key.substring(a.length);
    if (rest.length >= 6 && t.fullForms.any((f) => f.startsWith(rest))) return t;
  }
  return null;
}

/// The common test [name] is (abbreviation and/or full form, see
/// [knownTests]), or null.
KnownTest? knownTestOf(String name) => _knownTestOfKey(_rawTestKey(name));

// Compiled once: these run for every lab row of every card and chart.
// "Blood" and "urine" are not dropped in front: "Blood Sugar", "Blood Urea"
// and "Urine Glucose" are names (urine is kept apart by [testKeyOf]).
// "S." only before a word ("S. Creatinine"), never in "S.G.P.T".
final _leadingSerum = RegExp(r'^(?:(?:serum|plasma)\b|s\.(?=\s*[a-z]{3}))[\s.,:\-]*');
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

/// True when [b] is the same result as [a] printed again in the same
/// report (reports often print a test in several panels):
/// - the same test ([normalizeTestName]: abbreviation, full form and a name
///   cut off where it wrapped are one test);
/// - the same specimen: serum, plasma and blood are alike, urine is only
///   ever the same as urine (a name without a specimen is not urine);
/// - the same result: equal as numbers ("0.66" / "0.660"), or the same
///   words;
/// - the same unit, as written (spacing, case and "µ"/"²" spellings
///   ignored; never converted);
/// - the same reference range when both rows print one;
/// - the same method when both rows print one, a trailing version or year
///   ignored ("CKD-EPI Formula" / "CKD-EPI Formula 2021").
/// Anything else is a different measurement, never a repeat. Rows without a
/// result are never repeats.
bool isSameLabResult(LabResult a, LabResult b) {
  if (_plain(a.value).isEmpty || _plain(b.value).isEmpty) return false;
  if (normalizeTestName(a.testName) != normalizeTestName(b.testName)) return false;
  final ca = _isUrine(a.testName), cb = _isUrine(b.testName);
  if (ca != cb) return false;
  if (!_sameValue(a.value, b.value) || _unitKey(a.unit) != _unitKey(b.unit)) return false;
  return _sameRange(a.referenceRange, b.referenceRange) && _sameMethod(a.method, b.method);
}

bool _isUrine(String name) => specimenOf(name) == 'urine';

bool _sameValue(String? a, String? b) {
  final x = parseLabNumber(a), y = parseLabNumber(b);
  if (x != null || y != null) return x != null && y != null && x == y;
  return _plain(a) == _plain(b);
}

String _unitKey(String? u) => (u ?? '')
    .toLowerCase()
    .replaceAll(_space, '')
    .replaceAll(_micro, 'u')
    .replaceAll('²', '2')
    .replaceAll('³', '3');
final _space = RegExp(r'\s+');
final _micro = RegExp('[µμ]');

bool _sameRange(String? a, String? b) {
  if (_plain(a).isEmpty || _plain(b).isEmpty) return true;
  final x = ReferenceRange.parse(a), y = ReferenceRange.parse(b);
  if (x != null && y != null) {
    return x.low == y.low && x.high == y.high && x.lowInclusive == y.lowInclusive && x.highInclusive == y.highInclusive;
  }
  return _plain(a) == _plain(b);
}

/// A method without a trailing version or year ("CKD-EPI Formula 2021",
/// "CKD-EPI (2009)", "IFCC v2" -> as without it).
String _methodKey(String? m) => _plain((m ?? '').trim().replaceFirst(_methodVersion, ''));
final _methodVersion = RegExp(
  r'[\s,\-]*\(?\s*(?:(?:v|ver|version)\.?\s*\d+(?:\.\d+)*|(?:19|20)\d{2})\s*\)?\s*$',
  caseSensitive: false,
);

bool _sameMethod(String? a, String? b) {
  if (_plain(a).isEmpty || _plain(b).isEmpty) return true;
  return _methodKey(a) == _methodKey(b);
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

  /// Provenance / distinguishing note ("Page 2", "Method: Jaffe"), or
  /// null.
  final String? note;
}

/// The rows to show for [results]: repeats of the same result
/// ([isSameLabResult]; rows saved before repeats were merged at extraction)
/// are shown once, as the first printing, without a note; tests with the
/// same name but a different result, unit, specimen, range or method are
/// shown separately with what tells them apart. Page numbers are mentioned
/// only when the rows come from more than one page. Stored rows are never
/// removed.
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
      } else if (_plain(r.method).isNotEmpty && others.any((o) => _methodKey(o.method) != _methodKey(r.method))) {
        parts.add(l.trendsMethod(r.method!.trim()));
      } else if (!(multiPage && r.page != null && others.any((o) => o.page != r.page))) {
        parts.add(l.trendsAnotherResult);
      }
    }
    out.add(LabRowDisplay(result: r, index: i, note: parts.isEmpty ? null : parts.join(' · ')));
  }
  return out;
}

/// A test name as printed ("UREA. , SERUM", ".eGFR - ESTIMATED GLOMERULAR
/// FILTRATION RATE") made readable for a card ("Urea", "eGFR (Estimated
/// Glomerular Filtration Rate)"). Display only: the saved value is never
/// changed.
String displayTestName(String name) {
  var n = name.trim().replaceFirst(_leadingPunct, '');
  n = n.replaceFirst(_displaySpecimen, '');
  n = n.replaceAll(_spaceBeforePunct, '').replaceAll(_dotBeforeCommaOrEnd, '').trim();
  // A known abbreviation: shown with its full form once.
  final known = knownTestOf(n);
  if (known != null) return known.display;
  // "eGFR - ESTIMATED ..." -> the short name before the dash.
  final dash = _shortNameDash.firstMatch(n);
  if (dash != null) {
    n = dash[1]!;
    final short = knownTestOf(n);
    if (short != null) return short.display;
  }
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
