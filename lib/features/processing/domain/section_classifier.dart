import 'dart:math' as math;

import '../../documents/domain/medical_details.dart';
import '../../trends/domain/lab_values.dart';
import '../../trends/domain/test_groups.dart';
import 'record_checks.dart';

// Splits a report's text into sections and tells the patient's own results
// apart from reference information the lab prints for comparison (a CKD
// stage table, guideline categories, "Male: 13 - 17" lines). Pure Dart,
// deterministic, no network. It only ever classifies text that is written;
// it never infers which category the patient is in.

/// What a section of a report is.
enum SectionKind {
  /// The patient's own measured results ("CREATININE 0.72 mg/dL 0.5-1").
  patientResult,

  /// Reference ranges printed under a result ("Male: 13 - 17").
  referenceRange,

  /// A table printed for comparison: categories with their cut-offs
  /// ("G3a Mildly to moderately decreased 45-59"). Not results.
  referenceTable,

  /// Anything else (patient banner, notes, terms).
  other,

  /// Not sure (confidence below [SectionRules.reviewAt]).
  uncertain,
}

/// Shape of one line of text.
enum RowShape {
  blank,

  /// "Comment:", "This table shows ...:".
  heading,

  /// A table header ("Test Name Result Unit Bio. Ref. Interval").
  header,

  /// "Patient Name : Ms. X" (a banner / label line).
  labelValue,

  /// A plain number outside any interval ("SODIUM 139 mmol/L 136-145").
  measured,

  /// Only interval numbers ("Normal 13-17", "Kidney failure < 15").
  intervalOnly,

  /// Starts with a category code ("G3a", "A1", "Stage 2", "Grade 1").
  categoryCode,

  /// A sentence (many words).
  prose,

  /// Other text (a wrapped test name, "Page 1 of 4").
  plain,
}

/// Classification rules: every weight and threshold in one place (each
/// covered by tests). Feature ids are used in [SectionDecision.evidence].
abstract final class SectionRules {
  /// At or above: the decision is applied without asking.
  static const acceptAt = 0.75;

  /// At or above (and below [acceptAt]): applied as a suggestion the user
  /// checks. Below: uncertain, nothing is moved.
  static const reviewAt = 0.45;

  /// No single feature contributes more than this.
  static const featureCap = 0.35;

  /// Below this for P, T and R (and no numbers): the section is "other".
  static const otherBelow = 0.20;

  /// Confidence: weight of the best score and of the margin over the
  /// second best (margin counted fully at [marginFull]).
  static const bestWeight = 0.6, marginWeight = 0.4, marginFull = 0.4;

  /// Evidence from fewer than 2 families caps confidence here.
  static const singleFamilyCap = 0.60;

  /// Fewer than 2 content lines (not a reference range) caps it here.
  static const fewLinesCap = 0.70;

  /// Poor OCR (share of low-confidence lines at or above
  /// [lowConfidenceShare], or quality below [minOcrQuality]) multiplies it.
  static const poorOcrFactor = 0.85, lowConfidenceShare = 0.30, minOcrQuality = 0.6;

  /// Two rows read as one section only when the shape change (measured <->
  /// category / interval) lasts fewer than this many rows.
  static const sustainedRows = 2;

  /// A sentence: at least this many words.
  static const proseWords = 7;

  /// Interval bounds "meet" (T5) when within this of each other.
  static const partitionSlack = 1.0;

  /// T5 needs at least this many intervals.
  static const partitionMin = 3;

  /// R3: a range section starting within this many lines after a result.
  static const rangeAfterLines = 2;

  /// R5: a range section of at most this many content lines.
  static const shortRangeLines = 4;

  // Patient result (P).
  static const p1ValueHeader = 0.30, p2UnitOrRangeHeader = 0.10, p3MeasuredWithUnit = 0.25;
  static const p4MeasuredAndInterval = 0.15, p5SpecimenContext = 0.05, p6KnownTest = 0.10, p7Flag = 0.05;

  // Reference table (T).
  static const t1TableHeader = 0.30, t2CategoryCodes = 0.20, t3Descriptors = 0.15, t4IntervalOnly = 0.20;
  static const t5Partition = 0.15, t6TableHeading = 0.10, t7AnalyteElsewhere = 0.05, t8Citation = 0.05;

