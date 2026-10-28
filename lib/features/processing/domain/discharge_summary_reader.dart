part of 'rule_based_medical_extractor.dart';

/// What [_DischargeReader] read besides [ExtractedDischarge]: the treating
/// consultant (only from its own labels; a "Referred by" doctor is read by
/// the general doctor rules with its own role), and a patient name from a
/// "Name of patient" label.
class _DischargeRead {
  _DischargeRead(this.details, {this.consultant, this.patientName, this.age, this.sex});

  final ExtractedDischarge details;
  final ({String name, String label, bool several})? consultant;
  final String? patientName;

  /// Age and sex from their own labels ("Age/Sex: 58/M").
  final String? age;
  final String? sex;
}

/// Reads discharge summary labels and sections by their printed words only
/// ([MedicalLabelRegistry]); no hospital layout or position is assumed.
/// Nothing is guessed: a value without its label is not read.
class _DischargeReader {
  _DischargeReader(this.lines, this.check, {required this.rawText, this.fields = const {}});

  final List<String> lines;

  /// The general labelled fields, whose columns are also split at labels
  /// written without a colon ("Consultant Dr. X Department Y").
  final Map<String, String> fields;
  final _Checker check;
  final String rawText;

  static const _diagnosisSections = {
    MedicalLabel.diagnosis: null,
    MedicalLabel.finalDiagnosis: DiagnosisStage.finalDiagnosis,
    MedicalLabel.provisionalDiagnosis: DiagnosisStage.provisional,
    MedicalLabel.admissionDiagnosis: DiagnosisStage.admission,
    MedicalLabel.impression: null,
  };

  /// Item labels whose findings may follow on the next lines.
  static const _findingLabels = {
    MedicalLabel.ecg: DischargeItemKind.ecg,
    MedicalLabel.echo: DischargeItemKind.echo,
    MedicalLabel.otherInvestigation: DischargeItemKind.investigation,
  };

  /// A signature block ends a section.
  static final _signature = RegExp(
    r'^(?:Dr\.?\s|Reg(?:istration)?\.?\s*No|Sign(?:ature|ed)?\b|Prepared by|Checked by|Verified by|Authori[sz]ed)',
    caseSensitive: false,
  );

  /// A date as written, with an optional time ("20.06.2024", "20 / 06 /
  /// 2024 10:30 AM", "3rd Oct 2025").
  static final _dateText = RegExp(
    r'\b\d{1,2}\s*[./\-]\s*\d{1,2}\s*[./\-]\s*(?:\d{4}|\d{2})(?!\d)'
    r'|\b\d{1,2}(?:st|nd|rd|th)?[\s\-./]+(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*\.?[\s,\-./]+\d{2,4}\b'
    r'|\b\d{4}-\d{1,2}-\d{1,2}\b',
    caseSensitive: false,
  );
  static final _time = RegExp(r'^\s*(?:,|at|@)?\s*\d{1,2}[:.]\d{2}(?:\s*[ap]\.?\s?m\.?)?', caseSensitive: false);

  /// "1.", "2)", "(a)", "i.", "•", "-": a list marker.
  static final _marker = RegExp(r'^\s*(?:\(?\d{1,2}[.)]|\(?[a-h][.)]|[ivx]{1,4}[.)]|[•●▪*\-–·])\s+', caseSensitive: false);

  /// A line that is a medicine, not an instruction ("Tab X 1-0-1").
  static final _medicineLine = RegExp(
    r'^(?:tab|tablet|cap|capsule|inj|injection|syp|syrup|susp|drops?|oint|ointment|inh|neb)\b\.?'
    r'|\b\d\s*-\s*\d\s*-\s*\d\b',
    caseSensitive: false,
  );

  static final _surgicalContext = RegExp(
    r'\b(?:surgery|surgical|operation|operative|operated|post[\s-]?op)',
    caseSensitive: false,
  );

