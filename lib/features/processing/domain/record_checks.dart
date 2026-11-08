import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/medical_details.dart';
import '../../trends/domain/lab_values.dart';
import 'extracted_record.dart';
import 'field_relevance.dart';
import 'grounding_validator.dart';
import 'medical_info_extractor.dart';
import 'multi_document_hint.dart';
import 'section_classifier.dart';
import 'source_locator.dart';
import '../../../l10n/l10n.dart';

/// Deterministic checks and page provenance applied to every extraction
/// (rules, LLM, hybrid) before the user reviews it. Checks only ever make a
/// value UNCERTAIN (the user decides) or move rows to reference
/// information; they never invent or discard data.
///
/// Dates (none of these changes a date; they only ask the user to check):
/// - Document date after today (one day of slack for time zones):
///   UNCERTAIN, except on an appointment slip, whose date is the visit.
/// - Any date before 1950: UNCERTAIN (a misread year).
/// - Report date before the document (collection) date, or more than
///   90 days after it: report date UNCERTAIN.
/// - Several DIFFERENT labelled document / visit dates ("Date: ..." on
///   different pages of a multi-visit scan): document date UNCERTAIN.
/// - Follow-up date before, or on the same day as, the document date, or
///   more than 2 years after it: follow-up UNCERTAIN.
/// Other checks:
/// - A lab result that should be a number (numeric range on the report)
///   but has none: row UNCERTAIN.
/// - A unit that is neither written in the document nor a known unit: row
///   UNCERTAIN.
/// - A reference range with numbers but no recognisable range form: row
///   UNCERTAIN.
/// - Each lab row and medicine gets the page of the document it was read
///   from, when the page layout is known.
/// - Rows read from a reference table the lab printed for comparison (a
///   CKD stage table) are moved to reference information, never discarded;
///   ranges printed on the lines below a result are attached, uncertain
///   ([classifySections]).
/// - The same lab result printed again in the same report (another panel,
///   another page) is kept once ([mergeRepeatedLabs]), after the sections.
abstract final class RecordChecks {
  /// A document date later than today plus this is treated as a misread
  /// (a day of slack for time zones).
  static const futureSlack = Duration(days: 1);

  /// Dates before this year are checked (a misread year).
  static const earliestYear = 1950;

  /// A report issued more than this after the collection date is unusual.
  static const reportLag = Duration(days: 90);

  /// A follow-up more than this after the document date is unusual.
  static const followUpMax = Duration(days: 2 * 365 + 1);

  static String get futureDateReason => currentL10n.rvReasonFutureDate;
  static String get twoDigitFutureYearReason =>
      currentL10n.rvReasonTwoDigitFutureYear;
  static String get earlyDateReason => currentL10n.rvReasonEarlyDate;
  static String get followUpBeforeReason => currentL10n.rvReasonFollowUpBefore;
  static String get followUpSameDayReason =>
      currentL10n.rvReasonFollowUpSameDay;
  static String get followUpFarReason =>
      currentL10n.rvReasonFollowUpFar;
  static String get reportBeforeReason => currentL10n.rvReasonReportBefore;
  static String get reportLateReason =>
      currentL10n.rvReasonReportLate;
  static String get notANumberReason => currentL10n.rvReasonNotANumber;
  static String get unknownUnitReason => currentL10n.rvReasonUnknownUnit;
  static String get oddRangeReason => currentL10n.rvReasonOddRange;

