import '../../../l10n/l10n.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/field_review.dart';
import '../../documents/domain/medical_details.dart';
import 'extracted_record.dart';
import 'local_verifier.dart';
import 'page_quality.dart';
import 'page_verification.dart';
import 'record_checks.dart';
import 'verification_planner.dart';
import 'text_extraction.dart';

/// The extraction after verification: the values to show (with only
/// whitelisted, evidence-backed corrections applied) and a review draft
/// for every value that was corrected or needs the user. The raw
/// extraction is never changed: each draft keeps what was read.
class ReconciledRecord {
  const ReconciledRecord({
    required this.record,
    this.reviews = const {},
    this.missing = const [],
    this.findings = const [],
  });

  /// What the local verifier reported (for the developer debugger only).
  final List<VerifierFinding> findings;

  final ExtractedRecord record;

  /// Review drafts by field key (see [FieldKeys]).
  final Map<String, FieldReview> reviews;

  /// Required information not found (shown, never saved as a review).
  final List<String> missing;

  /// Reviews made automatically (shown with "Corrected automatically").
  Iterable<FieldReview> get autoCorrected => reviews.values.where((r) => r.status == FieldReviewStatus.autoCorrected);
}

/// Scalar fields of a record, by review key name.
Map<String, ExtractedField<Object>> scalarFieldsOf(ExtractedRecord r) => {
      'type': r.type,
      'title': r.title,
      'date': r.date,
      'reportDate': r.reportDate,
      'doctor': r.doctor,
      'hospital': r.hospital,
      'patientName': r.patientName,
      'patientAge': r.patientAge,
      'patientSex': r.patientSex,
      'facilityLocation': r.facilityLocation,
      'department': r.department,
      'diagnosis': r.diagnosis,
      'notes': r.notes,
      'followUpDate': r.followUpDate,
      'followUpTime': r.followUpTime,
      'followUpInstructions': r.followUpInstructions,
      'testsOrdered': r.testsOrdered,
    };

/// Reconciles an extraction with the local verifier. The original document
/// is the source of truth: values are corrected only by the verifier's
/// whitelist (lab result values and units), never by majority or by
/// preferring one reader; two written readings are both kept for the user.
class ReconciliationService {
  const ReconciliationService({this.verifier = const LocalVerifier()});

  final LocalVerifier verifier;