  _DischargeRead read() {
    final columns = <MedicalLabel, List<(String, String)>>{}; // label -> (value, line)
    final sections = <MedicalLabel, List<String>>{};
    final items = <ExtractedItem<DischargeItem>>[];
    final cag = <(String value, String line)>[];
    final cagFindings = <String>[];
    final cagDates = <(String, String)>[];
    final reviews = <String>[];
    String? cagName;
    final consultants = <(String, String)>[]; // (value, label as written)
    MedicalLabel? section;
    (DischargeItemKind, String, String)? openFinding; // kind, label, first line
    final findingLines = <String>[];

    void closeFinding() {
      final f = openFinding;
      if (f == null) return;
      items.add(_finding(f.$1, f.$2, findingLines.join(' '), f.$3));
      openFinding = null;
      findingLines.clear();
    }

    for (final printed in lines) {
      final line = _datedLabel(printed);
      final m = MedicalLabelRegistry.atLineStart(line);
      if (m == null) {
        // "Allergies: NKDA" on its own line: an other detail, never part
        // of the section; the section goes on after it.
        if (RuleBasedMedicalExtractor.isStandaloneAttributeLine(line)) continue;
        if (_signature.hasMatch(line) &&
            (section != null && (sections[section]?.isNotEmpty ?? false) || findingLines.isNotEmpty)) {
          section = null;
          closeFinding();
          continue;
        }
        // "Admitted under Dr. X": the treating consultant.
        final under = RegExp(r'\bunder\s+(?:the\s+care\s+of\s+)?(Dr\b.*)$', caseSensitive: false).firstMatch(line);
        if (under != null) consultants.add((under[1]!, 'Under'));
        // Findings wrap onto the next lines until the next label; a lab row
        // or a finished sentence ends them.
        if (openFinding != null &&
            (findingLines.isEmpty ||
                !findingLines.last.trimRight().endsWith('.') && !_labRow.hasMatch(line) && !_shownFinding.hasMatch(line))) {
          findingLines.add(line);
          continue;
        }
        closeFinding();
        if (section != null) {
          sections.putIfAbsent(section, () => []).add(line);
        }
        continue;
      }
      // A single-value label: its value runs to the next column label.
      if (MedicalLabelRegistry.columnLabels.contains(m.label)) {
        closeFinding();
        section = null;
        var rest = m.value;
        var label = m.label;
        var written = m.written;
        while (true) {
          final at = MedicalLabelRegistry.nextColumn(rest);
          final value = (at == null ? rest : rest.substring(0, at)).trim();
          if (label == MedicalLabel.consultant) {
            consultants.add((fields[written.toLowerCase()] ?? value, written));
          } else {
            columns.putIfAbsent(label, () => []).add((value, line));
          }
          if (at == null) break;
          final next = MedicalLabelRegistry.atLineStart(rest.substring(at));
          if (next == null) break;
          label = next.label;
          written = next.written;
          rest = next.value;
        }
        continue;
      }
      closeFinding();
      switch (m.label) {
        case MedicalLabel.review:
          // Inside a follow-up section it is one of its instructions.
          if (section == MedicalLabel.followUp) {
            sections.putIfAbsent(MedicalLabel.followUp, () => []).add(line.replaceFirst(_marker, '').trim());
          } else {
            section = null;
            reviews.add(line.replaceFirst(_marker, '').trim());
          }
        case MedicalLabel.cag:
          if (!_keepsSection(section)) section = null;
          cag.add((m.value, line));
          cagName ??= m.written.replaceFirst(RegExp(r'\s+done$', caseSensitive: false), '');
        case MedicalLabel.cagFindings:
          if (!_keepsSection(section)) section = null;
          if (m.value.isNotEmpty) {
            cagFindings.add(m.value);
          } else {
            section = MedicalLabel.cagFindings;
          }
        case MedicalLabel.cagDate:
          cagDates.add((m.value, line));
        case final l when _findingLabels.containsKey(l):
          if (!_keepsSection(section)) section = null;
          openFinding = (_findingLabels[l]!, m.written, line);
          if (m.value.isNotEmpty) {
            findingLines.add(m.value);
            // A numeric lab value ("RBS: 140 mg/dL") is a lab result.
            if (l == MedicalLabel.otherInvestigation && RegExp(r'\d').hasMatch(_withoutDate(m.value))) {
              openFinding = null;
              findingLines.clear();
            }
          }
        case MedicalLabel.patientName ||
              MedicalLabel.hospital ||
              MedicalLabel.age ||
              MedicalLabel.sex ||
              MedicalLabel.ageSex:
          section = null;
        default:
          section = m.label;
          if (m.value.isNotEmpty) sections.putIfAbsent(section, () => []).add(m.value);
      }
    }
    closeFinding();

    // ---- diagnoses (admission / provisional / final as printed)
    for (final MapEntry(key: label, value: stage) in _diagnosisSections.entries) {
      for (final t in _split(sections[label] ?? const [], semicolons: true)) {
        items.add(_item(DischargeItemKind.diagnosis, t,
            stage: stage, impression: label == MedicalLabel.impression));
      }
    }
    // ---- procedures, and CAG with its own date and findings
    for (final t in _split(sections[MedicalLabel.procedures] ?? const [])) {
      items.add(_item(DischargeItemKind.procedure, t));
    }
    if (cag.isNotEmpty || cagFindings.isNotEmpty || (sections[MedicalLabel.cagFindings]?.isNotEmpty ?? false)) {
      final c = _cag(cagName ?? 'CAG', cag, [...cagFindings, ...?sections[MedicalLabel.cagFindings]], cagDates);
      // "CAG:20.06.2024" in the table and "Coronary Angiogram was done on
      // ..." under the procedures are one procedure (same registry label).
      final same = items.indexWhere((i) =>
          i.value.kind == DischargeItemKind.procedure &&
          MedicalLabelRegistry.atLineStart('${i.value.text}:')?.label == MedicalLabel.cag);
      if (same < 0) {
        items.add(c);
      } else {
        final p = items[same];
        final pd = p.value.date, cd = c.value.date;
        items[same] = ExtractedItem(
          DischargeItem(
            kind: DischargeItemKind.procedure,
            text: p.value.text,
            detail: p.value.detail ?? c.value.detail,
            date: pd ?? cd,
          ),
          uncertainReason: p.uncertainReason ??
              (pd != null && cd != null && pd != cd
                  ? currentL10n.rvReasonConflictingDates('${_ymd(pd)}, ${_ymd(cd)}')
                  : null) ??
              (pd == null ? c.uncertainReason : null),
        );
      }
    }
    // ---- investigations written as text (numeric rows are lab results)
    for (final t in _split(sections[MedicalLabel.investigations] ?? const [])) {
      final shown = _shownFinding.firstMatch(t);
      if (shown != null) {
        final kind = shown[1]!.toLowerCase().contains('ech') ? DischargeItemKind.echo : DischargeItemKind.ecg;
        items.add(_finding(kind, shown[1]!, shown[2]!, t));
        continue;
      }
      final at = t.indexOf(':');
      final name = at > 0 ? t.substring(0, at) : t;
      final known = MedicalLabelRegistry.atLineStart('$name:');
      if (known != null && _findingLabels.containsKey(known.label)) {
        if (known.label == MedicalLabel.otherInvestigation && RegExp(r'\d').hasMatch(_withoutDate(t.substring(at + 1)))) {
          continue;
        }
        items.add(_finding(_findingLabels[known.label]!, name.trim(), t.substring(at + 1), t));
        continue;
      }
      if (RegExp(r'\d').hasMatch(_withoutDate(t))) continue;
      items.add(_item(DischargeItemKind.investigation, t));
    }
    // ---- follow-up instructions (medicine lines are medicines)
    for (final t in [
      ..._split(sections[MedicalLabel.followUp] ?? const [], semicolons: true),
      ...reviews,
    ]) {
      if (_medicineLine.hasMatch(t)) continue;
      items.add(_item(DischargeItemKind.followUpInstruction, t));
    }

    // ---- procedure date ("Date of procedure", "DOS" only when surgical)
    final procedureDates = [
      for (final (v, l) in columns[MedicalLabel.procedureDate] ?? const <(String, String)>[])
        if (!RegExp(r'^\s*d\.?\s*o\.?\s*s\b', caseSensitive: false).hasMatch(l) || _surgicalContext.hasMatch(rawText))
          (v, l),
    ];
    final undated = [
      for (final (i, it) in items.indexed)
        if (it.value.kind == DischargeItemKind.procedure && it.value.date == null) i,
    ];
    final procDate = _date(procedureDates);
    if (procDate.value != null && undated.length == 1 &&
        items.where((i) => i.value.kind == DischargeItemKind.procedure).length == 1) {
      final i = undated.single;
      final v = items[i].value;
      items[i] = ExtractedItem(
        DischargeItem(kind: v.kind, text: v.text, detail: v.detail, date: procDate.value, stage: v.stage),
        uncertainReason: items[i].uncertainReason ?? procDate.reason,
      );
    }

    String? text(MedicalLabel l) {
      final body = sections[l];
      if (body == null || body.isEmpty) return null;
      return body.join('\n').trim();
    }

    final wardValue = columns[MedicalLabel.ward]?.first.$1
        .split(RegExp(r'\s*/\s*bed\b|\s+bed\b', caseSensitive: false))
        .first
        .trim();

    // Vital signs written in the examination ("HR- 63bpm", "BP 130/90
    // mmHg") when no vitals label is printed; the examination keeps the
    // rest, so nothing is shown twice.
    var examination = text(MedicalLabel.examination);
    var vitals = text(MedicalLabel.vitals);
    if (vitals == null && examination != null) {
      final v = _vitalsIn(examination);
      if (v != null) {
        vitals = v.vitals;
        examination = v.rest.isEmpty ? null : v.rest;
      }
    }

    final details = ExtractedDischarge(
      admissionDate: _date(columns[MedicalLabel.admissionDate] ?? const []),
      dischargeDate: _date(columns[MedicalLabel.dischargeDate] ?? const []),
      ward: check.text(wardValue == null || wardValue.isEmpty ? null : wardValue),
      briefHistory: check.text(text(MedicalLabel.briefHistory)),
      presentingComplaints: check.text(text(MedicalLabel.presentingComplaints)),
      pastHistory: check.text(text(MedicalLabel.pastHistory)),
      hospitalCourse: check.text(text(MedicalLabel.hospitalCourse)),
      examination: check.text(examination),
      vitals: check.text(vitals),
      dischargeCondition: check.text(text(MedicalLabel.dischargeCondition)),
      items: items,
    );

    // ---- treating consultant: only from its own labels
    final names = <String, ({String name, String label})>{};
    var several = false;
    for (final (value, label) in consultants) {
      if (RegExp(r'\bDr\b').allMatches(value).length > 1) several = true;
      final name = _personName(value);
      if (name != null) names.putIfAbsent(name.toLowerCase().replaceAll(RegExp('[^a-z]'), ''), () => (name: name, label: label));
    }
    final consultant = names.isEmpty
        ? null
        : (name: names.values.first.name, label: names.values.first.label, several: several || names.length > 1);

    final patient = columns[MedicalLabel.patientName]?.first.$1;
    final ageSex = RuleBasedMedicalExtractor._ageSex({
      'age': ?columns[MedicalLabel.age]?.first.$1,
      'sex': ?columns[MedicalLabel.sex]?.first.$1,
      'age/sex': ?columns[MedicalLabel.ageSex]?.first.$1,
    });
    return _DischargeRead(
      details,
      consultant: consultant,
      patientName: patient == null ? null : RuleBasedMedicalExtractor._patient({'patient name': patient}),
      age: ageSex.age,
      sex: ageSex.sex,
    );
  }

