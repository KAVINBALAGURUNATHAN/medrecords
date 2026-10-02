import '../../documents/domain/document_type.dart';

class Classification {
  const Classification(this.type, {required this.confident, required this.scores});

  /// [DocumentType.other] whenever the evidence is weak or ambiguous.
  final DocumentType type;

  /// False means the user must choose the type ("Other / Needs review").
  final bool confident;
  final Map<DocumentType, double> scores;
}

/// Keyword-based classifier. Deterministic and explainable: it only counts
/// words that appear in the document, and refuses to pick a type unless one
/// clearly wins.
class DocumentClassifier {
  const DocumentClassifier();

  /// Minimum score for a confident answer.
  static const _minScore = 4.0;

  /// The winner must beat the runner-up by this factor.
  static const _minMargin = 1.5;

  /// Words in the first lines (document heading) count this much more.
  static const _headingWeight = 3.0;
  static const _headingLines = 12;

  static final Map<DocumentType, List<String>> _keywords = {
    DocumentType.labReport: [
      'laboratory', 'lab report', 'pathology', 'reference range', 'ref. range',
      'biological reference', 'biological ref', 'bio. ref', 'ref. interval', 'reference interval',
      'test name', 'specimen', 'sample id', 'sample collected', 'cbc', 'complete blood count',
      'lipid profile', 'test result', 'diagnostics', 'mg/dl', 'g/dl', 'cells/cumm', 'lakhs/cumm',
      'mm/hr',
    ],
    DocumentType.prescription: [
      'prescription', 'rx', 'tablet', 'capsule', 'syrup', 'once daily', 'twice daily',
      'after meals', 'before meals', 'after food', 'at night', 'dosage', 'medicines',
      // Indian prescription shorthand: "Tab Metformin 500", "Syp Ascoril".
      'tab', 'cap', 'syp', 'inj',
    ],
    DocumentType.doctorVisit: [
      'consultation', 'consultation note', 'visit note', 'opd', 'out-patient',
      'outpatient', 'chief complaint', 'chief complaints', 'history of present illness',
      'on examination', 'clinical notes', 'visit date', 'tests advised',
      // OPD note shorthand: complaints, examination findings, diagnosis.
      'c/o', 'o/e', 'dx', 'chest clear', 'spo2', 'temp',
    ],
    DocumentType.scan: [
      'radiology', 'x-ray', 'xray', 'ct scan', 'mri', 'ultrasound', 'usg', 'sonography',
      'mammogram', 'doppler', 'impression', 'findings', 'modality', 'imaging',
      'accession', 'radiologist',
    ],
    DocumentType.dischargeSummary: [
      'discharge summary', 'discharged', 'date of discharge', 'admitted',
      'date of admission', 'hospital course', 'course in hospital', 'ip number',
      'in-patient', 'inpatient', 'condition at discharge',
    ],
    DocumentType.appointment: [
      'appointment', 'booking', 'booked on', 'confirmation', 'time slot',
      'please arrive', 'reschedule', 'token',
    ],
    DocumentType.invoice: [
      'invoice', 'bill', 'receipt', 'amount', 'total', 'paid', 'balance', 'gst',
      'gstin', 'payment', 'rate (rs)', 'net payable', 'grand total',
    ],
  };

  /// Test names count as lab-report evidence only on a line that also has a
  /// number (a result): "HbA1c 7.1 %" is a result, while "FBS, PPBS, HbA1c"
  /// under "Investigations advised" in a prescription is an order.
  static const _labTestNames = [
    'haemoglobin', 'hemoglobin', 'hba1c', 'glucose', 'thyroid', 'tsh', 'creatinine',
    'urine routine', 'blood sugar', 'esr', 'wbc', 'platelet', 'cholesterol', 'triglycerides',
  ];

  Classification classify(String text) {
    final lines = text.toLowerCase().split('\n');
    final heading = lines.take(_headingLines).join('\n');
    final body = lines.skip(_headingLines).join('\n');
    final hasNumber = RegExp(r'\d');
    final resultHeading = lines.take(_headingLines).where(hasNumber.hasMatch).join('\n');
    final resultBody = lines.skip(_headingLines).where(hasNumber.hasMatch).join('\n');

    // Body mentions count once per keyword, capped, so long reports with a
    // repeated word cannot dominate.
    double score(List<String> keywords, String heading, String body) {
      var total = 0.0;
      for (final k in keywords) {
        final re = RegExp('(?<![a-z])${RegExp.escape(k)}(?![a-z])');
        if (re.hasMatch(heading)) total += _headingWeight;
        if (re.hasMatch(body)) total += 1;
      }
      return total;
    }

    final scores = <DocumentType, double>{
      for (final entry in _keywords.entries) entry.key: score(entry.value, heading, body),
    };
    scores[DocumentType.labReport] =
        scores[DocumentType.labReport]! + score(_labTestNames, resultHeading, resultBody);

    final ranked = scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final best = ranked[0];
    final second = ranked[1].value;
    final confident = best.value >= _minScore && best.value >= second * _minMargin;
    return Classification(
      confident ? best.key : DocumentType.other,
      confident: confident,
      scores: scores,
    );
  }
}
