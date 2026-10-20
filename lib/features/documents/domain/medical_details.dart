// Structured medical information attached to a document. Values are kept
// as text exactly as written in the document (e.g. "13.1", "2,400.00") so
// nothing is lost or changed by number conversion.

class LabResult {
  const LabResult({
    required this.testName,
    this.value,
    this.unit,
    this.referenceRange,
    this.flag,
    this.method,
    this.page,
  });

  final String testName;
  final String? value;
  final String? unit;
  final String? referenceRange;

  /// H / L etc., only when printed on the report.
  final String? flag;

  /// Test method as written ("Jaffe", "ISE (Indirect)").
  final String? method;

  /// Page of the original document this row was read from (1-based), when
  /// known. Provenance only: the original file is never changed. (v11)
  final int? page;

  /// e.g. "13.1 g/dL"
  String get valueWithUnit => [?value, ?unit].join(' ');

  LabResult withPage(int? page) => LabResult(
    testName: testName,
    value: value,
    unit: unit,
    referenceRange: referenceRange,
    flag: flag,
    method: method,
    page: page,
  );
}

/// Reference information printed by the lab for comparison (a CKD stage
/// table, guideline categories): kept as written, never the patient's own
/// results. Not used in Health, trends or the doctor summary. (v17)
class ReferenceSection {
  const ReferenceSection({this.title, required this.body, this.page, this.firstLine});

  /// Heading as written ("Comment:", "KDIGO 2012"), if any.
  final String? title;

  /// The lines as written, joined with new lines.
  final String body;

  /// Page of the original (1-based), when known.
  final int? page;

  /// Line of the extracted text where it starts (1-based), for "show where".
  final int? firstLine;

  List<String> get lines => [
        for (final l in body.split('\n'))
          if (l.trim().isNotEmpty) l.trim(),
      ];
}

/// One row of a reference table for display: optional category code,
/// description and interval (with unit) as written.
typedef ReferenceRow = ({String? code, String description, String interval});

final _referenceRow = RegExp(
  r'^((?:G[1-5][ab]?|A[1-3])(?:\s*(?:&|and|,)\s*(?:G[1-5][ab]?|A[1-3]))*|Stage\s*[0-5IV]+[ab]?|Grade\s*\d+|Class\s*[IV\d]+)?'
  r'\s*[:\-–]?\s*([A-Za-z][A-Za-z ,/()\-]*?)?\s*'
  r'((?:[<>≤≥]=?|=)\s*\d+(?:\.\d+)?|\d+(?:\.\d+)?\s*(?:-|–|to)\s*\d+(?:\.\d+)?)\s*([A-Za-z/%µ²0-9.]*)\s*$',
  caseSensitive: false,
);

/// Rows of a reference table for display, only when EVERY line (after a
/// header line without numbers) reads as code? + description + interval
/// (+ unit); otherwise null and the lines are shown as written.
List<ReferenceRow>? parseReferenceRows(String body) {
  final rows = <ReferenceRow>[];
  final lines = [for (final l in body.split('\n')) if (l.trim().isNotEmpty) l.trim()];
  if (lines.isNotEmpty && !RegExp(r'\d').hasMatch(lines.first.replaceAll(RegExp(r'\([^)]*\)'), ''))) {
    lines.removeAt(0);
  }
  for (final t in lines) {
    final m = _referenceRow.firstMatch(t);
    if (m == null) return null;
    final code = m.group(1)?.trim();
    final description = m.group(2)?.trim() ?? '';
    if ((code == null || code.isEmpty) && description.isEmpty) return null;
    rows.add((
      code: code == null || code.isEmpty ? null : code,
      description: description,
      interval: [m.group(3)!.trim(), if ((m.group(4) ?? '').isNotEmpty) m.group(4)!].join(' '),
    ));
  }
  return rows.length < 2 ? null : rows;
}

class Medicine {
  const Medicine({
    required this.name,
    this.dosage,
    this.frequency,
    this.duration,
    this.instructions,
    this.page,
  });

  /// Including strength and form, e.g. "Atorvastatin 10 mg tablet".
  final String name;

  /// Amount per dose, e.g. "1 tablet".
  final String? dosage;
  final String? frequency;
  final String? duration;
  final String? instructions;

  /// Page of the original document this medicine was read from (1-based),
  /// when known. (v11)
  final int? page;

  Medicine withPage(int? page) => Medicine(
    name: name,
    dosage: dosage,
    frequency: frequency,
    duration: duration,
    instructions: instructions,
    page: page,
  );
}

class ImagingReport {
  const ImagingReport({this.scanType, this.bodyPart, this.findings, this.impression});

  final String? scanType;
  final String? bodyPart;
  final String? findings;
  final String? impression;

  bool get isEmpty =>
      scanType == null && bodyPart == null && findings == null && impression == null;
}

class BillItem {
  const BillItem({required this.description, this.amount});

  final String description;
  final String? amount;
}

class MedicalBill {
  const MedicalBill({this.billNumber, this.totalAmount, this.items = const []});

  final String? billNumber;
  final String? totalAmount;
  final List<BillItem> items;

  bool get isEmpty => billNumber == null && totalAmount == null && items.isEmpty;
}

/// How a document's information was captured.
enum ExtractionSource {
  /// Read from the PDF's own text, then reviewed by the user.
  pdfText,

  /// Read by on-device OCR, then reviewed by the user.
  ocr,

  /// No text could be extracted; entered by the user.
  manual,
}

/// What suggested the details before the user verified them.
enum ExtractionEngine {
  /// Built-in keyword and pattern rules.
  rules,

  /// A language model running on this phone. Older versions only (the
  /// on-device model was removed); kept so saved records still load.
  onDeviceAi,

  /// A cloud language model, used only with the user's per-document consent.
  cloudAi,

  /// Built-in rules and the on-device model together, every value checked
  /// against the document text. Older versions only; kept for saved records.
  hybrid,
}