  /// Item labels inside these sections do not end them.
  static bool _keepsSection(MedicalLabel? s) => s == MedicalLabel.investigations || s == MedicalLabel.procedures;

  /// "ECG (20.06.2024): NSR": a label with its date in brackets before the
  /// colon.
  static final _labelThenDate = RegExp(r'^(\s*[A-Za-z][A-Za-z0-9 ./\-]{1,30}?)\s*(\([^()]*\d[^()]*\))\s*([:\-–])\s*');

  /// [line] with a bracketed date moved after the label's colon ("ECG:
  /// (20.06.2024) NSR"), so the label is read and the date stays with its
  /// findings; other lines as they are.
  static String _datedLabel(String line) {
    final m = _labelThenDate.firstMatch(line);
    if (m == null || !_dateText.hasMatch(m[2]!)) return line;
    final moved = '${m[1]}${m[3]} ${m[2]} ${line.substring(m.end)}'.trim();
    return MedicalLabelRegistry.atLineStart(moved) != null ? moved : line;
  }

  /// A lab value row ("Haemoglobin 13.2 g/dL"): never the wrapped part of
  /// an ECG / ECHO finding.
  static final _labRow = RegExp(
    r'\d\s*(?:g/dl|mg/dl|mmol/l|meq/l|iu/l|u/l|ng/ml|pg/ml|cells|/cumm|lakhs?|mill)',
    caseSensitive: false,
  );

