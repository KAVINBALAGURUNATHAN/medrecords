import '../../../l10n/l10n.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/field_review.dart';
import '../../documents/domain/medical_details.dart';
import 'extracted_record.dart';
import 'local_verifier.dart';
import 'record_checks.dart';
import 'text_extraction.dart';

/// The extraction after verification: the values to show (with only
/// whitelisted, evidence-backed corrections applied) and a review draft
/// for every value that was corrected or needs the user. The raw
/// extraction is never changed: each draft keeps what was read.
class ReconciledRecord {
  const ReconciledRecord({required this.record, this.reviews = const {}, this.missing = const []});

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

/// A field the reconciliation could not settle, for a reader that can look
/// at the page image (design only; cloud use is on hold).
class EscalationRequest {
  const EscalationRequest({
    required this.fieldKey,
    required this.issue,
    this.pageImage,
    this.ocrText,
    this.candidates = const [],
    this.page,
  });

  final String fieldKey;

  /// Value-free issue code ('conflict', 'unreadable', 'no_row_evidence').
  final String issue;
  final List<int>? pageImage;
  final String? ocrText;
  final List<String> candidates;
  final int? page;
}

/// What such a reader returns for one field. Always a suggestion: never
/// applied automatically, never "verified by the user".
class EscalationResult {
  const EscalationResult({
    required this.fieldKey,
    this.value,
    this.unit,
    this.page,
    this.evidence,
    this.row,
    this.column,
    this.confidence,
    this.readable = true,
    this.explanation,
  });

  final String fieldKey;
  final String? value;
  final String? unit;
  final int? page;
  final String? evidence;
  final int? row;
  final int? column;
  final double? confidence;
  final bool readable;
  final String? explanation;
}

/// Hands unsettled fields to a page-image reader. ON HOLD: the app does
/// not call any service automatically; cloud reading happens only when the
/// user taps "Read with cloud AI", and its values arrive as suggestions.
abstract interface class FieldEscalator {
  Future<List<EscalationResult>> resolve(List<EscalationRequest> requests);
}

/// The default: nothing is sent anywhere; every field stays with the user.
class NoopFieldEscalator implements FieldEscalator {
  const NoopFieldEscalator();

  @override
  Future<List<EscalationResult>> resolve(List<EscalationRequest> requests) async => const [];
}
