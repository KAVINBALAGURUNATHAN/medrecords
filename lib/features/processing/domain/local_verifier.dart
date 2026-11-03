import '../../documents/domain/field_review.dart';
import '../../documents/domain/medical_details.dart';
import '../../trends/domain/lab_values.dart';
import 'extracted_record.dart';
import 'grounding_validator.dart';
import 'text_extraction.dart';

/// Rule ids of the local verifier (stored in field_reviews.method as
/// `local_verifier:<id>`; value-free).
abstract final class VerifierRule {
  /// Two neighbouring lab rows whose results fit each other's printed
  /// ranges but not their own.
  static const swappedRows = 'swapped_rows';

  /// One misread character in a result (O for 0, l for 1, decimal comma).
  static const ocrGlyph = 'ocr_glyph';

  /// A unit with a misread final L ("mg/dI").
  static const unitText = 'unit_text';

  /// The result is not printed on (or right after) any line naming the test.
  static const noRowEvidence = 'no_row_evidence';

  /// The result is at least five times outside its own printed range.
  static const farOutsideRange = 'far_outside_range';

  /// The OCR engine reported the row's line as hard to read.
  static const lowConfidence = 'low_confidence';

  /// A lab report with no results, or a record with no date.
  static const missingRequired = 'missing_required';
}

/// One thing the verifier found about a value.
class VerifierFinding {
  const VerifierFinding({
    required this.fieldKey,
    required this.status,
    required this.rule,
    this.labIndex,
    this.part,
    this.original,
    this.corrected,
    this.evidence,
    this.page,
  });

  final String fieldKey;

  /// [FieldReviewStatus.autoCorrected] (with [corrected]),
  /// [FieldReviewStatus.needsReview] or [FieldReviewStatus.notFound].
  final FieldReviewStatus status;
  final String rule;

  /// Index of the lab row in the record, for lab findings.
  final int? labIndex;

  /// 'value' or 'unit' for lab findings.
  final String? part;
  final String? original;
  final String? corrected;

  /// The line of the document the finding rests on.
  final String? evidence;
  final int? page;

  bool get isCorrection => status == FieldReviewStatus.autoCorrected && corrected != null;
}

/// Independent, on-device checks of an extraction against the document's
/// own text and layout. Uses only what the document prints (its reference
/// ranges and units); it never calls a model and never guesses.
///
/// Corrections are made only for the strict whitelist below, where the
/// document itself shows the right value; everything else is flagged for
/// the user. Never for medicines, allergies, diagnosis, instructions,
/// follow-up or the document type: only lab result values and units.
///
/// TODO(clinical-signoff): physiological plausibility limits per test
/// (expected units, impossible values) need clinical review before they
/// can be added; until then only the report's own printed ranges are used.
class LocalVerifier {
  const LocalVerifier();

  /// ML Kit line confidence below this is "hard to read".
  static const lowConfidenceBelow = 0.7;

  /// A result this many times outside its printed range is flagged.
  static const farFactor = 5.0;