  // Reference range (R).
  static const r1RangeLabel = 0.35, r2Qualifier = 0.20, r3AfterResult = 0.15, r4IntervalOnly = 0.10;
  static const r5Short = 0.05;

  // Penalties.
  static const measuredPenalty = 0.20, codePenalty = 0.20, valueHeaderPenalty = 0.15;

  /// Feature id -> evidence family. Confidence needs 2+ families.
  static const families = {
    'P1': 'header', 'P2': 'header', 'T1': 'header', 'R1': 'header', //
    'P5': 'context', 'T6': 'context', 'T7': 'context', 'T8': 'context', 'R3': 'context',
    'P6': 'lexical', 'T2': 'lexical', 'T3': 'lexical', 'R2': 'lexical', 'P7': 'lexical',
    'P3': 'numeric', 'P4': 'numeric', 'T4': 'numeric', 'T5': 'numeric', 'R4': 'numeric', 'R5': 'numeric',
  };

  /// OCR-tolerant header vocabulary, by column group.
  static const vocabulary = {
    'value': ['result', 'results', 'observed', 'value', 'values'],
    'name': ['test', 'tests', 'parameter', 'parameters', 'investigation', 'investigations', 'analyte'],
    'unit': ['unit', 'units', 'uom'],
    'range': ['ref', 'reference', 'bio', 'biological', 'interval', 'range', 'normal'],
    'method': ['method', 'methodology'],
    'table': ['category', 'categories', 'stage', 'stages', 'grade', 'description', 'interpretation', //
      'classification', 'risk', 'gfr range'],
  };
}

/// A run of lines of the text read as one part of the report.
class DocumentSection {
  DocumentSection._(this.firstLine, this.page);

  /// 1-based line numbers (inclusive).
  final int firstLine;
  int lastLine = 0;

  /// Page of [firstLine], when pages are known.
  final int? page;

  /// Heading line(s) as written, joined with a space.
  String? heading;

  /// Header row as written.
  String? headerRow;

  final List<SectionRow> rows = [];

  /// Header row and content rows as written (not the heading).
  List<String> get lines => [?headerRow, for (final r in rows) r.text];

  bool contains(int line) => line >= firstLine && line <= lastLine;

  SectionRow? rowAt(int line) => rows.where((r) => r.line == line).firstOrNull;

  /// Rows with a number (measured or interval).
  /// Banner labels and sentences do not count.
  Iterable<SectionRow> get dataRows =>
      rows.where((r) => r.hasNumber && r.shape != RowShape.labelValue && r.shape != RowShape.prose);

  int get firstContentLine => rows.isEmpty ? firstLine : rows.first.line;
}

/// One content line of a section.
class SectionRow {
  SectionRow._({
    required this.line,
    required this.text,
    required this.shape,
    required this.plainNumbers,
    required this.measuredWithUnit,
    required this.interval,
    required this.namePart,
    required this.flag,
  });

  final int line;
  final String text;
  final RowShape shape;

  /// Numbers outside any interval ("139" in "SODIUM 139 mmol/L 136-145").
  final int plainNumbers;

  /// One of [plainNumbers] is followed by a known lab unit.
  final bool measuredWithUnit;

  /// The first interval written on the line ("136-145", "< 15"), as written.
  final String? interval;

  /// Text before the first number.
  final String namePart;

  /// "H" / "L" after the value.
  final bool flag;

  bool get hasInterval => interval != null;
  bool get hasNumber => plainNumbers > 0 || hasInterval;
  bool get intervalOnly => hasInterval && plainNumbers == 0;

  /// Code or interval-only: the shape of a reference table row.
  bool get tableLike => shape == RowShape.categoryCode || intervalOnly;
}

/// The classifier's decision for one section.
class SectionDecision {
  const SectionDecision(this.section, this.bestGuess, this.confidence, this.evidence, this.scores);

  final DocumentSection section;

  /// Highest-scoring kind, whatever the confidence.
  final SectionKind bestGuess;
  final double confidence;

  /// Feature id -> contribution (penalties negative), for tests and logs.
  final Map<String, double> evidence;

  /// Score per kind (patientResult, referenceRange, referenceTable).
  final Map<SectionKind, double> scores;

