import '../../../core/utils/app_clock.dart';
import '../../documents/domain/document_date_kind.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/medical_details.dart';
import '../../trends/domain/test_groups.dart';
import 'document_classifier.dart';
import 'extracted_record.dart';
import 'field_relevance.dart';
import 'medical_info_extractor.dart';
import 'medical_label_registry.dart';
import 'record_checks.dart';
import '../../../l10n/l10n.dart';

part 'discharge_summary_reader.dart';

/// Rule-based extraction of explicitly written information.
///
/// Principles (medical data):
/// - Only values that appear in the text, copied as written.
/// - Labelled fields ("Date", "Doctor", "Bill number") and clear table rows
///   only. No inference of diagnoses, medicines or dates.
/// - Not present: status MISSING, value null.
/// - Present but possibly wrong (unclear OCR, ambiguous or unlabelled
///   date, unlabelled doctor): status UNCERTAIN with the text exactly as
///   read, e.g. "Dr. Aru?" is never "corrected" to "Dr. Arun".
class RuleBasedMedicalExtractor implements MedicalInfoExtractor {
  const RuleBasedMedicalExtractor();

  /// Below this OCR text quality, everything read by OCR is uncertain.
  static const _poorQuality = 0.6;

  @override
  String get name => 'Rules';

  @override
  bool get sendsDataOffDevice => false;

  @override
  Future<ExtractorOutput> extract(
    String text, {
    ExtractionContext context = const ExtractionContext(),
  }) async {
    final classification = const DocumentClassifier().classify(text);
    return ExtractorOutput(record: extractRecord(text, classification, context: context));
  }

  /// The examination and vitals texts of a discharge summary, as the
  /// discharge reader reads them from [rawText] now (null when not
  /// printed). Used to check saved records against their stored text.
  static ({String? examination, String? vitals}) dischargeExamination(String rawText) {
    final lines = _clean(rawText);
    if (lines.isEmpty) return (examination: null, vitals: null);
    final d = _DischargeReader(lines, _Checker(const ExtractionContext(), rawText),
            rawText: rawText, fields: _labelledFields(lines))
        .read()
        .details;
    return (examination: d.examination.value, vitals: d.vitals.value);
  }

  /// Synchronous extraction with a classification the caller already made
  /// (used by the production pipeline).
  ExtractedRecord extractRecord(
    String rawText,
    Classification classification, {
    ExtractionContext context = const ExtractionContext(),
  }) {
    final lines = _clean(rawText);
    if (lines.isEmpty) return const ExtractedRecord.empty();

    final check = _Checker(context, rawText);
    final fields = _labelledFields(lines);
    final sections = _sections(lines);
    final type = classification.type;
    final date = _documentDate(fields, lines, type);
    final hospitalPick = _hospitalPick(_hospital(fields, lines), printedHospitals(rawText, context.pageStartLines));
    final hospital = hospitalPick?.name;
    final doctor = _doctor(fields, lines);
    // Discharge summary details: read for every document, used only when
    // the type is (or is corrected to) a discharge summary.
    final discharge = _DischargeReader(lines, check, rawText: rawText, fields: fields).read();
    final isDischarge = type == DocumentType.dischargeSummary;
    final imaging = _imaging(lines, sections);
    final bill = _bill(fields, lines);
    final labRows = _labResults(lines);
    final medRows = _medicines(lines, sections);
    final others = type == DocumentType.invoice
        ? const <(OtherDetail, String, RelevanceDecision)>[]
        : _otherDetails(lines, {for (final r in labRows) r.$2, for (final m in medRows) m.$2});
    ExtractedField<DateTime> dateField = date == null
        ? const ExtractedField.missing()
        : date.ambiguous
            ? ExtractedField.uncertain(date.value,
                reason: currentL10n.rvReasonDaySwap)
            : !date.labelled
                ? ExtractedField.uncertain(date.value,
                    reason: currentL10n.rvReasonUnlabelledDate)
                : _splitDateCheck(
                    _twoDigitYearCheck(check.date(date.value, date.sourceLine), date.sourceLine,
                        futureAllowed: type == DocumentType.appointment),
                    date.sourceLine);
    var dateKind = date == null ? null : DocumentDateKind.fromPrintedLabel(date.label);
    // A discharge summary with no printed document date: its discharge
    // date ("DOD") is the date on it, also over a date read without a label.
    if (isDischarge && (dateField.isMissing || date?.labelled == false) &&
        !discharge.details.dischargeDate.isMissing) {
      dateField = discharge.details.dischargeDate;
      dateKind = DocumentDateKind.discharge;
    }
    // The treating consultant only from consultant / treating / under
    // labels; a referring doctor keeps its own role; never a letterhead.
    final consultant = isDischarge ? discharge.consultant : null;
    final ExtractedField<String> doctorField;
    final String? doctorRole, doctorSourceLabel;
    if (consultant != null) {
      doctorField = consultant.several
          ? ExtractedField.uncertain(consultant.name, reason: currentL10n.rvReasonSeveralDoctors)
          : check.name(consultant.name);
      doctorRole = doctorRoleForLabel(consultant.label) ?? 'Treating doctor';
      doctorSourceLabel = consultant.label;
    } else if (doctor == null || (isDischarge && doctor.role == null)) {
      doctorField = const ExtractedField.missing();
      doctorRole = null;
      doctorSourceLabel = null;
    } else {
      doctorField = doctor.ambiguous
          ? ExtractedField.uncertain(doctor.name, reason: currentL10n.rvReasonSeveralDoctors)
          : check.name(doctor.name);
      doctorRole = doctor.role;
      doctorSourceLabel = doctor.sourceLabel;
    }
    var followUp = _followUp(fields, lines, sections, check);
    followUp = (field: _twoDigitYearCheck(followUp.field, followUp.source, futureAllowed: true), source: followUp.source);
    // On an appointment slip the appointment date IS the next visit. The
    // document date keeps it too (as before).
    if (followUp.field.isMissing && type == DocumentType.appointment && date != null) {
      followUp = (field: dateField, source: date.sourceLine);
    }

    final record = ExtractedRecord(
      type: classification.severalDocuments
          ? ExtractedField.uncertain(type, reason: classification.severalDocumentsReason)
          : classification.confident
              ? ExtractedField.found(type)
              : ExtractedField.uncertain(DocumentType.other,
                  reason: currentL10n.rvReasonTypeUnclear),
      title: check.text(_title(lines, hospital)),
      date: dateField,
      // The kind of date, only from the label actually printed next to it.
      dateKind: dateField.isMissing ? null : dateKind,
      doctor: doctorField,
      doctorRole: doctorRole,
      doctorSourceLabel: doctorSourceLabel,
      hospital: hospitalPick != null && hospitalPick.several
          ? ExtractedField.uncertain(hospitalPick.name, reason: severalHospitalsReason)
          : check.name(hospital),
      patientName: check.name(_patient(fields) ?? discharge.patientName),
      patientAge: check.text(_ageSex(fields).age ?? discharge.age),
      patientSex: check.text(_ageSex(fields).sex ?? discharge.sex),
      facilityLocation: check.text(_firstField(fields, ['Center location', 'Centre location', 'Branch', 'Location'])),
      reportDate: _reportDate(fields, check),
      department: check.text(_department(fields, lines)),
      // A discharge summary's diagnoses are its listed items, never the
      // text after them.
      diagnosis: isDischarge && discharge.details.of(DischargeItemKind.diagnosis).isNotEmpty
          ? _joinedItems(discharge.details.of(DischargeItemKind.diagnosis))
          : _diagnosisField(lines, sections, fields, check),
      notes: check.text(_joinSections(sections, _noteHeadings)),
      followUpDate: followUp.field,
      followUpTime: _visitTime(lines, type, followUp, check),
      followUpInstructions: isDischarge && discharge.details.of(DischargeItemKind.followUpInstruction).isNotEmpty
          ? _joinedItems(discharge.details.of(DischargeItemKind.followUpInstruction))
          : check.text(_firstSection(sections, _followUpHeadings) ?? _followUpInterval(lines) ?? _followUpStatement(lines)),
      testsOrdered: check.text(_firstSection(sections, _testsOrderedHeadings)),
      labResults: [
        for (final (result, line, reason) in labRows)
          ExtractedItem(result, uncertainReason: reason ?? check.lineReason(line)),
      ],
      medicines: [
        for (final (med, line, reason) in medRows)
          ExtractedItem(_withRoute(med, line), uncertainReason: check.lineReason(line) ?? reason),
      ],
      imaging: imaging == null
          ? const ExtractedField.missing()
          : check.poorScan
              ? ExtractedField.uncertain(imaging, reason: _Checker.poorScanReason)
              : ExtractedField.found(imaging),
      bill: bill == null
          ? const ExtractedField.missing()
          : check.poorScan
              ? ExtractedField.uncertain(bill, reason: _Checker.poorScanReason)
              : ExtractedField.found(bill),
      discharge: discharge.details,
      otherDetails: [
        for (final (detail, line, decision) in others)
          ExtractedItem(detail,
              uncertainReason: check.lineReason(line) ??
                  (decision.reason == RelevanceReason.unrecognised ? currentL10n.rvReasonOtherDetailUnrecognised : null)),
      ],
    );
    return RecordChecks.apply(record, rawText, context: context);
  }

  /// Listed items as one text, one per line; uncertain when any item is.
  static ExtractedField<String> _joinedItems(List<ExtractedItem<DischargeItem>> items) {
    final text = items.map((i) => i.value.text).join('\n');
    final reason = items.map((i) => i.uncertainReason).nonNulls.firstOrNull;
    return reason == null ? ExtractedField.found(text) : ExtractedField.uncertain(text, reason: reason);
  }

  /// Route printed on a medicine line ("Inj X 1 g IV BD", "Tab Y PO OD").
  static final _route = RegExp(
    r'(?<![A-Za-z])(P\.?O\.?|Per\s+oral|Oral(?:ly)?|I\.?V\.?|I\.?M\.?|S\.?C\.?|S/C|S\.?L\.?|Sublingual|Topical(?:ly)?|'
    r'Inhal(?:ation|ed))(?![A-Za-z])',
  );

  /// [med] with the route written on its [line], when one is written
  /// outside the medicine name; never guessed.
  static Medicine _withRoute(Medicine med, String line) {
    if (med.route != null) return med;
    final rest = line.replaceFirst(med.name, ' ');
    final m = _route.firstMatch(rest);
    if (m == null || _route.hasMatch(med.name)) return med;
    return Medicine(
      name: med.name,
      dosage: med.dosage,
      frequency: med.frequency,
      duration: med.duration,
      instructions: med.instructions,
      page: med.page,
      route: m[1],
    );
  }

  static ({ExtractedField<DateTime> field, String? source}) _followUp(
      Map<String, String> fields, List<String> lines, Map<String, List<String>> sections, _Checker check) {
    // Labelled first ("Next visit: 15/12/2026"), then a date written in the
    // follow-up section or a "Review ..." line ("Review in OPD on 28/09/2026").
    final sources = [
      for (final l in _followUpLabels) ?fields[l.toLowerCase()],
      for (final h in _followUpHeadings) ...?sections[h],
      ...lines.where(_followUpLine.hasMatch),
    ];
    for (final v in sources) {
      final d = _parseDate(v);
      if (d == null) continue;
      if (d.$2) {
        return (
          field: ExtractedField.uncertain(d.$1, reason: currentL10n.rvReasonDaySwap),
          source: v,
        );
      }
      return (field: _splitDateCheck(check.date(d.$1, v), v), source: v);
    }
    return (field: const ExtractedField.missing(), source: null);
  }

  // -------------------------------------------------------------- visit time

  /// Labels of a visit time on any document ("Appointment time: 10:30").
  static final _visitTimeLabel = RegExp(
    r'(?:^|[/|]\s*)(?:appointment|appt\.?|visit|review|follow[- ]?up|next\s+visit)\s+time\b\s*[:\-–]?\s*',
    caseSensitive: false,
  );

  /// On an appointment slip, also "Time:", "Reporting time", "Slot".
  static final _appointmentTimeLabel = RegExp(
    r'(?:^|[/|]\s*)(?:(?:appointment|appt\.?|visit|reporting|arrival)\s+time|time\s*slot|slot|timings?|time)\b\s*[:\-–]?\s*',
    caseSensitive: false,
  );

  static String get _noMeridiemReason => currentL10n.rvReasonNoMeridiem;

  /// The time of the next visit: only a time written on the follow-up /
  /// appointment date itself, or on a line labelled as the visit time.
  /// Other times (sample collected, report printed) are never used.
  static ExtractedField<String> _visitTime(
    List<String> lines,
    DocumentType type,
    ({ExtractedField<DateTime> field, String? source}) followUp,
    _Checker check,
  ) {
    if (followUp.field.isMissing) return const ExtractedField.missing();
    final label = type == DocumentType.appointment ? _appointmentTimeLabel : _visitTimeLabel;
    final candidates = <(String, bool, String)>[
      if (followUp.source case final s?) (s, false, s),
      for (final line in lines)
        if (label.firstMatch(line) case final m?) (line.substring(m.end), true, line),
    ];
    for (final (text, labelled, line) in candidates) {
      final t = parseTimeOfDay(text, labelled: labelled);
      if (t == null) continue;
      final reason = check.lineReason(line) ?? (t.noMeridiem ? _noMeridiemReason : null);
      return reason == null ? ExtractedField.found(t.time) : ExtractedField.uncertain(t.time, reason: reason);
    }
    return const ExtractedField.missing();
  }

  /// "10:30 AM", "4 pm", "16:30 hrs", "11.15 a.m.", "09:00-09:15" (start).
  static final _timeOfDay = RegExp(
    r'(?<![\w:./-])(\d{1,2})(?:\s?([:.])\s?(\d{2}))?(?!\d)\s*'
    r'(a\.\s?m\.?|p\.\s?m\.?|am\b|pm\b|hrs\b\.?|hr\b\.?|hours\b)?',
    caseSensitive: false,
  );

  /// The first time of day written in [s] (dates in it are skipped), as
  /// "HH:mm". A bare number needs AM/PM ("11 AM"); "10.30" needs AM/PM or
  /// [labelled]. [noMeridiem] is true for an early hour (1-7) written
  /// without AM/PM ("4:30"), which may mean the afternoon.
  static ({String time, bool noMeridiem})? parseTimeOfDay(String s, {bool labelled = false}) {
    var text = s;
    for (final (re, _) in _datePatterns) {
      text = text.replaceAllMapped(re, (m) => ' ' * m[0]!.length);
    }
    for (final m in _timeOfDay.allMatches(text)) {
      var hour = int.parse(m[1]!);
      final sep = m[2];
      final minute = m[3] == null ? 0 : int.parse(m[3]!);
      final suffix = m[4]?.toLowerCase().replaceAll(RegExp(r'[\s.]'), '');
      if (minute > 59) continue;
      if (suffix == 'am' || suffix == 'pm') {
        if (hour < 1 || hour > 12) continue;
        if (suffix == 'pm' && hour != 12) hour += 12;
        if (suffix == 'am' && hour == 12) hour = 0;
      } else if (suffix != null) {
        // "16:30 hrs"; a bare "2 hours" is a duration, not a time.
        if (hour > 23 || (sep == null && hour < 13)) continue;
      } else {
        if (sep == null || hour > 23) continue;
        if (sep == '.' && !labelled) continue;
      }
      final time = '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
      return (time: time, noMeridiem: suffix == null && hour >= 1 && hour <= 7);
    }
    return null;
  }

  /// A line that says when to come back: "Review after 5 days", "Next 2
  /// wks", "(Review after 1 week)", "Follow up in 1 month".
  static final _followUpLine = RegExp(
    r'^\(?\s*(?:review|follow[- ]?up|revisit|re-visit|next visit|next review|next|come back|come again)\b',
    caseSensitive: false,
  );
  static final _interval = RegExp(
    r'\b\d+\s*(?:days?|d|weeks?|wks?|months?|mths?|years?|yrs?)\b',
    caseSensitive: false,
  );

  /// The interval on a follow-up line, as written ("4 wks").
  static String? _followUpInterval(List<String> lines) {
    for (final line in lines.where(_followUpLine.hasMatch)) {
      final m = _interval.firstMatch(line);
      if (m != null) return m[0];
    }
    return null;
  }

  /// A line that says to come back only when needed, or not at all:
  /// "Return if symptoms worsen", "Come back as needed", "SOS review",
  /// "No follow-up required", "No further review". Kept as written; it is
  /// never turned into a date (see classifyFollowUp).
  static final _followUpStatementLine = RegExp(
    r'^\(?\s*(?:(?:return|come\s+back|come\s+again|revisit|re-visit|review|follow[\s-]*up|visit)\b.*\b(?:if|when|as\s+needed|as\s+required|sos|prn)\b'
    r'|(?:sos|prn)\s+(?:review|follow[\s-]*up|visit|revisit)\b'
    r'|no\s+(?:further\s+|more\s+)?(?:follow[\s-]*up|review|revisit|visit)s?\b'
    r'|(?:follow[\s-]*up|review)\s+(?:is\s+)?not\s+(?:required|needed|necessary)\b)',
    caseSensitive: false,
  );

  static String? _followUpStatement(List<String> lines) {
    for (final line in lines) {
      final t = line.trim();
      if (t.length <= 120 && _followUpStatementLine.hasMatch(t)) {
        return t.replaceAll(RegExp(r'^\(\s*|\s*\)$'), '').trim();
      }
    }
    return null;
  }