  ReconciledRecord reconcile(
    ExtractedRecord r, {
    TextExtractionResult? extraction,
    String method = 'rules',
    ExtractedRecord? readBefore,
  }) {
    final text = extraction?.text ?? '';
    final findings = text.trim().isEmpty
        ? const <VerifierFinding>[]
        : verifier.verify(
            r,
            text: text,
            layout: extraction?.layout ?? const [],
            lowConfidenceLines: extraction?.lowConfidenceLines ?? const {},
            isLabReport: r.type.value == DocumentType.labReport,
          );
    final reviews = <String, FieldReview>{};
    final labs = [...r.labResults];
    final keys = FieldKeys.labRowKeys(labs.map((l) => l.value.testName));

    // Whitelisted corrections, applied to the shown values.
    for (final f in findings.where((f) => f.isCorrection)) {
      final i = f.labIndex!;
      final item = labs[i];
      final v = item.value;
      final fixed = LabResult(
        testName: v.testName,
        value: f.part == 'value' ? f.corrected : v.value,
        unit: f.part == 'unit' ? f.corrected : v.unit,
        referenceRange: v.referenceRange,
        flag: v.flag,
        method: v.method,
        page: v.page,
      );
      // A doubt the correction answers goes; any other doubt stays.
      final answered = item.uncertainReason == RecordChecks.notANumberReason ||
          item.uncertainReason == RecordChecks.unknownUnitReason;
      labs[i] = item.withValue(fixed, uncertainReason: answered ? null : item.uncertainReason);
      reviews[f.fieldKey] = FieldReview(
        fieldKey: f.fieldKey,
        status: FieldReviewStatus.autoCorrected,
        originalValue: f.original,
        finalValue: f.corrected,
        evidenceText: f.evidence,
        page: f.page,
        reason: f.rule,
        method: 'local_verifier:${f.rule}',
      );
    }

    // Flags: the row needs the user (the reason says why, plainly).
    for (final f in findings.where((f) => f.status == FieldReviewStatus.needsReview)) {
      final i = f.labIndex!;
      final item = labs[i];
      labs[i] = item.withValue(item.value, uncertainReason: item.uncertainReason ?? _flagReason(f.rule));
      reviews[f.fieldKey] = FieldReview(
        fieldKey: f.fieldKey,
        status: FieldReviewStatus.needsReview,
        originalValue: f.original,
        evidenceText: f.evidence,
        page: f.page,
        reason: f.rule,
        method: '$method+local_verifier:${f.rule}',
      );
    }

    // Every other doubt of the extractors.
    for (final (i, item) in labs.indexed) {
      final key = FieldKeys.lab(keys[i], 'value');
      if (!item.isUncertain || reviews.containsKey(key)) continue;
      final alt = item.alternatives['value'];
      reviews[key] = FieldReview(
        fieldKey: key,
        status: _statusOf(unreadable: item.unreadable, alternative: alt),
        originalValue: item.value.value,
        suggestedValue: alt,
        suggestionSource: alt == null ? null : item.alternativeSource,
        page: item.value.page,
        reason: _reasonCode(unreadable: item.unreadable, alternative: alt),
        method: method,
      );
    }
    for (final MapEntry(:key, value: f) in scalarFieldsOf(r).entries) {
      if (!f.isUncertain) continue;
      final alt = f.alternative;
      reviews[FieldKeys.doc(key)] = FieldReview(
        fieldKey: FieldKeys.doc(key),
        status: _statusOf(unreadable: f.unreadable, alternative: alt),
        originalValue: _text(f.value),
        suggestedValue: _text(alt),
        suggestionSource: alt == null ? null : f.alternativeSource,
        reason: _reasonCode(unreadable: f.unreadable, alternative: alt),
        method: method,
      );
    }
    // Read from page images by cloud AI (no text to check against): every
    // value is the cloud's suggestion, next to what was read before.
    if (readBefore != null) {
      final before = scalarFieldsOf(readBefore);
      for (final MapEntry(:key, value: rv) in [...reviews.entries]) {
        final name = key.startsWith('doc.') ? key.substring(4) : null;
        reviews[key] = FieldReview(
          fieldKey: key,
          status: rv.status,
          originalValue: name == null ? null : _text(before[name]?.value),
          suggestedValue: rv.originalValue,
          suggestionSource: SuggestionSource.cloud,
          page: rv.page,
          reason: rv.reason,
          method: method,
        );
      }
    }
    return ReconciledRecord(
      record: r.copyWith(labResults: labs),
      findings: findings,
      reviews: reviews,
      missing: [
        for (final f in findings)
          if (f.status == FieldReviewStatus.notFound) f.fieldKey,
      ],
    );
  }

  static FieldReviewStatus _statusOf({required bool unreadable, Object? alternative}) => unreadable
      ? FieldReviewStatus.unreadable
      : alternative != null
          ? FieldReviewStatus.conflicting
          : FieldReviewStatus.needsReview;

  static String _reasonCode({required bool unreadable, Object? alternative}) =>
      unreadable ? 'unreadable' : (alternative != null ? 'conflict' : 'uncertain');

  static String? _text(Object? v) => switch (v) {
        null => null,
        DateTime d => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
        DocumentType t => t.name,
        _ => v.toString(),
      };

  static String _flagReason(String rule) => switch (rule) {
        VerifierRule.noRowEvidence => currentL10n.frReasonNoRowEvidence,
        VerifierRule.farOutsideRange => currentL10n.frReasonFarOutsideRange,
        VerifierRule.lowConfidence => currentL10n.frReasonLowConfidence,
        _ => currentL10n.frCheckValue,
      };
}


// ---------------------------------------------------------------- cloud check

/// How one value compares with what cloud AI read on the page image.
enum CloudCase {
  /// A: the phone and cloud AI read the same, and the image supports it.
  agree,

  /// B: the phone misread, cloud AI's reading is clearly supported (box,
  /// readable page, no doubt): corrected automatically, non-critical only.
  autoCorrect,