  SectionKind get kind => confidence < SectionRules.reviewAt ? SectionKind.uncertain : bestGuess;
  bool get autoAccepted => confidence >= SectionRules.acceptAt;
  bool get needsReview => !autoAccepted && confidence >= SectionRules.reviewAt;
}

class SectionClassifier {
  const SectionClassifier();

  static const acceptAt = SectionRules.acceptAt;
  static const reviewAt = SectionRules.reviewAt;

  /// Decisions for every section of [text], in order.
  List<SectionDecision> classify(
    String text, {
    List<int> pageStartLines = const [],
    Set<String> lowConfidenceLines = const {},
    double ocrQuality = 1,
  }) {
    final sections = segment(text, pageStartLines: pageStartLines);
    final measured = [
      for (final s in sections)
        for (final r in s.rows)
          if (r.plainNumbers > 0) (s, r),
    ];
    final lowConf = {for (final l in lowConfidenceLines) l.trim()};
    return [
      for (final s in sections) _decide(s, measured, lowConf, ocrQuality, text),
    ];
  }

  /// The decision whose section holds the 1-based [line], or null.
  static SectionDecision? atLine(List<SectionDecision> decisions, int line) =>
      decisions.where((d) => d.section.contains(line)).firstOrNull;

  /// For rows with no text to check (read from images): a bare category
  /// code or descriptor as the name ("G3a", "Kidney failure"), or an
  /// interval as the value ("45-59") for a name that is not a known test.
  static bool looksLikeReferenceEntry(LabResult r) {
    final name = r.testName.trim();
    if (_bareCode.hasMatch(name) || _descriptorName.hasMatch(name)) return true;
    final value = r.value?.trim() ?? '';
    final intervalValue = _intervalBetween.hasMatch(value) && parseLabNumber(value) == null;
    return intervalValue && testGroupOf(name) == TestGroup.other && knownTestOf(name) == null;
  }

  /// A line read as one measured result ("Haemoglobin 13.2 g/dL 13-17"):
  /// the name before the value, the value, a known unit right after it and
  /// the first interval, all as written. Null when the line has no named,
  /// plain measured value (a category row like "G4 Severely decreased
  /// 15-29" gives null).
  static LabResult? measuredRowOf(String line) {
    final r = const SectionClassifier()._readRow(1, line);
    if (r.plainNumbers == 0 || r.namePart.isEmpty) return null;
    if (r.shape == RowShape.labelValue || r.shape == RowShape.prose || r.shape == RowShape.categoryCode) return null;
    final text = line.trim();
    final without = text.replaceAll(_interval, ' ');
    final m = _plainNumber.firstMatch(without)!;
    final token = RegExp(r'^\s*(\S+)').firstMatch(without.substring(m.end))?.group(1);
    return LabResult(
      testName: r.namePart.replaceFirst(RegExp(r'[\s:\-–]+$'), ''),
      value: m.group(0),
      unit: RecordChecks.isKnownUnit(token) ? token : null,
      referenceRange: r.interval,
    );
  }

  // ---- segmentation ------------------------------------------------------