  /// "ECHO showed EF 60%", "ECG revealed LBBB" inside investigations.
  static final _shownFinding = RegExp(
    r'^((?:2D\s*)?ECHO|ECG|EKG)\s+(?:showed|shows|revealed|reveals)\s*[:\-–]?\s+(.+)$',
    caseSensitive: false,
  );

  /// Vital signs as printed, each with its unit when one is printed.
  static final List<(String, RegExp)> _vitalSigns = [
    ('HR', RegExp(r'\b(?:HR|Heart\s+rate)\s*[:\-–=]?\s*(\d{2,3})\s*(bpm|beats?\s*/\s*min|/\s*min)?', caseSensitive: false)),
    ('Pulse', RegExp(r'\b(?:PR|Pulse(?:\s+rate)?)\s*[:\-–=]?\s*(\d{2,3})\s*(bpm|beats?\s*/\s*min|/\s*min)?', caseSensitive: false)),
    ('BP', RegExp(r'\b(?:BP|Blood\s+pressure)\s*[:\-–=]?\s*(\d{2,3}\s*/\s*\d{2,3})\s*(mm\s*(?:of\s*)?Hg)?', caseSensitive: false)),
    ('RR', RegExp(r'\b(?:RR|Resp(?:iratory)?\.?\s+rate)\s*[:\-–=]?\s*(\d{1,2})\s*(breaths\s*/\s*min|/\s*min|cpm)?', caseSensitive: false)),
    ('SpO2', RegExp(r'\bSp\s*O\s*2\s*[:\-–=]?\s*(\d{2,3})\s*(%)', caseSensitive: false)),
    ('Temp', RegExp(r'\bTemp(?:erature)?\.?\s*[:\-–=]?\s*(\d{2,3}(?:\.\d)?)\s*(°\s*[FC]\b|[FC]\b)?', caseSensitive: false)),
  ];