  /// C: both read the same, but the image contradicts it (a doubt about a
  /// decimal, unit, dose, negation or label, or the row reads otherwise).
  contradicted,

  /// D: they disagree and the image is not clear: the person decides.
  unclear,

  /// E: a critical value read differently: always the person's decision,
  /// with cloud AI's reading as a suggestion.
  critical,

  /// Cloud AI could not read it on the page: left unresolved.
  unreadable,

  /// Cloud AI did not find it on the page.
  notFound,
}

/// The decision for one value, with cloud AI's reading.
class CloudDecision {
  const CloudDecision(this.kind, {this.imageValue, this.box, this.evidence, this.ambiguity});

  final CloudCase kind;
  final String? imageValue;
  final PageBox? box;
  final String? evidence;

  /// Ambiguity kind (decimal, unit, dosage, negation, association, other).
  final String? ambiguity;
}

/// The record after the cloud check: values to show and review drafts
/// (field values and page findings).
class CloudCheckResult {
  const CloudCheckResult({required this.record, required this.reviews});

  final ExtractedRecord record;
  final Map<String, FieldReview> reviews;

  /// Cloud findings that wait for the person.
  Iterable<FieldReview> get open =>
      reviews.values.where((r) => r.suggestionSource == SuggestionSource.cloud && r.status.isOpen && r.userAction == null);
}

/// Folds a cloud check (see PageVerifier) into a reconciled record. The
/// page image is the source of truth, cloud AI only a second reader:
///
/// - A agree: the value is kept and marked "checked by cloud AI".
/// - B clearly supported correction of a NON-critical value: applied
///   before review (shown with Undo); after saving it is only a suggestion.
/// - C both agree but the image contradicts: needs the person.
/// - D disagree, image unclear: both readings, the person decides.
/// - E critical values (CriticalFields): cloud AI's reading is only ever
///   a suggestion; a doubtful critical value is settled only by a clear
///   page with a box.
///
/// Values are never reconstructed: only what cloud AI read on the image
/// is offered. Text the phone missed and lines read differently become
/// page findings for the person.
abstract final class CloudCheckReconciler {
  static const method = 'cloud_check';

  static const _negations = {'no', 'not', 'nil', 'negative', 'absent', '-ve', 'denies', 'without', 'none', 'non'};

  /// The case for [t] on [page]; null when cloud AI said nothing about it.
  static CloudDecision? decide(FieldTarget t, PageCheck page) {
    final c = page.field(t.fieldKey);
    if (c == null) return null;
    final row = page.row(t.rowId);
    final amb = page.ambiguities
        .where((a) => a.fieldKey == t.fieldKey || (t.rowId != null && a.row == t.rowId && a.fieldKey == null))
        .firstOrNull;
    final box = c.box ?? row?.box;
    switch (c.status) {
      case FieldCheckStatus.unreadable:
        return CloudDecision(CloudCase.unreadable, box: box);
      case FieldCheckStatus.notFound:
        return CloudDecision(CloudCase.notFound, box: box);
      case FieldCheckStatus.matches:
      case FieldCheckStatus.differs:
        final iv = c.imageValue ?? (c.status == FieldCheckStatus.matches ? t.value : null);
        if (iv == null) return CloudDecision(CloudCase.unreadable, box: box);
        if (sameValue(t.fieldKey, t.value, iv)) {
          if (amb != null) return CloudDecision(CloudCase.contradicted, imageValue: iv, box: box, ambiguity: amb.kind);
          final rowText = row?.imageText;
          if (row != null && row.status == RowStatus.differs && rowText != null) {
            final ocrRow = t.rowText;
            if (!containsValue(rowText, t.value ?? '')) {
              return CloudDecision(CloudCase.contradicted, imageValue: iv, box: box, ambiguity: 'association');
            }
            if (ocrRow != null && hasAddedNegation(ocrRow, rowText)) {
              return CloudDecision(CloudCase.contradicted, imageValue: iv, box: box, ambiguity: 'negation');
            }
          }
          return CloudDecision(CloudCase.agree, imageValue: iv, box: box, evidence: c.evidence);
        }
        final rowSupports = row == null || row.imageText == null || containsValue(row.imageText!, iv);
        final clear = !page.unreadable && c.box != null && amb == null && rowSupports;
        if (t.critical) {
          return CloudDecision(CloudCase.critical, imageValue: iv, box: box, evidence: c.evidence, ambiguity: amb?.kind);
        }
        return CloudDecision(clear ? CloudCase.autoCorrect : CloudCase.unclear,
            imageValue: iv, box: box, evidence: c.evidence, ambiguity: amb?.kind);
    }
  }