  /// Splits [text] into sections (see the plan: breaks at a page start, a
  /// header row, a heading, 2+ blank lines, a label block, and a sustained
  /// change between measured and table-like rows).
  List<DocumentSection> segment(String text, {List<int> pageStartLines = const []}) {
    final lines = text.split(RegExp(r'\r?\n'));
    final rows = [for (final (i, l) in lines.indexed) _readRow(i + 1, l)];
    final starts = pageStartLines.toSet();
    int? pageOf(int line) {
      if (pageStartLines.isEmpty) return null;
      var page = 1;
      for (final (i, s) in pageStartLines.indexed) {
        if (s <= line) page = i + 1;
      }
      return page;
    }

    final out = <DocumentSection>[];
    DocumentSection? cur;
    String? mode; // 'M', 'T', 'L'
    var run = 0;
    var blanks = 0;
    void close() {
      if (cur != null && (cur!.rows.isNotEmpty || cur!.headerRow != null || cur!.heading != null)) out.add(cur!);
      cur = null;
      mode = null;
      run = 0;
    }

    DocumentSection open(int line) => cur = DocumentSection._(line, pageOf(line));
    String? classOf(SectionRow r) => r.shape == RowShape.labelValue
        ? 'L'
        : r.tableLike
            ? 'T'
            : r.plainNumbers > 0
                ? 'M'
                : null;

    String? nextClass(int from) {
      var seen = 0;
      for (var j = from; j < rows.length && seen < 2; j++) {
        final r = rows[j];
        if (r.shape == RowShape.blank) continue;
        if (r.shape == RowShape.heading || r.shape == RowShape.header) return null;
        seen++;
        final c = classOf(r);
        if (c != null) return c;
      }
      return null;
    }

    for (final (i, r) in rows.indexed) {
      if (starts.contains(r.line) && r.line > 1) close();
      if (r.shape == RowShape.blank) {
        blanks++;
        if (blanks >= 2) close();
        continue;
      }
      blanks = 0;
      switch (r.shape) {
        case RowShape.heading:
          if (cur == null || cur!.rows.isNotEmpty || cur!.headerRow != null) {
            close();
            open(r.line);
          }
          cur!.heading = [?cur!.heading, r.text.trim()].join(' ');
          cur!.lastLine = r.line;
          continue;
        case RowShape.header:
          if (cur == null || cur!.rows.isNotEmpty || cur!.headerRow != null) {
            close();
            open(r.line);
          }
          cur!.headerRow = r.text.trim();
          cur!.lastLine = r.line;
          continue;
        default:
      }
      // "Page 2 of 4": page furniture, never part of a section.
      if (_pageLine.hasMatch(r.text)) {
        close();
        continue;
      }
      // A sentence after table rows is a note, not part of the table.
      if (cur != null && mode == 'T' && r.shape == RowShape.prose) close();
      final c = classOf(r);
      if (cur != null && mode != null && c != null && c != mode) {
        final sustained = c == 'L' || mode == 'L' || nextClass(i + 1) == c || run >= SectionRules.sustainedRows;
        if (sustained) close();
      } else if (cur != null && mode == 'L' && c == null) {
        close();
      } else if (cur != null && c == 'L' && mode == null && cur!.rows.isNotEmpty) {
        close();
      }
      if (cur == null) open(r.line);
      cur!.rows.add(r);
      cur!.lastLine = r.line;
      if (c != null) {
        run = c == mode ? run + 1 : 1;
        mode = c;
      }
    }
    close();
    return out;
  }

  // ---- row reading -------------------------------------------------------

  static const _numPattern = r'\d+(?:[.,]\d+)?';
  static final _interval = RegExp(
    '(?:(?:[<>≤≥]\\s*=?|\\b(?:less than|more than|greater than|upto|up to)\\b)\\s*$_numPattern'
    '|(?<![\\w.])$_numPattern\\s*(?:-|–|—|\\bto\\b)\\s*$_numPattern(?![\\w.]))',
    caseSensitive: false,
  );
  static final _intervalBetween = RegExp(r'^\d+(?:\.\d+)?\s*(?:-|–|—|to)\s*\d+(?:\.\d+)?$', caseSensitive: false);
  static final _plainNumber = RegExp(r'(?<![\w./^])\d+(?:\.\d+)?(?![\w./^])');
  // A code, or a code run into the next column ("G3aMildly", small print).
  static final _codeCaps = RegExp(r'^(?:G[1-5][ab]?|A[1-3])(?:(?![\w/])|(?=[A-Z][a-z]))');
  static final _codeWords = RegExp(r'^(?:stage\s*[0-5ivIV]+[ab]?|grade\s*\d+|class\s*[ivIV\d]+)\b', caseSensitive: false);
  static final _bareCode = RegExp(
    r'^(?:(?:G[1-5][ab]?|A[1-3])(?:\s*(?:&|and|,)\s*(?:G[1-5][ab]?|A[1-3]))*|stage\s*[0-5IV]+[ab]?|grade\s*\d+)$',
  );
  static final _descriptorName = RegExp(
    r'^(?:normal or high|(?:mildly|moderately|severely)(?:\s+to\s+(?:moderately|severely))?\s+(?:decreased|increased)|'
    r'kidney failure|desirable|borderline(?:\s+high)?|optimal|near optimal|prediabet\w*|deficien\w*|'
    r'insufficien\w*|sufficien\w*|toxic\w*)$',
    caseSensitive: false,
  );
  static final _descriptor = RegExp(
    r'\b(?:normal or high|(?:mildly|moderately|severely)\b[\w\s]{0,20}?\b(?:decreased|increased)|mildly to moderately|'
    r'kidney failure|desirable|borderline|optimal|prediabet\w*|deficien\w*|insufficien\w*|sufficien\w*|toxic\w*)',
    caseSensitive: false,
  );
  static final _notesHeading = RegExp(
      r'^(?:comments?|references?|interpretation|clinical significance|notes?|remarks?)\s*(?::|$)', caseSensitive: false);
  static final _labelValue = RegExp(r'^([A-Za-z][A-Za-z ./()&_\-]{1,30}?)\s*:\s*(\S.*)$');
  static final _rangeLabel = RegExp(
    r'^(?:bio(?:logical)?\.?\s*)?(?:ref(?:erence)?\.?|normal)\s*(?:range|interval|values?)?s?\s*[:\-–]',
    caseSensitive: false,
  );
  static final _qualifier = RegExp(
    r'\b(?:males?|females?|men|women|adults?|child(?:ren)?|infants?|newborns?|elderly|years?|yrs?|pregnan\w*)\b|'
    r'^\s*[MF]\s*[:\-]',
    caseSensitive: false,
  );
  static final _pageLine = RegExp(r'^page\s*\d+(?:\s*(?:of|/)\s*\d+)?$', caseSensitive: false);
  static final _word = RegExp(r'[A-Za-z]{2,}');
  static final _parenthetical = RegExp(r'\([^)]*\)');
  static final _flag = RegExp(r'^\s*(?:\S+\s+)?(?:H|L|HIGH|LOW|High|Low)\b');

