/// Printed labels and abbreviations of medical documents mapped to the
/// fields they name. Generic (no hospital layout or field positions): a
/// label is recognised by its words only, at the start of a line or of a
/// labelled column. Matching tolerates case, spacing, dots inside
/// abbreviations ("D.O.A") and common OCR look-alikes (0/O, 1/l/I, rn/m);
/// the stored text is never changed.
library;

/// What a printed label names.
enum MedicalLabel {
  // ---- people and places
  patientName,
  age,
  sex,
  ageSex,
  hospital,
  department,
  ward,

  /// The treating consultant ("Consultant", "Treating doctor", "Under").
  consultant,

  /// "Referred by": kept apart from the treating consultant.
  referringDoctor,

  // ---- dates
  admissionDate,
  dischargeDate,
  investigationDate,

  /// "Date of procedure", "Date of surgery" / "DOS" (surgical context only).
  procedureDate,

  // ---- clinical sections
  diagnosis,
  provisionalDiagnosis,
  admissionDiagnosis,
  finalDiagnosis,

  /// "Impression": a diagnosis offered for checking.
  impression,
  briefHistory,
  pastHistory,
  presentingComplaints,
  examination,
  vitals,
  hospitalCourse,
  dischargeCondition,
  followUp,

  /// "Review on" / "Review after": a follow-up line kept whole.
  review,
  procedures,

  /// "CAG", "CAG Done", "Coronary angiography": the CAG procedure itself.
  cag,

  /// "CAG Findings" / "CAG Report": findings of the CAG procedure.
  cagFindings,

  /// "CAG Date" / "Date of CAG": the date of the CAG procedure.
  cagDate,
  investigations,
  ecg,
  echo,

  /// TMT / treadmill test and named lab panels written as text findings.
  otherInvestigation,
  medicines,
}

/// One label found at the start of a line (or labelled column).
class LabelMatch {
  const LabelMatch(this.label, this.written, this.value);

  final MedicalLabel label;

  /// The label exactly as printed.
  final String written;

  /// What follows the label and its separator, trimmed; empty when the
  /// label stands alone (a section heading).
  final String value;

  bool get isHeading => value.isEmpty;
}

class MedicalLabelRegistry {
  const MedicalLabelRegistry._();