  static ExtractedRecord apply(
    ExtractedRecord r,
    String source, {
    ExtractionContext context = const ExtractionContext(),
    DateTime? now,
  }) {
    final today = _day(now ?? appNow());
    final latest = today.add(futureSlack);
    final appointment = r.type.value == DocumentType.appointment;
    var date = r.date;
    if (date.value case final d? when !date.isUncertain) {
      final reason = d.year < earliestYear
          ? earlyDateReason
          : !appointment && _day(d).isAfter(latest)
              ? futureDateReason
              : _severalDates(source);
      if (reason != null) date = ExtractedField.uncertain(d, reason: reason);
    }
    final docDay = date.value == null ? null : _day(date.value!);

    var report = r.reportDate;
    if (report.value case final rd? when !report.isUncertain) {
      final day = _day(rd);
      final reason = rd.year < earliestYear
          ? earlyDateReason
          : !appointment && day.isAfter(latest)
              ? futureDateReason
              : docDay == null
                  ? null
                  : day.isBefore(docDay)
                      ? reportBeforeReason
                      : _daysBetween(docDay, day) > reportLag.inDays
                          ? reportLateReason
                          : null;
      if (reason != null) report = ExtractedField.uncertain(rd, reason: reason);
    }

    var followUp = r.followUpDate;
    if (followUp.value case final f? when !followUp.isUncertain) {
      final day = _day(f);
      // Same day / far: only against a certain document date (an unlabelled
      // one may be this very follow-up date). An appointment slip's next
      // visit IS its date.
      final sure = docDay != null && !date.isUncertain;
      final reason = f.year < earliestYear
          ? earlyDateReason
          : docDay != null && day.isBefore(docDay)
              ? followUpBeforeReason
              : sure && day == docDay && !appointment
                  ? followUpSameDayReason
                  : sure && _daysBetween(docDay, day) > followUpMax.inDays
                      ? followUpFarReason
                      : null;
      if (reason != null) followUp = ExtractedField.uncertain(f, reason: reason);
    }
    final grounding = GroundingValidator(source);
    final pages = PageLocator(source, context.pageStartLines);
    final rows = [for (final i in r.labResults) i.value];
    final labLines = pages.labLines(rows);
    final checked = [
      for (final (i, item) in r.labResults.indexed)
        item.withValue(
          item.value.withPage(labLines[i] == null ? null : pages.pageOfLine(labLines[i]!)),
          uncertainReason: item.uncertainReason ?? labRowProblem(item.value, grounding),
        ),
    ];
    // Sections first (reference tables / ranges), then repeats: rows moved
    // to reference information are never merged, and a range attached from
    // the lines below makes a row uncertain, so it is never merged either.
    // Both steps only read [source], so applying the checks again gives the
    // same record (idempotent).
    final sections = classifySections(checked, labLines, source, context);
    // Repeats are merged only within one report: never when the file looks
    // like several documents or carries several visit dates.
    final oneReport = sections.labs.length < 2 ||
        (_severalDates(source) == null && !looksLikeSeveralDocuments(source, context.pageStartLines));
    final labs = oneReport ? mergeRepeatedLabs(sections.labs) : sections.labs;
    final medPages = pages.medicinePages([for (final m in r.medicines) m.value]);
    final meds = [
      for (final (i, item) in r.medicines.indexed)
        item.withValue(item.value.withPage(medPages[i]), uncertainReason: item.uncertainReason),
    ];
    return withoutExcluded(r.copyWith(
      date: date,
      reportDate: report,
      followUpDate: followUp,
      labResults: labs,
      referenceSections: sections.referenceSections,
      medicines: meds,
    ));
  }