  SectionRow _readRow(int line, String raw) {
    final text = raw.trim();
    SectionRow row(RowShape shape, {int plain = 0, bool unit = false, String? interval, String name = '', bool flag = false}) =>
        SectionRow._(
          line: line,
          text: text,
          shape: shape,
          plainNumbers: plain,
          measuredWithUnit: unit,
          interval: interval,
          namePart: name,
          flag: flag,
        );
    if (text.isEmpty) return row(RowShape.blank);
    if (_isHeader(text)) return row(RowShape.header);
    if (_notesHeading.hasMatch(text) && _word.allMatches(text).length <= 2) return row(RowShape.heading);
    if (text.endsWith(':') && !RegExp(r'\d').hasMatch(text.replaceAll(_parenthetical, '')) &&
        _word.allMatches(text).length <= 14) {
      return row(RowShape.heading);
    }

    // A code row whose columns ran together ("decreased45–59") is read
    // with the columns apart; [SectionRow.text] stays as written.
    final probe = _codeCaps.hasMatch(text)
        ? text.replaceAllMapped(RegExp(r'([A-Za-z]{3,})(?=[≥≤<>=]|\d)'), (m) => '${m[1]} ')
        : text;
    final intervalMatch = _interval.firstMatch(probe);
    final withoutIntervals = probe.replaceAll(_interval, ' ');
    final numbers = _plainNumber.allMatches(withoutIntervals).toList();
    var unit = false;
    var flag = false;
    for (final m in numbers) {
      final rest = withoutIntervals.substring(m.end);
      final token = RegExp(r'^\s*(\S+)').firstMatch(rest)?.group(1)?.replaceFirst(RegExp(r'[,;]$'), '');
      if (RecordChecks.isKnownUnit(token)) unit = true;
      if (_flag.hasMatch(rest)) flag = true;
    }
    final firstNumber = [
      ?numbers.firstOrNull?.start,
      ?intervalMatch?.start,
    ].fold<int?>(null, (a, b) => a == null || b < a ? b : a);
    final name = probe.substring(0, firstNumber ?? probe.length).trim();
    final interval = intervalMatch?.group(0)?.trim();

    final label = _labelValue.firstMatch(text);
    if (label != null &&
        !_rangeLabel.hasMatch(text) &&
        !_qualifier.hasMatch(label.group(1)!) &&
        !(interval != null && numbers.isEmpty)) {
      return row(RowShape.labelValue, plain: numbers.length, interval: interval, name: name);
    }
    if (_codeCaps.hasMatch(text) || _codeWords.hasMatch(text)) {
      return row(RowShape.categoryCode, plain: numbers.length, unit: unit, interval: interval, name: name);
    }
    if (_pageLine.hasMatch(text)) return row(RowShape.plain);
    if (_word.allMatches(text).length >= SectionRules.proseWords && !unit) {
      return row(RowShape.prose, name: name);
    }
    if (numbers.isNotEmpty) {
      return row(RowShape.measured, plain: numbers.length, unit: unit, interval: interval, name: name, flag: flag);
    }
    if (interval != null) return row(RowShape.intervalOnly, interval: interval, name: name);
    return row(RowShape.plain, name: name);
  }

