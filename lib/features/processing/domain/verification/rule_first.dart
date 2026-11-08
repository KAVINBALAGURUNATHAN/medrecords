import '../../../../l10n/l10n.dart';
import '../../../documents/domain/document_type.dart';
import '../../../documents/domain/field_review.dart';
import '../../../documents/domain/medical_details.dart';
import '../extracted_record.dart';
import '../grounding_validator.dart';
import '../medical_info_extractor.dart';
import '../text_extraction.dart';
import 'field_verification.dart';
import '../debug/field_provenance.dart';

/// Method name on review drafts made by rule-first verification.
const ruleFirstMethod = 'gemini_field_verify';

/// One field as the rules read it, and whether cloud AI should look at it.
class FieldAssessment {
  const FieldAssessment({
    required this.key,
    required this.label,
    this.value,
    required this.need,
    required this.reason,
  });

  final String key, label;
  final String? value;
  final VerificationNeed need;

  /// Value-free code (reliable, uncertain, not_in_text, ocr_lookalike,
  /// low_confidence, date_unsure, missing).
  final String reason;
}

/// RULE-FIRST VERIFICATION. The rules' reading is the primary source.
/// [assess] decides, per field, whether the phone's reading is RELIABLE
/// (found, written in the document as read, its date written plainly, no
/// low-confidence OCR line and no OCR look-alike characters), NEEDS
/// VERIFICATION (uncertain, suspicious, not written as read) or MISSING.
/// Only the last two are sent ([request]), with the lines around each
/// value; [apply] turns cloud AI's decisions into suggestions:
///
/// | Rules              | Cloud AI               | Result                                   |
/// |--------------------|------------------------|------------------------------------------|
/// | reliable           | not asked              | preserved                                |
/// | needs verification | CONFIRMED              | kept, "checked by cloud AI"              |
/// | needs verification | CORRECTION_SUGGESTED   | kept; suggestion beside it; user decides |
/// | needs verification | INSUFFICIENT_EVIDENCE  | kept; needs review                       |
/// | missing            | MISSING_VALUE_FOUND    | empty; suggestion; user accepts/dismisses|
/// | missing            | INSUFFICIENT_EVIDENCE  | empty                                    |
/// | any                | no answer / failure    | unchanged                                |
///
/// Cloud AI never changes a value by itself, never touches a field it was
/// not asked about, and never replaces a value with nothing. A model's
/// confidence is never used as proof.
class RuleFirstVerification {
  RuleFirstVerification(this.record, this.extraction, {this.includeMissing = true})
      : _v = GroundingValidator(extraction.text, fromOcr: extraction.method == ExtractionMethod.ocr),
        _lines = extraction.text.split(RegExp(r'\r?\n'));

  final ExtractedRecord record;
  final TextExtractionResult extraction;

  /// Also ask for values the phone did not find.
  final bool includeMissing;
  final GroundingValidator _v;
  final List<String> _lines;

  bool get _ocr => extraction.method == ExtractionMethod.ocr;
  DocumentType? get _type => record.type.value;
  bool get _discharge => _type == DocumentType.dischargeSummary;

  /// Pipeline version of the request format (cache key part).
  static const pipelineVersion = 1;

  // ------------------------------------------------------------- catalogue

  static const _docText = {
    'title': 'Document title / heading',
    'doctor': 'Doctor',
    'hospital': 'Hospital / laboratory name',
    'patientName': 'Patient name',
    'patientAge': 'Patient age',
    'patientSex': 'Patient sex',
    'facilityLocation': 'Facility location',
    'department': 'Department (the labelled value, not a page heading)',
    'diagnosis': 'Diagnosis',
    'followUpInstructions': 'Follow-up instructions',
  };
  static const _docDates = {
    'date': 'Document date (collection / visit date)',
    'reportDate': 'Report date',
    'followUpDate': 'Follow-up date',
  };
  static const _dsText = {
    'ward': 'Ward',
    'briefHistory': 'Brief history',
    'presentingComplaints': 'Presenting complaints',
    'pastHistory': 'Past history',
    'hospitalCourse': 'Hospital course',
    'examination': 'On examination',
    'dischargeCondition': 'Condition at discharge',
  };
  static const _dsDates = {'admissionDate': 'Date of admission', 'dischargeDate': 'Date of discharge'};

  /// Fields worth asking for when the phone found nothing, by type.
  Set<String> get _wantedWhenMissing => {
        'doc.title',
        'doc.date',
        'doc.doctor',
        'doc.hospital',
        'doc.patientName',
        if (_type == DocumentType.labReport) ...['doc.reportDate', 'doc.patientAge', 'doc.patientSex', 'doc.department'],
        if (_discharge) ...[
          'doc.department',
          for (final k in _dsText.keys) 'discharge.$k',
          for (final k in _dsDates.keys) 'discharge.$k',
        ],
        if (_type == DocumentType.prescription || _type == DocumentType.doctorVisit) 'doc.diagnosis',
      };