  /// [r] without anything [FieldRelevanceClassifier] excludes, whichever
  /// engine read it (rules, cloud reply, fallbacks): hospital identifiers,
  /// phone / e-mail / web and page markers are cut out of every text
  /// value (clinical prose loses nothing else); names, places and other
  /// details also lose slogans, letterhead branding, addresses and
  /// signatures; a title or hospital keeps no tagline, address or phone;
  /// other details that
  /// are excluded are dropped. A value with nothing left becomes missing.
  /// Idempotent.
  static ExtractedRecord withoutExcluded(ExtractedRecord r) {
    ExtractedField<String> clean(ExtractedField<String> f, String? Function(String) by) {
      final v = f.value;
      if (v == null) return f;
      final c = by(v);
      if (c == v) return f;
      if (c == null) return const ExtractedField.missing();
      return f.isUncertain
          ? ExtractedField.uncertain(c,
              reason: f.reason!,
              confidence: f.confidence,
              alternative: f.alternative == null ? null : (by(f.alternative!) ?? f.alternative),
              alternativeSource: f.alternativeSource,
              unreadable: f.unreadable)
          : ExtractedField.found(c, confidence: f.confidence);
    }

    // Clinical prose: only identifiers, contact details and page markers
    // are cut out, never a whole line of clinical text.
    String? text(String v) => FieldRelevanceClassifier.scrub(v);
    // Names, places and other-detail values: branding, address and
    // letterhead lines are dropped too.
    String? candidate(String v) => FieldRelevanceClassifier.scrubCandidate(v);
    // A name is dropped whole when the line is branding or contact details.
    String? name(String v) => FieldRelevanceClassifier.line(v, footer: false).excluded ? null : candidate(v);
    return r.copyWith(
      title: clean(r.title, FieldRelevanceClassifier.cleanTitle),
      hospital: clean(r.hospital, FieldRelevanceClassifier.cleanHospital),
      doctor: clean(r.doctor, name),
      patientName: clean(r.patientName, name),
      facilityLocation:
          clean(r.facilityLocation, (v) => FieldRelevanceClassifier.scrubCandidate(v, keepAddress: true)),
      department: clean(r.department, candidate),
      diagnosis: clean(r.diagnosis, text),
      notes: clean(r.notes, text),
      followUpInstructions: clean(r.followUpInstructions, text),
      testsOrdered: clean(r.testsOrdered, text),
      discharge: r.discharge.mapText(
        (f) => clean(f, text),
        items: [
          for (final i in r.discharge.items)
            if (text(i.value.text) case final t?)
              ExtractedItem(
                DischargeItem(
                  kind: i.value.kind,
                  text: t,
                  detail: i.value.detail == null ? null : text(i.value.detail!),
                  date: i.value.date,
                  stage: i.value.stage,
                  page: i.value.page,
                ),
                uncertainReason: i.uncertainReason,
              ),
        ],
      ),
      otherDetails: [
        for (final o in r.otherDetails)
          if (!FieldRelevanceClassifier.field(o.value.label, o.value.value).excluded)
            if (candidate(o.value.value) case final v?)
              ExtractedItem(OtherDetail(label: o.value.label, value: v, page: o.value.page, section: o.value.section),
                  uncertainReason: o.uncertainReason),
      ],
    );
  }

  static String get maybeReferenceTableReason => currentL10n.rvReasonMaybeReferenceTable;
  static String get rangeBelowResultReason => currentL10n.rvReasonRangeBelowResult;
  static String get checkReferenceInfoReason => currentL10n.rvReasonCheckReferenceInfo;
  static String get referenceTableUnclearReason => currentL10n.rvReasonReferenceTableUnclear;