  // --------------------------------------------------------------- diagnosis

  /// "Dx: Acute pharyngitis" / "Diagnosis: Hypothyroidism": the labelled
  /// line itself, plus wrapped lines (lower-case start), not the notes below.
  static final _diagnosisLine = RegExp(
    r'^(?:final |provisional |clinical )?(?:diagnosis|diagnoses|dx)\s*[:\-–]\s*(.+)$',
    caseSensitive: false,
  );

  /// Impression sentences that say something is normal or absent.
  static final _negativeSentence = RegExp(
    r'^(?:no|normal|nil|negative)\b|\b(?:within normal limits|no significant|no abnormality|'
    r'unremarkable|normal study)\b',
    caseSensitive: false,
  );

  static ExtractedField<String> _diagnosisField(
      List<String> lines, Map<String, List<String>> sections, Map<String, String> fields, _Checker check) {
    for (var i = 0; i < lines.length; i++) {
      final m = _diagnosisLine.firstMatch(lines[i]);
      if (m == null) continue;
      var value = m[1]!.trim();
      while (i + 1 < lines.length && RegExp('^[a-z]').hasMatch(lines[i + 1])) {
        value = '$value ${lines[++i]}';
      }
      return check.text(value);
    }
    final labelled = _firstSection(sections, _diagnosisHeadings) ?? fields['diagnosis'];
    if (labelled != null) return check.text(labelled);

    // No labelled diagnosis: the clinical or radiological impression
    // ("Imp: Viral fever"), without its normal/negative statements, offered
    // for review only.
    final impression = _firstSection(sections, ['imp', 'clinical impression', ..._impressionHeadings]);
    if (impression == null) return const ExtractedField.missing();
    final positive = impression
        .split(RegExp(r'(?<=\.)\s+'))
        .where((s) => s.trim().isNotEmpty && !_negativeSentence.hasMatch(s.trim()))
        .join(' ')
        .trim();
    if (positive.isEmpty) return const ExtractedField.missing();
    return ExtractedField.uncertain(positive,
        reason: currentL10n.rvReasonImpression);
  }

  // ------------------------------------------------------------- certainty

  // (Helpers below return raw values; [_Checker] turns them into fields.)

  // ---------------------------------------------------------------- cleaning

  static List<String> _clean(String text) => _joinSplitCells(text
      .split(RegExp(r'\r?\n'))
      // "Name      Test Person": a wide column gap after a label works like a
      // colon; it is kept before spaces are collapsed.
      .map((l) => l.replaceFirstMapped(_gapLabel, (m) => '${m[1]}: '))
      .expand(_tableCells)
      .map((l) => l.replaceAll(RegExp(r'[ \t ]+'), ' ').trim().replaceFirst(_bilingualPrefix, ''))
      .where((l) => l.isNotEmpty && !RegExp(r'^page \d+( of \d+)?$', caseSensitive: false).hasMatch(l))
      .toList());

  /// Labels of the cells of a patient / admission table ("NAME: X AGE/SEX:
  /// 70Y/F HOSP NO: Y", "DOA:20.06.2024 CAG:20.06.2024 DOD:20.06.2024"),
  /// always followed by a colon.
  static const _cellLabelCore =
      r"(?:patient\s*name|name\s+of\s+(?:the\s+)?patient|name|age\s*/\s*(?:sex|gender)|age|sex|gender|"
      r"hosp(?:ital)?\.?\s*no\.?|uhid|ip\s*no\.?|mrd?\s*no\.?|dept\.?|department|ward(?:\s*/\s*bed)?|"
      r"consultant|d\.?\s?o\.?\s?a\.?|d\.?\s?o\.?\s?d\.?|cag|date\s+of\s+(?:admission|discharge))";
  static const _cellLabelWords = '$_cellLabelCore${r'\s*:'}';
  static final _cellAtStart = RegExp('^\\s*$_cellLabelWords', caseSensitive: false);
  static final _cellInside = RegExp('(?<=\\s)$_cellLabelWords', caseSensitive: false);

  /// A table cell label alone on its line, with or without its colon
  /// ("DOA", "AGE/SEX:").
  static final _bareCell = RegExp('^\\s*$_cellLabelCore${r'\s*:?\s*$'}', caseSensitive: false);

  /// Cell labels of dates: their value must hold a date to be paired.
  static final _dateCell = RegExp(
      r'^\s*(?:d\.?\s?o\.?\s?a|d\.?\s?o\.?\s?d|cag|date\s+of\s+(?:admission|discharge))\b',
      caseSensitive: false);
  static final _anyDate = RegExp(
      r'\b\d{1,2}\s*[./\-]\s*\d{1,2}\s*[./\-]\s*\d{2,4}\b|\b\d{1,2}[\s\-./]+[A-Za-z]{3,9}\.?[\s\-./,]+\d{2,4}\b');

  /// A table row OCR read as one line: one line per cell, split at the next
  /// cell label (or a wide gap before a "Label:"). Only rows that start with
  /// a cell label are split, so prose and other layouts are untouched.
  static Iterable<String> _tableCells(String line) {
    final first = _cellAtStart.firstMatch(line);
    if (first == null) return [line];
    final cuts = <int>{
      for (final m in _cellInside.allMatches(line, first.end)) m.start,
      for (final m in RegExp(r"\s{2,}(?=[A-Za-z][A-Za-z ./']{0,24}:)").allMatches(line, first.end)) m.end,
    }.toList()
      ..sort();
    if (cuts.isEmpty) return [line];
    return [
      for (final (i, at) in [0, ...cuts].indexed) line.substring(at, i < cuts.length ? cuts[i] : line.length),
    ];
  }

  /// "DOA:" with its value alone on the next line: one line again.
  ///
  /// A table OCR read column by column (all its labels, then all its
  /// values: "NAME:", "AGE/SEX:", "DOA:", "MRS X", "70Y/F", "20.06.2024"):
  /// paired in order only when the block is unambiguous: as many values as
  /// labels, the values followed by a label, a heading or the end, and
  /// every date label getting a date. Otherwise nothing is paired (the
  /// values stay unread rather than guessed).
  static List<String> _joinSplitCells(List<String> lines) {
    final out = <String>[];
    for (var i = 0; i < lines.length; i++) {
      var k = 0;
      while (i + k < lines.length && _bareCell.hasMatch(lines[i + k])) {
        k++;
      }
      if (k >= 2) {
        final pairs = _pairColumns(lines, i, k);
        if (pairs != null) {
          out.addAll(pairs);
          i += 2 * k - 1;
        } else {
          out.addAll(lines.sublist(i, i + k));
          i += k - 1;
        }
        continue;
      }
      // "DOA" (no colon) with its date alone on the next line.
      if (k == 1 && !lines[i].trimRight().endsWith(':') && _dateCell.hasMatch(lines[i]) &&
          i + 1 < lines.length && RegExp(r'^\s*\d').hasMatch(lines[i + 1]) && _anyDate.hasMatch(lines[i + 1])) {
        out.add('${lines[i].trim()}: ${lines[++i].trim()}');
        continue;
      }
      final m = _cellAtStart.firstMatch(lines[i]);
      if (m != null && m.end == lines[i].length && i + 1 < lines.length && !_cellAtStart.hasMatch(lines[i + 1]) &&
          !lines[i + 1].endsWith(':')) {
        out.add('${lines[i]} ${lines[++i]}');
      } else {
        out.add(lines[i]);
      }
    }
    return out;
  }

  /// The [k] labels at [start] paired with the [k] lines after them, or
  /// null when the block is ambiguous (see [_joinSplitCells]).
  static List<String>? _pairColumns(List<String> lines, int start, int k) {
    final valuesEnd = start + 2 * k;
    if (valuesEnd > lines.length) return null;
    bool isLabel(String l) =>
        _bareCell.hasMatch(l) || _cellAtStart.hasMatch(l) || l.trimRight().endsWith(':') ||
        MedicalLabelRegistry.atLineStart(l) != null;
    for (var j = start + k; j < valuesEnd; j++) {
      if (isLabel(lines[j])) return null;
    }
    if (valuesEnd < lines.length && !isLabel(lines[valuesEnd])) return null;
    final out = <String>[];
    for (var n = 0; n < k; n++) {
      final label = lines[start + n].trim().replaceFirst(RegExp(r'\s*:$'), '');
      final value = lines[start + k + n].trim();
      if (_dateCell.hasMatch(label) && !_anyDate.hasMatch(value)) return null;
      out.add('$label: $value');
    }
    return out;
  }

  /// "நோயாளி / Patient : X": a non-Latin label followed by its English
  /// translation. The English half is kept so the label is recognised.
  static final _bilingualPrefix = RegExp(r'^[^\x00-\x7F][^A-Za-z/]*/\s*(?=[A-Za-z])');

  // ---------------------------------------------------------- labelled fields

  /// Labels that may start a line ("Doctor: Dr. X" or "Doctor Dr. X").
  static const _lineStartLabels = [
    'Patient Name', 'Patient ID', 'Patient', 'Pt. Name', 'Pt Name', 'Pt', 'Child Name', 'Child',
    'Name', 'பெயர்', 'Age / Gender', 'Age/Gender', 'Age / Sex', 'Age/Sex', 'Age',
    'Sex', 'Gender', 'Blood group', 'Referred by', 'Ref. by', 'Ref by', 'Sample ID',
    'Sample collected on', 'Sample collected', 'Sample collection date', 'Collection date', 'Date of collection',
    'Sample date', 'Specimen collected on', 'Specimen collected', 'Collected on', 'Collected', 'Reported on', 'Reported',
    'Report date', 'Treating doctor', 'Attending doctor', 'Referring doctor', 'Ref Doctor', 'Ref. Doctor', 'Doctor',
    'Consultant', 'Physician',
    'Visit date', 'Date of visit', 'Date of consultation', 'Consultation date', 'OPD date', 'Prescription date',
    'Rx date', 'Study date', 'Date of study', 'Exam date', 'Examination date', 'Scan date', 'Bill date',
    'Invoice date', 'Receipt date', 'Date of admission', 'Discharge date', 'Discharged on',
    // Birth-date labels come before "Date" so "Date of Birth" is not read
    // as the document date.
    'Date of discharge', 'Appointment date', 'Date of Birth', 'D.O.B.', 'D.O.B', 'DOB', 'Date', 'Dt', 'Bill number', 'Bill No',
    'Invoice number', 'Invoice No', 'Receipt No', 'IP number', 'IP No', 'UHID/MR No', 'UHID / MR No', 'UHID',
    'MR No', 'MR Number', 'MRN', 'Visit ID', 'Visit No', 'Center location', 'Centre location', 'Branch',
    'Ward / Bed', 'Admitted', 'Discharged', 'Department', 'Dept', 'Hospital', 'Clinic',
    'Payer', 'Accession', 'Modality', 'Booking ref', 'Booked on', 'Time', 'Purpose',
    'Location', 'Next visit date', 'Next visit', 'Follow-up date', 'Follow up date', 'Follow-up on',
    'Review on', 'Review date', 'Next review', 'Diagnosis',
  ];

  /// Words that are also common headings ("Hospital course", "Diagnosis"):
  /// only treated as a label when followed by a colon.
  /// "Pt"/"Child" (short) and "பெயர்" (Tamil "name") are colon-only too.
  /// Colon-only labels that may instead be followed by a wide column gap.
  static final _gapLabel = RegExp(r'^\s*(Name|Pt|Child)[ \t]{2,}(?=\S)', caseSensitive: false);

  static const _colonOnlyLabels = {'Hospital', 'Clinic', 'Name', 'Diagnosis', 'Pt', 'Dt', 'Child', 'பெயர்'};

  /// Labels that also start another column on the same line
  /// ("Referred by Dr. X Sample ID 123"). Matched case-sensitively.
  static const _midLineLabels = [
    'Patient ID', 'Sample ID', 'Blood group', 'Reported', 'Report date', 'Date',
    'Bill date', 'Invoice date', 'Discharged', 'Department', 'Payer', 'Modality',
    'Study date', 'Booked on', 'Ward / Bed', 'Age / Gender', 'Age/Gender', 'Age / Sex', 'Time', 'Age/Sex', 'Age',
    'Sex', 'Gender', 'Visit date', 'Visit ID', 'IP No', 'UHID/MR No', 'UHID', 'MR No', 'MRN', 'Collected on', 'Collected', 'Ref. by',
    'Ref. By', 'Ref by', 'Ref By', 'Referred by', 'Ref Doctor', 'Ref. Doctor', 'Referring Doctor', 'Referring doctor',
    'Lab No', 'Ward', 'Date of admission', 'Date of consultation', 'Date of Consultation', 'Date of visit',
    'Date of Visit', 'Consultation date', 'Consultation Date', 'OPD date', 'OPD Date',
    'Date of discharge', 'Date of Birth', 'DOB', 'D.O.B', 'Dt',
  ];

  /// Date labels (and the labels of dates that are NOT the document date,
  /// so they take their own column) also matched in any case anywhere on a
  /// line. Longest label wins at a position, so "Next visit date" is never
  /// read as a "Visit date" and "Date of Birth" never as a "Date".
  static const _midLineDateLabels = [
    'Visit date', 'Date of visit', 'Date of consultation', 'Consultation date', 'OPD date', 'Prescription date',
    'Rx date', 'Sample collected on', 'Sample collected', 'Sample collection date', 'Collection date',
    'Date of collection', 'Sample date', 'Specimen collected on', 'Specimen collected', 'Collected on',
    'Reported on', 'Report date', 'Study date', 'Date of study', 'Exam date', 'Examination date', 'Scan date',
    'Bill date', 'Invoice date', 'Receipt date', 'Appointment date', 'Date of admission', 'Date of discharge',
    'Discharge date', 'Discharged on', 'Date of Birth', 'Next visit date', 'Next visit', 'Follow-up date',
    'Follow up date', 'Next review', 'Review date',
  ];