  List<VerifierFinding> verify(
    ExtractedRecord r, {
    required String text,
    List<LayoutRow> layout = const [],
    Set<String> lowConfidenceLines = const {},
    bool isLabReport = false,
  }) {
    final out = <VerifierFinding>[];
    final labs = [for (final i in r.labResults) i.value];
    final keys = FieldKeys.labRowKeys(labs.map((l) => l.testName));
    final lines = layout.isNotEmpty ? [for (final l in layout) l.text] : text.split(RegExp(r'\r?\n'));
    final lowConf = {for (final l in lowConfidenceLines) l.trim()};

    // 1. Single-token fixes first: a fixed value takes part in the checks
    // below.
    final values = [for (final l in labs) l.value];
    final glyphFixed = <int>{};
    for (final (i, l) in labs.indexed) {
      if (r.labResults[i].alternatives.isNotEmpty) continue;
      final range = ReferenceRange.parse(l.referenceRange);
      final v = l.value?.trim();
      if (v != null && range != null && parseLabNumber(v) == null) {
        final fixed = fixGlyphs(v);
        if (fixed != null) {
          values[i] = fixed;
          glyphFixed.add(i);
          out.add(VerifierFinding(
            fieldKey: FieldKeys.lab(keys[i], 'value'),
            status: FieldReviewStatus.autoCorrected,
            rule: VerifierRule.ocrGlyph,
            labIndex: i,
            part: 'value',
            original: v,
            corrected: fixed,
            evidence: _rowLine(lines, l.testName),
            page: l.page,
          ));
        }
      }
      final unit = l.unit?.trim();
      final fixedUnit = unit == null ? null : fixUnit(unit);
      if (fixedUnit != null) {
        out.add(VerifierFinding(
          fieldKey: FieldKeys.lab(keys[i], 'unit'),
          status: FieldReviewStatus.autoCorrected,
          rule: VerifierRule.unitText,
          labIndex: i,
          part: 'unit',
          original: unit,
          corrected: fixedUnit,
          evidence: _rowLine(lines, l.testName),
          page: l.page,
        ));
      }
    }

    // 2. Two neighbouring rows swapped: both results fail their own printed
    // range and both fit the other's. Only for one unambiguous pair.
    final swapped = <int>{};
    final pairs = <(int, int)>[];
    for (var i = 0; i + 1 < labs.length; i++) {
      if (_swapFits(labs[i], labs[i + 1], values[i], values[i + 1], r.labResults[i], r.labResults[i + 1])) {
        pairs.add((i, i + 1));
      }
    }
    for (final (a, b) in pairs) {
      // A row in two candidate pairs is ambiguous: no correction.
      if (pairs.where((p) => p.$1 == a || p.$2 == a || p.$1 == b || p.$2 == b).length > 1) continue;
      swapped.addAll([a, b]);
      for (final (from, to) in [(a, b), (b, a)]) {
        out.add(VerifierFinding(
          fieldKey: FieldKeys.lab(keys[from], 'value'),
          status: FieldReviewStatus.autoCorrected,
          rule: VerifierRule.swappedRows,
          labIndex: from,
          part: 'value',
          original: values[from],
          corrected: values[to],
          evidence: _rowLine(lines, labs[from].testName),
          page: labs[from].page,
        ));
      }
    }

    // 3. Flags (never corrections).
    for (final (i, l) in labs.indexed) {
      // Two readings already go to the user as they are.
      if (swapped.contains(i) || glyphFixed.contains(i) || r.labResults[i].alternatives.isNotEmpty || r.labResults[i].unreadable) continue;
      final key = FieldKeys.lab(keys[i], 'value');
      final v = values[i]?.trim();
      if (v == null || v.isEmpty) continue;
      final rowIdx = _rowIndexes(lines, l.testName);
      VerifierFinding flag(String rule, {String? evidence}) => VerifierFinding(
            fieldKey: key,
            status: FieldReviewStatus.needsReview,
            rule: rule,
            labIndex: i,
            part: 'value',
            original: l.value,
            evidence: evidence,
            page: l.page,
          );
      // Same-row evidence: the result on a line naming the test, or the
      // line right after it (a wrapped row). Not judged when the name is
      // not found as written (OCR variant): nothing to compare with.
      if (rowIdx.isNotEmpty &&
          !rowIdx.any((k) => _hasValue(lines[k], v) || (k + 1 < lines.length && _hasValue(lines[k + 1], v)))) {
        out.add(flag(VerifierRule.noRowEvidence, evidence: lines[rowIdx.first]));
        continue;
      }
      final n = parseLabNumber(v);
      final range = ReferenceRange.parse(l.referenceRange);
      if (n != null && range != null && _far(n, range)) {
        out.add(flag(VerifierRule.farOutsideRange, evidence: rowIdx.isEmpty ? null : lines[rowIdx.first]));
        continue;
      }
      final low = rowIdx.any((k) =>
          lowConf.contains(lines[k].trim()) ||
          (layout.isNotEmpty && (layout[k].confidence ?? 1) < lowConfidenceBelow));
      if (low) out.add(flag(VerifierRule.lowConfidence, evidence: lines[rowIdx.first]));
    }

    // 4. Required information missing (shown, never saved as a review).
    if (isLabReport && labs.isEmpty) {
      out.add(const VerifierFinding(
        fieldKey: 'doc.labResults',
        status: FieldReviewStatus.notFound,
        rule: VerifierRule.missingRequired,
      ));
    }
    if (r.date.isMissing) {
      out.add(const VerifierFinding(
        fieldKey: 'doc.date',
        status: FieldReviewStatus.notFound,
        rule: VerifierRule.missingRequired,
      ));
    }
    return out;
  }