  /// Applies [checks] for the values in [plans] to [record] and its
  /// [reviews]. [ocrRows] are the OCR rows sent, by page (for page
  /// findings). [beforeReview] false (the record is saved): nothing is
  /// changed automatically; every difference is a suggestion.
  static CloudCheckResult apply(
    ExtractedRecord record,
    Map<String, FieldReview> reviews, {
    required List<PagePlan> plans,
    required List<PageCheck> checks,
    Map<int, List<OcrRowRef>> ocrRows = const {},
    bool beforeReview = true,
  }) {
    var r = record;
    final out = {...reviews};
    final byPage = {for (final c in checks) c.page: c};
    for (final plan in plans) {
      final page = byPage[plan.page];
      if (page == null) continue;
      final rows = {for (final o in ocrRows[plan.page] ?? const <OcrRowRef>[]) o.id: o};
      final settled = <String>{};
      for (final target in plan.fields) {
        final t = target.rowText == null && target.rowId != null && rows[target.rowId] != null
            ? target.withRowText(rows[target.rowId]!.text)
            : target;
        final d = decide(t, page);
        if (d == null) continue;
        if (t.rowId != null) settled.add(t.rowId!);
        final existing = out[t.fieldKey];
        // The person already decided: never touched.
        if (existing != null && existing.userAction != null) continue;
        final region = d.box == null ? null : regionJson(plan.page, d.box!);
        switch (d.kind) {
          case CloudCase.agree:
            if (existing == null) {
              out[t.fieldKey] = FieldReview(
                fieldKey: t.fieldKey,
                status: FieldReviewStatus.geminiVerified,
                originalValue: t.value,
                finalValue: t.value,
                evidenceText: d.evidence,
                page: plan.page,
                reason: 'cloud_agrees',
                method: method,
                region: region,
              );
            } else if (existing.status.isOpen) {
              // A doubt of the phone answered by the image. Critical values
              // only on a clear page with a box (stricter, case E).
              final strictOk = page.readability == 'clear' && d.box != null;
              if (!t.critical || strictOk) {
                out[t.fieldKey] = FieldReview(
                  fieldKey: t.fieldKey,
                  status: FieldReviewStatus.geminiVerified,
                  originalValue: existing.originalValue ?? t.value,
                  suggestedValue: existing.suggestedValue,
                  suggestionSource: existing.suggestionSource,
                  finalValue: t.value,
                  evidenceText: d.evidence ?? existing.evidenceText,
                  page: plan.page,
                  reason: 'cloud_agrees',
                  method: method,
                  region: region,
                );
                r = _settle(r, t.fieldKey);
              }
            }
          case CloudCase.autoCorrect when beforeReview:
            out[t.fieldKey] = FieldReview(
              fieldKey: t.fieldKey,
              status: FieldReviewStatus.autoCorrected,
              originalValue: existing?.originalValue ?? t.value,
              suggestedValue: d.imageValue,
              suggestionSource: SuggestionSource.cloud,
              finalValue: d.imageValue,
              evidenceText: d.evidence,
              page: plan.page,
              reason: 'cloud_differs',
              method: method,
              region: region,
            );
            r = _setDocValue(r, t.fieldKey, d.imageValue!);
          case CloudCase.autoCorrect:
          case CloudCase.critical:
          case CloudCase.unclear:
            out[t.fieldKey] = FieldReview(
              fieldKey: t.fieldKey,
              status: d.kind == CloudCase.unclear ? FieldReviewStatus.conflicting : FieldReviewStatus.needsReview,
              originalValue: existing?.originalValue ?? t.value,
              suggestedValue: d.imageValue,
              suggestionSource: SuggestionSource.cloud,
              evidenceText: d.evidence,
              page: plan.page,
              reason: d.kind == CloudCase.unclear ? 'cloud_unclear' : 'cloud_differs',
              method: method,
              region: region,
            );
            r = _doubt(r, t.fieldKey, currentL10n.cvReasonDiffers(d.imageValue!), alternative: d.imageValue);
          case CloudCase.contradicted:
            out[t.fieldKey] = FieldReview(
              fieldKey: t.fieldKey,
              status: FieldReviewStatus.needsReview,
              originalValue: existing?.originalValue ?? t.value,
              suggestionSource: SuggestionSource.cloud,
              evidenceText: d.evidence,
              page: plan.page,
              reason: 'cloud_ambiguous:${d.ambiguity ?? 'other'}',
              method: method,
              region: region,
            );
            r = _doubt(r, t.fieldKey, currentL10n.cvReasonAmbiguous(ambiguityLabel(d.ambiguity)));
          case CloudCase.unreadable:
          case CloudCase.notFound:
            out[t.fieldKey] = FieldReview(
              fieldKey: t.fieldKey,
              status: FieldReviewStatus.needsReview,
              originalValue: existing?.originalValue ?? t.value,
              suggestionSource: SuggestionSource.cloud,
              page: plan.page,
              reason: d.kind == CloudCase.unreadable ? 'cloud_unreadable' : 'cloud_not_found',
              method: method,
              region: region,
            );
            r = _doubt(
              r,
              t.fieldKey,
              d.kind == CloudCase.unreadable ? currentL10n.cvReasonUnreadable : currentL10n.cvReasonNotFound,
            );
        }
      }
      // Page findings: lines read differently and text the phone missed.
      final ocrText = _norm(rows.values.map((o) => o.text).join(' '));
      for (final rc in page.rows) {
        if (rc.status != RowStatus.differs || settled.contains(rc.id) || rc.imageText == null) continue;
        final ocr = rows[rc.id]?.text;
        if (ocr == null || _norm(ocr) == _norm(rc.imageText!)) continue;
        final key = FieldKeys.pageRow(plan.page, rc.id);
        if (out[key]?.userAction != null) continue;
        out[key] = FieldReview(
          fieldKey: key,
          status: FieldReviewStatus.needsReview,
          originalValue: ocr,
          suggestedValue: rc.imageText,
          suggestionSource: SuggestionSource.cloud,
          page: plan.page,
          reason: hasAddedNegation(ocr, rc.imageText!) ? 'cloud_missing_negation' : 'cloud_row_differs',
          method: method,
          region: rc.box == null ? null : regionJson(plan.page, rc.box!),
        );
      }
      var i = 0;
      for (final m in page.missing) {
        if (_norm(m.text).isEmpty || ocrText.contains(_norm(m.text))) continue;
        final key = FieldKeys.missingText(plan.page, i++);
        if (out[key]?.userAction != null) continue;
        out[key] = FieldReview(
          fieldKey: key,
          status: FieldReviewStatus.needsReview,
          suggestedValue: m.text,
          suggestionSource: SuggestionSource.cloud,
          page: plan.page,
          reason: 'cloud_missing_text:${m.kind}',
          method: method,
          region: m.box == null ? null : regionJson(plan.page, m.box!),
        );
      }
    }
    return CloudCheckResult(record: r, reviews: out);
  }