  /// Alias (lower case, words separated by single spaces) -> field.
  static const aliases = <String, MedicalLabel>{
    'patient name': MedicalLabel.patientName,
    'name of patient': MedicalLabel.patientName,
    'name of the patient': MedicalLabel.patientName,
    "patient's name": MedicalLabel.patientName,
    'age': MedicalLabel.age,
    'sex': MedicalLabel.sex,
    'gender': MedicalLabel.sex,
    'age/sex': MedicalLabel.ageSex,
    'age/gender': MedicalLabel.ageSex,
    'hospital': MedicalLabel.hospital,
    'hospital name': MedicalLabel.hospital,
    'institution': MedicalLabel.hospital,
    'department': MedicalLabel.department,
    'dept': MedicalLabel.department,
    'specialty': MedicalLabel.department,
    'speciality': MedicalLabel.department,
    'ward': MedicalLabel.ward,
    'consultant': MedicalLabel.consultant,
    'consulting doctor': MedicalLabel.consultant,
    'treating doctor': MedicalLabel.consultant,
    'treating consultant': MedicalLabel.consultant,
    'consultant in charge': MedicalLabel.consultant,
    'name of consultant': MedicalLabel.consultant,
    'attending consultant': MedicalLabel.consultant,
    'under': MedicalLabel.consultant,
    'referred by': MedicalLabel.referringDoctor,
    'ref by': MedicalLabel.referringDoctor,
    'ref doctor': MedicalLabel.referringDoctor,
    'referring doctor': MedicalLabel.referringDoctor,
    'doa': MedicalLabel.admissionDate,
    'date of admission': MedicalLabel.admissionDate,
    'admission date': MedicalLabel.admissionDate,
    'admitted on': MedicalLabel.admissionDate,
    'date & time of admission': MedicalLabel.admissionDate,
    'admitted': MedicalLabel.admissionDate,
    'dod': MedicalLabel.dischargeDate,
    'date of discharge': MedicalLabel.dischargeDate,
    'discharge date': MedicalLabel.dischargeDate,
    'discharged on': MedicalLabel.dischargeDate,
    'date & time of discharge': MedicalLabel.dischargeDate,
    'discharged': MedicalLabel.dischargeDate,
    'doi': MedicalLabel.investigationDate,
    'date of investigation': MedicalLabel.investigationDate,
    'investigation date': MedicalLabel.investigationDate,
    'date of procedure': MedicalLabel.procedureDate,
    'procedure date': MedicalLabel.procedureDate,
    'date of surgery': MedicalLabel.procedureDate,
    'surgery date': MedicalLabel.procedureDate,
    'dos': MedicalLabel.procedureDate,
    'diagnosis': MedicalLabel.diagnosis,
    'diagnoses': MedicalLabel.diagnosis,
    'clinical diagnosis': MedicalLabel.diagnosis,
    'final diagnosis': MedicalLabel.finalDiagnosis,
    'final diagnoses': MedicalLabel.finalDiagnosis,
    'discharge diagnosis': MedicalLabel.finalDiagnosis,
    'diagnosis at discharge': MedicalLabel.finalDiagnosis,
    'diagnosis on discharge': MedicalLabel.finalDiagnosis,
    'provisional diagnosis': MedicalLabel.provisionalDiagnosis,
    'working diagnosis': MedicalLabel.provisionalDiagnosis,
    'admission diagnosis': MedicalLabel.admissionDiagnosis,
    'diagnosis on admission': MedicalLabel.admissionDiagnosis,
    'diagnosis at admission': MedicalLabel.admissionDiagnosis,
    'impression': MedicalLabel.impression,
    'brief history': MedicalLabel.briefHistory,
    'history': MedicalLabel.briefHistory,
    'clinical history': MedicalLabel.briefHistory,
    'present history': MedicalLabel.briefHistory,
    'history of present illness': MedicalLabel.briefHistory,
    'history of presenting illness': MedicalLabel.briefHistory,
    'hopi': MedicalLabel.briefHistory,
    'hpi': MedicalLabel.briefHistory,
    'past history': MedicalLabel.pastHistory,
    'past medical history': MedicalLabel.pastHistory,
    'medical history': MedicalLabel.pastHistory,
    'significant past history': MedicalLabel.pastHistory,
    'past h/o': MedicalLabel.pastHistory,
    'h/o': MedicalLabel.pastHistory,
    'history of': MedicalLabel.pastHistory,
    'k/c/o': MedicalLabel.pastHistory,
    'known case of': MedicalLabel.pastHistory,
    'chief complaints': MedicalLabel.presentingComplaints,
    'chief complaint': MedicalLabel.presentingComplaints,
    'presenting complaints': MedicalLabel.presentingComplaints,
    'presenting complaint': MedicalLabel.presentingComplaints,
    'complaints': MedicalLabel.presentingComplaints,
    'complaints on admission': MedicalLabel.presentingComplaints,
    'c/o': MedicalLabel.presentingComplaints,
    'reason for admission': MedicalLabel.presentingComplaints,
    'on examination': MedicalLabel.examination,
    'o/e': MedicalLabel.examination,
    'examination': MedicalLabel.examination,
    'examination findings': MedicalLabel.examination,
    'general examination': MedicalLabel.examination,
    'systemic examination': MedicalLabel.examination,
    'clinical examination': MedicalLabel.examination,
    'physical examination': MedicalLabel.examination,
    'examination on admission': MedicalLabel.examination,
    'vitals': MedicalLabel.vitals,
    'vital signs': MedicalLabel.vitals,
    'vitals on admission': MedicalLabel.vitals,
    'vitals at admission': MedicalLabel.vitals,
    'vitals at discharge': MedicalLabel.vitals,
    'vitals on discharge': MedicalLabel.vitals,
    'treatment given': MedicalLabel.hospitalCourse,
    'course in hospital': MedicalLabel.hospitalCourse,
    'hospital course': MedicalLabel.hospitalCourse,
    'course during hospital stay': MedicalLabel.hospitalCourse,
    'course during stay': MedicalLabel.hospitalCourse,
    'condition at discharge': MedicalLabel.dischargeCondition,
    'condition on discharge': MedicalLabel.dischargeCondition,
    'discharge condition': MedicalLabel.dischargeCondition,
    'condition at the time of discharge': MedicalLabel.dischargeCondition,
    'advice': MedicalLabel.followUp,
    'discharge advice': MedicalLabel.followUp,
    'advice on discharge': MedicalLabel.followUp,
    'advice at discharge': MedicalLabel.followUp,
    'follow up': MedicalLabel.followUp,
    'follow-up': MedicalLabel.followUp,
    'followup': MedicalLabel.followUp,
    'follow up advice': MedicalLabel.followUp,
    'discharge instructions': MedicalLabel.followUp,
    'review on': MedicalLabel.review,
    'review after': MedicalLabel.review,
    'procedure': MedicalLabel.procedures,
    'procedures': MedicalLabel.procedures,
    'procedure(s)': MedicalLabel.procedures,
    'procedure done': MedicalLabel.procedures,
    'procedures done': MedicalLabel.procedures,
    'procedure(s) done': MedicalLabel.procedures,
    'procedure performed': MedicalLabel.procedures,
    'procedures performed': MedicalLabel.procedures,
    'procedure(s) performed': MedicalLabel.procedures,
    'operative procedure': MedicalLabel.procedures,
    'operation done': MedicalLabel.procedures,
    'surgery done': MedicalLabel.procedures,
    'intervention': MedicalLabel.procedures,
    'interventions': MedicalLabel.procedures,
    'cag': MedicalLabel.cag,
    'cag done': MedicalLabel.cag,
    'coronary angiogram': MedicalLabel.cag,
    'coronary angiography': MedicalLabel.cag,
    'cag findings': MedicalLabel.cagFindings,
    'cag report': MedicalLabel.cagFindings,
    'cag date': MedicalLabel.cagDate,
    'date of cag': MedicalLabel.cagDate,
    'coronary angiography date': MedicalLabel.cagDate,
    'investigations': MedicalLabel.investigations,
    'investigation': MedicalLabel.investigations,
    'key investigations': MedicalLabel.investigations,
    'investigations done': MedicalLabel.investigations,
    'relevant investigations': MedicalLabel.investigations,
    'significant investigations': MedicalLabel.investigations,
    'lab investigations': MedicalLabel.investigations,
    'ecg': MedicalLabel.ecg,
    'ekg': MedicalLabel.ecg,
    'electrocardiogram': MedicalLabel.ecg,
    'ecg findings': MedicalLabel.ecg,
    'echo': MedicalLabel.echo,
    '2d echo': MedicalLabel.echo,
    'echocardiogram': MedicalLabel.echo,
    'echocardiography': MedicalLabel.echo,
    'echo findings': MedicalLabel.echo,
    'tmt': MedicalLabel.otherInvestigation,
    'treadmill test': MedicalLabel.otherInvestigation,
    'cbc': MedicalLabel.otherInvestigation,
    'lft': MedicalLabel.otherInvestigation,
    'kft': MedicalLabel.otherInvestigation,
    'rft': MedicalLabel.otherInvestigation,
    'rbs': MedicalLabel.otherInvestigation,
    'fbs': MedicalLabel.otherInvestigation,
    'ppbs': MedicalLabel.otherInvestigation,
    'hba1c': MedicalLabel.otherInvestigation,
    'lipid profile': MedicalLabel.otherInvestigation,
    'serum creatinine': MedicalLabel.otherInvestigation,
    'urea': MedicalLabel.otherInvestigation,
    'electrolytes': MedicalLabel.otherInvestigation,
    'chest x-ray': MedicalLabel.otherInvestigation,
    'x-ray chest': MedicalLabel.otherInvestigation,
    'cxr': MedicalLabel.otherInvestigation,
    'usg abdomen': MedicalLabel.otherInvestigation,
    'ct brain': MedicalLabel.otherInvestigation,
    'mri brain': MedicalLabel.otherInvestigation,
    'discharge medications': MedicalLabel.medicines,
    'discharge medicines': MedicalLabel.medicines,
    'medicines on discharge': MedicalLabel.medicines,
    'medications on discharge': MedicalLabel.medicines,
    'medicines at discharge': MedicalLabel.medicines,
    'medication at discharge': MedicalLabel.medicines,
    'treatment on discharge': MedicalLabel.medicines,
    'medication': MedicalLabel.medicines,
    'medications': MedicalLabel.medicines,
    'medicines': MedicalLabel.medicines,
    'drugs': MedicalLabel.medicines,
  };

