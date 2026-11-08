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

/// Rows of a reference table for display, only when EVERY line (after the
/// header) is read into a row (see [parseReferenceTable]); otherwise null
/// and the lines are shown as written.
List<ReferenceRow>? parseReferenceRows(String body) {
  final t = parseReferenceTable(body);
  if (!t.allRead) return null;
  return [
    for (final r in t.rows)
      (
        code: r.code,
        description: r.description,
        interval: [r.range, ?r.unit].join(' '),
      ),
  ];
}

/// The columns a reference table can have.
enum ReferenceColumn { category, description, range }

/// One row of a printed reference table ("G3a Mildly to moderately
/// decreased 45–59"), read into its parts. Display only: never a result.
class ReferenceTableRow {
  const ReferenceTableRow({
    this.code,
    required this.description,
    required this.range,
    this.op,
    this.low,
    this.high,
    this.unit,
    this.inferred = false,
  });

  /// Category code ("G1 & G2", "G3a", "A1"); spaces inside one code are
  /// tidied ("G3 a" -> "G3a").
  final String? code;

  /// As written; a description wrapped over two lines is joined with a
  /// space. Empty when the table has no description column.
  final String description;

  /// The range as written ("≥ 60", "45–59", ">= 60", "2 60").
  final String range;

  /// '≥', '>', '≤', '<' or '='; null for a low–high interval.
  final String? op;

  /// Lower bound (inclusive for '≥' and intervals, exclusive for '>').
  final double? low;

  /// Upper bound (inclusive for '≤' and intervals, exclusive for '<').
  final double? high;

  /// Unit written on the row itself, if any.
  final String? unit;

  /// The symbol was read from a likely OCR mistake ("2 60" for "≥ 60"):
  /// the row must be checked against the original.
  final bool inferred;

  ReferenceTableRow _withDescription(String d) => ReferenceTableRow(
        code: code,
        description: d,
        range: range,
        op: op,
        low: low,
        high: high,
        unit: unit,
        inferred: inferred,
      );
}

/// A reference table read from a [ReferenceSection] body.
class ReferenceTable {
  const ReferenceTable({
    this.header,
    this.columns = const [],
    this.unit,
    this.rows = const [],
    this.unread = const [],
    this.ambiguous = false,
  });

  /// Header line(s) as written.
  final String? header;

  /// Column order as the rows are written, else as the header names them.
  final List<ReferenceColumn> columns;

  /// Unit of the range column: from the header ("GFR Range (mL/min/1.73
  /// m²)") or, when every row writes the same unit, that unit.
  final String? unit;

  final List<ReferenceTableRow> rows;

  /// Lines that could not be placed in a row, as written.
  final List<String> unread;

  /// A wrapped line had to be placed by a guess.
  final bool ambiguous;

  /// Category codes (G1-G5, A1-A3, Stage ...) appear in the table.
  bool get hasCodes => rows.any((r) => r.code != null) || unread.any(_startsWithCode);

  /// Every line was read into a row (at least two rows).
  bool get allRead => unread.isEmpty && rows.length >= 2;

  /// Read completely with no guessed symbol or placement.
  bool get certain => allRead && !ambiguous && !rows.any((r) => r.inferred);

  static bool _startsWithCode(String l) => _rtCodeStart.hasMatch(l.trim());
}

