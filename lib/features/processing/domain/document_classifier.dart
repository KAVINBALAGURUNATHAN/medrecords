import '../../documents/domain/document_type.dart';
import '../../../l10n/l10n.dart';

class Classification {
  const Classification(
    this.type, {
    required this.confident,
    required this.scores,
    this.documentHeadings = const [],
  });

  /// [DocumentType.other] whenever the evidence is weak or ambiguous, except
  /// when the text holds several documents: then the strongest type, still
  /// not [confident].
  final DocumentType type;

  /// False means the user must choose (or confirm) the type.
  final bool confident;
  final Map<DocumentType, double> scores;

  /// Printed document headings of DIFFERENT types, lower-cased, in order of
  /// appearance ("prescription", "consultation record"). Two or more mean
  /// the file seems to contain more than one document.
  final List<String> documentHeadings;

  bool get severalDocuments => documentHeadings.length > 1;

  /// Why the type must be checked when [severalDocuments].
  String get severalDocumentsReason =>
      currentL10n.rvSeveralDocuments(documentHeadings.join(', '));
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
      'doa', 'dod', 'admission date', 'discharge date', 'discharged on', 'condition on discharge',
      'advice on discharge', 'discharge advice', 'discharge medications', 'medicines on discharge',
      'medications on discharge', 'treatment given', 'final diagnosis', 'bed no', 'ward',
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

  /// Printed document titles. A line STARTING with one counts as a heading
  /// wherever it is (a scan of several pages has a heading on each page),
  /// even when OCR merged it with a logo on the same line ("PRESCRIPTION
  /// Testville Hospital").
  static final Map<DocumentType, RegExp> _titles = {
    DocumentType.prescription: RegExp(r'^(prescription)(?![a-z])(?!\s+(?:on|at|for|given)\b)', caseSensitive: false),
    DocumentType.doctorVisit: RegExp(
        r'^(consultation\s+(?:record|note|notes|sheet|summary)|opd\s+(?:record|note|notes|card|sheet)|'
        r'out-?patient\s+(?:record|card|note)|case\s+sheet)(?![a-z])',
        caseSensitive: false),
    DocumentType.labReport: RegExp(
        r'^(laboratory\s+report|lab\s+report|test\s+report|investigation\s+report)(?![a-z])',
        caseSensitive: false),
    DocumentType.scan: RegExp(
        r'^(radiology\s+report|x-?ray\s+report|ultrasound\s+report|mri\s+report|ct\s+report|imaging\s+report)(?![a-z])',
        caseSensitive: false),
    DocumentType.dischargeSummary: RegExp(
        r'^(discharge\s+(?:summary|card|certificate|note|report)|summary\s+of\s+discharge)(?![a-z])',
        caseSensitive: false),
    DocumentType.invoice: RegExp(r'^(tax\s+invoice|invoice|cash\s+bill|final\s+bill|receipt)(?![a-z])',
        caseSensitive: false),
  };

  /// Printed prescription-form signals and their weight: the Drug / Dosage
  /// columns, the Morning / Noon / Evening / Night grid, the "R" (Rx) mark
  /// on its own line and the form's footer.
  static final List<(RegExp, double)> _prescriptionForm = [
    (RegExp(r'\bdrugs?\s*(?:name)?\s*(?:[&/,]|and)?\s*dos(?:age|e)\b', caseSensitive: false), 2),
    (RegExp(r'\bmorning\s*(?:after)?noon\s*(?:evening|eve)\s*night\b', caseSensitive: false), 2),
    (RegExp(r'^\s*(?:r|rx|℞)\s*[./:]?\s*$', caseSensitive: false, multiLine: true), 1),
    (RegExp(r'\bsignature\s+with\s+seal\b', caseSensitive: false), 1),
    (RegExp(r'\bplease\s+file\s+all\s+(?:the\s+)?reports\b', caseSensitive: false), 1),
  ];

  /// The heading [line] starts with (lower-cased), when it is printed as a
  /// title: in capitals, or a short line that is not a sentence.
  static String? _title(String line, RegExp re) {
    final t = line.trim();
    final m = re.firstMatch(t);
    if (m == null) return null;
    final phrase = m[1]!;
    final shout = phrase == phrase.toUpperCase();
    final short = t.split(RegExp(r'\s+')).length <= 6 && !RegExp(r'[.;]\s+\S').hasMatch(t);
    if (!shout && !short) return null;
    return phrase.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Printed document headings of different types in [text], first one of
  /// each type, as (line index, heading) in order of appearance.
  static List<(int, String)> documentHeadingsIn(String text) {
    final found = <DocumentType, (int, String)>{};
    for (final (i, line) in text.split('\n').indexed) {
      for (final MapEntry(key: type, value: re) in _titles.entries) {
        if (found.containsKey(type)) continue;
        final t = _title(line, re);
        if (t != null) found[type] = (i, t);
      }
    }
    return found.values.toList()..sort((a, b) => a.$1.compareTo(b.$1));
  }

  Classification classify(String text) {
    final lines = text.toLowerCase().split('\n');
    final titles = documentHeadingsIn(text);
    final titleLines = {for (final (i, _) in titles) i};

    // The first lines are the heading; a printed title lower down (a later
    // page's heading) counts as heading too.
    final heading = [
      ...lines.take(_headingLines),
      for (final (i, l) in lines.indexed)
        if (i >= _headingLines && titleLines.contains(i)) l,
    ].join('\n');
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
    for (final (re, weight) in _prescriptionForm) {
      if (re.hasMatch(text)) scores[DocumentType.prescription] = scores[DocumentType.prescription]! + weight;
    }

    final ranked = scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final best = ranked[0];
    final second = ranked[1].value;

    if (titles.length > 1 && best.value > 0) {
      // Several documents in one file: the strongest type, to be checked.
      return Classification(
        best.key,
        confident: false,
        scores: scores,
        documentHeadings: [for (final (_, t) in titles) t],
      );
    }

    final confident = best.value >= _minScore && best.value >= second * _minMargin;
    return Classification(
      confident ? best.key : DocumentType.other,
      confident: confident,
      scores: scores,
    );
  }
}
