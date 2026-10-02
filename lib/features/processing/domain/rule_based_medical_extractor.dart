import '../../documents/domain/document_type.dart';
import '../../documents/domain/medical_details.dart';
import 'document_classifier.dart';
import 'extracted_record.dart';
import 'medical_info_extractor.dart';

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
    final hospital = _hospital(fields, lines);
    final doctor = _doctor(fields, lines);
    final imaging = _imaging(lines, sections);
    final bill = _bill(fields, lines);

    return ExtractedRecord(
      type: classification.confident
          ? ExtractedField.found(type)
          : const ExtractedField.uncertain(DocumentType.other,
              reason: 'The document type is unclear. Please choose it.'),
      title: check.text(_title(lines, hospital)),
      date: date == null
          ? const ExtractedField.missing()
          : date.ambiguous
              ? ExtractedField.uncertain(date.value,
                  reason: 'Day and month could be swapped. Check the date.')
              : !date.labelled
                  ? ExtractedField.uncertain(date.value,
                      reason: 'This date is not labelled. Check it is the document date.')
                  : check.date(date.value, date.sourceLine),
      doctor: doctor == null
          ? const ExtractedField.missing()
          : !doctor.labelled
              ? ExtractedField.uncertain(doctor.name,
                  reason: 'Not labelled as the treating doctor; it may be the person who signed.')
              : check.name(doctor.name),
      hospital: check.name(hospital),
      patientName: check.name(_patient(fields)),
      department: check.text(_department(fields)),
      diagnosis: check.text(_firstSection(sections, _diagnosisHeadings) ?? fields['diagnosis']),
      notes: check.text(_joinSections(sections, _noteHeadings)),
      followUpDate: _followUp(fields, check),
      followUpInstructions: check.text(_firstSection(sections, _followUpHeadings)),
      testsOrdered: check.text(_firstSection(sections, _testsOrderedHeadings)),
      labResults: [
        for (final (result, line) in _labResults(lines))
          ExtractedItem(result, uncertainReason: check.lineReason(line)),
      ],
      medicines: [
        for (final (med, line) in _medicines(lines, sections))
          ExtractedItem(med, uncertainReason: check.lineReason(line)),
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
    );
  }

  static ExtractedField<DateTime> _followUp(Map<String, String> fields, _Checker check) {
    for (final l in _followUpLabels) {
      final v = fields[l.toLowerCase()];
      final d = v == null ? null : parseFirstDate(v);
      if (d == null) continue;
      if (d.$2) {
        return ExtractedField.uncertain(d.$1,
            reason: 'Day and month could be swapped. Check the date.');
      }
      return check.date(d.$1, v!);
    }
    return const ExtractedField.missing();
  }

  // ------------------------------------------------------------- certainty

  // (Helpers below return raw values; [_Checker] turns them into fields.)

  // ---------------------------------------------------------------- cleaning

  static List<String> _clean(String text) => text
      .split(RegExp(r'\r?\n'))
      .map((l) => l.replaceAll(RegExp(r'[ \t ]+'), ' ').trim())
      .where((l) => l.isNotEmpty && !RegExp(r'^page \d+( of \d+)?$', caseSensitive: false).hasMatch(l))
      .toList();

  // ---------------------------------------------------------- labelled fields

  /// Labels that may start a line ("Doctor: Dr. X" or "Doctor Dr. X").
  static const _lineStartLabels = [
    'Patient Name', 'Patient ID', 'Patient', 'Name', 'Age / Sex', 'Age/Sex', 'Age',
    'Sex', 'Gender', 'Blood group', 'Referred by', 'Ref. by', 'Ref by', 'Sample ID',
    'Sample collected', 'Collected on', 'Collected', 'Reported on', 'Reported',
    'Report date', 'Treating doctor', 'Doctor', 'Consultant', 'Physician',
    'Visit date', 'Study date', 'Bill date', 'Invoice date', 'Date of admission',
    'Date of discharge', 'Appointment date', 'Date', 'Bill number', 'Bill No',
    'Invoice number', 'Invoice No', 'Receipt No', 'IP number', 'IP No', 'UHID', 'MRN',
    'Ward / Bed', 'Admitted', 'Discharged', 'Department', 'Dept', 'Hospital', 'Clinic',
    'Payer', 'Accession', 'Modality', 'Booking ref', 'Booked on', 'Time', 'Purpose',
    'Location', 'Next visit', 'Follow-up date', 'Follow up date', 'Follow-up on',
    'Review on', 'Review date', 'Next review', 'Diagnosis',
  ];

  /// Words that are also common headings ("Hospital course", "Diagnosis"):
  /// only treated as a label when followed by a colon.
  static const _colonOnlyLabels = {'Hospital', 'Clinic', 'Name', 'Diagnosis'};

  /// Labels that also start a second column on the same line
  /// ("Referred by Dr. X Sample ID 123"). Matched case-sensitively.
  static const _midLineLabels = [
    'Patient ID', 'Sample ID', 'Blood group', 'Reported', 'Report date', 'Date',
    'Bill date', 'Invoice date', 'Discharged', 'Department', 'Payer', 'Modality',
    'Study date', 'Booked on', 'Ward / Bed', 'Age / Sex', 'Time',
  ];

  /// Lower-cased label -> value, first occurrence wins.
  static Map<String, String> _labelledFields(List<String> lines) {
    final fields = <String, String>{};
    void put(String label, String value) {
      final v = value.replaceFirst(RegExp(r'^[:\-–]\s*'), '').trim();
      if (v.isNotEmpty) fields.putIfAbsent(label.toLowerCase(), () => v);
    }

    for (final line in lines) {
      String? start;
      for (final label in _lineStartLabels) {
        final re = _colonOnlyLabels.contains(label)
            ? RegExp('^${RegExp.escape(label)}(?=\\s*:)', caseSensitive: false)
            : RegExp('^${RegExp.escape(label)}(?=\\s*[:\\-–]|\\s)', caseSensitive: false);
        if (re.hasMatch(line)) {
          start = label;
          break;
        }
      }
      if (start == null) continue;
      final rest = line.substring(start.length).replaceFirst(RegExp(r'^\s*[:\-–]?\s*'), '');

      // Last mid-line label splits the line into two columns.
      int split = -1;
      String? second;
      for (final label in _midLineLabels) {
        for (final m in RegExp('(?<=\\s)${RegExp.escape(label)}(?=\\s*:|\\s)').allMatches(rest)) {
          if (m.start > split) {
            split = m.start;
            second = label;
          }
        }
      }
      if (second != null && split > 0) {
        put(start, rest.substring(0, split));
        put(second, rest.substring(split + second.length));
      } else {
        // "Department of Internal Medicine" is a heading, not a field value.
        if (start == 'Department' && rest.toLowerCase().startsWith('of ')) continue;
        put(start, rest);
      }
    }
    return fields;
  }

  static String? _firstField(Map<String, String> fields, List<String> labels) {
    for (final l in labels) {
      final v = fields[l.toLowerCase()];
      if (v != null) return v;
    }
    return null;
  }

  // ------------------------------------------------------------------ people

  static String? _patient(Map<String, String> fields) {
    final v = _firstField(fields, ['Patient Name', 'Patient', 'Name']);
    if (v == null) return null;
    // "Test Patient 45 Y / M" -> drop the age/sex suffix.
    final cleaned = v.replaceFirst(
        RegExp(r'\s+\d{1,3}\s*(Y|Yrs?|Years?)\b.*$', caseSensitive: false), '');
    return cleaned.trim().isEmpty ? null : cleaned.trim();
  }

  static final _drName = RegExp(r"\bDr\.?\s+[A-Z][A-Za-z'\-]+(?:\s+[A-Z][A-Za-z'\-\.]*){0,3}");

  static ({String name, bool labelled})? _doctor(Map<String, String> fields, List<String> lines) {
    const labels = ['Doctor', 'Treating doctor', 'Consultant', 'Physician', 'Referred by', 'Ref. by', 'Ref by'];
    for (final label in labels) {
      final labelled = fields[label.toLowerCase()];
      if (labelled == null) continue;
      final name = labelled.split(RegExp(r',|\(|\s-\s')).first.trim();
      // "Consultant Pathologist" is a role line, not a name.
      final looksLikeName = RegExp(r'^Dr\.?\s').hasMatch(name) ||
          RegExp(r"^[A-Z][A-Za-z.'\-?]+(\s+[A-Z][A-Za-z.'\-?]+)+$").hasMatch(name);
      if (looksLikeName) return (name: name, labelled: true);
    }
    // Unlabelled "Dr. X" (often the signature): offered as uncertain only.
    for (final line in lines) {
      final m = _drName.firstMatch(line);
      if (m != null) return (name: m.group(0)!.split(',').first.trim(), labelled: false);
    }
    return null;
  }

  static String? _department(Map<String, String> fields) =>
      _firstField(fields, ['Department', 'Dept']);

  static final _orgWord = RegExp(
      r'\b(Hospitals?|Clinic|Diagnostics?|Laborator(?:y|ies)|Labs?|Centre|Center|Medical|'
      r'Imaging|Healthcare|Health Care|Nursing Home|Polyclinic|Medicare|Infirmary|Institute)\b',
      caseSensitive: false);
  static final _notOrgLine = RegExp(
      r'\b(Report|Summary|Bill|Invoice|Prescription|Department|Desk|accredited|'
      r'Confirmation|synthetic|Reg\.)\b',
      caseSensitive: false);

  static String? _hospital(Map<String, String> fields, List<String> lines) {
    final labelled = _firstField(fields, ['Hospital', 'Clinic']);
    if (labelled != null) return labelled;
    for (final line in lines.take(10)) {
      if (line.length <= 60 &&
          !RegExp(r'^\d').hasMatch(line) &&
          _orgWord.hasMatch(line) &&
          !_notOrgLine.hasMatch(line)) {
        return line;
      }
    }
    return null;
  }

  // ------------------------------------------------------------------- title

  static final _titleWord = RegExp(
      r'\b(Report|Summary|Prescription|Invoice|Bill|Receipt|Confirmation|Certificate|'
      r'Consultation|Note|Test|Panel|Scan)\b',
      caseSensitive: false);

  static String? _title(List<String> lines, String? hospital) {
    for (final line in lines.take(12)) {
      if (line == hospital || line.length > 70) continue;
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

  // ------------------------------------------------------------------- dates

  static const _months = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };
  static const _monthRe =
      r'(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*\.?';

  static final _datePatterns = <(RegExp, (DateTime, bool)? Function(RegExpMatch))>[
    // 15 Sep 2026, 15-September-2026
    (
      RegExp('\\b(\\d{1,2})(?:st|nd|rd|th)?[\\s\\-\\.]+$_monthRe[\\s,\\-\\.]+(\\d{4})\\b', caseSensitive: false),
      (m) => _date(int.parse(m[3]!), _month(m[2]!), int.parse(m[1]!)),
    ),
    // September 15, 2026
    (
      RegExp('\\b$_monthRe\\s+(\\d{1,2})(?:st|nd|rd|th)?,?\\s+(\\d{4})\\b', caseSensitive: false),
      (m) => _date(int.parse(m[3]!), _month(m[1]!), int.parse(m[2]!)),
    ),
    // 2026-09-15
    (
      RegExp(r'\b(\d{4})-(\d{1,2})-(\d{1,2})\b'),
      (m) => _date(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!)),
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
  static (DateTime, bool)? parseFirstDate(String s) {
    (int, (DateTime, bool))? best;
    for (final (re, build) in _datePatterns) {
      for (final m in re.allMatches(s)) {
        final d = build(m);
        if (d != null && (best == null || m.start < best.$1)) best = (m.start, d);
      }
    }
    return best?.$2;
  }

  static const _dateLabelsByType = {
    DocumentType.labReport: ['Collected', 'Collected on', 'Sample collected', 'Reported', 'Reported on', 'Report date', 'Date'],
    DocumentType.scan: ['Study date', 'Date', 'Reported', 'Report date'],
    DocumentType.invoice: ['Bill date', 'Invoice date', 'Date'],
    DocumentType.dischargeSummary: ['Discharged', 'Date of discharge', 'Date'],
    DocumentType.appointment: ['Appointment date', 'Date'],
  };
  static const _defaultDateLabels = [
    'Date', 'Visit date', 'Report date', 'Reported', 'Collected', 'Study date', 'Bill date',
  ];

  static ({DateTime value, bool ambiguous, bool labelled, String sourceLine})? _documentDate(
      Map<String, String> fields, List<String> lines, DocumentType type) {
    for (final label in _dateLabelsByType[type] ?? _defaultDateLabels) {
      final v = fields[label.toLowerCase()];
      final d = v == null ? null : parseFirstDate(v);
      if (d != null) return (value: d.$1, ambiguous: d.$2, labelled: true, sourceLine: v!);
    }
    // No labelled date: offer a date only if it is the only one in the
    // document, and only as "uncertain".
    final found = <DateTime>{};
    ({DateTime value, bool ambiguous, bool labelled, String sourceLine})? only;
    for (final line in lines) {
      for (final (re, build) in _datePatterns) {
        for (final m in re.allMatches(line)) {
          final d = build(m);
          if (d != null && found.add(d.$1)) {
            only = (value: d.$1, ambiguous: d.$2, labelled: false, sourceLine: line);
          }
        }
      }
    }
    return found.length == 1 ? only : null;
  }

  static const _followUpLabels = [
    'Next visit', 'Follow-up date', 'Follow up date', 'Follow-up on', 'Review on',
    'Review date', 'Next review',
  ];

  // ---------------------------------------------------------------- sections

  static const _diagnosisHeadings = ['final diagnosis', 'provisional diagnosis', 'diagnosis', 'diagnoses'];
  static const _noteHeadings = [
    'interpretation', 'advice', 'advise', 'notes', 'remarks', 'comments', 'instructions', 'please bring',
  ];
  static const _followUpHeadings = ['follow-up', 'follow up', 'followup'];
  static const _testsOrderedHeadings = [
    'tests advised', 'investigations advised', 'tests ordered', 'tests recommended',
  ];
  static const _findingHeadings = ['findings', 'observations'];
  static const _impressionHeadings = ['impression', 'conclusion', 'opinion'];
  static const _medicineHeadings = [
    'medicines', 'medications', 'rx', 'medicines on discharge', 'discharge medications',
    'treatment', 'medicines prescribed',
  ];

  static const _allHeadings = {
    ..._diagnosisHeadings, ..._noteHeadings, ..._followUpHeadings, ..._testsOrderedHeadings,
    ..._findingHeadings, ..._impressionHeadings, ..._medicineHeadings,
    'clinical history', 'history', 'presenting complaints', 'chief complaints',
    'chief complaint', 'complaints', 'hospital course', 'course in hospital',
    'examination on admission', 'examination', 'on examination', 'key investigations',
    'investigations', 'results', 'test results',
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
      } else if (RegExp(r'^(Dr\.?\s|Reg\.? No)', caseSensitive: false).hasMatch(line) &&
          current != null &&
          current.isNotEmpty) {
        current = null; // signature block ends the section
      } else if (_lineStartLabels.any((l) => RegExp('^${RegExp.escape(l)}\\s*:', caseSensitive: false).hasMatch(line))) {
        current = null; // a labelled field is not section prose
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

  static final _labRow = RegExp(
    r"^(?<name>[A-Za-z][A-Za-z0-9 ()/.,%+\-']*?[A-Za-z0-9).])\s+"
    r'(?<value>[<>]?\s?\d[\d,]*(?:\.\d+)?)'
    r'(?:\s+(?<flag>H|L|HIGH|LOW|High|Low|\*))?'
    r'(?:\s+(?<unit>(?![<>(\[≤≥])[^\s\d][^\s]*))?'
    r'(?:\s+(?<range>[(\[]?\s*(?:[<>≤≥]=?\s*\d[\d,.]*|\d[\d,.]*\s*(?:-|–|to)\s*\d[\d,.]*).*))?$',
  );

  static final _notATest = RegExp(
    r'^(age|sex|page|patient|sample|collected|reported|reg|date|time|ward|bed|ip|uhid|'
    r'phone|tel|mobile|pin|booking|bill|invoice|room|consultation|nursing|paid|'
    r'balance|amount|qty|pulse|blood pressure|temperature|spo2|weight|height|bmi)\b',
    caseSensitive: false,
  );

  /// Each result with the line it was read from.
  static List<(LabResult, String)> _labResults(List<String> lines) {
    final results = <(LabResult, String)>[];
    for (final line in lines) {
      final m = _labRow.firstMatch(line);
      if (m == null) continue;
      final name = m.namedGroup('name')!.trim();
      final unit = m.namedGroup('unit');
      final range = m.namedGroup('range')?.trim();
      if (unit == null && range == null) continue;
      if (_notATest.hasMatch(name)) continue;
      if (unit != null && _months.containsKey(unit.toLowerCase().padRight(3).substring(0, 3))) continue;
      results.add((
        LabResult(
          testName: name,
          value: m.namedGroup('value')!.replaceAll(' ', ''),
          unit: unit,
          referenceRange: range?.replaceAll(RegExp(r'^[(\[]\s*|\s*[)\]]$'), ''),
          flag: m.namedGroup('flag'),
        ),
        line,
      ));
    }
    return results;
  }

  // --------------------------------------------------------------- medicines

  static final _strengthOrForm = RegExp(
    r'\d+(?:[.,]\d+)?\s*(mg|mcg|µg|g|ml|IU|%)\b|\b(tablet|tab|capsule|cap|syrup|injection|inj|'
    r'drops|ointment|cream|sachet|inhaler|suspension|gel)s?\b',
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
    r'(?:\b(?:x|for)\s*)?\b\d+\s*(?:days?|weeks?|months?)\b|\bcontinue\b|\bongoing\b|\blong[- ]term\b',
    caseSensitive: false,
  );
  static final _dosage = RegExp(
    r'\b\d+(?:\.\d+)?\s*(?:tablets?|tabs?|capsules?|caps?|sachets?|puffs?|drops?|ml|teaspoons?|tsp)\b',
    caseSensitive: false,
  );
  static final _instructions = RegExp(
    r'\b(?:after|before|with)\s+(?:meals?|food|lunch|dinner|breakfast)\b|\bempty stomach\b|'
    r'\bin \d+\s*(?:L|litre|liter|ml) (?:of )?water\b',
    caseSensitive: false,
  );

  /// Each medicine with the line(s) it was read from.
  static List<(Medicine, String)> _medicines(List<String> lines, Map<String, List<String>> sections) {
    var candidates = <String>[
      for (final h in _medicineHeadings) ...?sections[h],
    ];
    if (candidates.isEmpty) {
      candidates = lines
          .where((l) => RegExp(r'^\d+[.)]?\s+[A-Za-z]').hasMatch(l) && _strengthOrForm.hasMatch(l))
          .toList();
    }

    final meds = <(Medicine, String)>[];
    for (var i = 0; i < candidates.length; i++) {
      var line = candidates[i];
      var source = line;
      final lower = line.toLowerCase();
      // Table header row.
      if (RegExp(r'\b(medicine|drug)\b').hasMatch(lower) &&
          RegExp(r'\b(dose|dosage|frequency|duration|instructions)\b').hasMatch(lower)) {
        continue;
      }
      if (_isDoseLine(line)) continue; // consumed by the medicine line above
      line = line.replaceFirst(RegExp(r'^[#\d]+[.)]?\s+(?=[A-Za-z])'), '');

      var med = _parseMedicine(line);
      if (med == null) continue;
      // "1. Azithromycin 500 mg" followed by "1 tablet once daily x 3 days".
      if (med.dosage == null && med.frequency == null && med.duration == null &&
          i + 1 < candidates.length && _isDoseLine(candidates[i + 1])) {
        final nextMed = _parseMedicine('Medicine ${candidates[i + 1]}');
        if (nextMed != null) {
          med = Medicine(
            name: med.name,
            dosage: nextMed.dosage,
            frequency: nextMed.frequency,
            duration: nextMed.duration,
            instructions: nextMed.instructions,
          );
          source = '$source\n${candidates[i + 1]}';
          i++;
        }
      }
      if (med.dosage == null && med.frequency == null && med.duration == null &&
          !_strengthOrForm.hasMatch(med.name)) {
        continue; // prose, not a medicine
      }
      meds.add((med, source));
    }
    return meds;
  }

  /// "1 tablet once daily x 3 days": dose details with no medicine name.
  static bool _isDoseLine(String line) {
    final m = _dosage.firstMatch(line) ?? _frequency.firstMatch(line);
    return m != null && m.start == 0;
  }

  static Medicine? _parseMedicine(String line) {
    final dosage = _dosage.firstMatch(line);
    final freqs = _frequency.allMatches(line).toList();
    final durations = _duration.allMatches(line).toList();
    final instr = _instructions.allMatches(line).map((m) => m[0]!).toList();

    final starts = [?dosage?.start, if (freqs.isNotEmpty) freqs.first.start, if (durations.isNotEmpty) durations.last.start];
    final cut = starts.isEmpty ? line.length : starts.reduce((a, b) => a < b ? a : b);
    final name = line.substring(0, cut).replaceAll(RegExp(r'[\s,;:\-]+$'), '').trim();
    if (!RegExp(r'[A-Za-z]{3}').hasMatch(name)) return null;

    return Medicine(
      name: name,
      dosage: dosage?[0],
      frequency: freqs.isEmpty ? null : freqs.map((m) => m[0]!.trim()).join(', '),
      duration: durations.isEmpty ? null : durations.last[0]!.trim(),
      instructions: instr.isEmpty ? null : instr.join(', '),
    );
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

/// Decides FOUND vs UNCERTAIN for values that were read from the text.
class _Checker {
  _Checker(this._ctx, String rawText)
      : poorScan = _ctx.fromOcr &&
            _ctx.ocrQuality < RuleBasedMedicalExtractor._poorQuality &&
            rawText.trim().isNotEmpty;

  final ExtractionContext _ctx;

  /// The whole OCR result looks unreliable: nothing from it is "found".
  final bool poorScan;

  static const poorScanReason = 'The scan is hard to read. Check this against the original.';
  static const _unclearChars = 'Some characters were unclear. Check this against the original.';
  static const _lowConfidenceReason = 'The text recognition was not confident here.';

  /// Characters that ordinary printed values do not contain; OCR produces
  /// them when it cannot read a character ("Dr. Aru?").
  static final _garbled = RegExp(r'[?¿|\{}\[\]~^_@#$¥§¶�]');

  /// Digits inside a person or organisation name ("Ar0n", "Apo11o").
  static final _digitInName = RegExp(r'[A-Za-z]\d|\d[A-Za-z]');

  bool _lowConfidence(String text) => _ctx.lowConfidenceLines.any((l) =>
      l.isNotEmpty && (l.contains(text) || text.contains(l)));

  String? _reasonFor(String value, {required bool isName}) {
    if (_garbled.hasMatch(value) || (isName && _digitInName.hasMatch(value))) {
      return _unclearChars;
    }
    if (_ctx.fromOcr && _lowConfidence(value)) return _lowConfidenceReason;
    if (poorScan) return poorScanReason;
    return null;
  }

  ExtractedField<String> text(String? value) => _field(value, isName: false);

  /// People and organisations: also suspicious when digits appear inside.
  ExtractedField<String> name(String? value) => _field(value, isName: true);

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
    if (_garbled.hasMatch(line)) return _unclearChars;
    if (_ctx.fromOcr && _lowConfidence(line)) return _lowConfidenceReason;
    if (poorScan) return poorScanReason;
    return null;
  }
}
