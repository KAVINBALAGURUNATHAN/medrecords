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
          : doctor.ambiguous
              ? ExtractedField.uncertain(doctor.name,
                  reason: 'Several doctors are named in this document. Check which one this is.')
              : check.name(doctor.name),
      doctorRole: doctor?.role,
      doctorSourceLabel: doctor?.sourceLabel,
      hospital: check.name(hospital),
      patientName: check.name(_patient(fields)),
      patientAge: check.text(_ageSex(fields).age),
      patientSex: check.text(_ageSex(fields).sex),
      patientIdNumber: check.text(_firstField(fields, ['UHID/MR No', 'UHID / MR No', 'UHID', 'MR No', 'MR Number', 'MRN'])),
      visitId: check.text(_firstField(fields, ['Visit ID', 'Visit No'])),
      facilityLocation: check.text(_firstField(fields, ['Center location', 'Centre location', 'Branch', 'Location'])),
      reportDate: _reportDate(fields, check),
      department: check.text(_department(fields, lines)),
      diagnosis: _diagnosisField(lines, sections, fields, check),
      notes: check.text(_joinSections(sections, _noteHeadings)),
      followUpDate: _followUp(fields, lines, sections, check),
      followUpInstructions:
          check.text(_firstSection(sections, _followUpHeadings) ?? _followUpInterval(lines)),
      testsOrdered: check.text(_firstSection(sections, _testsOrderedHeadings)),
      labResults: [
        for (final (result, line, reason) in _labResults(lines))
          ExtractedItem(result, uncertainReason: reason ?? check.lineReason(line)),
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

  static ExtractedField<DateTime> _followUp(
      Map<String, String> fields, List<String> lines, Map<String, List<String>> sections, _Checker check) {
    // Labelled first ("Next visit: 15/12/2026"), then a date written in the
    // follow-up section or a "Review ..." line ("Review in OPD on 28/09/2026").
    final sources = [
      for (final l in _followUpLabels) ?fields[l.toLowerCase()],
      for (final h in _followUpHeadings) ...?sections[h],
      ...lines.where(_followUpLine.hasMatch),
    ];
    for (final v in sources) {
      final d = parseFirstDate(v);
      if (d == null) continue;
      if (d.$2) {
        return ExtractedField.uncertain(d.$1,
            reason: 'Day and month could be swapped. Check the date.');
      }
      return check.date(d.$1, v);
    }
    return const ExtractedField.missing();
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
        reason: 'Taken from the impression, not a labelled diagnosis. Check it.');
  }

  // ------------------------------------------------------------- certainty

  // (Helpers below return raw values; [_Checker] turns them into fields.)

  // ---------------------------------------------------------------- cleaning

  static List<String> _clean(String text) => text
      .split(RegExp(r'\r?\n'))
      .map((l) => l.replaceAll(RegExp(r'[ \t ]+'), ' ').trim().replaceFirst(_bilingualPrefix, ''))
      .where((l) => l.isNotEmpty && !RegExp(r'^page \d+( of \d+)?$', caseSensitive: false).hasMatch(l))
      .toList();

  /// "நோயாளி / Patient : X": a non-Latin label followed by its English
  /// translation. The English half is kept so the label is recognised.
  static final _bilingualPrefix = RegExp(r'^[^\x00-\x7F][^A-Za-z/]*/\s*(?=[A-Za-z])');

  // ---------------------------------------------------------- labelled fields

  /// Labels that may start a line ("Doctor: Dr. X" or "Doctor Dr. X").
  static const _lineStartLabels = [
    'Patient Name', 'Patient ID', 'Patient', 'Pt. Name', 'Pt Name', 'Pt', 'Child Name', 'Child',
    'Name', 'பெயர்', 'Age / Gender', 'Age/Gender', 'Age / Sex', 'Age/Sex', 'Age',
    'Sex', 'Gender', 'Blood group', 'Referred by', 'Ref. by', 'Ref by', 'Sample ID',
    'Sample collected', 'Collected on', 'Collected', 'Reported on', 'Reported',
    'Report date', 'Treating doctor', 'Attending doctor', 'Referring doctor', 'Ref Doctor', 'Ref. Doctor', 'Doctor',
    'Consultant', 'Physician',
    'Visit date', 'Study date', 'Bill date', 'Invoice date', 'Date of admission',
    'Date of discharge', 'Appointment date', 'Date', 'Bill number', 'Bill No',
    'Invoice number', 'Invoice No', 'Receipt No', 'IP number', 'IP No', 'UHID/MR No', 'UHID / MR No', 'UHID',
    'MR No', 'MR Number', 'MRN', 'Visit ID', 'Visit No', 'Center location', 'Centre location', 'Branch',
    'Ward / Bed', 'Admitted', 'Discharged', 'Department', 'Dept', 'Hospital', 'Clinic',
    'Payer', 'Accession', 'Modality', 'Booking ref', 'Booked on', 'Time', 'Purpose',
    'Location', 'Next visit', 'Follow-up date', 'Follow up date', 'Follow-up on',
    'Review on', 'Review date', 'Next review', 'Diagnosis',
  ];

  /// Words that are also common headings ("Hospital course", "Diagnosis"):
  /// only treated as a label when followed by a colon.
  /// "Pt"/"Child" (short) and "பெயர்" (Tamil "name") are colon-only too.
  static const _colonOnlyLabels = {'Hospital', 'Clinic', 'Name', 'Diagnosis', 'Pt', 'Child', 'பெயர்'};

  /// Labels that also start another column on the same line
  /// ("Referred by Dr. X Sample ID 123"). Matched case-sensitively.
  static const _midLineLabels = [
    'Patient ID', 'Sample ID', 'Blood group', 'Reported', 'Report date', 'Date',
    'Bill date', 'Invoice date', 'Discharged', 'Department', 'Payer', 'Modality',
    'Study date', 'Booked on', 'Ward / Bed', 'Age / Gender', 'Age/Gender', 'Age / Sex', 'Time', 'Age/Sex', 'Age',
    'Sex', 'Gender', 'Visit date', 'Visit ID', 'IP No', 'UHID/MR No', 'UHID', 'MR No', 'MRN', 'Collected on', 'Collected', 'Ref. by',
    'Ref. By', 'Ref by', 'Ref By', 'Referred by', 'Ref Doctor', 'Ref. Doctor', 'Referring Doctor', 'Referring doctor',
    'Lab No', 'Ward', 'Date of admission',
    'Date of discharge',
  ];

  /// Lower-cased label -> value, first occurrence wins.
  static Map<String, String> _labelledFields(List<String> lines) {
    final fields = <String, String>{};
    void put(String label, String value) {
      final v = value.trim().replaceFirst(RegExp(r'^[:\-–]\s*'), '').trim();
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

      // Mid-line labels split the line into columns
      // ("Patient: X IP No: Y Age/Sex: Z"). Longest label wins at a position.
      final splits = <(int, String)>[];
      for (final label in _midLineLabels) {
        for (final m in RegExp('(?<=\\s)${RegExp.escape(label)}(?=\\s*:|\\s)').allMatches(rest)) {
          splits.add((m.start, label));
        }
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
    final d = v == null ? null : parseFirstDate(v);
    if (d == null) return const ExtractedField.missing();
    if (d.$2) return ExtractedField.uncertain(d.$1, reason: 'Day and month could be swapped. Check the date.');
    return check.date(d.$1, v!);
  }

  static String? _patient(Map<String, String> fields) {
    final v = _firstField(
        fields, ['Patient Name', 'Pt. Name', 'Pt Name', 'Patient', 'Pt', 'Name', 'பெயர்', 'Child Name', 'Child']);
    if (v == null) return null;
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
    return cleaned.isEmpty ? null : cleaned;
  }

  /// Where a patient-name value stops: a token starting with a digit (age,
  /// date, ID), a sex marker ("F / 52", "M/34"), or another field label.
  static final _afterPatientName = RegExp(
    r'\s+(?:\d|(?:M|F)\s*/|(?:Male|Female)\b|(?:Age|Sex|Gender|IP|OP|UHID|MRN|Reg|Date|DOB|'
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
        if (looksLikeName) name = candidate;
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
      if (m != null) return m[1];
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
  static String _ocrLetters(String s) => s.replaceAll('0', 'o').replaceAll('1', 'i');
  static final _notOrgLine = RegExp(
      r'\b(Report|Summary|Bill|Invoice|Prescription|Department|Desk|accredited|'
      r'Confirmation|synthetic|Reg\.)\b',
      caseSensitive: false);

  static String? _hospital(Map<String, String> fields, List<String> lines) {
    final labelled = _firstField(fields, ['Hospital', 'Clinic']);
    if (labelled != null) return labelled;
    for (final line in lines.take(10)) {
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

  static final _performedAt = RegExp(r'\b(?:[Pp]erformed|[Pp]rocessed|[Tt]ested)\s+at\s+([A-Z][^,;|]*?)\s*(?:[,;|]|$)');
  static final _companyWord = RegExp(r'\b(?:Ltd|Limited|Pvt|Private|LLP|LLC|Inc)\b\.?', caseSensitive: false);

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
    // 15 Sep 2026, 15-September-2026, 14/Mar/2026, 14-MAR-2026
    (
      RegExp('\\b(\\d{1,2})(?:st|nd|rd|th)?[\\s\\-\\./]+$_monthRe[\\s,\\-\\./]+(\\d{4})\\b', caseSensitive: false),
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
    if (found.isEmpty) {
      // OCR that spaces out digits ("2 7 / 0 8 / 2026"): read only when it
      // is the single date-like text, and never as certain.
      final spaced = [
        for (final line in lines)
          for (final m in _spacedDate.allMatches(line)) (m, line),
      ];
      if (spaced.length == 1) {
        final (m, line) = spaced.single;
        final day = int.parse('${m[1]}${m[2] ?? ''}'), month = int.parse('${m[3]}${m[4] ?? ''}');
        final d = _date(int.parse(m[5]!), month, day);
        if (d != null) {
          return (value: d.$1, ambiguous: day <= 12 && day != month, labelled: false, sourceLine: line);
        }
      }
    }
    return found.length == 1 ? only : null;
  }

  static final _spacedDate = RegExp(r'\b(\d)\s?(\d)?\s*/\s*(\d)\s?(\d)?\s*/\s*(\d{4})\b');

  static const _followUpLabels = [
    'Next visit', 'Follow-up date', 'Follow up date', 'Follow-up on', 'Review on',
    'Review date', 'Next review',
  ];

  // ---------------------------------------------------------------- sections

  static const _diagnosisHeadings = ['final diagnosis', 'provisional diagnosis', 'diagnosis', 'diagnoses', 'dx'];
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
  static const _labValue = r'[<>]?\s?\d[\d,]*(?:\s?\.\s?\d+)?';
  static const _labFlag = r'(?:\s+(?<flag>H|L|HIGH|LOW|High|Low|\*))?';
  static const _labUnit = r'(?![<>(\[≤≥])[^\s\d][^\s]*';
  static const _labRange = r'[(\[]?\s*(?:[<>≤≥]=?\s*\d[\d,.]*|\d[\d,.]*\s*(?:-|–|to)\s*\d[\d,.]*)';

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

  /// "Urine Sugar Nil": a written result, accepted only for specimen tests
  /// so "Allergies: Nil" is not a lab result.
  static final _labRowQualitative = RegExp(
    r'^(?<name>[A-Za-z][A-Za-z ()/.\-]*?\b(?:urine|stool|sugar|albumin|ketones?|bile|protein|'
    r'hbsag|hiv|vdrl|widal|ns1|malaria|crp|pregnancy|occult blood)\b[A-Za-z ()/.\-]*?)\s*:?\s+'
    r'(?<value>Nil|Absent|Present|Negative|Positive|Trace|Reactive|Non[- ]reactive|Not detected|Detected)\.?$',
    caseSensitive: false,
  );

  static final _notATest = RegExp(
    r'^(age|sex|page|patient|sample|collected|collect|reported|reg|date|time|ward|bed|ip|uhid|'
    r'phone|tel|mobile|pin|booking|bill|invoice|room|consultation|nursing|paid|'
    r'balance|amount|qty|pulse|blood pressure|temperature|spo2|weight|height|bmi|bp|pr|rr|'
    r'temp|wt|ht|token|review|follow|next|visit|tab|tabs|tablet|cap|caps|capsule|syp|syr|'
    r'syrup|inj|injection)\b',
    caseSensitive: false,
  );

  /// Units that are times or durations ("after 5 PM", "Review after 1 week").
  static final _notALabUnit = RegExp(
    r'^(am|pm|days?|d|weeks?|wks?|months?|mths?|years?|yrs?|hours?|hrs?|mins?|minutes?|times?)\.?$',
    caseSensitive: false,
  );

  static const _gapInNumberReason = 'The number has a gap in it. Check the value against the original.';
  static const _columnsReason =
      'Rebuilt from separate columns of names and values. Check each value belongs to its test.';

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
  static final _labNotesHeading = RegExp(r'^(?:comments?|references?)\s*:', caseSensitive: false);

  /// A line that is the start of a test name wrapped over two lines
  /// (".eGFR - ESTIMATED GLOMERULAR" / "FILTRATION RATE").
  static final _labNamePart = RegExp(r"^\.?[A-Za-z][A-Za-z ()/.,%+\-'&]*$");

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
    for (final raw in lines) {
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

      final m = switch (columns) {
            _LabColumns.rangeFirst => _labRowRangeFirst.firstMatch(line),
            _LabColumns.valueFirst => _labRowValueFirst.firstMatch(line),
            _LabColumns.standard => methodColumn ? _labRowWithMethod.firstMatch(line) : null,
          } ??
          _labRow.firstMatch(line);
      if (m == null) {
        final q = _labRowQualitative.firstMatch(line);
        if (q != null && !_notATest.hasMatch(q.namedGroup('name')!)) {
          nameParts.clear();
          results.add((
            LabResult(testName: q.namedGroup('name')!.trim(), value: q.namedGroup('value')),
            source,
            null,
          ));
        }
        continue;
      }
      final name = m.namedGroup('name')!.trim();
      var unit = m.namedGroup('unit');
      final range = m.namedGroup('range')?.trim();
      var methodText = m.groupNames.contains('method') ? m.namedGroup('method')?.trim() : null;
      // "BUN / CREATININE RATIO 13.89 Calculated": with no range, a plain
      // word after the value is the method, not a unit.
      if (methodColumn && range == null && unit != null && !RegExp(r'[^A-Za-z]').hasMatch(unit)) {
        methodText = [unit, ?methodText].join(' ');
        unit = null;
      }
      final method = methodText != null && methodText.isNotEmpty;
      if (unit == null && range == null && !method) continue;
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
      results.add((
        LabResult(
          testName: name,
          // As written; only the space after "<"/">" is dropped.
          value: gap ? value : value.replaceAll(' ', ''),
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
    r'\b(?:after|before|with)\s+(?:meals?|food|lunch|dinner|breakfast)\b|\bempty stomach\b|'
    r'\bin \d+\s*(?:L|litre|liter|ml) (?:of )?water\b|'
    // "SOS for vomiting", "(if temp > 100 F)": the condition for an SOS dose.
    r'\bfor\s+(?:fever|temp|temperature|pain|vomiting|nausea|cough|cold|headache|acidity|'
    r'loose stools?|itching|sleep|wheez\w*|breathlessness)\b[^,;()]*|\bif\s+(?:temp|temperature)\b[^,;()]*',
    caseSensitive: false,
  );

  /// "உணவுக்குப் பின் (after food)": an instruction in another script with
  /// its English gloss in brackets, on the line below the medicine.
  static final _glossLine = RegExp(r'^[^A-Za-z(]*[^\x00-\x7F][^A-Za-z(]*\(([A-Za-z][^)]*)\)\s*$');

  /// Each medicine with the line(s) it was read from.
  static List<(Medicine, String)> _medicines(List<String> lines, Map<String, List<String>> sections) {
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
        if (!numbered && !form) continue;
        candidates.add(l);
        while (i + 1 < lines.length && _isContinuation(lines[i + 1])) {
          candidates.add(lines[++i]);
        }
      }
    }

    final meds = <(Medicine, String)>[];
    var daysColumn = false;
    for (var i = 0; i < candidates.length; i++) {
      var line = candidates[i];
      final lower = line.toLowerCase();
      // Table header row.
      if (RegExp(r'\b(medicine|drug)\b').hasMatch(lower) &&
          RegExp(r'\b(dose|dosage|frequency|freq|duration|instructions)\b').hasMatch(lower)) {
        daysColumn = RegExp(r'\bdays\b').hasMatch(lower);
        continue;
      }
      if (_notMedicineLine.hasMatch(line)) continue;
      if (_isContinuation(line)) continue; // consumed by the medicine line above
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

      var med = _parseMedicine(line, daysColumn: daysColumn);
      if (med == null) continue;
      if (glosses.isNotEmpty) {
        med = Medicine(
          name: med.name,
          dosage: med.dosage,
          frequency: med.frequency,
          duration: med.duration,
          instructions: [?med.instructions, ...glosses].join(', '),
        );
      }
      if (med.dosage == null && med.frequency == null && med.duration == null &&
          !_strengthOrForm.hasMatch(med.name)) {
        continue; // prose, not a medicine
      }
      meds.add((med, source));
    }
    return meds;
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

  static Medicine? _parseMedicine(String line, {bool daysColumn = false}) {
    final dosage = _dosage.firstMatch(line);
    final freqs = _frequency.allMatches(line).toList();
    final durations = _duration.allMatches(line).toList();
    final instr = _instructions.allMatches(line).map((m) => m[0]!.trim()).toList();

    final starts = [?dosage?.start, if (freqs.isNotEmpty) freqs.first.start, if (durations.isNotEmpty) durations.last.start];
    final cut = starts.isEmpty ? line.length : starts.reduce((a, b) => a < b ? a : b);
    final name = line.substring(0, cut).replaceAll(RegExp(r'[\s,;:\-]+$'), '').trim();
    if (!RegExp(r'[A-Za-z]{3}').hasMatch(name)) return null;

    // Prescriptions state the strength ("Tab Metformin 500", "Tab Dolo 650
    // 1 tab"): the dosage is the strength, then the amount per dose if both
    // are written.
    final strength = (_strength.allMatches(name).lastOrNull ?? _bareStrength.firstMatch(name))?[0];
    final dose = [?strength, ?dosage?[0]].join(', ');

    // "Days" table column: a bare number after the frequency ("TDS 5").
    var duration = durations.isEmpty ? null : durations.last[0]!.trim();
    if (duration == null && daysColumn && freqs.isNotEmpty) {
      duration = RegExp(r'^\s+(\d{1,3})\b(?!\s*[-/])').firstMatch(line.substring(freqs.last.end))?[1];
    }

    return Medicine(
      name: name,
      dosage: dose.isEmpty ? null : dose,
      frequency: freqs.isEmpty ? null : freqs.map((m) => m[0]!.trim()).join(', '),
      duration: duration,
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
