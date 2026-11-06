import 'dart:convert';

import '../cloud_document_reader.dart';

/// Rule-first verification: what cloud AI decided about one field it was
/// asked to check (POST /v1/verify_fields).
enum VerificationDecision {
  /// The existing value matches the source.
  confirmed('CONFIRMED'),

  /// The existing value looks wrong; a different value is in the source.
  correctionSuggested('CORRECTION_SUGGESTED'),

  /// The source does not settle it.
  insufficientEvidence('INSUFFICIENT_EVIDENCE'),

  /// The field was empty and the source has the value.
  missingValueFound('MISSING_VALUE_FOUND');

  const VerificationDecision(this.wire);

  final String wire;

  static VerificationDecision? fromWire(Object? v) => values.where((d) => d.wire == v).firstOrNull;
}

/// Why the phone asks cloud AI about a field.
enum VerificationNeed {
  /// Read on the phone with evidence; never sent.
  reliable,

  /// Read, but uncertain, suspicious, failed a check or not written as read.
  needsVerification,

  /// Not read on the phone.
  missing,
}

/// One field sent for verification, with the source evidence around it.
class FieldToVerify {
  const FieldToVerify({
    required this.fieldName,
    required this.label,
    this.existingValue,
    required this.sourceText,
    this.page,
    this.headings = const [],
    required this.reason,
  });

  /// Stable key (`doc.department`, `discharge.echo#0.detail`, ...).
  final String fieldName;
  final String label;
  final String? existingValue;

  /// The row and the lines around it (or the section, for a missing value).
  final String sourceText;
  final int? page;
  final List<String> headings;

  /// Why it is sent (value-free code: uncertain, not_in_text,
  /// ocr_lookalike, low_confidence, missing).
  final String reason;

  Map<String, Object?> toJson() => {
        'field_name': fieldName,
        'label': label,
        'existing_value': existingValue,
        'source_text': sourceText,
        'page': page,
        'headings': headings,
        'reason': reason,
      };
}

/// One request: every field of one document that needs cloud AI.
class FieldVerificationRequest {
  const FieldVerificationRequest({required this.documentType, required this.fields});

  final String? documentType;
  final List<FieldToVerify> fields;

  bool get isEmpty => fields.isEmpty;

  Map<String, Object?> toJson() => {
        'document_type': documentType,
        'fields': [for (final f in fields) f.toJson()],
      };

  /// Cache key part: the same fields with the same evidence.
  String get signature => jsonEncode(toJson());
}

/// Cloud AI's answer for one field. [confidence] is the model's own
/// number; it is shown for debugging only and never used as proof.
class FieldVerificationResult {
  const FieldVerificationResult({
    required this.fieldName,
    required this.decision,
    this.existingValue,
    this.suggestedValue,
    this.evidence,
    this.explanation,
    this.confidence,
  });

  final String fieldName;
  final VerificationDecision decision;
  final String? existingValue;
  final String? suggestedValue;
  final String? evidence;
  final String? explanation;
  final double? confidence;

  Map<String, Object?> toJson() => {
        'field_name': fieldName,
        'decision': decision.wire,
        'existing_value': existingValue,
        'suggested_value': suggestedValue,
        'evidence': evidence,
        'explanation': explanation,
        'confidence': confidence,
      };
}

class FieldVerificationReply {
  const FieldVerificationReply({required this.provider, required this.model, required this.results});

  final String provider, model;
  final List<FieldVerificationResult> results;

  /// Checks a reply against [request] again on the phone: only fields that
  /// were asked (first answer each), only the four decisions, a
  /// suggestion needs a value, a filled field is never "missing found".
  /// Throws [FormatException] when there is no results list (malformed).
  static FieldVerificationReply parse(
    Map<String, Object?> reply,
    FieldVerificationRequest request, {
    String provider = '',
    String model = '',
  }) {
    final raw = reply['results'];
    if (raw is! List) throw const FormatException('no results');
    final asked = {for (final f in request.fields) f.fieldName: f};
    final seen = <String>{};
    final out = <FieldVerificationResult>[];
    String? str(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;
    for (final r in raw) {
      if (r is! Map) continue;
      final name = r['field_name'];
      if (name is! String || !asked.containsKey(name) || !seen.add(name)) continue;
      var d = VerificationDecision.fromWire(r['decision']);
      if (d == null) {
        seen.remove(name);
        continue;
      }
      final existing = asked[name]!.existingValue;
      final has = existing != null && existing.trim().isNotEmpty;
      final suggested = str(r['suggested_value']);
      if (d == VerificationDecision.missingValueFound && has) d = VerificationDecision.correctionSuggested;
      if (d == VerificationDecision.correctionSuggested && !has) d = VerificationDecision.missingValueFound;
      if ((d == VerificationDecision.correctionSuggested || d == VerificationDecision.missingValueFound) &&
          suggested == null) {
        d = VerificationDecision.insufficientEvidence;
      }
      if (d == VerificationDecision.confirmed && !has) d = VerificationDecision.insufficientEvidence;
      final c = r['confidence'];
      out.add(FieldVerificationResult(
        fieldName: name,
        decision: d,
        existingValue: existing,
        suggestedValue: d == VerificationDecision.correctionSuggested || d == VerificationDecision.missingValueFound
            ? suggested
            : null,
        evidence: str(r['evidence']),
        explanation: str(r['explanation']),
        confidence: c is num && c >= 0 && c <= 1 ? c.toDouble() : null,
      ));
    }
    return FieldVerificationReply(provider: provider, model: model, results: out);
  }
}

/// The cloud service's field verification (POST /v1/verify_fields). Throws
/// LlmException (safe message) on any failure, including a malformed reply.
abstract interface class FieldVerifier {
  Future<FieldVerificationReply> verifyFields(
    FieldVerificationRequest request, {
    List<CloudPage> images = const [],
  });
}
