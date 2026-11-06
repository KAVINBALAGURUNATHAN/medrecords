import '../../../documents/domain/medical_details.dart';
import '../extracted_record.dart';
import '../llm_medical_extractor.dart';
import '../structured_llm_medical_extractor.dart';

/// How much "Read with cloud AI" asks of cloud AI after the phone's rules.
enum CloudVerificationMode {
  /// Only the fields the phone is unsure of or missed (production default).
  targeted,

  /// Also a full, independent reading of every field (developer mode and
  /// the benchmark): it fills fields the phone missed, as suggestions, and
  /// is recorded next to every reliable value for analysis. It never
  /// changes a value the phone read.
  full,
}

/// Cloud AI's full, independent reading (POST /v1/extract) as a record.
/// Every value is UNCERTAIN ("read by cloud AI"): it is a second opinion,
/// never applied by itself.
abstract final class GeminiFullReading {
  static ExtractedRecord toRecord(Map<String, Object?> reply) {
    final base = LlmMedicalExtractor.groundUnverified(StructuredLlmMedicalExtractor.toGroundingShape(reply)).record;
    final d = reply['discharge'];
    if (d is! Map) return base;
    final reason = LlmMedicalExtractor.unverifiedReason;
    ExtractedField<String> text(Object? f) {
      if (f is! Map) return const ExtractedField.missing();
      final v = f['value'];
      if ('${f['status']}'.toUpperCase() == 'MISSING' || v is! String || v.trim().isEmpty) {
        return const ExtractedField.missing();
      }
      return ExtractedField.uncertain(v.trim(), reason: reason);
    }

    DateTime? day(Object? v) {
      final p = v is String ? DateTime.tryParse(v.trim()) : null;
      return p == null ? null : DateTime(p.year, p.month, p.day);
    }

    ExtractedField<DateTime> date(Object? f) {
      final t = text(f);
      final v = day(t.value);
      return v == null ? const ExtractedField.missing() : ExtractedField.uncertain(v, reason: reason);
    }

    final items = <ExtractedItem<DischargeItem>>[
      for (final i in (d['items'] as List?) ?? const [])
        if (i is Map && DischargeItemKind.fromDb('${i['kind']}') != null && i['text'] is String && '${i['text']}'.trim().isNotEmpty)
          ExtractedItem(
            DischargeItem(
              kind: DischargeItemKind.fromDb('${i['kind']}')!,
              text: '${i['text']}'.trim(),
              detail: i['detail'] is String && '${i['detail']}'.trim().isNotEmpty ? '${i['detail']}'.trim() : null,
              date: day(i['date']),
            ),
            uncertainReason: reason,
          ),
    ];
    final advice = text(d['advice']);
    if (advice.value != null && !items.any((i) => i.value.kind == DischargeItemKind.followUpInstruction)) {
      items.add(ExtractedItem(DischargeItem(kind: DischargeItemKind.followUpInstruction, text: advice.value!),
          uncertainReason: reason));
    }
    final consultant = text(d['consultant']);
    return base.copyWith(
      doctor: base.doctor.isMissing ? consultant : base.doctor,
      discharge: ExtractedDischarge(
        admissionDate: date(d['admission_date']),
        dischargeDate: date(d['discharge_date']),
        ward: text(d['ward']),
        briefHistory: text(d['brief_history']),
        presentingComplaints: text(d['presenting_complaints']),
        pastHistory: text(d['past_history']),
        examination: text(d['examination']),
        hospitalCourse: text(d['hospital_course']),
        dischargeCondition: text(d['condition_at_discharge']),
        items: items,
      ),
    );
  }
}
