import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/medical_details.dart';
import 'extracted_record.dart';
import 'grounding_validator.dart';
import 'medical_info_extractor.dart';
import 'source_locator.dart';

/// Deterministic checks and page provenance applied to every extraction
/// (rules, LLM, hybrid) before the user reviews it. Checks only ever make a
/// value UNCERTAIN (the user decides); they never invent or remove data.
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

  static const futureDateReason = 'This date is after today. Check the document date.';
  static const twoDigitFutureYearReason =
      'The year is written with two digits and reads as a future year. Check the date.';
  static const earlyDateReason = 'This date is before 1950. Check the year.';
  static const followUpBeforeReason = 'The follow-up date is before the document date. Check both dates.';
  static const followUpSameDayReason =
      'The follow-up date is the same day as the document date. Check both dates.';
  static const followUpFarReason =
      'The follow-up date is more than 2 years after the document date. Check both dates.';
  static const reportBeforeReason = 'The report date is before the document (collection) date. Check both dates.';
  static const reportLateReason =
      'The report date is more than 90 days after the document (collection) date. Check both dates.';
  static const notANumberReason = 'A number was expected for this test. Check the result against the original.';
  static const unknownUnitReason = 'This unit is not written in the document. Check it against the original.';
  static const oddRangeReason = 'The reference range looks unusual. Check it against the original.';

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
    final labPages = pages.labPages([for (final i in r.labResults) i.value]);
    final labs = [
      for (final (i, item) in r.labResults.indexed)
        ExtractedItem(
          item.value.withPage(labPages[i]),
          uncertainReason: item.uncertainReason ?? labRowProblem(item.value, grounding),
        ),
    ];
    final medPages = pages.medicinePages([for (final m in r.medicines) m.value]);
    final meds = [
      for (final (i, item) in r.medicines.indexed)
        ExtractedItem(item.value.withPage(medPages[i]), uncertainReason: item.uncertainReason),
    ];
    return r.copyWith(date: date, reportDate: report, followUpDate: followUp, labResults: labs, medicines: meds);
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Calendar days from [a] to [b] (exact across daylight-saving changes).
  static int _daysBetween(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

  /// "Several different dates are written in this document (12 Mar 2022,
  /// 4 Jun 2024). Check which one is the document date."
  static String severalDatesReason(List<DateTime> dates) {
    final shown = [for (final d in dates.take(3)) formatShortDate(d)].join(', ');
    final more = dates.length > 3 ? ' and ${dates.length - 3} more' : '';
    return 'Several different dates are written in this document ($shown$more). '
        'Check which one is the document date.';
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

  /// Page of each lab row, in order (null when unknown).
  List<int?> labPages(List<LabResult> rows) => _assign([for (final r in rows) (r.testName, r.value)]);

  /// Page of each medicine, in order (null when unknown).
  List<int?> medicinePages(List<Medicine> meds) => _assign([for (final m in meds) (m.name, m.dosage)]);

  List<int?> _assign(List<(String, String?)> items) {
    if (!_known) return List.filled(items.length, null);
    final used = <int>{};
    return [for (final (name, detail) in items) _pick(name, detail, used)];
  }

  int? _pick(String name, String? detail, Set<int> used) {
    final lines = _locator.find(name, max: 10000);
    if (lines.isEmpty) return null;
    final withDetail = detail == null || detail.trim().isEmpty
        ? lines
        : lines.where((l) => GroundingValidator(l.line).inSource(detail)).toList();
    final candidates = withDetail.isEmpty ? lines : withDetail;
    final pick = candidates.where((l) => !used.contains(l.lineNumber)).firstOrNull ?? candidates.first;
    used.add(pick.lineNumber);
    return pageOfLine(pick.lineNumber);
  }
}