  // ---- vocabulary --------------------------------------------------------

  /// Lower case with common OCR confusions folded: 1 / i / I -> l, 0 -> o,
  /// 5 -> s, rn -> m.
  static String fold(String s) => s
      .toLowerCase()
      .replaceAll('rn', 'm')
      .replaceAll(RegExp('[1i]'), 'l')
      .replaceAll('0', 'o')
      .replaceAll('5', 's');

  static final Map<String, Set<String>> _foldedVocab = {
    for (final MapEntry(:key, :value) in SectionRules.vocabulary.entries) key: {for (final w in value) fold(w)},
  };

  /// Column groups named in [line] (OCR-tolerant).
  static Set<String> vocabularyGroups(String line) {
    final tokens = fold(line.replaceAll(_parenthetical, ' '))
        .split(RegExp(r'[^a-z]+'))
        .where((t) => t.isNotEmpty)
        .toList();
    final pairs = [for (var i = 0; i + 1 < tokens.length; i++) '${tokens[i]} ${tokens[i + 1]}'];
    final out = <String>{};
    for (final MapEntry(:key, :value) in _foldedVocab.entries) {
      for (final w in value) {
        final candidates = w.contains(' ') ? pairs : tokens;
        if (candidates.any((t) => t == w || (w.length >= 5 && t.length >= 5 && _withinOneEdit(t, w)))) {
          out.add(key);
          break;
        }
      }
    }
    return out;
  }

  static bool _isHeader(String text) {
    if (text.endsWith(':')) return false;
    final bare = text.replaceAll(_parenthetical, ' ');
    // Digits only inside words (OCR: "Resu1t", "Categ0ry").
    if (RegExp(r'(?<![A-Za-z])\d+(?![A-Za-z])').hasMatch(bare) || bare.trim().endsWith('.')) return false;
    if (_word.allMatches(bare).length > 12) return false;
    final groups = vocabularyGroups(text);
    if (groups.length >= 2) return true;
    // Two table words alone ("Category Description").
    final tableWords = fold(text).split(RegExp(r'[^a-z]+')).where(_foldedVocab['table']!.contains).length;
    return tableWords >= 2;
  }

  /// Damerau-Levenshtein distance of at most one.
  static bool _withinOneEdit(String a, String b) {
    if (a == b) return true;
    if ((a.length - b.length).abs() > 1) return false;
    if (a.length == b.length) {
      final diff = [for (var i = 0; i < a.length; i++) if (a[i] != b[i]) i];
      if (diff.length == 1) return true;
      return diff.length == 2 && diff[1] == diff[0] + 1 && a[diff[0]] == b[diff[1]] && a[diff[1]] == b[diff[0]];
    }
    final (s, l) = a.length < b.length ? (a, b) : (b, a);
    var i = 0;
    while (i < s.length && s[i] == l[i]) {
      i++;
    }
    return s.substring(i) == l.substring(i + 1);
  }

  // ---- features and confidence -------------------------------------------

  static final _specimen = RegExp(r'\b(?:serum|plasma|urine|whole blood|specimen|sample|collected)\b', caseSensitive: false);
  static final _tableHeading = RegExp(
    r'\b(?:comments?|interpretation|this table|categor\w*|classification|guidelines?|kdigo|ada|ncep)\b',
    caseSensitive: false,
  );
  static final _year = RegExp(r'\((?:19|20)\d{2}\)|\b(?:19|20)\d{2}\b');