  /// Lower-cased label -> value, first occurrence wins.
  static Map<String, String> _labelledFields(List<String> lines) {
    final fields = <String, String>{};
    void put(String label, String value) {
      final v = value.trim().replaceFirst(RegExp(r'^[:\-–]\s*'), '').trim();
      if (v.isNotEmpty) fields.putIfAbsent(label.toLowerCase(), () => v);
    }

    for (final line in lines) {
      // The longest label that starts the line ("Sample collected on"
      // before "Sample collected", "Date of Birth" before "Date").
      String? start;
      for (final label in _lineStartLabels) {
        if (start != null && label.length <= start.length) continue;
        final re = _colonOnlyLabels.contains(label)
            ? RegExp('^${RegExp.escape(label)}(?=\\s*:)', caseSensitive: false)
            : RegExp('^${RegExp.escape(label)}(?=\\s*[:\\-–]|\\s)', caseSensitive: false);
        if (re.hasMatch(line)) start = label;
      }
      // A line that starts with something else may still carry a date
      // label further on ("SYNTHETIC CLINIC Visit Date: 12/03/2026"); then
      // only a label followed by a colon or dash counts.
      final rest = start == null ? ' $line' : line.substring(start.length).replaceFirst(RegExp(r'^\s*[:\-–]?\s*'), '');

      // Mid-line labels split the line into columns
      // ("Patient: X IP No: Y Age/Sex: Z"). Longest label wins at a position.
      final splits = <(int, String)>[];
      if (start != null) {
        for (final label in _midLineLabels) {
          for (final m in RegExp('(?<=\\s)${RegExp.escape(label)}(?=\\s*:|\\s)').allMatches(rest)) {
            splits.add((m.start, label));
          }
        }
      }
      // Date labels in any case ("UHID: 123 VISIT DATE: 12/03/2026"),
      // followed by a colon, a dash or the date itself.
      final after = start == null ? r'(?=\s*[:\-–])' : r'(?=\s*[:\-–]|\s+\d)';
      for (final label in _midLineDateLabels) {
        for (final m in RegExp('(?<=\\s)${RegExp.escape(label)}$after', caseSensitive: false).allMatches(rest)) {
          splits.add((m.start, label));
        }
      }
      if (start == null) {
        if (splits.isEmpty) continue;
        // Only the dated columns are read from such a line; the text before
        // the first label is not a field.
        splits.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : b.$2.length.compareTo(a.$2.length));
        final cols = <(int, String)>[];
        for (final s in splits) {
          if (cols.isEmpty || s.$1 >= cols.last.$1 + cols.last.$2.length) cols.add(s);
        }
        for (var i = 0; i < cols.length; i++) {
          final (at, label) = cols[i];
          put(label, rest.substring(at + label.length, i + 1 < cols.length ? cols[i + 1].$1 : rest.length));
        }
        continue;
      }
      splits.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : b.$2.length.compareTo(a.$2.length));
      final columns = <(int, String)>[];
      for (final s in splits) {
        if (columns.isEmpty || s.$1 >= columns.last.$1 + columns.last.$2.length) columns.add(s);
      }
      if (columns.isNotEmpty) {
        put(start, rest.substring(0, columns.first.$1));
        for (var i = 0; i < columns.length; i++) {
          final (at, label) = columns[i];
          final end = i + 1 < columns.length ? columns[i + 1].$1 : rest.length;
          put(label, rest.substring(at + label.length, end));
        }
      } else {
        // "Department of Internal Medicine" is a heading, not a field value.
        if (start == 'Department' && rest.toLowerCase().startsWith('of ')) continue;
        put(start, rest);
      }
    }
    return fields;
  }

  // ------------------------------------------------------- other details

  /// Labels of [_lineStartLabels] that no record field holds: they are
  /// judged like any unknown label.
  static const _unmappedLabels = {'blood group', 'payer', 'modality', 'purpose', 'accession', 'sample id', 'patient id'};

  /// Every label some record field reads (lower case).
  static final Set<String> _mappedLabels = {
    for (final l in [..._lineStartLabels, ..._midLineLabels, ..._midLineDateLabels, ..._followUpLabels,
      ..._doctorLabels.keys])
      if (!_unmappedLabels.contains(l.toLowerCase())) l.toLowerCase(),
    ..._allHeadings,
  };

  /// "Label: value", the label short (at most four words, no digits).
  static final _genericField = RegExp(r"^([A-Za-z][A-Za-z'’./()&\- ]{0,34}?)\s*:\s*(\S.*)$");

  /// Where a second "Label: value" column starts on a line ("B+
  /// Allergies: NKDA").
  static final _nextGenericColumn = RegExp(r"\s+(?=[A-Z][A-Za-z'’./ ]{1,24}:\s)");

  /// "Blood Group: B+", "Allergies: NKDA": a patient attribute on its own
  /// line, an other detail even inside a section (which goes on after it).
  static bool isStandaloneAttributeLine(String line) {
    final m = _genericField.firstMatch(line);
    return m != null && FieldRelevanceClassifier.isStandaloneAttribute(m[1]!);
  }

  static bool _isMappedLabel(String label) {
    final l = label.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (_mappedLabels.contains(l)) return true;
    final known = MedicalLabelRegistry.atLineStart('$label:'); // l10n-ignore: technical label lookup
    return known != null && known.value.isEmpty;
  }

  /// "Other details found": printed "Label: value" lines no record field
  /// reads ("Blood Group: B+", "Allergies: NKDA", "Smoker: No"), with
  /// their source line and relevance. Lines inside a section belong to
  /// it, unless they are a stand-alone patient attribute; lab and
  /// medicine rows ([consumed]) are never read here; EXCLUDE items
  /// (identifiers, contact details, signatures...) are dropped.
  static List<(OtherDetail, String, RelevanceDecision)> _otherDetails(List<String> lines, Set<String> consumed) {
    final out = <(OtherDetail, String, RelevanceDecision)>[];
    final seen = <String>{};
    var inSection = false;
    for (final line in lines) {
      if (consumed.contains(line)) continue;
      final lower = line.toLowerCase();
      final bare = lower.replaceFirst(RegExp(r'\s*:\s*$'), '').trim();
      if (_allHeadings.contains(bare) || _allHeadings.any((h) => lower.startsWith('$h:'))) {
        inSection = true;
        continue;
      }
      final known = MedicalLabelRegistry.atLineStart(line);
      if (known != null) {
        inSection = !MedicalLabelRegistry.columnLabels.contains(known.label);
        continue;
      }
      if (_genericField.firstMatch(line) == null) continue; // prose: the section goes on
      // Further columns start only in the value part (after the first ":").
      final colon = line.indexOf(':');
      final valuePart = line.substring(colon + 1).split(_nextGenericColumn);
      final columns = ['${line.substring(0, colon + 1)}${valuePart.first}', ...valuePart.skip(1)];
      for (final column in columns) {
        final m = _genericField.firstMatch(column);
        if (m == null) continue;
        final label = m[1]!.trim();
        final value = m[2]!.trim();
        // A short value, not a sentence of prose.
        if (label.split(RegExp(r'\s+')).length > 4 || value.length > 100 || value.split(RegExp(r'\s+')).length > 14) {
          continue;
        }
        if (_isMappedLabel(label)) {
          inSection = false;
          continue;
        }
        final standalone = FieldRelevanceClassifier.isStandaloneAttribute(label);
        if (inSection && !standalone) continue;
        final decision = FieldRelevanceClassifier.field(label, value);
        if (decision.excluded) continue;
        final key = '${FieldRelevanceClassifier.normalizeLabel(label)}|${value.toLowerCase()}';
        if (!seen.add(key)) continue;
        out.add((OtherDetail(label: label, value: value), line, decision));
      }
    }
    return out;
  }

  static String? _firstField(Map<String, String> fields, List<String> labels) {
    for (final l in labels) {
      final v = fields[l.toLowerCase()];
      if (v != null) return v;
    }
    return null;
  }

  // ------------------------------------------------------------------ people

  /// "68 Y 10 M 26 D /F", "34/M", "F / 52", "34 Yrs / Male": age and sex
  /// as written, split. Sex only when written as a sex (never from a name
  /// or a title such as Mr/Ms). Age must contain a number.
  static ({String? age, String? sex}) _ageSex(Map<String, String> fields) {
    String? age = _firstField(fields, ['Age']);
    String? sex = _firstField(fields, ['Sex', 'Gender']);
    final both = _firstField(fields, ['Age/Gender', 'Age / Gender', 'Age/Sex', 'Age / Sex']);
    if (both != null) {
      final ageFirst = RegExp(r'^(.*?\d.*?)\s*/\s*(Male|Female|Other|M|F)\b', caseSensitive: false).firstMatch(both);
      final sexFirst = RegExp(r'^(Male|Female|Other|M|F)\s*/\s*(\d.*)$', caseSensitive: false).firstMatch(both);
      if (ageFirst != null) {
        age ??= ageFirst.group(1);
        sex ??= ageFirst.group(2);
      } else if (sexFirst != null) {
        sex ??= sexFirst.group(1);
        age ??= sexFirst.group(2);
      } else if (RegExp(r'\d').hasMatch(both)) {
        age ??= both;
      }
    }
    age = age?.trim();
    if (age != null && !RegExp(r'\d').hasMatch(age)) age = null;
    sex = sex?.trim();
    if (sex != null && !RegExp(r'^(?:male|female|other|transgender|m|f)$', caseSensitive: false).hasMatch(sex)) {
      sex = null;
    }
    return (age: age, sex: sex);
  }

  /// "Reported : 14/Mar/2026 05:02PM": when the report was issued. Kept
  /// apart from the document (collection) date.
  static ExtractedField<DateTime> _reportDate(Map<String, String> fields, _Checker check) {
    final v = _firstField(fields, ['Reported', 'Reported on', 'Report date']);
    final d = v == null ? null : _parseDate(v);
    if (d == null) return const ExtractedField.missing();
    if (d.$2) return ExtractedField.uncertain(d.$1, reason: currentL10n.rvReasonDaySwap);
    return _splitDateCheck(_twoDigitYearCheck(check.date(d.$1, v!), v, futureAllowed: false), v);
  }

  static String? _patient(Map<String, String> fields) {
    for (final label in ['Patient Name', 'Pt. Name', 'Pt Name', 'Patient', 'Pt', 'Name', 'பெயர்', 'Child Name', 'Child']) {
      final v = fields[label.toLowerCase()];
      final name = v == null ? null : _patientValue(v);
      if (name != null) return name;
    }
    return null;
  }

  /// Words of a sentence, never of a name ("Patient presented to ...",
  /// "Patient is conscious").
  static final _proseWord = RegExp(
    r'\b(?:presented|presents|is|was|were|has|had|have|came|brought|admitted|complaints?|complaining|'
    r'known|with|to|for|from|on|and|the)\b',
    caseSensitive: false,
  );

  /// [v] as a patient name: the text before the next column, only when it
  /// looks like a name (a title or capitalised words, at most five, no
  /// sentence words); null otherwise.
  static String? _patientValue(String v) {
    // The name is what comes before the next column: "Test Person 34/M
    // 15 Sep 2026", "Test Person F / 52", "Test Person UHID: X". A trailing
    // initial ("Test Person M") is part of the name.
    var cleaned = v.replaceFirst(_afterPatientName, '');
    // A Latin-script name followed by a label in another script
    // ("Test Person வயது: 34", வயது = age) ends there.
    if (RegExp('^[A-Za-z]').hasMatch(cleaned)) {
      cleaned = cleaned.replaceFirst(RegExp(r'\s+[^\x00-\x7F].*$'), '');
    }
    cleaned = cleaned.replaceAll(RegExp(r'[\s,;:\-/]+$'), '').trim();
    if (cleaned.isEmpty) return null;
    if (RegExp('^[A-Za-z]').hasMatch(cleaned) &&
        (!RegExp('^[A-Z]').hasMatch(cleaned) || cleaned.split(' ').length > 5 || _proseWord.hasMatch(cleaned))) {
      return null;
    }
    return cleaned;
  }

  /// Where a patient-name value stops: a token starting with a digit (age,
  /// date, ID), a sex marker ("F / 52", "M/34"), or another field label.
  static final _afterPatientName = RegExp(
    r'\s+(?:\d|(?:M|F)\s*/|(?:Male|Female)\b|(?:Age|Sex|Gender|IP|OP|UHID|MRN|Reg|Date|Dt|DOB|'
    r'Visit|Ward|Bed|Wt|Weight|Ref|Mobile|Ph|Phone)\b\.?\s*(?:[:\-/]|No\b|\d|$)).*$',
  );

  /// Degrees and roles that follow a doctor's name on letterheads
  /// ("Dr. S. Testdoc MBBS MD"); compared without dots.
  static const _qualifications = {
    'MBBS', 'MD', 'MS', 'DNB', 'DGO', 'DCH', 'DM', 'MCH', 'FRCS', 'MRCP', 'MRCS', 'BDS', 'MDS',
    'DO', 'DA', 'DPM', 'DMRD', 'DMRT', 'PHD', 'BAMS', 'BHMS', 'BUMS', 'DDVL', 'DLO', 'DOMS',
    'DVD', 'FCPS', 'MRCOG', 'FICS', 'FACS', 'DIP', 'MPT', 'BPT', 'CONSULTANT',
    'RADIOLOGIST', 'PATHOLOGIST', 'PHYSICIAN', 'SURGEON', 'REG', 'REGD',
  };

  /// "Dr. S. Testdoc MBBS MD" -> "Dr. S. Testdoc"; OCR "Dr . A . Testdoc
  /// M.B.B.S" -> "Dr . A . Testdoc" (spacing kept as read). Null when no
  /// name follows.
  static String? _doctorName(String text) {
    final m = RegExp(r'\bDr\s*\.?\s+(?=[A-Z])|\bDr\.(?=[A-Z])').firstMatch(text);
    if (m == null) return null;
    final rest = text.substring(m.end).split(RegExp(r'[,(;|]|\s[-–]\s')).first;
    final tokens = <String>[];
    var letters = 0;
    for (final t in rest.trim().split(' ')) {
      if (t == '.' && tokens.isNotEmpty) {
        tokens.add(t); // OCR "A ." initial
        continue;
      }
      if (!RegExp(r"^[A-Z][A-Za-z'\-]*\.?$").hasMatch(t)) break;
      if (letters > 0 && _qualifications.contains(t.replaceAll('.', '').toUpperCase())) break;
      if (letters > 0 && tokens.length >= 5) break;
      tokens.add(t);
      letters += t.replaceAll(RegExp(r'[^A-Za-z]'), '').length;
    }
    // A single initial ("Dr. S") is not a name.
    if (tokens.isEmpty || !tokens.any((t) => RegExp(r'[A-Za-z]{2}').hasMatch(t))) return null;
    // The prefix as written: "Dr. X" and "Dr.X" both stay as they are.
    return '${text.substring(m.start, m.end)}${tokens.join(' ')}';
  }

  /// Doctor labels and the role each one states. The role is never
  /// inferred: an unlabelled name has no role.
  static const _doctorLabels = {
    'Treating doctor': 'Treating doctor',
    'Attending doctor': 'Attending doctor',
    'Consultant': 'Consultant',
    'Physician': 'Physician',
    'Doctor': 'Doctor',
    'Ref Doctor': 'Referring doctor',
    'Ref. Doctor': 'Referring doctor',
    'Referring doctor': 'Referring doctor',
    'Referred by': 'Referring doctor',
    'Ref. by': 'Referring doctor',
    'Ref by': 'Referring doctor',
  };

  static ({String name, String? role, String? sourceLabel, bool ambiguous})? _doctor(
      Map<String, String> fields, List<String> lines) {
    for (final MapEntry(key: label, value: role) in _doctorLabels.entries) {
      final labelled = fields[label.toLowerCase()];
      if (labelled == null) continue;
      String? name = RegExp(r'^Dr\b').hasMatch(labelled) ? _doctorName(labelled) : null;
      if (name == null) {
        final candidate = labelled.split(RegExp(r',|\(|\s-\s')).first.trim();
        // "Consultant Pathologist" is a role line, not a name.
        final looksLikeName = RegExp(r'^Dr\.?\s').hasMatch(candidate) ||
            RegExp(r"^[A-Z][A-Za-z.'\-?]+(\s+[A-Z][A-Za-z.'\-?]+)+$").hasMatch(candidate);
        // "Consultant ENT Surgeon", "Physician Diabetologist": a speciality.
        if (looksLikeName && !_specialityWord.hasMatch(candidate)) name = candidate;
      }
      if (name != null) return (name: name, role: role, sourceLabel: _asWrittenLabel(label, lines), ambiguous: false);
    }
    // A name with no label: role not specified. Only when several different
    // doctors are named is it unclear which one this is.
    final names = <String, String>{};
    for (final line in lines) {
      final name = _doctorName(line);
      if (name != null) names.putIfAbsent(name.toLowerCase().replaceAll(RegExp(r'[^a-z]'), ''), () => name);
    }
    if (names.isEmpty) return null;
    return (name: names.values.first, role: null, sourceLabel: null, ambiguous: names.length > 1);
  }

  /// A role or speciality written where a name could be.
  static final _specialityWord = RegExp(
    r'\b(?:Surgeon|Specialist|Consultant|Physician|Practitioner|ENT|Paediatrician|Pediatrician|Dentist|'
    r'Obstetrician|Psychiatrist|Dermatologist|[A-Za-z]+olog(?:ist|y))\b',
    caseSensitive: false,
  );

  /// The role a doctor label states ("Ref Doctor" -> "Referring doctor");
  /// null for a label that states no known role. Shared with the LLM
  /// extractors so every engine names roles the same way.
  static String? doctorRoleForLabel(String label) {
    final l = label.toLowerCase();
    if (RegExp(r'\bref').hasMatch(l)) return 'Referring doctor';
    if (l.contains('treating')) return 'Treating doctor';
    if (l.contains('attending')) return 'Attending doctor';
    if (l.contains('consultant')) return 'Consultant';
    if (l.contains('physician')) return 'Physician';
    if (RegExp(r'\b(?:doctor|dr)\b').hasMatch(l)) return 'Doctor';
    return null;
  }

  /// [label] exactly as it appears in the document ("REF DOCTOR", "Ref. by").
  static String _asWrittenLabel(String label, List<String> lines) {
    final re = RegExp(RegExp.escape(label).replaceAll(' ', r'\s+'), caseSensitive: false);
    for (final line in lines) {
      final m = re.firstMatch(line);
      if (m != null) return m[0]!;
    }
    return label;
  }

  /// "DEPARTMENT OF BIOCHEMISTRY", "Dept. of Pathology (Unit 2)": the
  /// department named by a heading line, as written.
  static final _departmentHeading = RegExp(
    r"^(?:department|dept\.?)\s+of\s+([A-Za-z][A-Za-z &/'\-]*[A-Za-z])\s*(?:[(,|].*)?$",
    caseSensitive: false,
  );

  static String? _department(Map<String, String> fields, List<String> lines) {
    final labelled = _firstField(fields, ['Department', 'Dept']);
    if (labelled != null) return labelled;
    for (final line in lines) {
      final m = _departmentHeading.firstMatch(line);
      // "DEPARTMENT OF CARDIOLOGY DISCHARGE SUMMARY": without the title.
      if (m != null) {
        return m[1]!.replaceFirst(
            RegExp(r'\s+(?:discharge\s+(?:summary|card)|summary|report)$', caseSensitive: false), '');
      }
    }
    return null;
  }

  static final _orgWord = RegExp(
      r'\b(Hospitals?|Clinic|Diagnostics?|Laborator(?:y|ies)|Labs?|Centre|Center|Medical|'
      r'Imaging|Healthcare|Health Care|Nursing Home|Polyclinic|Medicare|Infirmary|Institute|Scans)\b',
      caseSensitive: false);

  /// Letterhead parts: "Testville Clinic, Salem", "X Centre - Ph 0000",
  /// "X Hospital: Booking confirmed.", "X Clinic | Trichy".
  static final _letterheadSeparator = RegExp(r'\s*(?:[,:|]|\s[-–/]\s)\s*');

  /// OCR often reads O as 0 and I as 1 ("CL1NIC", "LAB0RAT0RY"); used only to
  /// recognise the organisation word. The value is returned as read, and the
  /// digits inside it make it UNCERTAIN.
  /// A lower-case l inside a capitalised word is read as I too ("CLINlC").
  static String _ocrLetters(String s) => s
      .replaceAll('0', 'o')
      .replaceAll('1', 'i')
      .replaceAllMapped(RegExp(r'\b[A-Z][A-Zl]{2,}\b'), (m) => m[0]!.replaceAll('l', 'I'));
  static final _notOrgLine = RegExp(
      r'\b(Report|Summary|Bill|Invoice|Prescription|Department|Desk|accredited|'
      r'Confirmation|synthetic|Reg\.)\b',
      caseSensitive: false);

  static String? _hospital(Map<String, String> fields, List<String> lines) {
    final labelled = _firstField(fields, ['Hospital', 'Clinic']);
    if (labelled != null) return labelled;
    for (final printed in lines.take(10)) {
      if (RegExp(r'^Dr\b', caseSensitive: false).hasMatch(printed)) continue; // a doctor list, never the hospital
      final line = _letterheadHead(printed);
      if (line.length > 70 || RegExp(r'^\d').hasMatch(line) || _notOrgLine.hasMatch(line) ||
          _performedAt.hasMatch(line)) {
        continue;
      }
      // The letterhead part naming the organisation, without the city,
      // phone or a doctor's name on the same line.
      for (final part in line.split(_letterheadSeparator)) {
        final name = part.split(RegExp(r'\s+Dr\b')).first.trim();
        if (name.length <= 60 &&
            _orgWord.hasMatch(_ocrLetters(name)) &&
            // A bracket torn from its pair ("Dis)EPARTMENT"): OCR noise.
            !_strayCloseBracket.hasMatch(name) &&
            // "Lab No", "Lab Technician" are fields, not the organisation.
            !RegExp(r'\b(No|ID|Number|Technician|Incharge)\b', caseSensitive: false).hasMatch(name)) {
          return name;
        }
      }
    }
    // "This test has been performed at X Ltd, Central Laboratory, City":
    // the organisation named in the sentence, up to the first comma.
    for (final line in lines) {
      final m = _performedAt.firstMatch(line);
      final name = m?[1]?.trim();
      if (name != null && name.length <= 60 && (_orgWord.hasMatch(_ocrLetters(name)) || _companyWord.hasMatch(name))) {
        return name;
      }
    }
    return null;
  }

  /// Where a letterhead's name ends and its trust, address or phone begins
  /// ("X Super Speciality Hospital (A Unit of Y Trust), 12 Z Salai, Ph 91").
  static final _letterheadTail =
      RegExp(r'\s*\(|\s+A\s+Unit\s+of\b|\s*,\s*\d|\s+(?:Ph|Phone|Tel)\b|\s+\d{3,}', caseSensitive: false);

  /// [line] up to [_letterheadTail] when that part names a hospital,
  /// medical centre or institute; otherwise [line] as it is.
  static String _letterheadHead(String line) {
    final m = _letterheadTail.firstMatch(line);
    // "X Hospital ettiar Charitable Trust)," (the "(A Unit of" lost).
    if (m == null || m.start == 0) return FieldRelevanceClassifier.hospitalBeforeTrust(line) ?? line;
    final head = line.substring(0, m.start).trim();
    return RegExp(r'\b(?:Hospitals?|Medical\s+Cent(?:re|er)|Institute)\b', caseSensitive: false)
            .hasMatch(_ocrLetters(head))
        ? head
        : line;
  }

  /// A ")" with no "(" before it: OCR tore the bracket from its pair.
  static final _strayCloseBracket = RegExp(r'^[^(]*\)');

  static final _performedAt = RegExp(r'\b(?:[Pp]erformed|[Pp]rocessed|[Tt]ested)\s+at\s+([A-Z][^,;|]*?)\s*(?:[,;|]|$)');
  static final _companyWord = RegExp(r'\b(?:Ltd|Limited|Pvt|Private|LLP|LLC|Inc)\b\.?', caseSensitive: false);

  static String get severalHospitalsReason => currentL10n.rvReasonSeveralHospitals;

  /// The hospital to suggest: the labelled / letterhead one ([top]) or else
  /// the best printed name (first page, legal name, top of the page).
  /// [several] when the document prints two different hospitals (often a
  /// scan of several documents).
  static ({String name, bool several})? _hospitalPick(String? top, List<PrintedHospital> printed) {
    if (top == null && printed.isEmpty) return null;
    final ranked = [...printed]..sort((a, b) {
        if (a.page != b.page) return a.page.compareTo(b.page);
        if (a.legalName != b.legalName) return a.legalName ? -1 : 1;
        return a.lineOnPage.compareTo(b.lineOnPage);
      });
    final name = top ?? ranked.first.name;
    final groups = <List<String>>[if (_distinctiveWords(name).isNotEmpty) _distinctiveWords(name)];
    for (final p in printed) {
      final words = _distinctiveWords(p.name);
      if (!groups.any((g) => _sameOrganisation(g, words))) groups.add(words);
    }
    return (name: name, several: groups.length > 1);
  }

  /// Hospital-type words, with common OCR misreads ("Hostal", "Hospltal",
  /// "H0SPITAL").
  static final _hospitalWord = RegExp(
    r'\b(?:H[o0]sp[il1ı|]?t[ae][l1I|]s?|H[o0]stal|Clinics?|Polyclinic|Medical\s+Cent(?:re|er)|Nursing\s+Home|'
    r'Diagnostics?|Labs|Healthcare|Health\s+Care|Infirmary)\b',
    caseSensitive: false,
  );

  /// A document title OCR merged into the logo line ("PRESCRIPTION X
  /// Hospital"); written in capitals.
  static final _leadingTitle = RegExp(
    r'^(?:PRESCRIPTION|CONSULTATION(?:\s+RECORD)?|OPD(?:\s+(?:CARD|RECORD))?|(?:LAB(?:ORATORY)?\s+)?REPORT|'
    r'DISCHARGE\s+SUMMARY|RECEIPT|INVOICE|BILL)\s+(?=\S)',
  );

  static final _notHospitalLine = RegExp(
    // Contact details and addresses.
    r'@|www\.|https?:|\.(?:com|in|org|net)\b|\b(?:Ph|Phone|Tel|Mob|Mobile|Fax|Email|E-mail)\b|\d{4,}|'
    r'\b(?:Road|Rd|Street|Salai|Avenue|Lane|Floor|Opp|Near|Pin|Pincode)\b\.?|'
    // Instructions, sentences and form labels.
    r'^(?:please|kindly|consult|bring|visit|for|in case|contact|note|this|the|we|our|all|if|name)\b|'
    r'\b(?:referring|referred|refer|name of|signature|remarks|regarding|doubt|file all|collected|performed|'
    r'processed|tested|report(?:s|ed)?|prescription|department|desk|accredited|synthetic|summary|bill|invoice)\b|'
    r'\b(?:No|ID|Number|Technician|Incharge)\b',
    caseSensitive: false,
  );

  static final _functionWord = RegExp(r'\b(?:of|the|in|to|for|and|with|at|by|is|are|all|any|from|on)\b');

  /// The hospital a printed line names (letterhead, logo or footer), as
  /// written with stray symbols trimmed; null for anything else.
  static String? hospitalNameOnLine(String line) {
    var t = line.replaceAll(RegExp(r'\s+'), ' ').trim().replaceFirst(_leadingTitle, '');
    t = t.replaceFirst(RegExp(r'^[^A-Za-z0-9(]+'), '').replaceFirst(RegExp(r'[^A-Za-z0-9.)]+$'), '');
    t = FieldRelevanceClassifier.hospitalBeforeTrust(t) ?? t;
    if (t.isEmpty || t.length > 70 || RegExp(r'^\d').hasMatch(t)) return null;
    // A bracket OCR tore from its pair ("Dis)EPARTMENT"): noise, not a name.
    if (_strayCloseBracket.hasMatch(t)) return null;
    if (!_hospitalWord.hasMatch(_ocrLetters(t))) return null;
    if (_notHospitalLine.hasMatch(t)) return null;
    final words = t.split(' ');
    if (words.length > 8 || _functionWord.allMatches(t).length >= 2) return null;
    // "SPECIALITY HOSPITALS" alone (half of a logo) names no one.
    if (_distinctiveWords(t).isEmpty) return null;
    return t;
  }

  /// Hospital names printed anywhere in [text], with their page.
  static List<PrintedHospital> printedHospitals(String text, List<int> pageStartLines) {
    final out = <PrintedHospital>[];
    final raw = text.split(RegExp(r'\r?\n'));
    var page = 1, onPage = 0;
    for (final (i, line) in raw.indexed) {
      var p = 1;
      for (final (n, start) in pageStartLines.indexed) {
        if (start <= i + 1) p = n + 1;
      }
      if (p != page) {
        page = p;
        onPage = 0;
      }
      final cleaned = _clean(line);
      if (cleaned.isEmpty) continue;
      final name = hospitalNameOnLine(cleaned.first);
      if (name != null) {
        out.add(PrintedHospital(name, page: page, lineOnPage: onPage, legalName: _companyWord.hasMatch(name)));
      }
      onPage++;
    }
    return out;
  }

  /// Different hospitals among [printed] (several mean several documents).
  static int distinctHospitals(List<PrintedHospital> printed) {
    final groups = <List<String>>[];
    for (final p in printed) {
      final words = _distinctiveWords(p.name);
      if (!groups.any((g) => _sameOrganisation(g, words))) groups.add(words);
    }
    return groups.length;
  }

  static const _genericOrgWords = [
    'super', 'speciality', 'specialty', 'specialities', 'specialties', 'multi', 'multispeciality',
    'superspeciality', 'hospital', 'hospitals', 'hostal', 'clinic', 'clinics', 'polyclinic', 'pvt', 'ltd',
    'private', 'limited', 'the', 'and', 'of', 'medical', 'centre', 'center', 'nursing', 'home', 'healthcare',
    'health', 'care', 'diagnostics', 'diagnostic', 'labs', 'lab', 'research', 'institute', 'trust', 'co',
    'inc', 'llp', 'international', 'general', 'infirmary',
  ];

  /// The words that tell one organisation from another ("Sunrise"), lower
  /// case, without generic words (also when misread: "Spfcality").
  static List<String> _distinctiveWords(String name) => [
        for (final w in name.toLowerCase().split(RegExp(r'[\s.,\-/&]+')))
          if (w.replaceAll(RegExp('[^a-z]'), '') case final t when t.length >= 2 && !_isGeneric(t)) t,
      ];

  static bool _isGeneric(String w) => _genericOrgWords.any((g) =>
      g == w || (g.length >= 6 && (g.length - w.length).abs() <= 2 && _editDistance(g, w) <= 2));

  static bool _sameOrganisation(List<String> a, List<String> b) => a.any((x) => b.any((y) =>
      x == y || (x.length >= 4 && (x.length - y.length).abs() <= 1 && _editDistance(x, y) <= 1)));

  // ------------------------------------------------------------------- title

  static final _titleWord = RegExp(
      r'\b(Report|Summary|Prescription|Invoice|Bill|Receipt|Confirmation|Certificate|'
      r'Consultation|Note|Test|Panel|Scan)\b',
      caseSensitive: false);

  static String? _title(List<String> lines, String? hospital) {
    for (final printed in lines.take(12)) {
      final line = _withoutLeadingNoise(printed);
      if (line == hospital || line.length > 70) continue;
      // "DEPARTMENT OF CARDIOLOGY DISCHARGE SUMMARY": a heading, not a label.
      if (RegExp(r'^(?:department|dept\.?)\s+of\s+[A-Za-z &]+\s(?:discharge\s+(?:summary|card)|summary|report)$',
              caseSensitive: false)
          .hasMatch(line)) {
        return line;
      }
      if (RegExp('synthetic|fictional', caseSensitive: false).hasMatch(line)) continue;
      final headerWords = RegExp(r'\b(Test|Result|Unit|Flag|Reference)\b').allMatches(line).length;
      if (headerWords >= 3) continue;
      if (_lineStartLabels.any((l) => line.toLowerCase().startsWith('${l.toLowerCase()} ') ||
          line.toLowerCase().startsWith('${l.toLowerCase()}:'))) {
        continue;
      }
      if (_titleWord.hasMatch(line)) return line;
    }
    return null;
  }

  /// A heading after OCR fragments of a phone number or logo merged into
  /// its line ("lal nA700 0011 DISCHARGE SUMMARY" -> "DISCHARGE SUMMARY"):
  /// the words after the last token with a digit before the title word.
  static String _withoutLeadingNoise(String line) {
    final title = _titleWord.firstMatch(line);
    if (title == null) return line;
    final before = line.substring(0, title.start);
    // Only a phone-like run of digits marks noise ("2D Echo", "HbA1c" stay).
    if (!RegExp(r'\d{3,}').hasMatch(before)) return line;
    final noise = RegExp(r'\S*\d\S*\s+').allMatches(before).lastOrNull;
    return noise == null ? line : line.substring(noise.end).trim();
  }

  // ------------------------------------------------------------------- dates

  static const _months = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };
  static const _monthRe =
      r'(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*\.?';

  static final _datePatterns = <(RegExp, (DateTime, bool)? Function(RegExpMatch))>[
    // 15 Sep 2026, 15-September-2026, 14/Mar/2026, 3rd Oct 2025, 03 October, 2025, 3rd of October 2025
    (
      RegExp('\\b(\\d{1,2})(?:st|nd|rd|th)?(?:\\s+of)?[\\s\\-\\./]+$_monthRe[\\s,\\-\\./]+(\\d{4})\\b',
          caseSensitive: false),
      (m) => _date(int.parse(m[3]!), _month(m[2]!), int.parse(m[1]!)),
    ),
    // September 15, 2026; Oct 3rd, 2025; Sep 7 2026
    (
      RegExp('\\b$_monthRe\\s+(\\d{1,2})(?:st|nd|rd|th)?,?\\s+(\\d{4})\\b', caseSensitive: false),
      (m) => _date(int.parse(m[3]!), _month(m[1]!), int.parse(m[2]!)),
    ),
    // 14-Mar-26, 3 Oct 25: two-digit year after a month name; not a time
    // ("3 Oct 10:30").
    (
      RegExp('\\b(\\d{1,2})(?:st|nd|rd|th)?[\\s\\-\\./]+$_monthRe[\\s,\\-\\./]+(\\d{2})\\b(?![:.]\\d)',
          caseSensitive: false),
      (m) => _date(2000 + int.parse(m[3]!), _month(m[2]!), int.parse(m[1]!)),
    ),
    // 2026-09-15, 2026/08/27, 2026.08.27 (year first is always year-month-day)
    (
      RegExp(r'\b(\d{4})([-/.])(\d{1,2})\2(\d{1,2})\b'),
      (m) => _date(int.parse(m[1]!), int.parse(m[3]!), int.parse(m[4]!)),
    ),
    // 15/09/2026, 15-09-26 (day first; flagged when it could be either way)
    (
      RegExp(r'\b(\d{1,2})[/\-\.](\d{1,2})[/\-\.](\d{4}|\d{2})\b'),
      (m) {
        final a = int.parse(m[1]!), b = int.parse(m[2]!);
        var y = int.parse(m[3]!);
        if (y < 100) y += 2000;
        if (a > 12 || b > 12) {
          return a > 12 ? _date(y, b, a) : _date(y, a, b);
        }
        final d = _date(y, b, a);
        return d == null ? null : (d.$1, a != b);
      },
    ),
  ];

  static int _month(String name) => _months[name.substring(0, 3).toLowerCase()] ?? 0;

  static (DateTime, bool)? _date(int y, int m, int d) {
    if (m < 1 || m > 12 || d < 1 || d > 31 || y < 1900 || y > 2100) return null;
    final date = DateTime(y, m, d);
    return (date.month == m && date.day == d) ? (date, false) : null;
  }

  /// Earliest date written in [s], with its ambiguity flag.
  static (DateTime, bool)? parseFirstDate(String s) => _firstDate(s)?.date;

  /// Earliest date written in [s]: where it starts, the date with its
  /// ambiguity flag, and whether its year is written with two digits
  /// ("18/3/24", "14-Mar-26"; read as 20xx).
  static ({int start, (DateTime, bool) date, bool twoDigitYear})? _firstDate(String s) {
    ({int start, (DateTime, bool) date, bool twoDigitYear})? best;
    for (final (i, (re, build)) in _datePatterns.indexed) {
      for (final m in re.allMatches(s)) {
        final d = build(m);
        if (d != null && (best == null || m.start < best.start)) {
          // Patterns 2 (month name) and 4 (numeric) accept a 2-digit year.
          final twoDigit = i == 2 || (i == 4 && m[3]!.length == 2);
          best = (start: m.start, date: d, twoDigitYear: twoDigit);
        }
      }
    }
    return best;
  }

  /// The date [s] starts with (after spaces), or null: "12/03/2022 (2nd
  /// visit)" gives 12 March 2022; "Dr. Rao 12/03/2022" gives null.
  static DateTime? dateAtStart(String s) {
    final t = s.trimLeft();
    final d = _firstDate(t.length > 40 ? t.substring(0, 40) : t);
    return d == null || d.start != 0 ? null : d.date.$1;
  }

  /// [field] (read from [source]) made UNCERTAIN when its year is written
  /// with two digits and reads as a year that has not come yet: after today
  /// for a document / report date, more than 2 years ahead for a date that
  /// may be in the future (an appointment, a follow-up).
  static ExtractedField<DateTime> _twoDigitYearCheck(
      ExtractedField<DateTime> field, String? source, {required bool futureAllowed, DateTime? now}) {
    final d = field.value;
    if (d == null || field.isUncertain || source == null) return field;
    final first = _firstDate(source) ?? _firstDate(_Lookalike.digits(source));
    if (first == null || !first.twoDigitYear) return field;
    final n = now ?? appNow();
    final today = DateTime(n.year, n.month, n.day);
    final limit = futureAllowed ? DateTime(today.year + 2, today.month, today.day) : today.add(const Duration(days: 1));
    return DateTime(d.year, d.month, d.day).isAfter(limit)
        ? ExtractedField.uncertain(d, reason: RecordChecks.twoDigitFutureYearReason)
        : field;
  }

  /// Every calendar date written in [text] (birth dates excluded), for
  /// checking a date read by another extractor: "27/11/2025" and
  /// "27-Nov-2025" are the same date. The value is true when that reading
  /// is not certain: day and month could be swapped (the swapped reading is
  /// included too), or the date only parses with OCR look-alike letters.
  static Map<DateTime, bool> datesWritten(String text) {
    final out = <DateTime, bool>{};
    void add(DateTime d, bool unsure) => out[d] = (out[d] ?? true) && unsure;
    for (final raw in text.split(RegExp(r'\r?\n'))) {
      final line = _withoutBirthDate(raw);
      for (final (s, ocr) in [(line, false), (_Lookalike.digits(line), true)]) {
        for (final (re, build) in _datePatterns) {
          for (final m in re.allMatches(s)) {
            final d = build(m);
            if (d == null) continue;
            add(d.$1, d.$2 || ocr);
            // 03/04/2026 may also be 4 March.
            if (d.$2) add(DateTime(d.$1.year, d.$1.day, d.$1.month), true);
          }
        }
      }
      // "20.06.2 024": OCR split it, so never certain.
      if (_repairedDate(line) case final d?) add(d.$1, true);
    }
    return out;
  }

  /// [parseFirstDate], also reading an OCR date with look-alike letters
  /// ("l5/09/2O26"). The source line keeps the letters, so the checker
  /// makes such a date UNCERTAIN; one that still does not parse gives null.
  /// A date OCR split ([_repairedDate]) comes first, so "20.06.20 24" is
  /// never read as 20.06.2020.
  static (DateTime, bool)? _parseDate(String s) =>
      _repairedDate(s) ?? parseFirstDate(s) ?? parseFirstDate(_Lookalike.digits(s));

  /// A numeric date OCR split with one space inside its 4-digit year
  /// ("20.06.2 024", "20.06.20 24", "20.06.202 4") or beside a separator
  /// ("20 .06.2024", "20. 06. 2024"). Only digits, one separator and single
  /// spaces are joined, so a label or value next to it ("2 024 DOD:") is
  /// never taken in; a time after it ("20.06.20 15:30") is not a year.
  static final _splitDate = RegExp(
      r'(?<![\d./\-])(\d{1,2}) ?([./\-]) ?(\d{1,2}) ?\2 ?(\d \d{3}|\d{2} \d{2}|\d{3} \d|\d{4})(?![\d:]|[./\-]\d)');

  /// The first [_splitDate] in [s] that has a space to repair and reads as a
  /// real date with a 4-digit year, when no clean date is written before it.
  static RegExpMatch? _splitDateMatch(String s) {
    for (final m in _splitDate.allMatches(s)) {
      if (!m[0]!.contains(' ')) continue;
      final clean = _firstDate(s);
      if (clean != null && clean.start < m.start) return null;
      if (parseFirstDate(m[0]!.replaceAll(' ', '')) != null) return m;
    }
    return null;
  }

  /// The date [_splitDateMatch] reads, with its ambiguity flag.
  static (DateTime, bool)? _repairedDate(String s) {
    final m = _splitDateMatch(s);
    return m == null ? null : parseFirstDate(m[0]!.replaceAll(' ', ''));
  }

  static String get splitDateReason => currentL10n.rvReasonOcrSplitDate;

  /// [field] (read from [source]) made UNCERTAIN when its date is one OCR
  /// split ("20.06.2 024"): the repair may be wrong.
  static ExtractedField<DateTime> _splitDateCheck(ExtractedField<DateTime> field, String? source) {
    final d = field.value;
    if (d == null || field.isUncertain || source == null) return field;
    return _repairedDate(source)?.$1 == d ? ExtractedField.uncertain(d, reason: splitDateReason) : field;
  }

  /// "DOB: 12/03/1980", "Date of Birth 12 Mar 1980": a birth date is never
  /// the document date, so it is blanked out before looking for dates.
  static final _birthDateLabel =
      RegExp(r'\b(?:D\.?\s?O\.?\s?B\b\.?|Date\s+of\s+Birth|Birth\s*Date)\s*[:\-–]?\s*', caseSensitive: false);

  static String _withoutBirthDate(String line) {
    final label = _birthDateLabel.firstMatch(line);
    if (label == null) return line;
    final after = line.substring(label.end);
    for (final (re, _) in _datePatterns) {
      final m = re.firstMatch(after);
      if (m != null && m.start == 0) {
        return line.replaceRange(label.start, label.end + m.end, ' ' * (label.end + m.end - label.start));
      }
    }
    return line;
  }

  static const _dateLabelsByType = {
    DocumentType.labReport: [
      'Collected', 'Collected on', 'Sample collected', 'Sample collected on', 'Sample collection date',
      'Collection date', 'Date of collection', 'Sample date', 'Specimen collected', 'Specimen collected on',
      'Reported', 'Reported on', 'Report date', 'Date', 'Dt',
    ],
    DocumentType.scan: [
      'Study date', 'Date of study', 'Exam date', 'Examination date', 'Scan date', 'Date', 'Dt', 'Reported',
      'Report date',
    ],
    DocumentType.invoice: ['Bill date', 'Invoice date', 'Receipt date', 'Date', 'Dt'],
    DocumentType.dischargeSummary: ['Discharged', 'Discharged on', 'Date of discharge', 'Discharge date', 'Date', 'Dt'],
    DocumentType.appointment: ['Appointment date', 'Date', 'Dt'],
  };
  // A specific consultation / prescription label wins over a plain "Date".
  static const _defaultDateLabels = [
    'Visit date', 'Date of visit', 'Date of consultation', 'Consultation date', 'OPD date',
    'Prescription date', 'Rx date', 'Date', 'Dt', 'Report date', 'Reported', 'Collected', 'Study date', 'Bill date',
  ];

  static ({DateTime value, bool ambiguous, bool labelled, String? label, String sourceLine})? _documentDate(
      Map<String, String> fields, List<String> lines, DocumentType type) {
    for (final label in _dateLabelsByType[type] ?? _defaultDateLabels) {
      final v = fields[label.toLowerCase()];
      final d = v == null ? null : _parseDate(v);
      if (d != null) return (value: d.$1, ambiguous: d.$2, labelled: true, label: label, sourceLine: v!);
    }
    // No labelled date: offer a date only if it is the only one in the
    // document, and only as "uncertain".
    final found = <DateTime>{};
    ({DateTime value, bool ambiguous, bool labelled, String? label, String sourceLine})? only;
    for (final line in lines) {
      final read = _Lookalike.digits(_withoutBirthDate(line));
      for (final (re, build) in _datePatterns) {
        for (final m in re.allMatches(read)) {
          final d = build(m);
          if (d != null && found.add(d.$1)) {
            only = (value: d.$1, ambiguous: d.$2, labelled: false, label: null, sourceLine: line);
          }
        }
      }
    }
    if (found.isEmpty) {
      // OCR that spaces out digits ("2 7 / 0 8 / 2026"): read only when it
      // is the single date-like text, and never as certain.
      final spaced = [
        for (final line in lines)
          for (final m in _spacedDate.allMatches(_withoutBirthDate(line))) (m, line),
      ];
      if (spaced.length == 1) {
        final (m, line) = spaced.single;
        final day = int.parse('${m[1]}${m[2] ?? ''}'), month = int.parse('${m[3]}${m[4] ?? ''}');
        final d = _date(int.parse(m[5]!), month, day);
        if (d != null) {
          return (value: d.$1, ambiguous: day <= 12 && day != month, labelled: false, label: null, sourceLine: line);
        }
      }
    }
    return found.length == 1 ? only : null;
  }

  static final _spacedDate = RegExp(r'\b(\d)\s?(\d)?\s*/\s*(\d)\s?(\d)?\s*/\s*(\d{4})\b');

  static const _followUpLabels = [
    'Next visit date', 'Next visit','Follow-up date', 'Follow up date', 'Follow-up on', 'Review on',
    'Review date', 'Next review',
  ];

  // ---------------------------------------------------------------- sections

  static const _diagnosisHeadings = ['final diagnosis', 'provisional diagnosis', 'diagnosis', 'diagnoses', 'dx'];
  static const _noteHeadings = [
    'interpretation', 'advice', 'advise', 'notes', 'remarks', 'comments', 'instructions', 'please bring',
  ];
  static const _followUpHeadings = [
    'follow-up', 'follow up', 'followup', 'advice on discharge', 'discharge advice', 'advice at discharge',
  ];
  static const _testsOrderedHeadings = [
    'tests advised', 'investigations advised', 'tests ordered', 'tests recommended',
  ];
  static const _findingHeadings = ['findings', 'observations'];
  static const _impressionHeadings = ['impression', 'conclusion', 'opinion'];
  static const _medicineHeadings = [
    'medicines', 'medications', 'rx', 'medicines on discharge', 'discharge medications',
    'medications on discharge', 'treatment', 'medicines prescribed',
  ];
  static const _adviceMedicineHeadings = ['adv', 'plan'];

  static const _allHeadings = {
    ..._diagnosisHeadings, ..._noteHeadings, ..._followUpHeadings, ..._testsOrderedHeadings,
    ..._findingHeadings, ..._impressionHeadings, ..._medicineHeadings,
    ..._adviceMedicineHeadings,
    'clinical history', 'history', 'presenting complaints', 'chief complaints',
    'chief complaint', 'complaints', 'hospital course', 'course in hospital',
    'examination on admission', 'examination', 'on examination', 'key investigations',
    'investigations', 'results', 'test results', 'imp', 'clinical impression', 'c/o', 'o/e',
    // Discharge summary sections (so one section does not run into the next).
    'brief history', 'past history', 'past medical history', 'presenting complaint',
    'vitals', 'vital signs', 'general examination', 'condition at discharge', 'condition on discharge',
    'procedure done', 'procedures done', 'procedure(s) done', 'procedures performed', 'treatment given',
  };

  /// heading -> lines under it (until the next heading or signature).
  static Map<String, List<String>> _sections(List<String> lines) {
    final sections = <String, List<String>>{};
    List<String>? current;
    for (final line in lines) {
      final lower = line.toLowerCase();
      final bare = lower.replaceFirst(RegExp(r'\s*:\s*$'), '');
      String? inlineHeading;
      for (final h in _allHeadings) {
        if (lower.startsWith('$h:')) inlineHeading = h;
      }
      if (_allHeadings.contains(bare)) {
        current = sections.putIfAbsent(bare, () => []);
      } else if (inlineHeading != null) {
        current = sections.putIfAbsent(inlineHeading, () => []);
        final rest = line.substring(inlineHeading.length + 1).trim();
        if (rest.isNotEmpty) current.add(rest);
      } else if (RegExp(r'^(Dr\.?\s|Reg\.? No|Sign(?:ature|ed)?\b)', caseSensitive: false).hasMatch(line) &&
          current != null &&
          current.isNotEmpty) {
        current = null; // signature block ends the section
      } else if (_lineStartLabels.any((l) => RegExp('^${RegExp.escape(l)}\\s*:', caseSensitive: false).hasMatch(line))) {
        current = null; // a labelled field is not section prose
      } else if (isStandaloneAttributeLine(line)) {
        // "Weight: 62 kg" is an other detail, not prose; the section goes on.
      } else {
        current?.add(line);
      }
    }
    return sections;
  }

  static String? _firstSection(Map<String, List<String>> sections, List<String> headings) {
    for (final h in headings) {
      final body = sections[h];
      if (body != null && body.isNotEmpty) return body.join(' ').trim();
    }
    return null;
  }

  static String? _joinSections(Map<String, List<String>> sections, List<String> headings) {
    final parts = [
      for (final h in headings)
        if (sections[h]?.isNotEmpty ?? false) sections[h]!.join(' ').trim(),
    ];
    return parts.isEmpty ? null : parts.join('\n');
  }

  // ------------------------------------------------------------- lab results

  static const _labName = r"[A-Za-z][A-Za-z0-9 ()/.,%+\-']*?[A-Za-z0-9).]";

  /// "13.2", "< 5", and OCR "12 .8" (a gap inside the number: flagged).
  /// A result with look-alike letters ("72OO", "l8") is not read: unlike a
  /// strength on a prescription line, a lone misread result has no context
  /// to check it against. Look-alikes elsewhere in a row (name, unit,
  /// range) make the row UNCERTAIN.
  /// A result as written. OCR look-alikes inside a number ("72OO", "l8")
  /// are accepted so the row is shown, kept as read and flagged by _Checker.
  static const _labValue = r'[<>]?\s?(?=[0-9OolI,]*\d)[0-9OolI][0-9OolI,]*(?:\s?\.\s?[0-9OolI]+)?';
  static const _labFlag = r'(?:\s+(?<flag>H|L|HIGH|LOW|High|Low|\*))?';

  /// Units as written, including counts per volume ("10^3/uL", "10³/µL").
  static const _labUnit = r'(?![<>(\[≤≥])(?:[^\s\d][^\s]*|10\^?[\d³⁶⁹]+/\S+)';
  /// OCR look-alikes after a range's first digit ("0.7 - l.3") are kept so
  /// the row is read, as written, and flagged.
  static const _labRange =
      r'[(\[]?\s*(?:[<>≤≥]=?\s*\d[\d,.]*|[OolI]?\d[\d,.OolI]*\s*(?:-|–|to)\s*[OolI]?\d[\d,.OolI]*|'
      r'\d[\d,.]*\s*(?:-|–|to)\s*[OolI][\d,.OolI]*\d[\d,.]*)';

  /// "Haemoglobin 13.2 L g/dL 13.0 - 17.0"; "Fasting Blood Sugar : 126 mg/dL (70 - 110)".
  static final _labRow = RegExp(
    '^(?<name>$_labName)\\s*:?\\s+(?<value>$_labValue)$_labFlag'
    '(?:\\s+(?<unit>$_labUnit))?(?:\\s+(?<range>$_labRange.*))?\$',
  );

  /// "T3 0.8 - 2.0 1.2 ng/mL" under a "Parameter | Ref Range | Observed
  /// Value | Unit" header.
  static final _labRowRangeFirst = RegExp(
    '^(?<name>$_labName)\\s+(?<range>$_labRange[)\\]]?)\\s+(?<value>$_labValue)$_labFlag'
    '(?:\\s+(?<unit>$_labUnit))?\$',
  );

  /// "210 mg/dL Total Cholesterol < 200" under a "Result | Test | Ref" header.
  static final _labRowValueFirst = RegExp(
    '^(?<value>$_labValue)(?:\\s+(?<unit>$_labUnit))?\\s+(?<name>$_labName)\\s+(?<range>$_labRange.*)\$',
  );

  /// Written results of urine, stool and serology tests, longest first.
  static const _qualitative = r'(?:Non[- ]?reactive|Reactive|Not detected|Detected|Not seen|Seen|Nil|Absent|'
      r'Present|Negative|Positive|Trace|Occasional|Few|Plenty|Numerous|Slightly turbid|Turbid|Hazy|Clear|'
      r'(?:Pale|Straw|Dark|Light) yellow|Yellow|Straw(?: colou?red)?|Amber|Colou?rless|Acidic|Alkaline|'
      r'Semi[- ]?(?:solid|formed)|Formed|Watery|Loose|Brown(?:ish)?|\+{1,4}|[1-4]\+)';

  /// "Urine Sugar Nil", "Colour Pale Yellow", "HBsAg Non Reactive",
  /// "Albumin Nil Nil" (with the expected result): a written result,
  /// accepted only for specimen, microscopy and serology tests so
  /// "Allergies: Nil" or "Pallor: Absent" is not a lab result.
  static final _labRowQualitative = RegExp(
    r'^(?<name>(?:[A-Za-z][A-Za-z0-9 ()/.\-&]*?)?\b(?:urine|stool|sugar|glucose|albumin|ketones?|bile|protein|'
    r'colou?r|appearance|clarity|transparency|reaction|deposits?|sediments?|casts?|crystals?|bacteria|'
    r'yeast(?: cells)?|mucus|ova|cysts?|pus cells?|epithelial cells?|rbcs?|red (?:blood )?cells|wbcs?|'
    r'consistency|reducing substances?|occult blood|nitrites?|leu[ck]ocyte esterase|urobilinogen|bilirubin|'
    r'hbsag|hcv|hiv|vdrl|rpr|tpha|widal|typhi|typhidot|ns1|dengue|igm|igg|antigen|antibod(?:y|ies)|'
    r'malaria(?:l)?(?: parasite)?|mp|crp|ra factor|aso|pregnancy|upt|h\.? ?pylori)\b[A-Za-z0-9 ()/.\-&]*?)'
    '\\s*:?\\s+(?<value>$_qualitative)\\.?(?:\\s+(?<range>$_qualitative(?:\\s*(?:/|or)\\s*$_qualitative)?))?\\.?\$',
    caseSensitive: false,
  );

  /// "Pus Cells 2-3 /hpf 0-5": a microscopy count written as a range.
  static final _labRowCount = RegExp(
    '^(?<name>$_labName)\\s*:?\\s+(?<value>\\d+\\s*(?:-|–|to)\\s*\\d+)\\s*'
    '(?<unit>(?:cells\\s*)?/\\s*(?:hpf|lpf|h\\.p\\.f\\.?|l\\.p\\.f\\.?|cumm|field))'
    '(?:\\s+(?<range>(?:$_labRange|$_qualitative).*))?\$',
    caseSensitive: false,
  );

  /// "Haemoglobin 13.2 13.0 - 17.0 g/dL": the unit after the range.
  static final _labRowUnitLast = RegExp(
    '^(?<name>$_labName)\\s*:?\\s+(?<value>$_labValue)$_labFlag\\s+(?<range>$_labRange[)\\]]?)\\s+'
    '(?!(?:males?|females?|adults?|children|years?|yrs?|desirable|normal)\\b)'
    '(?<unit>(?=\\S*[A-Za-zµ%])(?![<>(\\[≤≥])[^\\s\\d]\\S*)\$',
    caseSensitive: false,
  );

  /// "pH 6.0", "Specific Gravity 1.015", "A/G Ratio 1.4", "INR 1.1": tests
  /// that have no unit, accepted without a unit or range.
  /// "pH" is matched case-sensitively: "Ph" ends phone labels.
  static final _unitlessTest =
      RegExp(r'(?:\b[Rr]atio|\bRATIO|\bpH|[Ss]pecific [Gg]ravity|SPECIFIC GRAVITY|\b[Ss]p\.? ?[Gg]r\.?|\bINR)\s*$');

  static final _notATest = RegExp(
    r'^(age|sex|page|patient|sample|collected|collect|reported|reg|date|time|ward|bed|ip|uhid|'
    r'phone|tel|mobile|mob|pin|booking|bill|invoice|room|consultation|nursing|paid|'
    r'balance|amount|qty|pulse|blood pressure|temperature|spo2|sao2|o2 sat|weight|height|bmi|bp|pr|rr|'
    r'heart rate|hr|respiratory rate|resp|pain score|grbs time|'
    r'temp|wt|ht|token|review|follow|next|visit|tab|tabs|tablet|cap|caps|capsule|syp|syr|'
    r'syrup|inj|injection|name|dob|doctor|dr|ref|referred|lab no|result|results|units?|method|specimen|'
    r'reference|biological|normal range)\b',
    caseSensitive: false,
  );

  /// Rows of an interpretation table ("Desirable < 200", "Prediabetes 5.7 -
  /// 6.4 %", "Adults 0.5 - 1.2"): a category with its cut-off, not a result.
  static final _interpretationRow = RegExp(
    r'^(?:(?:normal|desirable|borderline|high|low|very|optimal|near|above|below|ideal|prediabet\w*|'
    r'pre-diabet\w*|diabet\w*|non-diabetic|deficien\w*|insufficien\w*|sufficien\w*|toxic\w*|adults?|children|'
    r'child|males?|females?|men|women|infants?|newborns?|elderly|good|fair|poor|control|risk|average|'
    r'moderate|severe|mild|negative|positive|equivocal|target|and|or)[\s/\-,]*)+$',
    caseSensitive: false,
  );

  /// After the result, signs that the row is a prescription line ("Tab X
  /// 500 mg 1-0-1", "Metformin 500 mg BD").
  static final _medicineSigns = RegExp(r'\b(?:OD|BD|BID|TDS|TID|QID|SOS|HS)\b|\b\d\s*-\s*\d\s*-\s*\d\b|'
      r'\b(?:after|before)\s+(?:food|meals?)\b|\bx\s*\d+\s*(?:days?|d)\b');

  /// Dose units: a row with one of these and no range is a medicine.
  static final _doseUnit = RegExp(r'^(?:mg|mcg|µg|gm|ml|iu|tabs?|caps?)$', caseSensitive: false);

  /// Units that are times or durations ("after 5 PM", "Review after 1 week").
  static final _notALabUnit = RegExp(
    r'^(am|pm|days?|d|weeks?|wks?|months?|mths?|years?|yrs?|hours?|hrs?|mins?|minutes?|times?)\.?$',
    caseSensitive: false,
  );

  static String get _gapInNumberReason => currentL10n.rvReasonGapInNumber;
  static String get _columnsReason =>
      currentL10n.rvReasonColumns;

  /// Column order of the current table, from its header row.
  static _LabColumns? _labHeader(String line) {
    if (RegExp(r'\d').hasMatch(line)) return null;
    final l = line.toLowerCase();
    final value = RegExp(r'\b(result|observed|value)\b').firstMatch(l)?.start;
    final range = RegExp(r'\b(ref|reference|range|interval)\b').firstMatch(l)?.start;
    final name = RegExp(r'\b(test|parameter|investigation)').firstMatch(l)?.start;
    if (value == null || (range == null && name == null)) return null;
    if (name != null && value < name) return _LabColumns.valueFirst;
    if (range != null && range < value) return _LabColumns.rangeFirst;
    return _LabColumns.standard;
  }

  /// A "Method" column after the reference range ("Test Name Result Unit
  /// Bio. Ref. Interval Method").
  static final _methodHeader = RegExp(r'\bmethod(?:ology)?\b', caseSensitive: false);

  /// "SODIUM 139 mmol/L 136-145 ISE (Indirect)": the method text after the
  /// range is not part of the range or unit.
  static final _labRowWithMethod = RegExp(
    '^(?<name>$_labName)\\s*:?\\s+(?<value>$_labValue)$_labFlag'
    '(?:\\s+(?<unit>$_labUnit))?(?:\\s+(?<range>$_labRange[)\\]]?))?(?:\\s+(?<method>[A-Za-z(].*))?\$',
  );

  /// Notes under a table ("Comment:", "Reference:"), e.g. a table of
  /// disease categories with their ranges: not results.
  static final _labNotesHeading = RegExp(
      r'^(?:comments?|references?|interpretation|clinical significance)\s*(?::|$)', caseSensitive: false);

  /// Vertical layout: "Test Name : Haemoglobin" / "Result : 13.2 g/dL" /
  /// "Reference Range : 13.0 - 17.0".
  static final _testNameLine =
      RegExp(r'^(?:test(?:\s*name)?|investigation|parameter|test done)\s*[:\-–]\s*(.+)$', caseSensitive: false);
  static final _resultLine = RegExp(
    '^results?\\s*[:\\-–]\\s*(?:(?<value>$_labValue)$_labFlag(?:\\s+(?<unit>$_labUnit))?|(?<word>$_qualitative))\\.?\$',
    caseSensitive: false,
  );
  static final _unitLine = RegExp(r'^units?\s*[:\-–]\s*(\S+)$', caseSensitive: false);
  static final _rangeLine = RegExp(
    r'^(?:bio(?:logical)?\.?\s*)?(?:ref(?:erence)?\.?|normal)\s*(?:range|interval|values?)s?\s*[:\-–]\s*(.+)$',
    caseSensitive: false,
  );

  /// A result written under its test name ("Result: value" layout), with a
  /// unit and reference range on the lines that follow.
  static (LabResult, String)? _verticalResult(List<String> lines, int i, String? name) {
    final m = _resultLine.firstMatch(lines[i]);
    if (m == null || name == null || _notATest.hasMatch(name)) return null;
    var unit = m.namedGroup('unit');
    String? range;
    final source = [lines[i]];
    for (var k = i + 1; k < lines.length && k <= i + 2; k++) {
      final u = _unitLine.firstMatch(lines[k]);
      final r = _rangeLine.firstMatch(lines[k]);
      if (u != null && unit == null) {
        unit = u[1];
      } else if (r != null && range == null) {
        range = r[1]!.trim();
      } else {
        break;
      }
      source.add(lines[k]);
    }
    return (
      LabResult(
        testName: name,
        value: m.namedGroup('value')?.replaceAll(' ', '') ?? m.namedGroup('word'),
        unit: unit,
        referenceRange: range,
        flag: m.namedGroup('flag'),
      ),
      source.join('\n'),
    );
  }

  /// A line that is the start of a test name wrapped over two lines
  /// (".eGFR - ESTIMATED GLOMERULAR" / "FILTRATION RATE").
  static final _labNamePart = RegExp(r"^\.?[A-Za-z][A-Za-z ()/.,%+\-'&]*$");

  /// The line after a result row when it is only the rest of that row's
  /// test name, wrapped ("FILTRATION RATE" under "eGFR - ESTIMATED
  /// GLOMERULAR 88.10 mL/min/1.73m² >60"), or null. Conservative: letters,
  /// spaces, brackets, hyphens and slashes only (a trailing ", SERUM" is
  /// allowed), at most four words, written in the same case as the name,
  /// and not a header, panel heading, method, note, footer or another test
  /// (a known test, or a name whose result is on the line after it).
  static String? _nameContinuation(List<String> lines, int i, String name) {
    if (i + 1 >= lines.length) return null;
    final next = lines[i + 1].trim();
    if (next.isEmpty || next.length > 40 || !_continuationShape.hasMatch(next)) return null;
    final bare = next.replaceFirst(_specimenSuffix, '').trim();
    if (bare.isEmpty || bare.split(RegExp(r'\s+')).length > 4) return null;
    if (_labHeader(next) != null || _notContinuation.hasMatch(bare) || _notATest.hasMatch(bare)) return null;
    if (_labNotesHeading.hasMatch(next) || _interpretationRow.hasMatch(bare)) return null;
    // A written result ("Albumin Nil") is a row of its own.
    if (_labRowQualitative.hasMatch(next) || _qualitativeWord.hasMatch(bare)) return null;
    // Same case as the name: an upper-case name continues in upper case.
    final letters = name.replaceAll(RegExp('[^A-Za-z]'), '');
    final caps = letters.replaceAll(RegExp('[^A-Z]'), '').length;
    final upperName = letters.isNotEmpty && caps / letters.length > 0.8;
    final upperNext = bare.replaceAll(RegExp('[^a-z]'), '').isEmpty;
    if (upperName != upperNext) return null;
    // Another test: known by name, or its result on the line after it.
    if (testGroupOf(bare) != TestGroup.other) return null;
    if (i + 2 < lines.length && _startsWithValue.hasMatch(lines[i + 2].trim())) return null;
    return next;
  }

  static final _qualitativeWord = RegExp('\\b$_qualitative(?![A-Za-z])', caseSensitive: false);

  static final _continuationShape = RegExp(r"^[A-Za-z][A-Za-z ()/\-]*(?:\s*,\s*[A-Za-z]+)?$");

  /// Words of headings, methods, notes and footers: never part of a name.
  static final _notContinuation = RegExp(
    r'\b(?:test|tests|profile|panel|function|report|investigations?|examination|haematology|hematology|'
    r'biochemistry|serology|immunology|pathology|microbiology|clinical|department|analysis|routine|complete|'
    r'page|sample|specimen|method|methods|methodology|result|results|unit|units|reference|range|interval|normal|'
    r'interpretation|note|notes|remarks?|comments?|end|printed|collected|received|reported|authori[sz]ed|'
    r'verified|signature|pathologist|consultant|doctor|technologist|calculated|calculation|formula|derived|'
    r'jaffe|enzymatic|kinetic|colorimetric|photometry|photometric|ise|direct|indirect|clia|eclia|cmia|elisa|hplc|'
    r'immunoturbidimetry|turbidimetric|spectrophotometry|cytometry|impedance|microscopy|westergren|automated|'
    r'hexokinase|god|pod|biuret|bcg|uricase|urease|ifcc|diazo|ckd|epi|mdrd|cockcroft|please|correlate|'
    r'advised|suggested|kindly|hospital|laboratory|lab|patient)\b',
    caseSensitive: false,
  );

  /// A line starting with the result, its name on the line(s) above.
  static final _startsWithValue = RegExp(r'^[<>]?\s?\d[\d,]*(?:\.\d+)?\s');

  /// "... , SERUM": a specimen ending a test or panel name.
  static final _specimenSuffix = RegExp(r'\s*[,\-]\s*(?:serum|plasma|whole blood|blood|urine)\s*$', caseSensitive: false);

  /// Each result with the line it was read from and, when the layout makes
  /// it less reliable, why it is uncertain.
  static List<(LabResult, String, String?)> _labResults(List<String> lines) {
    final results = <(LabResult, String, String?)>[];
    var columns = _LabColumns.standard;
    var methodColumn = false;
    var inTable = false;
    var inNotes = false;
    final nameParts = <String>[];
    for (var i = 0; i < lines.length; i++) {
      final raw = lines[i];
      // "Result: 13.2 g/dL" under "Test Name: Haemoglobin" or a bare name line.
      final named = i > 0 ? _testNameLine.firstMatch(lines[i - 1])?.group(1)?.trim() : null;
      final vertical = inNotes ? null : _verticalResult(lines, i, named ?? nameParts.lastOrNull);
      if (vertical != null) {
        final (result, source) = vertical;
        results.add((result, [if (named != null) lines[i - 1], source].join('\n'), null));
        i += '\n'.allMatches(source).length;
        nameParts.clear();
        continue;
      }
      // "Haemoglobin | 13.2 | | g/dL | 13.0 - 17.0": cells, empty ones dropped.
      var line = '|'.allMatches(raw).length >= 2
          ? raw.split('|').map((c) => c.trim()).where((c) => c.isNotEmpty).join(' ')
          : raw;
      line = line.replaceAll(RegExp(r'\(\s*Ref(?:erence)?\.?\s*(?:range)?\s*:\s*', caseSensitive: false), '(');
      final header = _labHeader(line);
      if (header != null) {
        columns = header;
        methodColumn = _methodHeader.hasMatch(line);
        inTable = true;
        inNotes = false;
        nameParts.clear();
      }
      // Notes under a table last until the next table header.
      if (_labNotesHeading.hasMatch(line)) inNotes = true;
      if (inNotes) continue;

      // A name wrapped over the line(s) above a line that starts with the
      // result: joined only when those lines have no numbers, at most two,
      // and the earlier one does not end like a panel heading (", SERUM").
      var source = raw;
      if (inTable && columns == _LabColumns.standard && nameParts.isNotEmpty && _startsWithValue.hasMatch(line)) {
        final n = nameParts.length;
        final parts = n >= 2 && !_specimenSuffix.hasMatch(nameParts[n - 2])
            ? nameParts.sublist(n - 2)
            : [nameParts.last];
        line = '${parts.join(' ').replaceFirst(RegExp(r'^[^A-Za-z0-9]+'), '')} $line';
        source = [...parts, raw].join('\n');
      }
      if (header == null && !line.contains(':') && _labNamePart.hasMatch(line) && line.length <= 60) {
        nameParts.add(line);
      } else {
        nameParts.clear();
      }

      final m = _labRowCount.firstMatch(line) ??
          switch (columns) {
            _LabColumns.rangeFirst => _labRowRangeFirst.firstMatch(line),
            _LabColumns.valueFirst => _labRowValueFirst.firstMatch(line),
            _LabColumns.standard =>
              methodColumn ? _labRowWithMethod.firstMatch(line) : _labRowUnitLast.firstMatch(line),
          } ??
          _labRow.firstMatch(line);
      if (m == null) {
        final q = _labRowQualitative.firstMatch(line);
        if (q != null && !_notATest.hasMatch(q.namedGroup('name')!)) {
          nameParts.clear();
          results.add((
            LabResult(
              testName: q.namedGroup('name')!.trim(),
              value: q.namedGroup('value'),
              referenceRange: q.namedGroup('range'),
            ),
            source,
            null,
          ));
        }
        continue;
      }
      final name = m.namedGroup('name')!.trim();
      var unit = m.namedGroup('unit');
      final range = m.namedGroup('range')?.trim();
      // Interpretation tables ("Desirable < 200") and prescription lines
      // ("Metformin 500 mg BD") have the shape of a result but are not one.
      if (_interpretationRow.hasMatch(name)) continue;
      final afterName = line.substring(line.indexOf(name) + name.length);
      if (_medicineSigns.hasMatch(afterName) || (range == null && unit != null && _doseUnit.hasMatch(unit))) continue;
      var methodText = m.groupNames.contains('method') ? m.namedGroup('method')?.trim() : null;
      // "BUN / CREATININE RATIO 13.89 Calculated": with no range, a plain
      // word after the value is the method, not a unit.
      if (methodColumn && range == null && unit != null && !RegExp(r'[^A-Za-z]').hasMatch(unit)) {
        methodText = [unit, ?methodText].join(' ');
        unit = null;
      }
      final method = methodText != null && methodText.isNotEmpty;
      if (unit == null && range == null && !method && !_unitlessTest.hasMatch(name)) continue;
      if (_notATest.hasMatch(name)) continue;
      // A range inside the name means the columns were not understood; a
      // sentence break means prose ("Platelets recovered to 1,20,000 ...").
      if (RegExp(r'\d\s*(?:-|–|to)\s*\d').hasMatch(name) || RegExp(r'[a-z]\.\s+[A-Z]').hasMatch(name)) continue;
      if (unit != null &&
          (_months.containsKey(unit.toLowerCase().padRight(3).substring(0, 3)) || _notALabUnit.hasMatch(unit))) {
        continue;
      }
      final value = m.namedGroup('value')!;
      final gap = RegExp(r'\d\s+\.|\.\s+\d').hasMatch(value);
      // The rest of the name wrapped onto the next line ("eGFR - ESTIMATED
      // GLOMERULAR 88.10 ..." / "FILTRATION RATE").
      final rest = inTable && source == raw ? _nameContinuation(lines, i, name) : null;
      if (rest != null) {
        source = '$raw\n${lines[i + 1]}';
        i++;
        nameParts.clear();
      }
      results.add((
        LabResult(
          testName: rest == null ? name : '$name $rest',
          // As written; only the space after "<"/">" is dropped. A count
          // ("8 - 10") keeps its spacing.
          value: gap || RegExp(r'\d\s*(?:-|–|to)\s*\d').hasMatch(value) ? value : value.replaceAll(' ', ''),
          unit: unit,
          referenceRange: range?.replaceAll(RegExp(r'^[(\[]\s*|\s*[)\]]$'), ''),
          flag: m.groupNames.contains('flag') ? m.namedGroup('flag') : null,
          method: method ? methodText : null,
        ),
        source,
        gap ? _gapInNumberReason : null,
      ));
    }
    if (results.isEmpty) results.addAll(_labColumnsAsLines(lines));
    return results;
  }

  /// OCR that reads a table column by column: N test names, then N values,
  /// then N units and/or N ranges. Rebuilt only when every count matches,
  /// and always flagged for review.
  static List<(LabResult, String, String?)> _labColumnsAsLines(List<String> lines) {
    final isValue = RegExp(r'^[<>]?\d[\d,]*(?:\.\d+)?$');
    final isUnit = RegExp(r'^[A-Za-zµ%][A-Za-z/µ%.\d]*$');
    final isRange = RegExp(r'^(?:[<>≤≥]=?\s*\d[\d,.]*|\d[\d,.]*\s*(?:-|–|to)\s*\d[\d,.]*)$');
    final isName = RegExp(r"^[A-Za-z][A-Za-z ()/.\-']{1,40}$");

    int run(int from, RegExp re) {
      var n = 0;
      while (from + n < lines.length && re.hasMatch(lines[from + n])) {
        n++;
      }
      return n;
    }

    for (var i = 0; i < lines.length; i++) {
      final n = run(i, isValue);
      if (n < 2) continue;
      if (i < n || run(i - n, isName) < n) {
        i += n - 1;
        continue;
      }
      final names = lines.sublist(i - n, i);
      if (names.any((l) => _notATest.hasMatch(l) || l.contains(':'))) return const [];
      var next = i + n;
      List<String>? units, ranges;
      if (run(next, isUnit) >= n && !isRange.hasMatch(lines[next])) {
        units = lines.sublist(next, next + n);
        next += n;
      }
      if (run(next, isRange) >= n) ranges = lines.sublist(next, next + n);
      if (units == null && ranges == null) return const [];
      return [
        for (var k = 0; k < n; k++)
          (
            LabResult(
              testName: names[k],
              value: lines[i + k],
              unit: units?[k],
              referenceRange: ranges?[k],
            ),
            names[k],
            _columnsReason,
          ),
      ];
    }
    return const [];
  }

  // --------------------------------------------------------------- medicines

  static final _strengthOrForm = RegExp(
    r'\d+(?:[.,]\d+)?\s*(mg|mcg|µg|g|ml|IU|%)\b|\b(tablet|tab|capsule|cap|syrup|injection|inj|'
    r'drops|ointment|cream|sachet|inhaler|suspension|gel)s?\b',
    caseSensitive: false,
  );

  /// Dosage-form prefix that starts a prescription line in Indian
  /// prescriptions ("Tab Metformin 500", "Syp Ascoril LS 5ml").
  static final _formPrefix = RegExp(
    r'\b(?:Tab|Tabs|Tablet|Cap|Caps|Capsule|Syp|Syr|Syrup|Susp|Inj|Injection|Oint|Ointment|'
    r'Crm|Cream|Gel|Lotion|Drops?|Sachet|Inhaler|Rotacap|Neb|Respules)\b\.?\s+(?=[A-Za-z])',
    caseSensitive: false,
  );

  /// "1 Tab Paracetamol 500 mg" is a numbered medicine row, unlike the dose
  /// line "1 tab SOS" or "1 tablet once daily".
  static final _numberedMedicine = RegExp(
    r'^\d+[.)]?\s+(?:[Tt]ab|TAB|[Tt]ablet|[Cc]ap|CAP|[Cc]apsule|[Ss]yp|SYP|[Ss]yrup|[Ii]nj|INJ)s?\b\.?\s+'
    r'(?!(?:Once|Twice|Thrice|Daily|At|In|After|Before|With)\b)[A-Z][a-z]',
  );

  /// Lines inside an Rx block that are not medicines ("Review after 5
  /// days", "Avoid extra salt", "Diet: ...").
  static final _notMedicineLine = RegExp(
    r'^(?:review|follow|next|revisit|re-visit|repeat|come|avoid|diet|investigations?|tests?|'
    r'advice|adv|sign|signature)\b',
    caseSensitive: false,
  );

  static final _frequency = RegExp(
    r'\b(?:once|twice|thrice|three times|four times)\s+(?:daily|a day|a week|weekly|per day)\b|'
    r'\bevery\s+\d+\s*(?:hours?|hrs?|days?)\b|\b(?:at night|at bedtime|in the morning|morning and night)\b|'
    r'\b\d\s*-\s*\d\s*-\s*\d\b|\b(?:OD|BD|BID|TDS|TID|QID|HS|SOS|PRN)\b|'
    r'\b(?:only )?(?:if|when) (?:needed|required|fever|pain|vomiting)[^,;]*|\bas needed\b',
    caseSensitive: false,
  );
  static final _duration = RegExp(
    r'(?:\b(?:x|for)\s*)?\b\d+\s*(?:days?|d|weeks?|wks?|months?|mths?)\b|\bcontinue\b|\bongoing\b|'
    r'\blong[- ]term\b',
    caseSensitive: false,
  );

  /// Amount per dose. Not the "5ml" inside a strength such as "125mg/5ml".
  static final _dosage = RegExp(
    r'(?<![/\d.])\b\d+(?:\.\d+)?\s*(?:tablets?|tabs?|capsules?|caps?|sachets?|puffs?|drops?|ml|'
    r'teaspoons?|tsp)\b',
    caseSensitive: false,
  );

  /// Strength as written in the name: "500 mg", "125mg/5ml", "60,000 IU".
  static final _strength = RegExp(
    r'\b\d+(?:[.,]\d+)?\s*(?:mg|mcg|µg|g|gm|ml|IU|%)(?:\s*/\s*\d*(?:\.\d+)?\s*(?:ml|g|gm)\b)?(?![A-Za-z])',
    caseSensitive: false,
  );

  /// A bare number ending the name is its strength: "Tab Metformin 500".
  static final _bareStrength = RegExp(r'(?<=[A-Za-z]{3,}\s+)\d[\dOo]*(?:\.\d+)?$');

  static final _instructions = RegExp(
    r'\b(?:\d+\s*(?:min(?:ute)?s?|hours?|hrs?)|half an hour)\s+(?:after|before)\s+'
    r'(?:meals?|food|lunch|dinner|breakfast)\b|'
    r'\b(?:after|before|with|along with)\s+(?:meals?|food|lunch|dinner|breakfast|milk|water|juice)\b|'
    r'\bempty stomach\b|\bbefore (?:sleep|bed)\b|'
    r'\b(?:for\s+)?local application\b|'
    r'\bapply\b(?:\s+(?:locally|externally|thinly|gently|on\s+(?:the\s+)?(?:affected\s+(?:area|part|skin)s?|'
    r'face|scalp|skin|wound|lesions?)))?|'
    r'\bgargles?\b(?:\s+with\s+(?:warm\s+)?(?:salt\s+)?water)?|'
    r'\bin \d+\s*(?:L|litre|liter|ml) (?:of )?water\b|'
    // "SOS for vomiting", "(if temp > 100 F)": the condition for an SOS dose.
    r'\bfor\s+(?:fever|temp|temperature|pain|vomiting|nausea|cough|cold|headache|acidity|'
    r'loose stools?|itching|sleep|wheez\w*|breathlessness)\b[^,;()]*|\bif\s+(?:temp|temperature)\b[^,;()]*',
    caseSensitive: false,
  );

  /// "உணவுக்குப் பின் (after food)": an instruction in another script with
  /// its English gloss in brackets, on the line below the medicine.
  static final _glossLine = RegExp(r'^[^A-Za-z(]*[^\x00-\x7F][^A-Za-z(]*\(([A-Za-z][^)]*)\)\s*$');

  /// Each medicine with the line(s) it was read from and, when the reading
  /// itself is doubtful, why it is uncertain.
  static List<(Medicine, String, String?)> _medicines(List<String> lines, Map<String, List<String>> sections) {
    var candidates = <String>[
      for (final h in _medicineHeadings) ...?sections[h],
      // "Adv:" / "Plan:" mix advice and medicines: only "Tab X ..." lines,
      // read from the dosage form onwards ("Continue Tab Thyronorm 50 mcg").
      for (final h in _adviceMedicineHeadings)
        for (final l in sections[h] ?? const <String>[])
          if (_formPrefix.firstMatch(l) case final m?) l.substring(m.start),
    ];
    if (candidates.isEmpty) {
      // No medicine heading: numbered lines with a strength or form, and
      // lines starting with a dosage form, plus their continuation lines.
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        final numbered = RegExp(r'^\d+[.)]?\s+[A-Za-z]').hasMatch(l) && _strengthOrForm.hasMatch(l);
        final form = _formPrefix.matchAsPrefix(l) != null;
        if (!numbered && !form && !_medicineHeader(l)) continue;
        candidates.add(l);
        while (i + 1 < lines.length && _isContinuation(lines[i + 1])) {
          candidates.add(lines[++i]);
        }
      }
    }

    final meds = <(Medicine, String, String?)>[];
    var daysColumn = false;
    // A pipe table with its own instructions column: the header's cell
    // count and that column's position.
    int? instructionColumn, columnCount;
    for (var i = 0; i < candidates.length; i++) {
      var line = candidates[i];
      if (_medicineHeader(line)) {
        daysColumn = RegExp(r'\bdays\b').hasMatch(line.toLowerCase());
        final cells = _pipeCells(line);
        final at = cells?.indexWhere(_instructionHeader.hasMatch);
        instructionColumn = at == null || at < 0 ? null : at;
        columnCount = cells?.length;
        continue;
      }
      if (_notMedicineLine.hasMatch(line)) continue;
      if (_isContinuation(line)) continue; // consumed by the medicine line above

      // "Tab X 500 | 1-0-1 | 5 days | A/F": cells; the instructions cell as written.
      String? instructionCell;
      final cells = _pipeCells(line);
      if (cells != null) {
        if (instructionColumn != null && cells.length == columnCount) {
          final cell = cells[instructionColumn];
          // A cell holding only a frequency, a duration or a placeholder
          // ("-", "NA") is not an instruction.
          final rest = cell.replaceAll(_frequency, '').replaceAll(_duration, '');
          if (RegExp(r'[A-Za-z]{2}|[^\x00-\x7F]').hasMatch(rest) &&
              !RegExp(r'^(?:na|n/a|nil|none)$', caseSensitive: false).hasMatch(cell)) {
            instructionCell = cell;
          }
        }
        line = [
          for (var k = 0; k < cells.length; k++)
            if (!(instructionCell != null && k == instructionColumn) && cells[k].isNotEmpty) cells[k],
        ].join(' ');
      }
      line = line.replaceFirst(RegExp(r'^[#\d]+[.)]?\s+(?=[A-Za-z])'), '');

      // Continuation lines: "1 tablet once daily x 3 days", "x 5 d after" /
      // "food" (OCR line breaks), "உணவுக்குப் பின் (after food)".
      var source = candidates[i];
      final glosses = <String>[];
      while (i + 1 < candidates.length && _isContinuation(candidates[i + 1])) {
        final next = candidates[++i];
        source = '$source\n$next';
        final gloss = _glossLine.firstMatch(next);
        if (gloss != null) {
          glosses.add(gloss[1]!.trim());
        } else {
          line = '$line $next';
        }
      }

      final parsed = _parseMedicine(line, daysColumn: daysColumn);
      if (parsed == null) continue;
      var (med, reason) = parsed;
      if (glosses.isNotEmpty || instructionCell != null) {
        med = Medicine(
          name: med.name,
          dosage: med.dosage,
          frequency: med.frequency,
          duration: med.duration,
          instructions: [?(instructionCell ?? med.instructions), ...glosses].join(', '),
        );
      }
      if (med.dosage == null && med.frequency == null && med.duration == null &&
          !_strengthOrForm.hasMatch(med.name)) {
        continue; // prose, not a medicine
      }
      meds.add((med, source, reason));
    }
    return meds;
  }

  /// "Medicine | Dose | Frequency | Duration | Instructions".
  static bool _medicineHeader(String line) {
    final lower = line.toLowerCase();
    return RegExp(r'\b(medicines?|drugs?|medications?)\b').hasMatch(lower) &&
        RegExp(r'\b(dose|dosage|frequency|freq|duration|instructions?)\b').hasMatch(lower);
  }

  static final _instructionHeader =
      RegExp(r'\b(?:instructions?|remarks?|when|timing|directions?|how to take)\b', caseSensitive: false);

  /// Cells of a pipe-separated row (outer empty cells dropped), or null.
  static List<String>? _pipeCells(String line) {
    if ('|'.allMatches(line).length < 2) return null;
    final cells = line.split('|').map((c) => c.trim()).toList();
    if (cells.isNotEmpty && cells.first.isEmpty) cells.removeAt(0);
    if (cells.isNotEmpty && cells.last.isEmpty) cells.removeLast();
    return cells;
  }

  /// A line that continues the medicine above: dose details with no name
  /// ("1 tablet once daily", "x 5d"), a lower-case OCR wrap ("food"), or a
  /// bracketed English gloss of an instruction.
  static bool _isContinuation(String line) {
    if (_formPrefix.matchAsPrefix(line) != null ||
        _numberedMedicine.hasMatch(line) ||
        _notMedicineLine.hasMatch(line)) {
      return false;
    }
    final m = _dosage.firstMatch(line) ?? _frequency.firstMatch(line) ?? _duration.firstMatch(line);
    if (m != null && m.start == 0) return true;
    // Short lower-case fragments only: a wrapped "food", not a prose line.
    return (RegExp('^[a-z]').hasMatch(line) && line.split(' ').length <= 4) || _glossLine.hasMatch(line);
  }

  /// Timing written as an abbreviation: "A/F" (after food), "B/F", "AC",
  /// "PC", "L/A" (local application). Case-sensitive, and only after a
  /// number on the line, so a brand name ending in "AC" is not taken.
  static final _instructionAbbreviation =
      RegExp(r'(?<![A-Za-z/.])(?:[AB]/[Ff]|[ab]/f|AF|BF|AC|PC|a\.c\.|p\.c\.|L/A)(?![A-Za-z/])');

  /// A bracketed gloss in another script right after an instruction:
  /// "after food (உணவுக்குப் பின்)".
  static final _trailingGloss = RegExp(r'^\s*\([^)]*[^\x00-\x7F][^)]*\)');

  static String get _misreadInstructionReason =>
      currentL10n.rvReasonMisreadInstruction;

  static (Medicine, String?)? _parseMedicine(String line, {bool daysColumn = false}) {
    // Structure is recognised on a copy with OCR look-alikes read as digits
    // ("5OO 1-O-1 x 3Od"); every value is copied from [line] as written.
    final read = _Lookalike.digits(line);
    String at(Match m) => line.substring(m.start, m.end);

    final dosage = _dosage.firstMatch(read);
    final freqs = _frequency.allMatches(read).toList();
    final durations = _duration.allMatches(read).toList();
    final instr = <(int, int)>[for (final m in _instructions.allMatches(read)) (m.start, m.end)];

    final starts = [?dosage?.start, if (freqs.isNotEmpty) freqs.first.start, if (durations.isNotEmpty) durations.last.start];
    var cut = starts.isEmpty ? line.length : starts.reduce((a, b) => a < b ? a : b);
    // An instruction before the frequency ends the name too ("Tab X 500
    // after food BD"). "Gargle" inside the name is the product's form
    // ("Testdine gargle TDS"), not an instruction.
    final gargle = RegExp('gargle', caseSensitive: false);
    instr.removeWhere((r) => r.$1 < cut && gargle.hasMatch(line.substring(r.$1, r.$2)));
    for (final (s, _) in instr) {
      if (s < cut && RegExp(r'[A-Za-z]{3}').hasMatch(line.substring(0, s))) cut = s;
    }
    bool overlaps((int, int) r) => instr.any((x) => r.$1 < x.$2 && r.$2 > x.$1);
    for (final m in _instructionAbbreviation.allMatches(line)) {
      if (RegExp(r'\d').hasMatch(line.substring(0, m.start)) && !overlaps((m.start, m.end))) {
        instr.add((m.start, m.end));
      }
    }
    var misread = false;
    for (final r in _misreadInstructions(line)) {
      if (!overlaps(r)) {
        instr.add(r);
        misread = true;
      }
    }

    final name = line.substring(0, cut).replaceAll(RegExp(r'[\s,;:\-]+$'), '').trim();
    if (!RegExp(r'[A-Za-z]{3}').hasMatch(name)) return null;

    // Prescriptions state the strength ("Tab Metformin 500", "Tab Dolo 650
    // 1 tab"): the dosage is the strength, then the amount per dose if both
    // are written.
    final nameRead = read.substring(0, name.length);
    final strength = _strength.allMatches(nameRead).lastOrNull ?? _bareStrength.firstMatch(nameRead);
    final dose = [if (strength != null) at(strength), if (dosage != null) at(dosage)].join(', ');

    // "Days" table column: a bare number after the frequency ("TDS 5").
    var duration = durations.isEmpty ? null : at(durations.last).trim();
    if (duration == null && daysColumn && freqs.isNotEmpty) {
      final m = RegExp(r'^\s+(\d{1,3})\b(?!\s*[-/])').firstMatch(read.substring(freqs.last.end));
      if (m != null) duration = line.substring(freqs.last.end + m.start, freqs.last.end + m.end).trim();
    }

    instr.sort((a, b) => a.$1.compareTo(b.$1));
    final instructions = [
      for (final (s, e) in instr)
        line.substring(s, e + (_trailingGloss.firstMatch(line.substring(e))?.end ?? 0)).trim(),
    ];

    return (
      Medicine(
        name: name,
        dosage: dose.isEmpty ? null : dose,
        frequency: freqs.isEmpty ? null : freqs.map((m) => at(m).trim()).join(', '),
        duration: duration,
        instructions: instructions.isEmpty ? null : instructions.join(', '),
      ),
      misread ? _misreadInstructionReason : null,
    );
  }

  static const _instructionLeads = ['after', 'before', 'with'];
  static const _instructionObjects = ['food', 'meal', 'meals', 'breakfast', 'lunch', 'dinner', 'milk', 'water'];

  /// OCR-misread food instructions: "bef0re food", "bef ore food", "after
  /// fod". Words are compared after reading digits as letters, a word split
  /// in two is joined, and one wrong letter is allowed in words of four or
  /// more letters. Spans in [line]; the medicine is then always UNCERTAIN.
  static List<(int, int)> _misreadInstructions(String line) {
    final words = RegExp('[A-Za-z0-9]+').allMatches(line).toList();
    // The word at [i], and it joined with the next one across one space
    // ("bef ore"); both halves must be word pieces, not a number.
    bool piece(String w) => w.length >= 2 && RegExp('[A-Za-z]').hasMatch(w);
    List<(String, int)> readings(int i) => [
          if (i < words.length) (words[i][0]!, i),
          if (i + 1 < words.length &&
              words[i + 1].start == words[i].end + 1 &&
              piece(words[i][0]!) &&
              piece(words[i + 1][0]!))
            ('${words[i][0]}${words[i + 1][0]}', i + 1),
        ];
    bool like(String written, String word) {
      final w = _Lookalike.letters(written.toLowerCase());
      if (w == word) return true;
      return word.length >= 4 && (w.length - word.length).abs() <= 1 && _editDistance(w, word) <= 1;
    }

    final spans = <(int, int)>[];
    for (var i = 0; i < words.length; i++) {
      for (final (lead, leadEnd) in readings(i)) {
        if (!_instructionLeads.any((l) => like(lead, l))) continue;
        final object =
            readings(leadEnd + 1).where((o) => _instructionObjects.any((w) => like(o.$1, w))).firstOrNull;
        if (object == null) continue;
        spans.add((words[i].start, words[object.$2].end));
        i = object.$2;
        break;
      }
    }
    return spans;
  }

  static int _editDistance(String a, String b) {
    var prev = List<int>.generate(b.length + 1, (j) => j);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, i);
      for (var j = 1; j <= b.length; j++) {
        final sub = prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
        cur[j] = [prev[j] + 1, cur[j - 1] + 1, sub].reduce((x, y) => x < y ? x : y);
      }
      prev = cur;
    }
    return prev[b.length];
  }

  // ----------------------------------------------------------------- imaging

  static final _scanType = RegExp(
    r'\b(X-?Ray|HRCT|CT(?: scan)?|MRI|Ultrasound|USG|Sonography|Mammogra(?:m|phy)|Doppler|'
    r'Echocardiogra(?:m|phy)|PET[- ]?CT|DEXA)\b',
    caseSensitive: false,
  );
  static final _bodyPart = RegExp(
    r'\b(Whole abdomen|Chest|Abdomen|Pelvis|Brain|Head|Skull|Cervical spine|Lumbar spine|'
    r'Thoracic spine|Spine|Knee|Shoulder|Hip|Neck|Thyroid|Breast|Kidneys?|KUB|Liver|Heart|'
    r'Hand|Wrist|Ankle|Foot|Elbow|Sinus|PNS)\b',
    caseSensitive: false,
  );

  static ImagingReport? _imaging(List<String> lines, Map<String, List<String>> sections) {
    String? scanType, bodyPart;
    for (final line in lines.take(15)) {
      final m = _scanType.firstMatch(line);
      if (m != null) {
        scanType = m[0];
        bodyPart = _bodyPart.firstMatch(line)?[0];
        break;
      }
    }
    final report = ImagingReport(
      scanType: scanType,
      bodyPart: bodyPart,
      findings: _firstSection(sections, _findingHeadings),
      impression: _firstSection(sections, _impressionHeadings),
    );
    return report.isEmpty ? null : report;
  }

  // -------------------------------------------------------------------- bills

  static final _amount = RegExp(r'\d{1,3}(?:,\d{2,3})+(?:\.\d{2})?|\d+\.\d{2}');
  static final _totalLine = RegExp(
    r'^(grand total|net amount|net payable|total amount|amount payable|total)\b',
    caseSensitive: false,
  );

  static MedicalBill? _bill(Map<String, String> fields, List<String> lines) {
    final number = _firstField(
        fields, ['Bill number', 'Bill No', 'Invoice number', 'Invoice No', 'Receipt No'])
        ?.split(' ')
        .first;

    String? total;
    for (final label in ['grand total', 'net amount', 'net payable', 'total amount', 'amount payable', 'total']) {
      for (final line in lines) {
        if (line.toLowerCase().startsWith(label)) {
          final amounts = _amount.allMatches(line).toList();
          if (amounts.isNotEmpty) {
            total = amounts.last[0];
            break;
          }
        }
      }
      if (total != null) break;
    }

    final items = <BillItem>[];
    final header = lines.indexWhere((l) =>
        RegExp(r'\b(description|particulars|item|service|details)\b', caseSensitive: false).hasMatch(l) &&
        RegExp(r'\b(amount|rate|price|charges)\b', caseSensitive: false).hasMatch(l));
    if (header >= 0) {
      for (final line in lines.skip(header + 1)) {
        if (_totalLine.hasMatch(line)) break;
        final amounts = _amount.allMatches(line).toList();
        if (amounts.isEmpty || amounts.last.end != line.length) continue;
        final tokens = line.split(' ');
        while (tokens.isNotEmpty &&
            RegExp(r'^(\d[\d,.]*|days?|nos?\.?|x|qty|rs\.?|₹)$', caseSensitive: false).hasMatch(tokens.last)) {
          tokens.removeLast();
        }
        final description = tokens.join(' ').trim();
        if (description.isNotEmpty) {
          items.add(BillItem(description: description, amount: amounts.last[0]));
        }
      }
    }

    final bill = MedicalBill(billNumber: number, totalAmount: total, items: items);
    return bill.isEmpty ? null : bill;
  }
}