const _rtNum = r'\d+(?:[.,]\d+)?';
const _rtCodeOne = r'(?:G\s?[1-5](?:\s?[ab](?![A-Za-z]))?|A\s?[1-3])';
final _rtSpaces = RegExp(r'[   -​  　\t]+');
final _rtCodeStart = RegExp(
  r'^(?:(?:G\s?[1-5]\s?[ab]?|A\s?[1-3])(?![A-Za-z0-9])|(?:G[1-5][ab]?|A[1-3])(?=[A-Z][a-z]|[&,/])|'
  r'(?:stage|grade|class)\s*(?:[0-5]|IV|V|I{1,3})[ab]?\b)',
  caseSensitive: false,
);
final _rtCodeGroup = RegExp(
  '(?<![A-Za-z0-9])($_rtCodeOne(?:\\s*(?:&|,|/|\\band\\b|\\bor\\b)\\s*$_rtCodeOne)*'
  r'|(?:Stage|Grade|Class)\s*(?:[0-5]|IV|V|I{1,3})[ab]?)'
  r'(?![0-9a-z])',
);
final _rtRange = RegExp(
  '(?<![\\w.])($_rtNum)\\s*(?:-|–|—|−|‒|‐|‑|\\bto\\b)\\s*($_rtNum)(?!\\d)'
  '|(≥|≤|>=|=>|<=|=<|>|<|=|\\b(?:less than|below|under|greater than|more than|above|over)\\b)\\s*($_rtNum)',
  caseSensitive: false,
);
// OCR often reads "≥" as "2": "Normal 2 60".
final _rtOcrGe = RegExp('(?<![\\w.,\\-–])2\\s+($_rtNum)(?![\\d.,])');
final _rtUnit = RegExp(r'^\s*(%|[A-Za-zµμ]+(?:\s*/\s*(?:\d+(?:[.,]\d+)?\s*)?[A-Za-zµμ]+[²³2]?)+)');
final _rtHeaderUnit = RegExp(r'\(([^)]*[/%][^)]*)\)');
final _rtCategoryWord = RegExp(r'\b(?:categor(?:y|ies)|stages?|grades?|class(?:es)?)', caseSensitive: false);
final _rtDescriptionWord =
    RegExp(r'\b(?:description|interpretation|terms?|classification|risk|remarks?|status)\b', caseSensitive: false);
final _rtRangeWord = RegExp(r'\b(?:range|values?|levels?|interval|limits?)\b', caseSensitive: false);

String _rtNormalize(String line) => line.replaceAll(_rtSpaces, ' ').replaceAll(RegExp(' {2,}'), ' ').trim();

/// Separates columns that small print or OCR ran together
/// ("G3aMildly ... decreased45–59", "Normal≥60").
String _rtUnmerge(String line) => line
    .replaceAllMapped(RegExp(r'^((?:G[1-5][ab]?|A[1-3])(?:\s*[&,/]\s*(?:G[1-5][ab]?|A[1-3]))*)(?=[A-Z][a-z])'),
        (m) => '${m[1]} ')
    .replaceAllMapped(RegExp(r'([A-Za-z]{3,})(?=[≥≤<>=]|\d)'), (m) => '${m[1]} ')
    .replaceAllMapped(RegExp(r'(\d)(?=G[1-5]|A[1-3]|[A-Z][a-z])'), (m) => '${m[1]} ');

double? _rtNumber(String s) => double.tryParse(s.replaceAll(',', '.'));

String _rtTidyCode(String code) => code
    .replaceAllMapped(RegExp(r'([GA])\s+(\d)'), (m) => '${m[1]}${m[2]}')
    .replaceAllMapped(RegExp(r'(G\d)\s+([ab])'), (m) => '${m[1]}${m[2]}')
    .replaceAll(RegExp(r'\s*&\s*'), ' & ')
    .replaceAll(RegExp(r'\s*,\s*'), ', ')
    .replaceAll(RegExp(r'\s*/\s*'), '/')
    .trim();

String _rtOp(String raw) => switch (raw.toLowerCase()) {
      '≥' || '>=' || '=>' => '≥',
      '≤' || '<=' || '=<' => '≤',
      '>' || 'greater than' || 'more than' || 'above' || 'over' => '>',
      '<' || 'less than' || 'below' || 'under' => '<',
      _ => '=',
    };