  static String regionJson(int page, PageBox b) => '{"page":$page,"box":[${b.x0},${b.y0},${b.x1},${b.y1}]}';

  static String ambiguityLabel(String? kind) => switch (kind) {
        'decimal' => currentL10n.cvAmbDecimal,
        'unit' => currentL10n.cvAmbUnit,
        'dosage' => currentL10n.cvAmbDosage,
        'negation' => currentL10n.cvAmbNegation,
        'association' => currentL10n.cvAmbAssociation,
        _ => currentL10n.cvAmbOther,
      };

  /// The image line has a negation word ("no", "not", "nil", ...) the
  /// phone's reading lacks.
  static bool hasAddedNegation(String ocr, String image) {
    Set<String> words(String s) => s.toLowerCase().split(RegExp(r'[^a-z\-]+')).where((w) => w.isNotEmpty).toSet();
    return words(image).intersection(_negations).difference(words(ocr)).isNotEmpty;
  }

  // ------------------------------------------------------------ values

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[‐-―]'), '-')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'\s*-\s*'), '-')
      .replaceAll(RegExp(r'[.,:;]+$'), '')
      .trim();

  static final _number = RegExp(r'^[<>]?\s*\d+(\.\d+)?$');

  /// The same value written the same way (case, spacing and trailing
  /// punctuation ignored; numbers compared as numbers, so 13.1 = 13.10
  /// but 1.1 != 11; dates as dates).
  static bool sameValue(String fieldKey, String? a, String? b) {
    if (a == null || b == null) return a == b;
    final x = _norm(a), y = _norm(b);
    if (x == y) return true;
    if (_number.hasMatch(x) && _number.hasMatch(y)) {
      final px = x.startsWith('<') || x.startsWith('>') ? x[0] : '';
      final py = y.startsWith('<') || y.startsWith('>') ? y[0] : '';
      final nx = double.tryParse(x.replaceAll(RegExp(r'[<>\s]'), ''));
      final ny = double.tryParse(y.replaceAll(RegExp(r'[<>\s]'), ''));
      return px == py && nx != null && nx == ny;
    }
    if (_isDateKey(fieldKey)) {
      final dx = parseDate(a), dy = parseDate(b);
      return dx != null && dx == dy;
    }
    return false;
  }