/// Lab table column order, from the table's header row.
enum _LabColumns { standard, rangeFirst, valueFirst }

/// Decides FOUND vs UNCERTAIN for values that were read from the text.
class _Checker {
  _Checker(this._ctx, String rawText)
      : poorScan = _ctx.fromOcr &&
            _ctx.ocrQuality < RuleBasedMedicalExtractor._poorQuality &&
            rawText.trim().isNotEmpty;

  final ExtractionContext _ctx;

  /// The whole OCR result looks unreliable: nothing from it is "found".
  final bool poorScan;

  static String get poorScanReason => currentL10n.rvReasonPoorScan;
  static String get _unclearChars => currentL10n.rvReasonGarbled;
  static String get _lowConfidenceReason => currentL10n.rvReasonLowConfidence;
  static String get lookalikeReason =>
      currentL10n.rvReasonLookalike;

  /// Characters that ordinary printed values do not contain; OCR produces
  /// them when it cannot read a character ("Dr. Aru?").
  static final _garbled = RegExp(r'[?¿|\{}\[\]~^_@#$¥§¶�]');

  /// A power of ten in a unit ("10^3/uL") and "at a rate" ("NSR @ 63bpm")
  /// are printed text, not noise.
  static bool _unclear(String s) =>
      _garbled.hasMatch(s.replaceAll(RegExp(r'\d\^-?\d'), '').replaceAll(RegExp(r'(?<=\s)@(?=\s*\d)'), ''));