  /// Labels too short or common to be read without a separator after them:
  /// "Age 45" is fine, but "Echo showed..." / "Under observation" are prose.
  static const _needsSeparator = {
    'under', 'history', 'advice', 'admitted', 'discharged', 'drugs', 'medication', 'medications',
    'medicines', 'procedure', 'investigation', 'examination', 'complaints', 'impression', 'diagnosis', 'diagnoses',
    'hospital', 'ward', 'echo', 'ecg', 'ekg', 'urea', 'electrolytes', 'cbc', 'lft', 'kft', 'rft', 'rbs', 'fbs',
    'ppbs', 'hba1c', 'tmt', 'cag', 'cxr', 'sex', 'gender', 'age', 'dept', 'department', 'intervention',
  };

  /// One letter of an alias as a pattern: optional dots after letters of
  /// abbreviations, and OCR look-alikes.
  static String _letter(String c) => switch (c) {
        'o' => '[o0]',
        'l' => '[l1i|]',
        'i' => '[i1l|]',
        's' => '[s5]',
        'm' => '(?:m|rn)',
        ' ' => r'[\s.]*',
        '/' => r'\s*/\s*',
        '-' => r'\s*[-–]?\s*',
        '&' => r'\s*(?:&|and)\s*',
        _ => RegExp.escape(c),
      };