/// One line read as a row (and the order its columns were written in), or
/// null when it does not hold exactly one range plus a code or description.
({ReferenceTableRow row, List<ReferenceColumn> order})? _rtRow(String line) {
  final t = _rtUnmerge(line);
  final ranges = _rtRange.allMatches(t).toList();
  var inferred = false;
  final RegExpMatch m;
  if (ranges.length == 1) {
    m = ranges.single;
  } else if (ranges.isEmpty) {
    final ocr = _rtOcrGe.allMatches(t).toList();
    if (ocr.length != 1) return null;
    m = ocr.single;
    inferred = true;
  } else {
    return null;
  }
  String? op;
  double? low, high;
  if (inferred) {
    op = '≥';
    low = _rtNumber(m.group(1)!);
  } else if (m.group(1) != null) {
    low = _rtNumber(m.group(1)!);
    high = _rtNumber(m.group(2)!);
    if (low == null || high == null || low > high) return null;
  } else {
    op = _rtOp(m.group(3)!);
    final v = _rtNumber(m.group(4)!);
    if (op == '≥' || op == '>' || op == '=') low = v;
    if (op == '≤' || op == '<' || op == '=') high = v;
  }
  final range = m.group(0)!.trim();
  final before = t.substring(0, m.start);
  var after = t.substring(m.end);
  String? unit;
  final u = _rtUnit.firstMatch(after);
  if (u != null && (u.group(1)!.contains('/') || u.group(1) == '%')) {
    unit = u.group(1)!.trim();
    after = after.substring(u.end);
  }
  // \u0000 marks where the range was, \u0001 the code.
  var rest = '$before \u0000 $after';
  final c = _rtCodeGroup.firstMatch(rest);
  final code = c == null ? null : _rtTidyCode(c.group(1)!);
  if (c != null) rest = rest.replaceRange(c.start, c.end, ' \u0001 ');
  final rangeAt = rest.indexOf('\u0000');
  final codeAt = rest.indexOf('\u0001');
  final descAt = rest.indexOf(RegExp('[A-Za-z]'));
  final description = rest
      .replaceAll(RegExp('[\u0000\u0001]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'^[\s:|;,\-–]+|[\s:|;,\-–]+$'), '')
      .trim();
  // Another number left over: values of two rows may be mixed.
  if (RegExp(r'\d').hasMatch(description)) return null;
  if (code == null && description.isEmpty) return null;
  final order = <(int, ReferenceColumn)>[
    if (codeAt >= 0) (codeAt, ReferenceColumn.category),
    if (description.isNotEmpty && descAt >= 0) (descAt, ReferenceColumn.description),
    (rangeAt, ReferenceColumn.range),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return (
    row: ReferenceTableRow(
      code: code,
      description: description,
      range: range,
      op: op,
      low: low,
      high: high,
      unit: unit,
      inferred: inferred,
    ),
    order: [for (final o in order) o.$2],
  );
}

/// Reads a reference table body (as stored in [ReferenceSection.body]) into
/// rows of category code, description and range, without mixing values
/// between rows. Header line(s) give the column order and unit; a
/// description wrapped onto its own line joins its row. Columns may come in
/// any order. Lines that cannot be placed are kept in
/// [ReferenceTable.unread]; nothing is guessed.
ReferenceTable parseReferenceTable(String body) {
  final lines = [
    for (final l in body.split('\n'))
      if (_rtNormalize(l).isNotEmpty) _rtNormalize(l),
  ];
  final headerLines = <String>[];
  var i = 0;
  // Header: leading lines with no number outside brackets, not a code row.
  while (i < lines.length &&
      !RegExp(r'\d').hasMatch(lines[i].replaceAll(RegExp(r'\([^)]*\)'), '')) &&
      !ReferenceTable._startsWithCode(lines[i]) &&
      (i == 0 ||
          _rtCategoryWord.hasMatch(lines[i]) ||
          _rtDescriptionWord.hasMatch(lines[i]) ||
          _rtRangeWord.hasMatch(lines[i]) ||
          _rtHeaderUnit.hasMatch(lines[i]))) {
    headerLines.add(lines[i]);
    i++;
  }
  final header = headerLines.isEmpty ? null : headerLines.join(' ');

  // Rows; short text-only lines are wrapped descriptions, placed after.
  final rows = <ReferenceTableRow?>[];
  final wrapped = <int, String>{}; // index in rows -> the line
  final unread = <String>[];
  List<ReferenceColumn>? firstOrder;
  for (; i < lines.length; i++) {
    final l = lines[i];
    final r = _rtRow(l);
    if (r != null) {
      rows.add(r.row);
      firstOrder ??= r.order;
      continue;
    }
    final textOnly = !RegExp(r'\d').hasMatch(l) &&
        RegExp('[A-Za-z]').hasMatch(l) &&
        !ReferenceTable._startsWithCode(l) &&
        l.split(' ').length <= 5;
    if (textOnly) {
      wrapped[rows.length] = l;
      rows.add(null);
    } else {
      unread.add(l);
    }
  }
  var ambiguous = false;
  bool dangling(String d) => RegExp(r'(?:\bto|\band|\bor|,|-|–)$', caseSensitive: false).hasMatch(d.trim());
  // A wrapped line joins the row above when it continues it (starts in
  // lower case, or the row above ends "... to"); else the row below when
  // that row's description starts in lower case; else it stays unread.
  for (final MapEntry(key: at, value: text) in wrapped.entries) {
    int? prev, next;
    for (var j = at - 1; j >= 0 && prev == null; j--) {
      if (rows[j] != null) prev = j;
    }
    for (var j = at + 1; j < rows.length && next == null; j++) {
      if (rows[j] != null) next = j;
    }
    if (prev != null && (RegExp('^[a-z]').hasMatch(text) || dangling(rows[prev]!.description))) {
      rows[prev] = rows[prev]!._withDescription('${rows[prev]!.description} $text'.trim());
    } else if (next != null && RegExp('^[a-z]').hasMatch(rows[next]!.description)) {
      rows[next] = rows[next]!._withDescription('$text ${rows[next]!.description}'.trim());
      // The line sat above its row (OCR of a two-line cell): the placement
      // is likely but must be checked.
      if (prev != null) ambiguous = true;
    } else {
      unread.add(text);
    }
  }
  final read = [for (final r in rows) ?r];

  String? unit;
  if (header != null) unit = _rtHeaderUnit.firstMatch(header)?.group(1)?.trim();
  if (unit == null && read.isNotEmpty && read.every((r) => r.unit != null)) {
    final units = {for (final r in read) r.unit!.replaceAll(' ', '').toLowerCase()};
    if (units.length == 1) unit = read.first.unit;
  }

  var columns = firstOrder ?? <ReferenceColumn>[];
  if (header != null && firstOrder == null) {
    final found = <(int, ReferenceColumn)>[
      if (_rtCategoryWord.firstMatch(header) case final m?) (m.start, ReferenceColumn.category),
      if (_rtDescriptionWord.firstMatch(header) case final m?) (m.start, ReferenceColumn.description),
      if (_rtRangeWord.firstMatch(header) case final m?) (m.start, ReferenceColumn.range),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    columns = [for (final f in found) f.$2];
  }

  return ReferenceTable(
    header: header,
    columns: columns,
    unit: unit,
    rows: read,
    unread: unread,
    ambiguous: ambiguous,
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
    this.route,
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

  /// Route as printed ("Oral", "IV"); null unless printed. (v19)
  final String? route;

  Medicine withPage(int? page) => Medicine(
    name: name,
    dosage: dosage,
    frequency: frequency,
    duration: duration,
    instructions: instructions,
    page: page,
    route: route,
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

/// What a listed item of a discharge summary is (v19). Persisted by
/// [dbValue]; never rename.
enum DischargeItemKind {
  diagnosis('diagnosis'),

  /// A procedure ("CAG", "PTCA to LAD"), with its findings and date.
  procedure('procedure'),

  /// ECG / EKG findings.
  ecg('ecg'),

  /// ECHO / echocardiogram findings.
  echo('echo'),

  /// Another investigation finding written as text ("Chest X-ray: Normal").
  /// Numeric results are lab results.
  investigation('investigation'),
  followUpInstruction('follow_up_instruction');

  const DischargeItemKind(this.dbValue);

  final String dbValue;

  static DischargeItemKind? fromDb(String? value) =>
      value == null ? null : values.where((k) => k.dbValue == value).firstOrNull;
}

/// How a diagnosis is printed (a discharge summary may list several).
enum DiagnosisStage {
  admission('admission'),
  provisional('provisional'),
  finalDiagnosis('final');

  const DiagnosisStage(this.dbValue);

  final String dbValue;

  static DiagnosisStage? fromDb(String? value) =>
      value == null ? null : values.where((k) => k.dbValue == value).firstOrNull;
}

/// One listed item of a discharge summary, as written.
class DischargeItem {
  const DischargeItem({required this.kind, required this.text, this.detail, this.date, this.stage, this.page});

  final DischargeItemKind kind;

  /// The item as written ("Coronary angiography", "LBBB").
  final String text;

  /// Findings written with it ("Minimal CAD; slow flow in LAD and RCA").
  final String? detail;

  /// Date printed with it (procedure / investigation date), if any.
  final DateTime? date;

  /// For a diagnosis: admission / provisional / final, when printed.
  final DiagnosisStage? stage;

  /// Page of the original (1-based), when known.
  final int? page;
}

/// Details of a discharge summary that are not common record metadata
/// (v19). Common metadata (title, hospital, person, patient, consultant as
/// the doctor, printed document date, medicines, numeric results,
/// follow-up date) stays on the record itself.
class DischargeSummaryDetails {
  const DischargeSummaryDetails({
    this.admissionDate,
    this.dischargeDate,
    this.ward,
    this.briefHistory,
    this.presentingComplaints,
    this.pastHistory,
    this.hospitalCourse,
    this.examination,
    this.vitals,
    this.dischargeCondition,
    this.items = const [],
  });

  final DateTime? admissionDate;

  /// The medical event date of the summary when set.
  final DateTime? dischargeDate;
  final String? ward;
  final String? briefHistory;
  final String? presentingComplaints;
  final String? pastHistory;
  final String? hospitalCourse;
  final String? examination;
  final String? vitals;
  final String? dischargeCondition;

  /// Diagnoses, procedures, ECG / ECHO and other investigation findings,
  /// and follow-up instructions, in order within each kind.
  final List<DischargeItem> items;

  List<DischargeItem> of(DischargeItemKind kind) => [for (final i in items) if (i.kind == kind) i];

  bool get isEmpty =>
      admissionDate == null &&
      dischargeDate == null &&
      [ward, briefHistory, presentingComplaints, pastHistory, hospitalCourse, examination, vitals, dischargeCondition]
          .every((s) => s == null || s.trim().isEmpty) &&
      items.every((i) => i.text.trim().isEmpty);
}

/// A "Label: value" line printed on a document that no record field holds
/// ("Blood Group: B+", "Allergies: NKDA", "Diet: Low salt"), kept as
/// written under "Other details found". Never a hospital identifier,
/// contact detail, address, signature or boilerplate (see
/// FieldRelevanceClassifier). Stored as a discharge_items row of kind
/// [dbKind] (label in item_text, value in detail), for any document type.
class OtherDetail {
  const OtherDetail({required this.label, required this.value, this.page, this.section});

  /// discharge_items.kind of these rows. Not a [DischargeItemKind]: the
  /// discharge details never read them.
  static const dbKind = 'other_detail';

  /// The label as printed ("Blood Group").
  final String label;

  /// The value as printed ("B+").
  final String value;

  /// The printed heading it sits under, when known. Stored in
  /// discharge_items.qualifier.
  final String? section;

  /// Page of the original (1-based), when known.
  final int? page;

  bool get isEmpty => label.trim().isEmpty && value.trim().isEmpty;
}