  /// What is left of an examination line once its vital signs are taken.
  static final _emptyRest = RegExp(r'^[\s:,;.\-–]*(?:(?:[SO]\s*/\s*E|Vitals?)\b[\s:,;.\-–]*)?$', caseSensitive: false);

  /// The vital signs in [examination] ("HR 63 bpm, BP 130/90 mmHg") and
  /// the examination without lines that held only vital signs; null when
  /// none is written.
  static ({String vitals, String rest})? _vitalsIn(String examination) {
    final found = <String>[];
    final rest = <String>[];
    for (final line in examination.split('\n')) {
      var left = line;
      for (final (name, re) in _vitalSigns) {
        final m = re.firstMatch(left);
        if (m == null) continue;
        final unit = m[2]?.replaceAll(RegExp(r'\s+'), '');
        final value = m[1]!.replaceAll(RegExp(r'\s+'), '');
        found.add(unit == null ? '$name $value' : unit == '%' ? '$name $value%' : '$name $value $unit');
        left = left.replaceRange(m.start, m.end, ' ');
      }
      if (left == line || !_emptyRest.hasMatch(left)) rest.add(line);
    }
    if (found.isEmpty) return null;
    return (vitals: found.join(', '), rest: rest.join('\n').trim());
  }

  /// "`<procedure>` was done on `<date>` which revealed `<findings>`" (also
  /// "performed on", "showed"): its name, date and findings; null when the
  /// item is not written as such a sentence.
  static ({String name, String? date, String? findings})? _narrative(String t) {
    final done = RegExp(r'\s+(?:(?:was|were|is)\s+)?(?:done|performed|carried\s+out)\b', caseSensitive: false)
        .firstMatch(t);
    final shown = RegExp(r',?\s*(?:(?:which|that|and(?:\s+it)?)\s+)?(?:revealed|reveals|showed|shows)\b\s*',
            caseSensitive: false)
        .firstMatch(t.substring(done?.end ?? 0));
    if (done == null && shown == null) return null;
    final shownStart = shown == null ? null : (done?.end ?? 0) + shown.start;
    final nameEnd = done?.start ?? shownStart!;
    final name = t.substring(0, nameEnd).trim();
    if (name.isEmpty || name.length > 60) return null;
    final middle = t.substring(done?.end ?? nameEnd, shownStart ?? t.length);
    final findings = shown == null
        ? null
        : t.substring(shownStart! + shown.end - shown.start).trim().replaceFirst(RegExp(r'[.\s]+$'), '');
    return (name: name, date: _dateText.firstMatch(middle)?[0], findings: findings == null || findings.isEmpty ? null : findings);
  }