  /// Sorts lab rows against the report's sections ([SectionClassifier]),
  /// given the 1-based line each row was read from ([labLines], null when
  /// not found in the text):
  /// - a row inside a reference table the classifier is sure of
  ///   ([SectionDecision.autoAccepted]) is taken out of the results: its
  ///   text is kept, as written, in the reference sections;
  /// - a row inside a reference table it is less sure of, or a code /
  ///   interval-only row in a section it cannot tell, stays a result but
  ///   UNCERTAIN ([maybeReferenceTableReason]);
  /// - hard veto: a row whose line holds a measured value with a known unit
  ///   is never taken out (at most flagged);
  /// - a result with no range followed, within 2 lines, by a reference
  ///   range section ("Male: 13-17" / "Female: 12-15") gets those lines as
  ///   its range, as written and joined with "; ", and is UNCERTAIN
  ///   ([rangeBelowResultReason]). No range is picked by the patient's sex
  ///   and an existing range is never replaced.
  /// Reference tables (confidence at least [SectionRules.reviewAt]) become
  /// reference sections, once each (the same table printed on several
  /// pages is kept at its first page); uncertain below
  /// [SectionRules.acceptAt]. Nothing is invented: every value is text of
  /// [source].
  static ({List<ExtractedItem<LabResult>> labs, List<ExtractedItem<ReferenceSection>> referenceSections})
      classifySections(
    List<ExtractedItem<LabResult>> rows,
    List<int?> labLines,
    String source,
    ExtractionContext context,
  ) {
    if (source.trim().isEmpty) return (labs: rows, referenceSections: const []);
    final decisions = const SectionClassifier().classify(
      source,
      pageStartLines: context.pageStartLines,
      lowConfidenceLines: context.lowConfidenceLines,
      ocrQuality: context.ocrQuality,
    );
    final labs = <ExtractedItem<LabResult>>[];
    final rangeUsed = <SectionDecision>{};
    for (final (i, item) in rows.indexed) {
      final line = labLines[i];
      final d = line == null ? null : SectionClassifier.atLine(decisions, line);
      final row = line == null ? null : d?.section.rowAt(line);
      final vetoed = row != null && row.measuredWithUnit;
      if (d != null && d.bestGuess == SectionKind.referenceTable && d.autoAccepted && !vetoed) continue;
      final flag = d != null &&
          ((d.bestGuess == SectionKind.referenceTable && d.kind != SectionKind.uncertain) ||
              (d.kind == SectionKind.uncertain && row != null && row.tableLike));
      if (flag) {
        labs.add(item.withValue(item.value, uncertainReason: item.uncertainReason ?? maybeReferenceTableReason));
        continue;
      }
      final range = item.value.referenceRange?.trim() ?? '';
      final below = range.isEmpty && line != null && row != null && row.measuredWithUnit && !row.hasInterval
          ? decisions
              .where((x) =>
                  x.kind == SectionKind.referenceRange &&
                  !rangeUsed.contains(x) &&
                  x.section.headerRow == null &&
                  x.section.firstContentLine > line &&
                  x.section.firstContentLine - line <= SectionRules.rangeAfterLines &&
                  x.section.rows.every((r) => r.intervalOnly))
              .firstOrNull
          : null;
      if (below != null) {
        rangeUsed.add(below);
        final v = item.value;
        labs.add(item.withValue(
          LabResult(
            testName: v.testName,
            value: v.value,
            unit: v.unit,
            referenceRange: [for (final r in below.section.rows) r.text].join('; '),
            flag: v.flag,
            method: v.method,
            page: v.page,
          ),
          uncertainReason: item.uncertainReason ?? rangeBelowResultReason,
        ));
        continue;
      }
      labs.add(item);
    }
    final seen = <String>{};
    final refs = <ExtractedItem<ReferenceSection>>[];
    for (final d in decisions) {
      if (d.kind != SectionKind.referenceTable) continue;
      final s = d.section;
      final body = s.lines.join('\n');
      if (body.trim().isEmpty || !seen.add(GroundingValidator.tight(body))) continue;
      // A category table (G1-G5, A1-A3) not read completely into rows
      // (a line left over, a symbol or wrapped line placed by a guess) is
      // kept as written and marked for review, never dropped.
      final table = parseReferenceTable(body);
      refs.add(ExtractedItem(
        ReferenceSection(title: s.heading, body: body, page: s.page, firstLine: s.firstLine),
        uncertainReason: !d.autoAccepted
            ? checkReferenceInfoReason
            : table.hasCodes && !table.certain
                ? referenceTableUnclearReason
                : null,
      ));
    }
    return (labs: labs, referenceSections: refs);
  }

