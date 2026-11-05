import '../document_classifier.dart';
import '../extracted_record.dart';

/// DEVELOPER / EVALUATION ONLY: an extraction as JSON, in exactly the shape
/// the PC benchmark scripts score (benchmark/evaluate.py and
/// evaluate_lab.py read `predictions/DOC-xxx.json` in this shape). The
/// developer debugger stores each run's final extraction like this so the
/// in-app evaluator ([DischargeEvaluator], [LabEvaluator]) scores the same
/// thing the PC benchmark scores. Holds medical content: kept only in the
/// encrypted database (debug tables) and never logged.
abstract final class ExtractionJson {
  static String? date(DateTime? d) => d == null
      ? null
      : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static Map<String, Object?> field(ExtractedField<Object?> x) => {
        'value': switch (x.value) {
          final DateTime d => date(d),
          final Object v => v is Enum ? v.name : v.toString(),
          null => null,
        },
        'status': x.status.name,
        if (x.reason != null) 'reason': x.reason,
        if (x.alternative != null)
          'alternative': switch (x.alternative) {
            final DateTime d => date(d),
            final Object v => v is Enum ? v.name : v.toString(),
            null => null,
          },
      };

  /// [classification] is the classifier's verdict on the read text; null
  /// when unknown (then the record's own type is used).
  static Map<String, Object?> serialise(String id, ExtractedRecord r, {Classification? classification}) {
    final d = r.discharge;
    return {
      'document_id': id,
      'classification': {
        'type': classification?.type.name ?? r.type.value?.name,
        'confident': classification?.confident ?? r.type.isFound,
      },
      'document_type': field(r.type),
      'title': field(r.title),
      'document_date': field(r.date),
      'report_date': field(r.reportDate),
      'doctor': field(r.doctor),
      'hospital': field(r.hospital),
      'facility_location': field(r.facilityLocation),
      'department': field(r.department),
      'patient_name': field(r.patientName),
      'patient_age': field(r.patientAge),
      'patient_sex': field(r.patientSex),
      'diagnosis': field(r.diagnosis),
      'notes': field(r.notes),
      'follow_up_date': field(r.followUpDate),
      'follow_up_instructions': field(r.followUpInstructions),
      'tests_ordered': field(r.testsOrdered),
      'lab_results': [
        for (final l in r.labResults)
          {
            'test_name': l.value.testName,
            'value': l.value.value,
            'unit': l.value.unit,
            'reference_range': l.value.referenceRange,
            'method': l.value.method,
            'flag': l.value.flag,
            'page': l.value.page,
            if (l.isUncertain) 'uncertain_reason': l.uncertainReason,
            if (l.alternatives.isNotEmpty) 'alternatives': l.alternatives,
          },
      ],
      'medicines': [for (final m in r.medicines) m.value.name],
      'other_details': [
        for (final o in r.otherDetails) {'label': o.value.label, 'value': o.value.value},
      ],
      'discharge': {
        'admission_date': field(d.admissionDate),
        'discharge_date': field(d.dischargeDate),
        'ward': field(d.ward),
        'brief_history': field(d.briefHistory),
        'presenting_complaints': field(d.presentingComplaints),
        'past_history': field(d.pastHistory),
        'hospital_course': field(d.hospitalCourse),
        'examination': field(d.examination),
        'vitals': field(d.vitals),
        'discharge_condition': field(d.dischargeCondition),
        'items': [
          for (final i in d.items)
            {
              'kind': i.value.kind.name,
              'text': i.value.text,
              'detail': i.value.detail,
              'date': date(i.value.date),
              if (i.isUncertain) 'uncertain_reason': i.uncertainReason,
            },
        ],
      },
    };
  }
}