  SectionDecision _decide(
    DocumentSection s,
    List<(DocumentSection, SectionRow)> measured,
    Set<String> lowConf,
    double ocrQuality,
    String text,
  ) {
    final evidence = <String, double>{};
    double f(String id, double w, double x) {
      final v = math.min(SectionRules.featureCap, w * x);
      if (v > 0) evidence[id] = v;
      return v;
    }

    final data = s.dataRows.toList();
    final n = data.length;
    double share(bool Function(SectionRow) test) => n == 0 ? 0 : data.where(test).length / n;
    final header = s.headerRow == null ? const <String>{} : vocabularyGroups(s.headerRow!);
    final valueHeader = header.contains('value');
    final headings = [?s.heading, ?s.headerRow].join(' ');

    // P: patient results.
    final p1 = valueHeader && (header.contains('name') || header.contains('range'));
    final p3Share = share((r) => r.measuredWithUnit && !r.tableLike);
    final measuredRows = data.where((r) => r.plainNumbers > 0 && !r.tableLike).toList();
    var p = 0.0;
    p += f('P1', SectionRules.p1ValueHeader, p1 ? 1 : 0);
    p += f('P2', SectionRules.p2UnitOrRangeHeader, header.contains('unit') || header.contains('range') ? 1 : 0);
    p += f('P3', SectionRules.p3MeasuredWithUnit, p3Share);
    p += f('P4', SectionRules.p4MeasuredAndInterval, share((r) => r.plainNumbers > 0 && r.hasInterval && !r.tableLike));
    p += f('P5', SectionRules.p5SpecimenContext,
        _specimen.hasMatch([headings, for (final r in s.rows) r.text].join('\n')) && measuredRows.isNotEmpty ? 1 : 0);
    p += f('P6', SectionRules.p6KnownTest,
        n == 0 ? 0 : measuredRows.where((r) => r.namePart.isNotEmpty && testGroupOf(r.namePart) != TestGroup.other).length / n);
    p += f('P7', SectionRules.p7Flag, share((r) => r.flag && !r.tableLike));

    // T: reference table.
    final codeShare = share((r) => r.shape == RowShape.categoryCode);
    var t = 0.0;
    t += f('T1', SectionRules.t1TableHeader, header.contains('table') && !valueHeader ? 1 : 0);
    t += f('T2', SectionRules.t2CategoryCodes, codeShare);
    t += f('T3', SectionRules.t3Descriptors, share((r) => _descriptor.hasMatch(r.text)));
    t += f('T4', SectionRules.t4IntervalOnly, share((r) => r.intervalOnly));
    t += f('T5', SectionRules.t5Partition, _partitions(data) ? 1 : 0);
    t += f('T6', SectionRules.t6TableHeading, s.heading != null && _tableHeading.hasMatch(s.heading!) ? 1 : 0);
    t += f('T7', SectionRules.t7AnalyteElsewhere, n > 0 && _analyteElsewhere(s, headings, measured, text) ? 1 : 0);
    t += f('T8', SectionRules.t8Citation,
        s.heading != null && RegExp(r'\breferences?\b', caseSensitive: false).hasMatch(s.heading!) &&
                s.rows.any((r) => _year.hasMatch(r.text))
            ? 1
            : 0);

    // R: reference range.
    var r = 0.0;
    r += f('R1', SectionRules.r1RangeLabel, share((x) => _rangeLabel.hasMatch(x.text) && x.hasInterval));
    r += f('R2', SectionRules.r2Qualifier, share((x) => x.hasInterval && _qualifier.hasMatch(x.text)));
    r += f('R3', SectionRules.r3AfterResult, n > 0 && s.headerRow == null && _rightAfterResult(s, measured) ? 1 : 0);
    r += f('R4', SectionRules.r4IntervalOnly, share((x) => x.intervalOnly));
    r += f('R5', SectionRules.r5Short, n > 0 && s.rows.length <= SectionRules.shortRangeLines ? 1 : 0);

    // Penalties.
    final penP3 = p3Share * SectionRules.measuredPenalty;
    final penCode = codeShare * SectionRules.codePenalty;
    final penHeader = p1 ? SectionRules.valueHeaderPenalty : 0.0;
    if (penP3 > 0) evidence['-P3'] = -penP3;
    if (penCode > 0) evidence['-T2'] = -penCode;
    if (penHeader > 0) evidence['-P1'] = -penHeader;
    p = (p - penCode).clamp(0, 1);
    t = (t - penP3 - penHeader).clamp(0, 1);
    r = (r - penP3).clamp(0, 1);

    final scores = {SectionKind.patientResult: p, SectionKind.referenceTable: t, SectionKind.referenceRange: r};
    if (p < SectionRules.otherBelow && t < SectionRules.otherBelow && r < SectionRules.otherBelow && n == 0) {
      return SectionDecision(s, SectionKind.other, 1 - math.max(p, math.max(t, r)), evidence, scores);
    }
    final ranked = scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final best = ranked.first, second = ranked[1];
    var conf = SectionRules.bestWeight * best.value +
        SectionRules.marginWeight * math.min(1.0, (best.value - second.value) / SectionRules.marginFull);
    final prefix = switch (best.key) {
      SectionKind.patientResult => 'P',
      SectionKind.referenceTable => 'T',
      _ => 'R',
    };
    final families = {
      for (final MapEntry(:key, :value) in evidence.entries)
        if (value > 0 && key.startsWith(prefix)) SectionRules.families[key],
    };
    if (families.length < 2) conf = math.min(conf, SectionRules.singleFamilyCap);
    final sectionLines = s.lines;
    final low = sectionLines.isEmpty ? 0 : sectionLines.where((l) => lowConf.contains(l.trim())).length / sectionLines.length;
    if (low >= SectionRules.lowConfidenceShare || ocrQuality < SectionRules.minOcrQuality) {
      conf *= SectionRules.poorOcrFactor;
    }
    if (s.rows.length < 2 && best.key != SectionKind.referenceRange) conf = math.min(conf, SectionRules.fewLinesCap);
    return SectionDecision(s, best.key, conf.clamp(0, 1).toDouble(), evidence, scores);
  }