  /// Digits inside a person or organisation name ("Ar0n", "Apo11o").
  static final _digitInName = RegExp(r'[A-Za-z]\d|\d[A-Za-z]');

  bool _lowConfidence(String text) => _ctx.lowConfidenceLines.any((l) =>
      l.isNotEmpty && (l.contains(text) || text.contains(l)));

  /// Look-alikes inside numbers are suspicious in any source; inside words
  /// only in OCR text, where "Haemog1obin" is a misread, not a spelling.
  bool _lookalike(String value) => _Lookalike.inNumber(value) || (_ctx.fromOcr && _Lookalike.inWord(value));

  String? _reasonFor(String value, {required bool isName}) {
    if (_unclear(value) || (isName && (_digitInName.hasMatch(value) || _Lookalike.capsWithL(value)))) {
      return _unclearChars;
    }
    if (_lookalike(value)) return lookalikeReason;
    if (_ctx.fromOcr && _lowConfidence(value)) return _lowConfidenceReason;
    if (poorScan) return poorScanReason;
    return null;
  }

  ExtractedField<String> text(String? value) => _field(value, isName: false);

  /// People and organisations: also suspicious when digits appear inside.
  ExtractedField<String> name(String? value) => _field(value, isName: true);

  /// IDs and codes ("MR0012", "SB1023") legitimately mix letters and
  /// digits: only unreadable characters, low confidence or a poor scan count.
  ExtractedField<String> id(String? value) {
    if (value == null || value.trim().isEmpty) return const ExtractedField.missing();
    final reason = _unclear(value)
        ? _unclearChars
        : (_ctx.fromOcr && _lowConfidence(value))
            ? _lowConfidenceReason
            : poorScan
                ? poorScanReason
                : null;
    return reason == null ? ExtractedField.found(value) : ExtractedField.uncertain(value, reason: reason);
  }