  /// The pattern of [alias]: short all-letter aliases ("doa", "o/e") also
  /// match with dots between letters ("D.O.A.", "O / E").
  static String _pattern(String alias) {
    final short = alias.replaceAll(RegExp('[^a-z]'), '').length <= 4 && !alias.contains(' ');
    final b = StringBuffer();
    for (final c in alias.split('')) {
      b.write(_letter(c));
      if (short && RegExp('[a-z]').hasMatch(c)) b.write(r'\.?\s?');
    }
    return b.toString();
  }

  static final List<(String, MedicalLabel, RegExp)> _compiled = () {
    final keys = aliases.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
    return [
      for (final k in keys)
        (
          k,
          aliases[k]!,
          RegExp(
            '^\\s*(?:[-•*·]\\s*)?(${_pattern(k)})(?![a-z0-9])'
            '${_needsSeparator.contains(k) ? r'(\s*(?:[:\-–=]|\.\s)\s*|\s*$)' : r'(\s*[:\-–=]?\s*)'}',
            caseSensitive: false,
          ),
        ),
    ];
  }();

  /// The label [line] starts with (longest alias first), or null.
  static LabelMatch? atLineStart(String line) {
    for (final (_, label, re) in _compiled) {
      final m = re.firstMatch(line);
      if (m == null) continue;
      return LabelMatch(label, m[1]!.trim(), line.substring(m.end).trim());
    }
    return null;
  }

  /// Labels of single values that may share a line as columns
  /// ("DOA: 20.06.2024 DOD: 22.06.2024").
  static const columnLabels = {
    MedicalLabel.patientName, MedicalLabel.age, MedicalLabel.sex, MedicalLabel.ageSex, MedicalLabel.department,
    MedicalLabel.ward, MedicalLabel.consultant, MedicalLabel.referringDoctor, MedicalLabel.admissionDate,
    MedicalLabel.dischargeDate, MedicalLabel.investigationDate, MedicalLabel.procedureDate, MedicalLabel.cagDate,
  };

  static const _dateLabels = {
    MedicalLabel.admissionDate, MedicalLabel.dischargeDate, MedicalLabel.investigationDate,
    MedicalLabel.procedureDate, MedicalLabel.cagDate,
  };

