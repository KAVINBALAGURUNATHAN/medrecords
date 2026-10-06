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