  /// The lab rows of ONE report with repeats of the same result merged
  /// into the first printing (rules in [isSameLabResult]: same test and
  /// specimen, same result, same unit, compatible range and method). The
  /// first printing keeps its page; a range, method or flag only the repeat
  /// printed fills the gap. Rows read unclearly are never merged: the user
  /// checks each one. Different results, units, specimens, ranges or
  /// methods stay separate rows.
  static List<ExtractedItem<LabResult>> mergeRepeatedLabs(List<ExtractedItem<LabResult>> rows) {
    final out = <ExtractedItem<LabResult>>[];
    for (final row in rows) {
      final i = row.isUncertain
          ? -1
          : out.indexWhere((k) => !k.isUncertain && isSameLabResult(k.value, row.value));
      if (i < 0) {
        out.add(row);
        continue;
      }
      final k = out[i].value, d = row.value;
      String? fill(String? kept, String? other) => kept == null || kept.trim().isEmpty ? other : kept;
      out[i] = ExtractedItem(LabResult(
        testName: k.testName,
        value: k.value,
        unit: k.unit,
        referenceRange: fill(k.referenceRange, d.referenceRange),
        flag: fill(k.flag, d.flag),
        method: fill(k.method, d.method),
        page: k.page ?? d.page,
      ));
    }
    return out;
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Calendar days from [a] to [b] (exact across daylight-saving changes).
  static int _daysBetween(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

  /// "Several different dates are written in this document (12 Mar 2022,
  /// 4 Jun 2024). Check which one is the document date."
  static String severalDatesReason(List<DateTime> dates) {
    final shown = [for (final d in dates.take(3)) formatShortDate(d)].join(', ');
    final l = currentL10n;
    return l.rvReasonSeveralDates(dates.length > 3 ? l.rvAndMore(shown, dates.length - 3) : shown);
  }

  /// "Date: 12/03/2022", "Visit date - 4 Jun 2024", "| Dt. 05.06.2024": a
  /// document / visit date label at the start of a line or after a column
  /// gap. Not "Date of birth", "Report date" or "Next visit date".
  static final _visitDateLabel = RegExp(
    r'(?:^|[|;]|\s{2,})\s*(?:(?:visit|consultation|opd)\s+)?(?:date|dt)\.?\s*[:\-–]\s*',
    caseSensitive: false,
  );

  /// For a multi-visit scan: the different dates written right after a
  /// document-date label (oldest first), when there is more than one.
  static String? _severalDates(String source) {
    final dates = <DateTime>{};
    for (final line in source.split(RegExp(r'\r?\n'))) {
      for (final m in _visitDateLabel.allMatches(line)) {
        final d = RuleBasedMedicalExtractor.dateAtStart(line.substring(m.end));
        if (d != null) dates.add(_day(d));
      }
    }
    if (dates.length < 2) return null;
    return severalDatesReason(dates.toList()..sort());
  }

  static final _digit = RegExp(r'\d');
  static final _rangeForm = RegExp(
    r'\d\s*(?:-|–|—|to)\s*[<>]?\s*\d|[<>≤≥]|\bupto\b|\bup to\b|\bless than\b|'
    r'\bmore than\b|\bgreater than\b|\bbelow\b|\babove\b|\bmin\b|\bmax\b',
    caseSensitive: false,
  );

  /// Units seen on lab reports, compared without spaces and case.
  static const _knownUnits = {
    '%',
    'g/dl',
    'mg/dl',
    'mg/l',
    'g/l',
    'ug/dl',
    'µg/dl',
    'mcg/dl',
    'ng/ml',
    'pg/ml',
    'ug/l',
    'µg/l',
    'ng/dl',
    'mmol/l',
    'umol/l',
    'µmol/l',
    'meq/l',
    'mmol/mol',
    'u/l',
    'iu/l',
    'miu/ml',
    'uiu/ml',
    'µiu/ml',
    'iu/ml',
    'u/ml',
    'fl',
    'pg',
    'mm/hr',
    'mm/h',
    'mm/1sthr',
    'cells/cumm',
    'cells/µl',
    'cells/ul',
    '/cumm',
    '/µl',
    '/ul',
    '/hpf',
    '/lpf',
    'x10^3/µl',
    'x10^3/ul',
    '10^3/µl',
    '10^3/ul',
    'x10^6/µl',
    '10^6/µl',
    'lakhs/cumm',
    'million/cumm',
    'mill/cumm',
    'thou/cumm',
    'ml/min/1.73m2',
    'ml/min/1.73m²',
    'sec',
    'seconds',
    'ratio',
    'mosm/kg',
    'mg/24hrs',
    'mg/g',
    'kg/m2',
    'mmhg',
    'bpm',
  };

  /// True for a unit seen on lab reports (spaces and case ignored; "µ"
  /// spellings and "²" as written in [_knownUnits]).
  static bool isKnownUnit(String? unit) {
    final u = unit?.trim().toLowerCase().replaceAll(' ', '');
    if (u == null || u.isEmpty) return false;
    return _knownUnits.contains(u) || _knownUnits.contains(u.replaceAll('μ', 'µ'));
  }

  /// Why a lab row needs checking, or null.
  static String? labRowProblem(LabResult t, GroundingValidator source) {
    final value = t.value?.trim() ?? '';
    final range = t.referenceRange?.trim() ?? '';
    final numericRange = _digit.hasMatch(range) && _rangeForm.hasMatch(range);
    if (value.isNotEmpty && !_digit.hasMatch(value) && numericRange && _looksQuantitative(value)) {
      return notANumberReason;
    }
    final unit = t.unit?.trim();
    if (unit != null &&
        unit.isNotEmpty &&
        !source.inSource(unit) &&
        !_knownUnits.contains(unit.toLowerCase().replaceAll(' ', ''))) {
      return unknownUnitReason;
    }
    if (range.isNotEmpty && _digit.hasMatch(range) && !_rangeForm.hasMatch(range)) return oddRangeReason;
    return null;
  }

  static final _qualitativeResult = RegExp(
    r'reactive|detected|seen|nil|absent|present|negative|positive|trace|normal|clear|turbid|hazy|yellow|straw|'
    r'amber|colou?rless|acidic|alkaline|formed|watery|loose|brown|few|occasional|plenty|numerous|\+',
    caseSensitive: false,
  );

  /// A result that is neither a number nor a recognised qualitative word.
  static bool _looksQuantitative(String value) => !_qualitativeResult.hasMatch(value);
}

/// Finds the page each lab row / medicine was read from, from the lines
/// where the document's pages start. Rows printed more than once are given
/// successive occurrences, so a test repeated on page 3 gets page 3.
class PageLocator {
  PageLocator(this.source, this.pageStartLines) : _locator = SourceLocator(source);

  final String source;

  /// 1-based line numbers where each page starts; empty when unknown.
  final List<int> pageStartLines;
  final SourceLocator _locator;

  bool get _known => pageStartLines.isNotEmpty;

  /// Page (1-based) of the 1-based [line], or null when pages are unknown.
  int? pageOfLine(int line) {
    if (!_known) return null;
    var page = 1;
    for (final (i, start) in pageStartLines.indexed) {
      if (start <= line) page = i + 1;
    }
    return page;
  }

  /// Line (1-based) each lab row was read from, in order (null when not
  /// found in the text). Known whether or not pages are.
  List<int?> labLines(List<LabResult> rows) => _lines([for (final r in rows) (r.testName, r.value)]);

  /// Page of each lab row, in order (null when unknown).
  List<int?> labPages(List<LabResult> rows) =>
      _known ? [for (final l in labLines(rows)) l == null ? null : pageOfLine(l)] : List.filled(rows.length, null);

  /// Page of each medicine, in order (null when unknown).
  List<int?> medicinePages(List<Medicine> meds) => _known
      ? [for (final l in _lines([for (final m in meds) (m.name, m.dosage)])) l == null ? null : pageOfLine(l)]
      : List.filled(meds.length, null);

  List<int?> _lines(List<(String, String?)> items) {
    final used = <int>{};
    return [for (final (name, detail) in items) _pick(name, detail, used)];
  }

  int? _pick(String name, String? detail, Set<int> used) {
    var lines = _locator.find(name, max: 10000);
    // A long test name may be wrapped over two or three lines.
    if (lines.isEmpty) lines = _locator.findWrapped(name, max: 10000);
    // Or wrapped after the result ("eGFR - ESTIMATED GLOMERULAR 92 ..." /
    // "FILTRATION RATE"): the start of the name, on the result's line.
    final words = name.trim().split(RegExp(r'\s+'));
    for (var n = words.length - 1; lines.isEmpty && n >= 1; n--) {
      final start = _locator.find(words.take(n).join(' '), max: 10000);
      lines = [
        for (final l in start)
          if (detail != null && GroundingValidator(l.line).inSource(detail)) l,
      ];
    }
    if (lines.isEmpty) return null;
    final withDetail = detail == null || detail.trim().isEmpty
        ? lines
        : lines.where((l) => GroundingValidator(l.line).inSource(detail)).toList();
    final candidates = withDetail.isEmpty ? lines : withDetail;
    final pick = candidates.where((l) => !used.contains(l.lineNumber)).firstOrNull ?? candidates.first;
    used.add(pick.lineNumber);
    return pick.lineNumber;
  }
}