  ExtractedField<String> _field(String? value, {required bool isName}) {
    if (value == null || value.trim().isEmpty) return const ExtractedField.missing();
    final reason = _reasonFor(value, isName: isName);
    return reason == null
        ? ExtractedField.found(value)
        : ExtractedField.uncertain(value, reason: reason);
  }

  ExtractedField<DateTime> date(DateTime value, String sourceLine) {
    final reason = _reasonFor(sourceLine, isName: false);
    return reason == null
        ? ExtractedField.found(value)
        : ExtractedField.uncertain(value, reason: reason);
  }

  /// For a table row (lab test, medicine): null when the row reads cleanly.
  String? lineReason(String line) {
    // In a pipe table ("Hb | 13.1 | g/dL") the pipes are column borders.
    final cells = '|'.allMatches(line).length >= 2 ? line.replaceAll('|', ' ') : line;
    if (_unclear(cells)) return _unclearChars;
    if (_lookalike(line)) return lookalikeReason;
    if (_ctx.fromOcr && _lowConfidence(line)) return _lowConfidenceReason;
    if (poorScan) return poorScanReason;
    return null;
  }
}

/// OCR confuses letters and digits that look alike: O/o for 0, l/I/i for 1,
/// S for 5, B for 8, Z for 2 ("5O0 mg", "l0.4", "2O26", "1-O-1", "3Od"),
/// and digits inside words ("Haemog1obin", "LAB0RAT0RY"). Such text is
/// never corrected: it is kept as read and only makes the value UNCERTAIN.
/// [digits] gives a same-length copy with the numbers repaired, used only to
/// recognise structure (a strength, a frequency, a date); values are always
/// copied from the original at the same positions.
abstract final class _Lookalike {
  static const _asDigit = {'O': '0', 'o': '0', 'I': '1', 'l': '1', 'i': '1', 'S': '5', 'B': '8', 'Z': '2'};