  /// A doctor's name as written ("Dr. A Synth"), or a capitalised name
  /// that is not a speciality; null otherwise.
  static String? _personName(String value) {
    final v = value.trim();
    if (v.isEmpty) return null;
    if (RegExp(r'^Dr\b').hasMatch(v)) return RuleBasedMedicalExtractor._doctorName(v);
    final candidate = v.split(RegExp(r',|\(|\s-\s|/')).first.trim();
    final looksLikeName = RegExp(r"^[A-Z][A-Za-z.'\-]+(\s+[A-Z][A-Za-z.'\-]+)+$").hasMatch(candidate);
    return looksLikeName && !RuleBasedMedicalExtractor._specialityWord.hasMatch(candidate) ? candidate : null;
  }

  /// One date field from every value printed with its label: several
  /// different dates, a day/month that could be swapped, or an unclear
  /// scan -> UNCERTAIN.
  ExtractedField<DateTime> _date(List<(String, String)> values) {
    final read = <DateTime, (bool, String, bool)>{}; // ambiguous, line, OCR split
    for (final (v, line) in values) {
      // "20.06.2 024": joined, but never certain.
      final split = RuleBasedMedicalExtractor._repairedDate(v);
      final t = _dateText.firstMatch(v);
      final d = split ??
          RuleBasedMedicalExtractor._parseDate((t?[0] ?? v).replaceAll(RegExp(r'\s+'), ' ').replaceAllMapped(
              RegExp(r'(\d)\s*([./\-])\s*(?=\d)'), (m) => '${m[1]}${m[2]}'));
      if (d != null) read.putIfAbsent(d.$1, () => (d.$2, line, split != null));
    }
    if (read.isEmpty) return const ExtractedField.missing();
    final first = read.entries.first;
    if (read.length > 1) {
      return ExtractedField.uncertain(first.key,
          reason: currentL10n.rvReasonConflictingDates(read.keys.map(_ymd).join(', ')));
    }
    if (first.value.$1) return ExtractedField.uncertain(first.key, reason: currentL10n.rvReasonDaySwap);
    final checked = check.date(first.key, first.value.$2);
    return first.value.$3 && !checked.isUncertain
        ? ExtractedField.uncertain(first.key, reason: RuleBasedMedicalExtractor.splitDateReason)
        : checked;
  }