  ExtractedField<String> _docTextField(String k) => switch (k) {
        'title' => record.title,
        'doctor' => record.doctor,
        'hospital' => record.hospital,
        'patientName' => record.patientName,
        'patientAge' => record.patientAge,
        'patientSex' => record.patientSex,
        'facilityLocation' => record.facilityLocation,
        'department' => record.department,
        'diagnosis' => record.diagnosis,
        _ => record.followUpInstructions,
      };

  ExtractedField<DateTime> _docDate(String k) => switch (k) {
        'date' => record.date,
        'reportDate' => record.reportDate,
        _ => record.followUpDate,
      };

  ExtractedField<String> _dsTextField(String k) {
    final d = record.discharge;
    return switch (k) {
      'ward' => d.ward,
      'briefHistory' => d.briefHistory,
      'presentingComplaints' => d.presentingComplaints,
      'pastHistory' => d.pastHistory,
      'hospitalCourse' => d.hospitalCourse,
      'examination' => d.examination,
      _ => d.dischargeCondition,
    };
  }

  ExtractedField<DateTime> _dsDate(String k) =>
      k == 'admissionDate' ? record.discharge.admissionDate : record.discharge.dischargeDate;

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String _dmy(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  // ---------------------------------------------------------- assessment

  /// OCR look-alike characters that change meaning: a standalone token
  /// made of l / I / | / 1 that is not a plain number or Roman numeral
  /// ("Grade ll MR"), a letter O or l inside a number ("1O.2", "5l"), and
  /// an ampersand glued to one word only ("LAD& RCA").
  static bool ocrSuspicious(String v) {
    for (final t in v.split(RegExp(r'[\s,;:()/]+'))) {
      if (RegExp(r'^[lI|1]{2,4}$').hasMatch(t) && !RegExp(r'^(?:1+|I{2,3})$').hasMatch(t)) return true;
      if (RegExp(r'\d[OoIl]|[OoIl]\d').hasMatch(t) && RegExp(r'^[\d.OoIl]+$').hasMatch(t)) return true;
    }
    return RegExp(r'\w&\s|\s&\w').hasMatch(v);
  }

  bool _lowConfidence(String v) {
    if (extraction.lowConfidenceLines.isEmpty) return false;
    final t = GroundingValidator.tight(v);
    if (t.length < 3) return false;
    return extraction.lowConfidenceLines.any((l) {
      final u = GroundingValidator.tight(l);
      return u.isNotEmpty && (u.contains(t) || t.contains(u));
    });
  }

  FieldAssessment _text(String key, String label, ExtractedField<String> f) {
    final v = f.value;
    if (v == null || v.trim().isEmpty) {
      return FieldAssessment(key: key, label: label, need: VerificationNeed.missing, reason: 'missing');
    }
    String? why;
    if (f.isUncertain) {
      why = 'uncertain';
    } else if (!_v.inSource(v)) {
      why = 'not_in_text';
    } else if (_ocr && _lowConfidence(v)) {
      why = 'low_confidence';
    } else if (_ocr && ocrSuspicious(v)) {
      why = 'ocr_lookalike';
    }
    return FieldAssessment(
      key: key,
      label: label,
      value: v,
      need: why == null ? VerificationNeed.reliable : VerificationNeed.needsVerification,
      reason: why ?? 'reliable',
    );
  }

  late final Map<DateTime, bool> _written = _datesWritten(extraction.text);

  static Map<DateTime, bool> _datesWritten(String text) {
    try {
      return RuleBasedMedicalExtractorDates.written(text);
    } catch (_) {
      return const {};
    }
  }

  FieldAssessment _date(String key, String label, ExtractedField<DateTime> f) {
    final d = f.value;
    if (d == null) return FieldAssessment(key: key, label: label, need: VerificationNeed.missing, reason: 'missing');
    final day = DateTime(d.year, d.month, d.day);
    final unsure = _written[day];
    final why = f.isUncertain
        ? 'uncertain'
        : unsure == null
            ? 'not_in_text'
            : unsure
                ? 'date_unsure'
                : null;
    return FieldAssessment(
      key: key,
      label: label,
      value: _ymd(d),
      need: why == null ? VerificationNeed.reliable : VerificationNeed.needsVerification,
      reason: why ?? 'reliable',
    );
  }

  FieldAssessment _item(String key, String label, String? v, ExtractedItem<Object?> i) {
    if (v == null || v.trim().isEmpty) {
      return FieldAssessment(key: key, label: label, need: VerificationNeed.missing, reason: 'missing');
    }
    final why = i.isUncertain
        ? 'uncertain'
        : !_v.inSource(v)
            ? 'not_in_text'
            : _ocr && ocrSuspicious(v)
                ? 'ocr_lookalike'
                : null;
    return FieldAssessment(
      key: key,
      label: label,
      value: v,
      need: why == null ? VerificationNeed.reliable : VerificationNeed.needsVerification,
      reason: why ?? 'reliable',
    );
  }

  static String _kindLabel(DischargeItemKind k) => switch (k) {
        DischargeItemKind.diagnosis => 'Diagnosis',
        DischargeItemKind.procedure => 'Procedure',
        DischargeItemKind.ecg => 'ECG',
        DischargeItemKind.echo => 'ECHO',
        DischargeItemKind.investigation => 'Investigation',
        DischargeItemKind.followUpInstruction => 'Discharge advice',
      };

  /// Every field this verification knows, with its need.
  late final List<FieldAssessment> assessments = () {
    final out = <FieldAssessment>[
      for (final MapEntry(:key, :value) in _docText.entries) _text('doc.$key', value, _docTextField(key)),
      for (final MapEntry(:key, :value) in _docDates.entries) _date('doc.$key', value, _docDate(key)),
    ];
    if (_discharge) {
      out.addAll([
        for (final MapEntry(:key, :value) in _dsText.entries) _text('discharge.$key', value, _dsTextField(key)),
        for (final MapEntry(:key, :value) in _dsDates.entries) _date('discharge.$key', value, _dsDate(key)),
      ]);
      final count = <DischargeItemKind, int>{};
      for (final i in record.discharge.items) {
        final kind = i.value.kind;
        final n = count[kind] = (count[kind] ?? -1) + 1;
        final base = 'discharge.${kind.dbValue}#$n';
        final label = '${_kindLabel(kind)} ${n + 1}';
        out.add(_item('$base.text', '$label (as written)', i.value.text, i));
        if (kind != DischargeItemKind.diagnosis && kind != DischargeItemKind.followUpInstruction) {
          if (i.value.detail != null) out.add(_item('$base.detail', '$label findings', i.value.detail, i));
        }
      }
      // Sections the phone found nothing for.
      for (final kind in const [
        DischargeItemKind.diagnosis,
        DischargeItemKind.procedure,
        DischargeItemKind.ecg,
        DischargeItemKind.echo,
      ]) {
        if (count.containsKey(kind)) continue;
        final base = 'discharge.${kind.dbValue}#0';
        final label = _kindLabel(kind);
        out.add(FieldAssessment(
          key: kind == DischargeItemKind.diagnosis || kind == DischargeItemKind.procedure ? '$base.text' : '$base.detail',
          label: kind == DischargeItemKind.diagnosis
              ? 'Diagnoses (one per line, as written)'
              : kind == DischargeItemKind.procedure
                  ? 'Procedure name, date and findings (as written)'
                  : '$label findings (as written)',
          need: VerificationNeed.missing,
          reason: 'missing',
        ));
      }
    }
    final labKeys = FieldKeys.labRowKeys(record.labResults.map((l) => l.value.testName));
    for (final (n, l) in record.labResults.indexed) {
      if (!l.isUncertain) continue;
      final k = labKeys[n];
      final name = l.value.testName;
      out.add(FieldAssessment(key: FieldKeys.lab(k, 'value'), label: '$name: result', value: l.value.value, // l10n-ignore: label sent to the model, not shown
          need: VerificationNeed.needsVerification, reason: 'uncertain'));
      out.add(FieldAssessment(key: FieldKeys.lab(k, 'unit'), label: '$name: unit', value: l.value.unit, // l10n-ignore: label sent to the model, not shown
          need: VerificationNeed.needsVerification, reason: 'uncertain'));
    }
    return out;
  }();

  /// What is sent: every field that needs verification, and (with
  /// [includeMissing]) the missing fields worth asking for.
  List<FieldAssessment> get toSend => [
        for (final a in assessments)
          if (a.need == VerificationNeed.needsVerification ||
              (includeMissing &&
                  a.need == VerificationNeed.missing &&
                  (_wantedWhenMissing.contains(a.key) || a.key.startsWith('discharge.') && a.key.contains('#'))))
            a,
      ];

  // ---------------------------------------------------------- evidence

  static const maxSnippetChars = 4000;

  bool _heading(String l) {
    final t = l.trim();
    if (t.isEmpty || t.length > 60) return false;
    final letters = t.replaceAll(RegExp('[^A-Za-z]'), '');
    return t.endsWith(':') || (letters.length >= 3 && letters == letters.toUpperCase());
  }

  int _pageOf(int line) {
    final starts = extraction.pageStartLines;
    if (starts.length < 2) return 1;
    var page = 1;
    for (final (i, s) in starts.indexed) {
      if (line + 1 >= s) page = i + 1;
    }
    return page;
  }

  static final _keywords = <String, RegExp>{
    'doc.title': RegExp(r'summary|report|prescription|profile|panel|screen', caseSensitive: false),
    'doc.date': RegExp(r'date|collected|visit', caseSensitive: false),
    'doc.reportDate': RegExp(r'report', caseSensitive: false),
    'doc.doctor': RegExp(r'dr\.?|doctor|consultant', caseSensitive: false),
    'doc.hospital': RegExp(r'hospital|clinic|lab|diagnostic|centre|center', caseSensitive: false),
    'doc.patientName': RegExp(r'name|patient', caseSensitive: false),
    'doc.patientAge': RegExp(r'age', caseSensitive: false),
    'doc.patientSex': RegExp(r'sex|gender', caseSensitive: false),
    'doc.department': RegExp(r'dept|department', caseSensitive: false),
    'doc.diagnosis': RegExp(r'diagnos|imp\b|impression', caseSensitive: false),
    'discharge.ward': RegExp(r'ward', caseSensitive: false),
    'discharge.admissionDate': RegExp(r'doa|admission|admitted', caseSensitive: false),
    'discharge.dischargeDate': RegExp(r'dod|discharge', caseSensitive: false),
    'discharge.briefHistory': RegExp(r'history', caseSensitive: false),
    'discharge.presentingComplaints': RegExp(r'complain|c/o', caseSensitive: false),
    'discharge.pastHistory': RegExp(r'past', caseSensitive: false),
    'discharge.hospitalCourse': RegExp(r'course', caseSensitive: false),
    'discharge.examination': RegExp(r'examination|o/e', caseSensitive: false),
    'discharge.dischargeCondition': RegExp(r'condition', caseSensitive: false),
    'discharge.diagnosis#0.text': RegExp(r'diagnos', caseSensitive: false),
    'discharge.procedure#0.text': RegExp(r'procedure|done', caseSensitive: false),
    'discharge.ecg#0.detail': RegExp(r'ecg|ekg', caseSensitive: false),
    'discharge.echo#0.detail': RegExp(r'echo', caseSensitive: false),
  };

  /// The lines around [a]'s value (or label), the nearest headings above
  /// and the page. A missing value with no label anywhere gets the start
  /// of the document (a targeted broader check), capped.
  FieldToVerify evidenceFor(FieldAssessment a) {
    var at = -1;
    var span = 1;
    final v = a.value;
    if (v != null && v.trim().isNotEmpty) {
      final first = v.split('\n').first;
      final key = GroundingValidator.tight(first.length > 30 ? first.substring(0, 30) : first);
      if (key.length >= 2) {
        at = _lines.indexWhere((l) => GroundingValidator.tight(l).contains(key));
        if (at < 0 && a.key.contains('date')) {
          // A date: the line where that day is written.
          final d = DateTime.tryParse(v);
          if (d != null) {
            at = _lines.indexWhere((l) => _datesWritten(l).keys.any((x) => x.year == d.year && x.month == d.month && x.day == d.day));
          }
        }
      }
      span = '\n'.allMatches(v).length + 1;
    }
    if (at < 0) {
      final kw = _keywords[a.key];
      if (kw != null) at = _lines.indexWhere(kw.hasMatch);
      span = a.need == VerificationNeed.missing ? 8 : 1;
    }
    String text;
    var headings = <String>[];
    int? page;
    if (at < 0) {
      final all = _lines.join('\n');
      text = all.length > maxSnippetChars ? all.substring(0, maxSnippetChars) : all;
    } else {
      final from = (at - 2).clamp(0, _lines.length);
      final to = (at + span + 2).clamp(0, _lines.length);
      text = _lines.sublist(from, to).join('\n');
      if (text.length > maxSnippetChars) text = text.substring(0, maxSnippetChars);
      for (var i = at - 1; i >= 0 && headings.length < 2; i--) {
        if (_heading(_lines[i])) headings = [_lines[i].trim(), ...headings];
      }
      page = _pageOf(at);
    }
    return FieldToVerify(
      fieldName: a.key,
      label: a.label,
      existingValue: v,
      sourceText: text,
      page: page,
      headings: headings,
      reason: a.reason,
    );
  }

  FieldVerificationRequest request() => FieldVerificationRequest(
        documentType: _type?.name,
        fields: [for (final a in toSend) evidenceFor(a)],
      );

  // -------------------------------------------------------------- merge

  /// Applies [reply] to [record] (see the table above). [previousReviews]
  /// are kept; a field's new draft replaces an older one for the same key.
  RuleFirstOutcome apply(
    FieldVerificationReply reply, {
    Map<String, FieldReview> previousReviews = const {},
    ExtractedRecord? gemini,
  }) {
    final sent = {for (final a in toSend) a.key: a};
    final byKey = {for (final r in reply.results) r.fieldName: r};
    final reviews = {...previousReviews};
    var r = record;
    final applied = <String, VerificationDecision>{};
    for (final a in sent.values) {
      final res = byKey[a.key];
      // No answer for a field: as if the evidence was insufficient.
      var d = res?.decision ?? VerificationDecision.insufficientEvidence;
      // A "correction" to the same calendar day (written differently from
      // the phone's yyyy-mm-dd) is agreement, not a conflict.
      if (d == VerificationDecision.correctionSuggested && _isDateKey(a.key) && a.value != null) {
        final s = _parseDate(res!.suggestedValue!);
        final e = DateTime.tryParse(a.value!);
        if (s != null && e != null && s.year == e.year && s.month == e.month && s.day == e.day) {
          d = VerificationDecision.confirmed;
        }
      }
      applied[a.key] = d;
      if (a.need == VerificationNeed.missing && d != VerificationDecision.missingValueFound) continue;
      final review = FieldReview(
        fieldKey: a.key,
        status: switch (d) {
          VerificationDecision.confirmed => FieldReviewStatus.geminiVerified,
          VerificationDecision.correctionSuggested => FieldReviewStatus.conflicting,
          _ => FieldReviewStatus.needsReview,
        },
        originalValue: a.value,
        suggestedValue: d == VerificationDecision.confirmed ? null : res?.suggestedValue,
        suggestionSource: d == VerificationDecision.confirmed || res?.suggestedValue == null ? null : SuggestionSource.cloud,
        evidenceText: res?.evidence,
        reason: switch (d) {
          VerificationDecision.confirmed => 'gemini_confirmed',
          VerificationDecision.correctionSuggested => 'gemini_correction_suggested',
          VerificationDecision.missingValueFound => 'gemini_missing_value_found',
          VerificationDecision.insufficientEvidence => 'gemini_insufficient_evidence',
        },
        method: ruleFirstMethod,
      );
      final next = _applyOne(r, a, d, d == VerificationDecision.confirmed ? null : res?.suggestedValue);
      if (next == null) {
        // A suggestion the app cannot place (e.g. an unreadable date):
        // nothing changes; the value stays to check.
        applied[a.key] = VerificationDecision.insufficientEvidence;
        if (a.need != VerificationNeed.missing) {
          r = _applyOne(r, a, VerificationDecision.insufficientEvidence, null) ?? r;
          reviews[a.key] = FieldReview(
            fieldKey: a.key,
            status: FieldReviewStatus.needsReview,
            originalValue: a.value,
            evidenceText: review.evidenceText,
            reason: 'gemini_insufficient_evidence',
            method: ruleFirstMethod,
          );
        }
        continue;
      }
      r = next;
      reviews[a.key] = review;
    }
    // Full mode: cloud AI's own reading of every field.
    final added = <String>[];
    final reliableDiffers = <({String key, String rule, String gemini})>[];
    var reliableAgrees = 0;
    if (gemini != null) {
      final g = flattenRecord(gemini);
      final found = {for (final e in applied.entries) if (e.value == VerificationDecision.missingValueFound) e.key};
      final missingKinds = <DischargeItemKind>{};
      for (final a in assessments) {
        final gv = g[a.key];
        if (a.need == VerificationNeed.reliable) {
          // Never changed; only recorded for analysis (debugger, benchmark).
          if (gv == null || !gv.present) continue;
          if (GroundingValidator.sameValue(a.value!, gv.value!) || a.value!.trim() == gv.value!.trim()) {
            reliableAgrees++;
          } else {
            reliableDiffers.add((key: a.key, rule: a.value!, gemini: gv.value!));
          }
          continue;
        }
        if (a.need != VerificationNeed.missing || found.contains(a.key)) continue;
        final m = RegExp(r'^discharge\.(\w+)#0\.').firstMatch(a.key);
        if (m != null) {
          // A whole section the phone missed: every row cloud AI read.
          final kind = DischargeItemKind.fromDb(m[1]);
          if (kind != null && gemini.discharge.of(kind).isNotEmpty) missingKinds.add(kind);
          continue;
        }
        if (gv == null || !gv.present) continue;
        final next = _applyOne(r, a, VerificationDecision.missingValueFound, gv.value);
        if (next == null) continue;
        r = next;
        added.add(a.key);
        reviews[a.key] = FieldReview(
          fieldKey: a.key,
          status: FieldReviewStatus.needsReview,
          suggestedValue: gv.value,
          suggestionSource: SuggestionSource.cloud,
          reason: 'gemini_full_extraction_added',
          method: ruleFirstMethod,
        );
      }
      if (missingKinds.isNotEmpty) {
        final items = [
          ...r.discharge.items.where((i) => !(missingKinds.contains(i.value.kind) && i.suggested)),
          for (final kind in missingKinds)
            for (final i in gemini.discharge.of(kind))
              ExtractedItem(i.value, uncertainReason: _addedReason, suggested: true),
        ];
        r = r.copyWith(discharge: r.discharge.mapText((t) => t, items: items));
        for (final kind in missingKinds) {
          added.add('discharge.${kind.dbValue}#*');
        }
      }
    }
    return RuleFirstOutcome(
      record: r,
      reviews: reviews,
      sent: sent.values.toList(),
      decisions: applied,
      reply: reply,
      gemini: gemini,
      addedByGemini: added,
      reliableDiffers: reliableDiffers,
      reliableAgrees: reliableAgrees,
    );
  }

  /// [r] with [d] applied to one field (independent reconciliation; the
  /// decision comes from the app's own comparison). [auto]: a discovery with
  /// enough evidence goes in as a value, not a suggestion. Null when the
  /// suggestion cannot be placed.
  ExtractedRecord? applyDecision(ExtractedRecord r, FieldAssessment a, VerificationDecision d, String? suggestion,
          {bool auto = false}) =>
      _applyOne(r, a, d, suggestion, auto: auto);

  static String suggestionReason(String v) => _suggestReason(v);

  static String get _checkReason => currentL10n.rfCheckReason;
  static String _suggestReason(String v) => currentL10n.rfSuggestionReason(v);
  static String get _foundReason => currentL10n.rfFoundReason;
  static String get _addedReason => currentL10n.rfAddedReason;

  static bool _isDateKey(String k) =>
      k == 'doc.date' || k == 'doc.reportDate' || k == 'doc.followUpDate' || k == 'discharge.admissionDate' ||
      k == 'discharge.dischargeDate' || k.endsWith('.date');

  DateTime? _parseDate(String s) {
    final iso = DateTime.tryParse(s.trim());
    if (iso != null) return DateTime(iso.year, iso.month, iso.day);
    final w = _datesWritten(s);
    if (w.length == 1) return w.keys.single;
    // A bare date as written in Indian documents: day first.
    final m = RegExp(r'^\s*(\d{1,2})[./-](\d{1,2})[./-](\d{4})\s*$').firstMatch(s);
    if (m == null) return null;
    final day = int.parse(m[1]!), month = int.parse(m[2]!), year = int.parse(m[3]!);
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final d = DateTime(year, month, day);
    return d.month == month ? d : null;
  }

  /// [r] with decision [d] applied to field [a]; null when a suggestion
  /// cannot be placed.
  ExtractedRecord? _applyOne(ExtractedRecord r, FieldAssessment a, VerificationDecision d, String? suggestion,
      {bool auto = false}) {
    ExtractedField<String> text(ExtractedField<String> f) => switch (d) {
          VerificationDecision.confirmed => f.value == null ? f : ExtractedField.found(f.value!, confidence: f.confidence),
          VerificationDecision.correctionSuggested => ExtractedField.uncertain(f.value!,
              reason: _suggestReason(suggestion!), alternative: suggestion, alternativeSource: SuggestionSource.cloud),
          VerificationDecision.insufficientEvidence =>
            f.value == null ? f : ExtractedField.uncertain(f.value!, reason: f.reason ?? _checkReason),
          VerificationDecision.missingValueFound =>
            auto ? ExtractedField.found(suggestion!) : ExtractedField.suggestedOnly(suggestion!, reason: _foundReason),
        };
    ExtractedField<DateTime>? date(ExtractedField<DateTime> f) {
      final s = suggestion == null ? null : _parseDate(suggestion);
      return switch (d) {
        VerificationDecision.confirmed => f.value == null ? f : ExtractedField.found(f.value!),
        VerificationDecision.correctionSuggested => s == null
            ? null
            : ExtractedField.uncertain(f.value!,
                reason: _suggestReason(_dmy(s)), alternative: s, alternativeSource: SuggestionSource.cloud),
        VerificationDecision.insufficientEvidence =>
          f.value == null ? f : ExtractedField.uncertain(f.value!, reason: f.reason ?? _checkReason),
        VerificationDecision.missingValueFound => s == null
            ? null
            : auto
                ? ExtractedField.found(s)
                : ExtractedField.suggestedOnly(s, reason: _foundReason),
      };
    }

    final k = a.key;
    if (k.startsWith('doc.')) {
      final n = k.substring(4);
      if (_docText.containsKey(n)) {
        final f = text(_docTextField(n));
        return switch (n) {
          'title' => r.copyWith(title: f),
          'doctor' => r.copyWith(doctor: f),
          'hospital' => r.copyWith(hospital: f),
          'patientName' => r.copyWith(patientName: f),
          'patientAge' => r.copyWith(patientAge: f),
          'patientSex' => r.copyWith(patientSex: f),
          'facilityLocation' => r.copyWith(facilityLocation: f),
          'department' => r.copyWith(department: f),
          'diagnosis' => r.copyWith(diagnosis: f),
          _ => r.copyWith(followUpInstructions: f),
        };
      }
      final f = date(_docDate(n));
      if (f == null) return null;
      return switch (n) {
        'date' => r.copyWith(date: f),
        'reportDate' => r.copyWith(reportDate: f),
        _ => r.copyWith(followUpDate: f),
      };
    }
    if (k.startsWith('discharge.') && !k.contains('#')) {
      final n = k.substring(10);
      final ds = r.discharge;
      ExtractedDischarge with_({ExtractedField<String>? t, ExtractedField<DateTime>? dt}) => ExtractedDischarge(
            admissionDate: n == 'admissionDate' ? dt! : ds.admissionDate,
            dischargeDate: n == 'dischargeDate' ? dt! : ds.dischargeDate,
            ward: n == 'ward' ? t! : ds.ward,
            briefHistory: n == 'briefHistory' ? t! : ds.briefHistory,
            presentingComplaints: n == 'presentingComplaints' ? t! : ds.presentingComplaints,
            pastHistory: n == 'pastHistory' ? t! : ds.pastHistory,
            hospitalCourse: n == 'hospitalCourse' ? t! : ds.hospitalCourse,
            examination: n == 'examination' ? t! : ds.examination,
            vitals: ds.vitals,
            dischargeCondition: n == 'dischargeCondition' ? t! : ds.dischargeCondition,
            items: ds.items,
          );
      if (_dsText.containsKey(n)) return r.copyWith(discharge: with_(t: text(_dsTextField(n))));
      final f = date(_dsDate(n));
      return f == null ? null : r.copyWith(discharge: with_(dt: f));
    }
    if (k.startsWith('discharge.')) return _applyItem(r, a, d, suggestion, auto: auto);
    if (k.startsWith('lab:')) return _applyLab(r, a, d, suggestion, auto: auto);
    return r;
  }

  ExtractedRecord? _applyItem(ExtractedRecord r, FieldAssessment a, VerificationDecision d, String? suggestion,
      {bool auto = false}) {
    final m = RegExp(r'^discharge\.(\w+)#(\d+)\.(text|detail|date)$').firstMatch(a.key);
    final kind = DischargeItemKind.fromDb(m?[1]);
    if (m == null || kind == null) return null;
    final n = int.parse(m[2]!);
    final part = m[3]!;
    final items = [...r.discharge.items];
    var seen = -1;
    final at = items.indexWhere((i) => i.value.kind == kind && ++seen == n);
    ExtractedRecord withItems(List<ExtractedItem<DischargeItem>> xs) => r.copyWith(
          discharge: ExtractedDischarge(
            admissionDate: r.discharge.admissionDate,
            dischargeDate: r.discharge.dischargeDate,
            ward: r.discharge.ward,
            briefHistory: r.discharge.briefHistory,
            presentingComplaints: r.discharge.presentingComplaints,
            pastHistory: r.discharge.pastHistory,
            hospitalCourse: r.discharge.hospitalCourse,
            examination: r.discharge.examination,
            vitals: r.discharge.vitals,
            dischargeCondition: r.discharge.dischargeCondition,
            items: xs,
          ),
        );
    if (at < 0) {
      // A section the phone did not find: suggested rows, kept only if the
      // user confirms them.
      if (d != VerificationDecision.missingValueFound || suggestion == null) return r;
      final lines = kind == DischargeItemKind.diagnosis
          ? [for (final l in suggestion.split('\n')) if (l.trim().isNotEmpty) l.trim()]
          : [suggestion.trim()];
      return withItems([
        ...items,
        for (final l in lines)
          ExtractedItem(
            DischargeItem(
              kind: kind,
              text: part == 'text' ? l : _kindLabel(kind),
              detail: part == 'detail' ? l : null,
            ),
            uncertainReason: auto ? null : _foundReason,
            suggested: !auto,
          ),
      ]);
    }
    final item = items[at];
    final v = item.value;
    if (auto && d == VerificationDecision.missingValueFound) {
      // The row's empty part, from the same printed row.
      items[at] = item.withValue(
        DischargeItem(
          kind: v.kind,
          text: v.text,
          detail: part == 'detail' ? suggestion : v.detail,
          date: part == 'date' ? DateTime.tryParse(suggestion ?? '') ?? v.date : v.date,
          stage: v.stage,
          page: v.page,
        ),
        uncertainReason: item.uncertainReason,
      );
      return withItems(items);
    }
    switch (d) {
      case VerificationDecision.confirmed:
        items[at] = ExtractedItem(v, alternatives: item.alternatives, alternativeSource: item.alternativeSource);
      case VerificationDecision.insufficientEvidence:
        items[at] = item.withValue(v, uncertainReason: item.uncertainReason ?? _checkReason);
      case VerificationDecision.correctionSuggested:
      case VerificationDecision.missingValueFound:
        items[at] = ExtractedItem(
          v,
          uncertainReason: _suggestReason(suggestion!),
          alternatives: {...item.alternatives, part: suggestion},
          alternativeSource: SuggestionSource.cloud,
          unreadable: item.unreadable,
        );
    }
    return withItems(items);
  }

  ExtractedRecord? _applyLab(ExtractedRecord r, FieldAssessment a, VerificationDecision d, String? suggestion,
      {bool auto = false}) {
    final labs = [...r.labResults];
    final keys = FieldKeys.labRowKeys(labs.map((l) => l.value.testName));
    final dot = a.key.lastIndexOf('.');
    final i = keys.indexOf(a.key.substring(0, dot));
    if (i < 0) return null;
    final part = a.key.substring(dot + 1);
    final item = labs[i];
    if (auto && d == VerificationDecision.missingValueFound) {
      final v = item.value;
      labs[i] = item.withValue(
        LabResult(
          testName: v.testName,
          value: part == 'value' ? suggestion : v.value,
          unit: part == 'unit' ? suggestion : v.unit,
          referenceRange: part == 'range' ? suggestion : v.referenceRange,
          flag: v.flag,
          method: part == 'method' ? suggestion : v.method,
          page: v.page,
        ),
        uncertainReason: item.uncertainReason,
      );
      return r.copyWith(labResults: labs);
    }
    switch (d) {
      case VerificationDecision.confirmed:
        // The row stays to check until both its result and unit are
        // confirmed; the review draft records each.
        return r;
      case VerificationDecision.insufficientEvidence:
        return r;
      case VerificationDecision.correctionSuggested:
      case VerificationDecision.missingValueFound:
        labs[i] = ExtractedItem(
          item.value,
          uncertainReason: item.uncertainReason ?? _suggestReason(suggestion!),
          alternatives: {...item.alternatives, part: suggestion!},
          alternativeSource: SuggestionSource.cloud,
          unreadable: item.unreadable,
        );
        return r.copyWith(labResults: labs);
    }
  }
}

/// What rule-first verification did to one record.
class RuleFirstOutcome {
  const RuleFirstOutcome({
    required this.record,
    required this.reviews,
    required this.sent,
    required this.decisions,
    required this.reply,
    this.gemini,
    this.addedByGemini = const [],
    this.reliableDiffers = const [],
    this.reliableAgrees = 0,
  });