  /// Real medical tokens that mix letters and digits (compared upper-cased).
  /// A single capital followed by digits ("B12", "T3", "S1", "O2") is
  /// always taken as a code.
  static const _allowed = {
    'HBA1C', 'A1C', 'H1N1', 'H3N2', 'H5N1', 'G6PD', 'SPO2', 'SAO2', 'SO2', 'CO2', 'PCO2', 'PACO2', 'PO2',
    'PAO2', 'FIO2', 'HCO3', 'FT3', 'FT4', 'TT3', 'TT4', 'OMEGA3', 'COQ10', 'Q10', 'IGG4', 'IL6', 'NS1',
    'HIV1', 'HIV2', 'HSV1', 'HSV2', 'COVID19', 'CA125', 'CA199', 'CA153', 'B1B6B12', 'K2MK7', 'D3K2',
    'T2DM', 'T1DM', 'HB1AC', 'MGSO4', 'H2O',
  };

  /// Obstetric scores ("G2P1L1", "G3P2A1") are codes, not misreads.
  static final _obstetricScore = RegExp(r'^G\d+P\d+(?:L\d+)?(?:A\d+)?(?:D\d+)?$');

  static final _token = RegExp(r'[A-Za-z0-9]+(?:[.,][A-Za-z0-9]+)*');