  static String _ymd(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static String _withoutDate(String s) => s.replaceAll(_dateText, ' ');

  /// [lines] of a section as list items: a list marker starts an item, as
  /// does an unmarked line, unless it continues the one above (starts in
  /// lower case or after a trailing comma / "and"). Inline numbered lists
  /// ("1. CAD 2. HTN") are split; with [semicolons] also "A; B".
  static List<String> _split(List<String> lines, {bool semicolons = false}) {
    final out = <String>[];
    var listed = false; // the last item started with a list marker
    for (final line in lines) {
      for (final part in line.split(RegExp(r'(?<=\S)\s+(?=\(?\d{1,2}[.)]\s+[A-Za-z])'))) {
        var marked = _marker.hasMatch(part);
        var t = part.replaceFirst(_marker, '').trim();
        // "2 Parkinson's Disease": a list number OCR read without its dot,
        // only when it is the next number of the list.
        final bare = RegExp(r'^\s*(\d{1,2})\s+(?=[A-Z])').firstMatch(part);
        if (!marked && bare != null && int.parse(bare[1]!) == out.length + 1 && (out.isEmpty || listed)) {
          marked = true;
          t = part.substring(bare.end).trim();
        }
        if (t.isEmpty) continue;
        // An unmarked line under a numbered item wraps that item, as does a
        // line after an unfinished "... which revealed".
        final continues = out.isNotEmpty &&
            !marked &&
            (listed && MedicalLabelRegistry.atLineStart(t) == null ||
                RegExp(r'^[a-z(&]').hasMatch(t) ||
                RegExp(r'(?:[,(&\-–]|\b(?:and|or|of|with|to))\s*$').hasMatch(out.last) ||
                RegExp(r'\b(?:revealed|reveals|showed|shows)\b(?![^.]*\.\s*$)', caseSensitive: false).hasMatch(out.last));
        if (continues) {
          out[out.length - 1] = '${out.last} $t';
        } else {
          out.add(t);
          listed = marked;
        }
      }
    }
    if (!semicolons) return out;
    return [
      for (final t in out)
        for (final p in t.split(RegExp(r'\s*;\s*')))
          if (p.trim().isNotEmpty) p.trim(),
    ];
  }

  /// [raw] as an item: a date written in it becomes the item's date; for
  /// a procedure the text after ":" (or " - ") is its findings.
  ExtractedItem<DischargeItem> _item(DischargeItemKind kind, String raw,
      {DiagnosisStage? stage, bool impression = false}) {
    var t = raw.trim();
    if (kind == DischargeItemKind.procedure) {
      final n = _narrative(t);
      if (n != null) {
        final d = n.date == null ? null : RuleBasedMedicalExtractor._parseDate(n.date!.replaceAll(RegExp(r'\s+'), ''));
        return ExtractedItem(
          DischargeItem(kind: kind, text: n.name, detail: n.findings, date: d?.$1),
          uncertainReason: check.lineReason(raw) ?? (d?.$2 ?? false ? currentL10n.rvReasonDaySwap : null),
        );
      }
    }
    DateTime? date;
    var dateUnsure = false;
    final dm = _dateText.firstMatch(t);
    if (dm != null && kind != DischargeItemKind.diagnosis && kind != DischargeItemKind.followUpInstruction) {
      final d = RuleBasedMedicalExtractor._parseDate(dm[0]!.replaceAll(RegExp(r'\s+'), ''));
      if (d != null) {
        date = d.$1;
        dateUnsure = d.$2;
        var end = dm.end;
        final time = _time.matchAsPrefix(t, end);
        if (time != null) end = time.end;
        final before = t.substring(0, dm.start).replaceFirst(
            RegExp(r'(?:\b(?:on|dated|dt\.?|done on|date)\s*[:\-]?\s*|\(\s*)$', caseSensitive: false), '');
        t = '$before ${t.substring(end).replaceFirst(RegExp(r'^\s*\)'), '')}'.replaceAll(RegExp(r'\s+'), ' ').trim();
        t = t.replaceAll(RegExp(r'\s+(?=[:,])'), '').replaceAll(RegExp(r'^[:\-–,\s]+|[:\-–,\s]+$'), '').trim();
      }
    }
    String? detail;
    if (kind == DischargeItemKind.procedure || kind == DischargeItemKind.investigation) {
      final split = RegExp(r'\s*:\s*|\s+[-–]\s+').firstMatch(t);
      if (split != null && split.start > 0 && split.start <= 60) {
        detail = t.substring(split.end).trim();
        t = t.substring(0, split.start).trim();
        if (detail.isEmpty) detail = null;
      }
    }
    final doubt = kind == DischargeItemKind.diagnosis ? MedicalLabelRegistry.abbreviationDoubt(t) : null;
    final reason = check.lineReason(raw) ??
        (dateUnsure ? currentL10n.rvReasonDaySwap : null) ??
        (impression ? currentL10n.rvReasonImpression : null) ??
        (doubt == 'ambiguous'
            ? currentL10n.rvReasonAbbreviationAmbiguous
            : doubt == 'unknown'
                ? currentL10n.rvReasonAbbreviationUnknown
                : null);
    return ExtractedItem(
      DischargeItem(kind: kind, text: t.isEmpty ? raw.trim() : t, detail: detail, date: date, stage: stage),
      uncertainReason: reason,
    );
  }