  /// [text] contains [value] (normalised; numbers as whole tokens).
  static bool containsValue(String text, String value) {
    final t = _norm(text), v = _norm(value);
    if (v.isEmpty) return true;
    if (_number.hasMatch(v)) {
      final n = double.tryParse(v.replaceAll(RegExp(r'[<>\s]'), ''));
      return RegExp(r'\d+(\.\d+)?').allMatches(t).any((m) => double.tryParse(m[0]!) == n);
    }
    return t.contains(v);
  }

  static bool _isDateKey(String k) => const {'doc.date', 'doc.reportDate', 'doc.followUpDate'}.contains(k);

  static const _months = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];

  /// A written date (2026-03-12, 12/03/2026, 12-3-26, 12 Mar 2026); numeric
  /// dates day first, as printed in India. Null otherwise.
  static DateTime? parseDate(String s) {
    final t = s.trim().toLowerCase();
    var m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(t);
    if (m != null) return _date(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    m = RegExp(r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{2,4})$').firstMatch(t);
    if (m != null) return _date(_year(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
    m = RegExp(r'^(\d{1,2})[\s\-]*([a-z]{3})[a-z]*[\s\-,]*(\d{2,4})$').firstMatch(t);
    if (m != null && _months.contains(m[2])) return _date(_year(m[3]!), _months.indexOf(m[2]!) + 1, int.parse(m[1]!));
    return null;
  }

  static int _year(String y) => y.length == 2 ? 2000 + int.parse(y) : int.parse(y);

  static DateTime? _date(int y, int mo, int d) {
    if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
    final dt = DateTime(y, mo, d);
    return dt.month == mo ? dt : null;
  }

  // ------------------------------------------------------------ record

  static ExtractedField<String> _str(ExtractedField<String> f, {String? value, String? reason, String? alternative}) =>
      reason == null
          ? ExtractedField.found(value ?? f.value ?? '')
          : ExtractedField.uncertain(
              f.value ?? '',
              reason: reason,
              alternative: alternative,
              alternativeSource: alternative == null ? null : SuggestionSource.cloud,
            );

  static ExtractedField<DateTime> _dateField(ExtractedField<DateTime> f, String reason, String? alternative) =>
      f.value == null
          ? f
          : ExtractedField.uncertain(
              f.value!,
              reason: reason,
              alternative: alternative == null ? null : parseDate(alternative),
              alternativeSource: alternative == null ? null : SuggestionSource.cloud,
            );

  static ExtractedRecord _withText(ExtractedRecord r, String key, ExtractedField<String> Function(ExtractedField<String>) f) =>
      switch (key) {
        'doc.doctor' => r.copyWith(doctor: f(r.doctor)),
        'doc.hospital' => r.copyWith(hospital: f(r.hospital)),
        'doc.patientName' => r.copyWith(patientName: f(r.patientName)),
        'doc.patientAge' => r.copyWith(patientAge: f(r.patientAge)),
        'doc.patientSex' => r.copyWith(patientSex: f(r.patientSex)),
        'doc.facilityLocation' => r.copyWith(facilityLocation: f(r.facilityLocation)),
        'doc.department' => r.copyWith(department: f(r.department)),
        'doc.diagnosis' => r.copyWith(diagnosis: f(r.diagnosis)),
        'doc.notes' => r.copyWith(notes: f(r.notes)),
        'doc.followUpInstructions' => r.copyWith(followUpInstructions: f(r.followUpInstructions)),
        'doc.testsOrdered' => r.copyWith(testsOrdered: f(r.testsOrdered)),
        _ => r,
      };

  static ExtractedRecord _withDate(ExtractedRecord r, String key, ExtractedField<DateTime> Function(ExtractedField<DateTime>) f) =>
      switch (key) {
        'doc.date' => r.copyWith(date: f(r.date)),
        'doc.reportDate' => r.copyWith(reportDate: f(r.reportDate)),
        'doc.followUpDate' => r.copyWith(followUpDate: f(r.followUpDate)),
        _ => r,
      };

  /// A non-critical document value set to what cloud AI read.
  static ExtractedRecord _setDocValue(ExtractedRecord r, String key, String value) =>
      CriticalFields.isCritical(key) ? r : _withText(r, key, (old) => _str(old, value: value));

  /// The value needs the person: [reason] shown, [alternative] offered.
  static ExtractedRecord _doubt(ExtractedRecord r, String key, String reason, {String? alternative}) {
    if (key.startsWith('doc.')) {
      if (_isDateKey(key)) return _withDate(r, key, (old) => _dateField(old, reason, alternative));
      return _withText(r, key, (old) => old.isMissing ? old : _str(old, reason: reason, alternative: alternative));
    }
    return _withItem(r, key, reason: reason, alternative: alternative);
  }

  /// A doubt of the phone settled by the image: shown as read, no flag.
  static ExtractedRecord _settle(ExtractedRecord r, String key) {
    if (key.startsWith('doc.')) {
      if (_isDateKey(key)) {
        return _withDate(r, key, (old) => old.isUncertain && old.value != null ? ExtractedField.found(old.value!) : old);
      }
      return _withText(r, key, (old) => old.isUncertain ? ExtractedField.found(old.value ?? '') : old);
    }
    return _withItem(r, key, settle: true);
  }

  static ExtractedItem<T> _changed<T>(ExtractedItem<T> item, String part, String? reason, String? alternative, bool settle) {
    if (settle) return item.alternatives.isNotEmpty ? item : item.withValue(item.value);
    return ExtractedItem(
      item.value,
      uncertainReason: reason,
      alternatives: {...item.alternatives, part: ?alternative},
      alternativeSource: alternative != null ? SuggestionSource.cloud : item.alternativeSource,
      unreadable: item.unreadable,
    );
  }

  static ExtractedRecord _withItem(ExtractedRecord r, String key, {String? reason, String? alternative, bool settle = false}) {
    final dot = key.lastIndexOf('.');
    final rowKey = key.substring(0, dot), part = key.substring(dot + 1);
    if (FieldKeys.isLab(key)) {
      final i = FieldKeys.labRowKeys(r.labResults.map((l) => l.value.testName)).indexOf(rowKey);
      if (i < 0) return r;
      return r.copyWith(labResults: [...r.labResults]..[i] = _changed(r.labResults[i], part, reason, alternative, settle));
    }
    if (FieldKeys.isMed(key)) {
      final i = FieldKeys.medRowKeys(r.medicines.map((m) => m.value.name)).indexOf(rowKey);
      if (i < 0) return r;
      return r.copyWith(medicines: [...r.medicines]..[i] = _changed(r.medicines[i], part, reason, alternative, settle));
    }
    return r;
  }
}