  /// A unit glued to the number ("5OOmg", "3Od"). "d" only in lower case:
  /// "1OD" is a dose glued to a frequency, not a day count.
  static final _unitSuffix = RegExp(r'(?:mg|mcg|ml|gm|kg|iu|days?|wks?|hrs?|mm|cm)$', caseSensitive: false);
  static final _daySuffix = RegExp(r'(?<=[0-9OoIliSBZ])d$');

  static final _numberChars = RegExp(r'^[0-9OoIliSBZ.,]+$');
  static final _code = RegExp(r'^[A-Z]\d+$');
  static final _digit = RegExp(r'\d');

  /// "1-O-1": a dose pattern with a letter in one of its places.
  static final _dosePattern = RegExp(r'(?<![A-Za-z0-9])[0-9OoIl](?:\s*-\s*[0-9OoIl]){2}(?![A-Za-z0-9])');

  /// A digit between letters ("Kav1n"), a word starting with 0 ("0meprazole").
  static final _digitInWord = RegExp(r'[A-Za-z][0-9][A-Za-z]|^0[A-Za-z]{3,}');

  /// S, B and Z count only between digits ("1S0"): "1B", "2S" are more
  /// often bed or room codes than misread numbers.
  static bool _garbledNumber(String s) =>
      _numberChars.hasMatch(s) &&
      _digit.hasMatch(s) &&
      (RegExp('[OoIli]').hasMatch(s) || RegExp(r'\d[SBZ]+\d').hasMatch(s)) &&
      !_code.hasMatch(s) &&
      !_allowed.contains(s.toUpperCase());

  /// Spans (start, end) of numbers containing look-alike letters.
  static List<(int, int)> _numberSpans(String s) {
    final spans = <(int, int)>[];
    for (final m in _token.allMatches(s)) {
      final t = m[0]!;
      if (_allowed.contains(t.toUpperCase())) continue;
      final core = t.replaceFirst(_unitSuffix, '').replaceFirst(_daySuffix, '');
      if (_garbledNumber(core)) {
        spans.add((m.start, m.start + core.length));
        continue;
      }
      // "Rs.5OO", "No.1O": the parts between dots and commas.
      var at = 0;
      for (final part in core.split(RegExp('[.,]'))) {
        if (_garbledNumber(part)) spans.add((m.start + at, m.start + at + part.length));
        at += part.length + 1;
      }
    }
    for (final m in _dosePattern.allMatches(s)) {
      if (_digit.hasMatch(m[0]!) && RegExp('[OoIl]').hasMatch(m[0]!)) spans.add((m.start, m.end));
    }
    return spans;
  }

  /// A number in [s] has a look-alike letter in it.
  static bool inNumber(String s) => _numberSpans(s).isNotEmpty;

  /// A word in [s] has a digit in it ("Haemog1obin"), or an all-capitals
  /// word has a lower-case l for I ("CLINlC").
  static bool inWord(String s) {
    for (final m in RegExp('[A-Za-z0-9]+').allMatches(s)) {
      final t = m[0]!;
      if (_allowed.contains(t.toUpperCase()) || _obstetricScore.hasMatch(t)) continue;
      if (_digitInWord.hasMatch(t) || _capsWithLWord(t)) return true;
    }
    return false;
  }

  static bool _capsWithLWord(String t) =>
      RegExp(r'^[A-Zl]{3,}$').hasMatch(t) && t.contains('l') && RegExp('[A-Z]').allMatches(t).length >= 2;

  /// An all-capitals word in [s] with a lower-case l ("SRl", "CLINlC").
  static bool capsWithL(String s) => RegExp('[A-Za-z]+').allMatches(s).any((m) => _capsWithLWord(m[0]!));

  /// [s] with look-alike letters inside numbers read as digits; same length.
  static String digits(String s) {
    final spans = _numberSpans(s);
    if (spans.isEmpty) return s;
    final chars = s.split('');
    for (final (start, end) in spans) {
      for (var i = start; i < end; i++) {
        chars[i] = _asDigit[chars[i]] ?? chars[i];
      }
    }
    return chars.join();
  }

  /// "bef0re" -> "before", for comparing words only.
  static String letters(String s) => s.replaceAll('0', 'o').replaceAll('1', 'l').replaceAll('5', 's');
}

/// A hospital name printed on a line of a document (letterhead, logo,
/// footer), as written.
class PrintedHospital {
  const PrintedHospital(this.name, {required this.page, required this.lineOnPage, required this.legalName});

  final String name;

  /// 1-based page (1 when the page layout is unknown).
  final int page;

  /// 0-based line on its page (0 = top).
  final int lineOnPage;

  /// Written with a legal suffix ("Pvt. Ltd.").
  final bool legalName;
}