  /// An ECG / ECHO / other investigation finding printed under its label.
  ExtractedItem<DischargeItem> _finding(DischargeItemKind kind, String label, String findings, String source) {
    final dm = _dateText.firstMatch(findings);
    DateTime? date;
    var unsure = false;
    var detail = findings;
    if (dm != null) {
      final d = RuleBasedMedicalExtractor._parseDate(dm[0]!.replaceAll(RegExp(r'\s+'), ''));
      if (d != null) {
        date = d.$1;
        unsure = d.$2;
        detail = findings.replaceRange(dm.start, dm.end, ' ');
      }
    }
    detail = detail.replaceAll(RegExp(r'\(\s*\)'), ' ').replaceAll(RegExp(r'\s+'), ' ');
    detail = detail.replaceAll(RegExp(r'^[:\-–,\s]+|[\-–,\s]+$'), '').trim();
    return ExtractedItem(
      DischargeItem(kind: kind, text: label.trim(), detail: detail.isEmpty ? null : detail, date: date),
      uncertainReason: check.lineReason(source) ?? (unsure ? currentL10n.rvReasonDaySwap : null),
    );
  }

  /// The CAG procedure: its date only from a CAG line or "CAG Date" label,
  /// its findings from "CAG Findings" / "CAG Report" or the CAG line.
  ExtractedItem<DischargeItem> _cag(String name,
      List<(String, String)> cag, List<String> findings, List<(String, String)> dates) {
    final dateValues = <(String, String)>[...dates];
    final detail = <String>[];
    var source = '';
    for (final (v, line) in cag) {
      source = line;
      final dm = RuleBasedMedicalExtractor._splitDateMatch(v) ?? _dateText.firstMatch(v);
      if (dm != null) {
        dateValues.add((dm[0]!, line));
        final rest = v.replaceRange(dm.start, dm.end, ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
        final cleaned = rest.replaceAll(RegExp(r'^(?:on|dated|dt\.?)\b\s*|^[:\-–,\s]+|[:\-–,\s]+$', caseSensitive: false), '');
        if (cleaned.isNotEmpty && !_time.hasMatch(cleaned)) detail.add(cleaned);
      } else if (v.isNotEmpty) {
        detail.add(v);
      }
    }
    detail.addAll(findings);
    final date = _date(dateValues);
    return ExtractedItem(
      DischargeItem(
        kind: DischargeItemKind.procedure,
        text: name,
        detail: detail.isEmpty ? null : detail.join(' '),
        date: date.value,
      ),
      uncertainReason: (source.isEmpty ? null : check.lineReason(source)) ?? date.reason,
    );
  }
}