  /// A result with exactly one misread character class fixed, or null:
  /// O/o -> 0, l/I/| -> 1 inside an otherwise numeric token, and a decimal
  /// comma with one or two decimals ("13,5"; never "13,500").
  static String? fixGlyphs(String v) {
    final t = v.trim();
    final comma = RegExp(r'^\d+,\d{1,2}$');
    if (comma.hasMatch(t)) return t.replaceFirst(',', '.');
    if (!RegExp(r'^[0-9OolI|.]+$').hasMatch(t) || !RegExp(r'\d').hasMatch(t)) return null;
    final fixed = t.replaceAll(RegExp('[Oo]'), '0').replaceAll(RegExp('[lI|]'), '1');
    if (fixed == t) return null;
    return parseLabNumber(fixed) == null ? null : fixed;
  }

  /// A unit whose final L was read as I ("mg/dI", "mmol/I", "uIU/mI"), or
  /// null when nothing to fix.
  static String? fixUnit(String unit) {
    final m = RegExp(r'^([A-Za-zµ%]+/(?:d|m|c|u|µ)?)I$').firstMatch(unit.trim());
    return m == null ? null : '${m.group(1)}L';
  }

  static bool _far(double v, ReferenceRange r) {
    final hi = r.high, lo = r.low;
    if (hi != null && hi > 0 && v > hi * farFactor) return true;
    if (lo != null && lo > 0 && v < lo / farFactor) return true;
    return false;
  }

  static bool _swapFits(
    LabResult a,
    LabResult b,
    String? va,
    String? vb,
    ExtractedItem<LabResult> ia,
    ExtractedItem<LabResult> ib,
  ) {
    if (ia.alternatives.isNotEmpty || ib.alternatives.isNotEmpty) return false;
    if (a.page != b.page) return false;
    final ua = a.unit?.trim().toLowerCase(), ub = b.unit?.trim().toLowerCase();
    if (ua != null && ub != null && ua != ub) return false;
    final ra = ReferenceRange.parse(a.referenceRange), rb = ReferenceRange.parse(b.referenceRange);
    final na = parseLabNumber(va), nb = parseLabNumber(vb);
    if (ra == null || rb == null || na == null || nb == null || na == nb) return false;
    // Both ranges closed, so "fits" means inside, not just above a floor.
    if (ra.low == null || ra.high == null || rb.low == null || rb.high == null) return false;
    return ra.positionOf(na) != RangePosition.within &&
        rb.positionOf(nb) != RangePosition.within &&
        ra.positionOf(nb) == RangePosition.within &&
        rb.positionOf(na) == RangePosition.within;
  }

  static List<int> _rowIndexes(List<String> lines, String testName) {
    final name = GroundingValidator.tight(testName);
    if (name.length < 2) return const [];
    return [
      for (final (k, line) in lines.indexed)
        if (GroundingValidator.tight(line).contains(name)) k,
    ];
  }

  static String? _rowLine(List<String> lines, String testName) {
    final i = _rowIndexes(lines, testName);
    return i.isEmpty ? null : lines[i.first].trim();
  }

  /// [value] written as its own token on [line].
  static bool _hasValue(String line, String value) {
    final v = RegExp.escape(value.trim());
    return RegExp('(^|[^0-9A-Za-z.])$v(?![0-9A-Za-z])').hasMatch(line) ||
        GroundingValidator.tight(line).contains(GroundingValidator.tight(value)) && !RegExp(r'^\d').hasMatch(value);
  }
}