  /// Full mode: cloud AI's own reading of every field (never applied).
  final ExtractedRecord? gemini;

  /// Fields (or whole discharge sections, `discharge.<kind>#*`) the phone
  /// missed that were added as suggestions from the full reading.
  final List<String> addedByGemini;

  /// Reliable phone values where the full reading differs: kept as read,
  /// recorded for analysis only.
  final List<({String key, String rule, String gemini})> reliableDiffers;
  final int reliableAgrees;

  /// The rules' record with the decisions applied (values never replaced).
  final ExtractedRecord record;
  final Map<String, FieldReview> reviews;
  final List<FieldAssessment> sent;
  final Map<String, VerificationDecision> decisions;
  final FieldVerificationReply reply;

  int count(VerificationDecision d) => decisions.values.where((x) => x == d).length;

  /// Values the phone read that now wait for the user (a suggestion or
  /// not enough evidence).
  int get toReview => [
        for (final a in sent)
          if (a.need == VerificationNeed.needsVerification &&
              decisions[a.key] != VerificationDecision.confirmed)
            a,
      ].length;

  /// The record if the user accepted every suggestion (benchmark only).
  ExtractedRecord acceptAll() => acceptAllSuggestions(record);
}

/// [r] with every cloud suggestion taken (alternatives and suggested-only
/// values become the value; suggested rows confirmed). Benchmark only: the
/// app never does this by itself.
ExtractedRecord acceptAllSuggestions(ExtractedRecord r) {
  ExtractedField<T> f<T extends Object>(ExtractedField<T> x) =>
      x.alternativeSource == SuggestionSource.cloud && x.alternative != null ? ExtractedField.found(x.alternative as T) : x;
  ExtractedItem<DischargeItem> item(ExtractedItem<DischargeItem> i) {
    final alt = i.alternatives;
    if (i.alternativeSource != SuggestionSource.cloud || alt.isEmpty) {
      return i.suggested ? ExtractedItem(i.value) : i;
    }
    final v = i.value;
    return ExtractedItem(DischargeItem(
      kind: v.kind,
      text: alt['text'] ?? v.text,
      detail: alt['detail'] ?? v.detail,
      date: v.date,
      stage: v.stage,
      page: v.page,
    ));
  }

  final d = r.discharge;
  return r.copyWith(
    title: f(r.title),
    date: f(r.date),
    reportDate: f(r.reportDate),
    doctor: f(r.doctor),
    hospital: f(r.hospital),
    patientName: f(r.patientName),
    patientAge: f(r.patientAge),
    patientSex: f(r.patientSex),
    facilityLocation: f(r.facilityLocation),
    department: f(r.department),
    diagnosis: f(r.diagnosis),
    followUpDate: f(r.followUpDate),
    followUpInstructions: f(r.followUpInstructions),
    labResults: [
      for (final l in r.labResults)
        l.alternativeSource == SuggestionSource.cloud && l.alternatives.isNotEmpty
            ? ExtractedItem(LabResult(
                testName: l.value.testName,
                value: l.alternatives['value'] ?? l.value.value,
                unit: l.alternatives['unit'] ?? l.value.unit,
                referenceRange: l.alternatives['range'] ?? l.value.referenceRange,
                flag: l.value.flag,
                method: l.alternatives['method'] ?? l.value.method,
                page: l.value.page,
              ))
            : l.suggested
                ? ExtractedItem(l.value)
                : l,
    ],
    medicines: [for (final m in r.medicines) m.suggested ? ExtractedItem(m.value) : m],
    otherDetails: [
      for (final o in r.otherDetails)
        o.alternativeSource == SuggestionSource.cloud && o.alternatives['value'] != null
            ? ExtractedItem(OtherDetail(label: o.value.label, value: o.alternatives['value']!, section: o.value.section, page: o.value.page))
            : o.suggested
                ? ExtractedItem(o.value)
                : o,
    ],
    discharge: ExtractedDischarge(
      admissionDate: f(d.admissionDate),
      dischargeDate: f(d.dischargeDate),
      ward: f(d.ward),
      briefHistory: f(d.briefHistory),
      presentingComplaints: f(d.presentingComplaints),
      pastHistory: f(d.pastHistory),
      hospitalCourse: f(d.hospitalCourse),
      examination: f(d.examination),
      vitals: d.vitals,
      dischargeCondition: f(d.dischargeCondition),
      items: [for (final i in d.items) item(i)],
    ),
  );
}

/// [r] as the review screen shows it before the user decides anything:
/// suggested rows not yet confirmed are not values (benchmark scoring).
ExtractedRecord withoutPendingSuggestions(ExtractedRecord r) => r.copyWith(
      labResults: [for (final l in r.labResults) if (!l.suggested) l],
      medicines: [for (final m in r.medicines) if (!m.suggested) m],
      otherDetails: [for (final o in r.otherDetails) if (!o.suggested) o],
      discharge: r.discharge.mapText((t) => t, items: [for (final i in r.discharge.items) if (!i.suggested) i]),
    );

/// Access to the rules' written-date finder without exposing the
/// extractor's internals here.
abstract final class RuleBasedMedicalExtractorDates {
  static Map<DateTime, bool> written(String text) => RuleBasedMedicalExtractor.datesWritten(text);
}