  /// T5: the intervals cover the number line one after another (bounds
  /// meet within [SectionRules.partitionSlack]).
  static bool _partitions(List<SectionRow> rows) {
    final ranges = [
      for (final r in rows)
        if (r.interval != null) ReferenceRange.parse(r.interval!.replaceAll(',', '.')),
    ].nonNulls.toList();
    if (ranges.length < SectionRules.partitionMin) return false;
    ranges.sort((a, b) => (a.low ?? double.negativeInfinity).compareTo(b.low ?? double.negativeInfinity));
    for (var i = 0; i + 1 < ranges.length; i++) {
      final hi = ranges[i].high, lo = ranges[i + 1].low;
      if (hi == null || lo == null || (lo - hi).abs() > SectionRules.partitionSlack) return false;
    }
    return true;
  }

  /// T7: the analyte named in the section's heading / header is measured
  /// in another section (matched by [normalizeTestName]).
  static bool _analyteElsewhere(
    DocumentSection s,
    String headings,
    List<(DocumentSection, SectionRow)> measured,
    String text,
  ) {
    final words = RegExp(r'[A-Za-z][A-Za-z0-9\-]*').allMatches(headings).map((m) => m[0]!).toList();
    final keys = <String>{
      for (var len = 1; len <= 4; len++)
        for (var i = 0; i + len <= words.length; i++) normalizeTestName(words.sublist(i, i + len).join(' ')),
    }..removeWhere((k) => k.length < 3);
    if (keys.isEmpty) return false;
    final lines = text.split(RegExp(r'\r?\n'));
    for (final (other, row) in measured) {
      if (identical(other, s)) continue;
      var name = row.namePart;
      // A result on its own line under a wrapped name.
      if (name.isEmpty) {
        final above = [for (var j = row.line - 3; j < row.line - 1; j++) if (j >= 0) lines[j].trim()];
        name = above.join(' ');
      }
      if (name.isEmpty) continue;
      if (keys.contains(normalizeTestName(name))) return true;
      final known = knownTestOf(name.replaceFirst(RegExp(r'^[^A-Za-z]+'), ''));
      if (known != null && keys.contains(known.id)) return true;
    }
    return false;
  }

  /// R3: the section's first content line is within
  /// [SectionRules.rangeAfterLines] after a measured row of another section.
  static bool _rightAfterResult(DocumentSection s, List<(DocumentSection, SectionRow)> measured) {
    final first = s.firstContentLine;
    return measured.any((m) =>
        !identical(m.$1, s) && m.$2.line < first && first - m.$2.line <= SectionRules.rangeAfterLines && !m.$2.tableLike);
  }
}