  static final List<(MedicalLabel, RegExp)> _columns = [
    for (final (k, label, _) in _compiled)
      if (columnLabels.contains(label) && k != 'under')
        (
          label,
          RegExp(
            '(?<=\\s)(${_pattern(k)})(?![a-z0-9])'
            '${_dateLabels.contains(label) ? r'(?:\s*[:\-–=]\s*|\s+(?=\d))' : r'\s*[:\-–=]\s*'}',
            caseSensitive: false,
          ),
        ),
  ];

  /// Where the next column label starts in [value] (the text after a
  /// label), or null: a known single-value label preceded by a space and
  /// followed by a separator (a date label also by a digit).
  static int? nextColumn(String value) {
    int? best;
    for (final (_, re) in _columns) {
      final m = re.firstMatch(value);
      if (m != null && (best == null || m.start < best)) best = m.start;
    }
    return best;
  }

  /// [text] lower-cased with spaces collapsed and OCR look-alikes inside
  /// words read as letters ("C0NSULTANT" -> "consultant"), for comparing
  /// label words only.
  static String normalize(String text) => text
      .toLowerCase()
      .replaceAllMapped(RegExp('(?<=[a-z])0|0(?=[a-z])'), (_) => 'o')
      .replaceAllMapped(RegExp('(?<=[a-z])1|1(?=[a-z])'), (_) => 'l')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  // ------------------------------------------------------- abbreviations

  /// Cardiology abbreviations with one meaning in any context.
  static const _unambiguous = {
    'CAD': 'Coronary artery disease',
    'LAD': 'Left anterior descending artery',
    'RCA': 'Right coronary artery',
    'LCX': 'Left circumflex artery',
    'LBBB': 'Left bundle branch block',
    'RBBB': 'Right bundle branch block',
    'EF': 'Ejection fraction',
    'RWMA': 'Regional wall motion abnormality',
    'NSR': 'Normal sinus rhythm',
    'HR': 'Heart rate',
    'BP': 'Blood pressure',
    'CVS': 'Cardiovascular system',
    'RS': 'Respiratory system',
    'CAG': 'Coronary angiography',
    'PTCA': 'Percutaneous transluminal coronary angioplasty',
    'DM': 'Diabetes mellitus',
    'HTN': 'Hypertension',
    'T2DM': 'Type 2 diabetes mellitus',
    'CKD': 'Chronic kidney disease',
    'COPD': 'Chronic obstructive pulmonary disease',
    'MI': 'Myocardial infarction',
    'STEMI': 'ST-elevation myocardial infarction',
    'NSTEMI': 'Non-ST-elevation myocardial infarction',
    'ACS': 'Acute coronary syndrome',
    'IHD': 'Ischaemic heart disease',
    'CCF': 'Congestive cardiac failure',
    'AF': 'Atrial fibrillation',
  };

  /// Abbreviations whose meaning depends on context: in an ECHO report
  /// they name valve findings; elsewhere they are unclear.
  static const _echoOnly = {
    'AR': 'Aortic regurgitation',
    'MR': 'Mitral regurgitation',
    'TR': 'Tricuspid regurgitation',
    'PAP': 'Pulmonary artery pressure',
  };

  /// Abbreviations that stay unclear in any context ("LV" alone).
  static const _ambiguous = {'LV'};

  /// The meaning of [abbreviation], only when it is unambiguous in its
  /// context ([echoContext]: written in an ECHO finding); otherwise null.
  /// The source text is always kept; this is an optional explanation.
  static String? expansion(String abbreviation, {bool echoContext = false}) {
    final a = abbreviation.trim().toUpperCase();
    if (_ambiguous.contains(a)) return null;
    return _unambiguous[a] ?? (echoContext ? _echoOnly[a] : null);
  }

  /// How sure an item that is a bare abbreviation ("LBBB", "AR", "XYZ")
  /// can be read: null for ordinary text or a known unambiguous
  /// abbreviation; 'ambiguous' or 'unknown' otherwise.
  static String? abbreviationDoubt(String item, {bool echoContext = false}) {
    final t = item.trim();
    if (!RegExp(r'^[A-Z][A-Z0-9]{1,5}$').hasMatch(t)) return null;
    if (expansion(t, echoContext: echoContext) != null) return null;
    if (_ambiguous.contains(t) || _echoOnly.containsKey(t)) return 'ambiguous';
    return 'unknown';
  }
}
