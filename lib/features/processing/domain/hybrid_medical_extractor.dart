import 'dart:async';

import '../../../core/security/app_logger.dart';
import '../../documents/domain/document_date_kind.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/domain/field_review.dart';
import '../../documents/domain/medical_details.dart';
import '../../trends/domain/lab_values.dart';
import 'document_classifier.dart';
import 'extracted_record.dart';
import 'grounding_validator.dart';
import 'llm_client.dart';
import 'medical_info_extractor.dart';
import 'record_checks.dart';
import '../../../l10n/l10n.dart';

/// Rules + LLM + deterministic validation.
///
/// Runs both extractors on the same text and merges field by field:
/// - A. both agree: kept (FOUND only if neither had doubts).
/// - B. only the rules found it: kept if written in the document.
/// - C. only the LLM found it: kept if written in the document (the LLM
///   extractor already grounds its values; checked again here).
/// - D. they disagree: the value the document supports wins; if both are
///   supported, UNCERTAIN for the user to decide. Never picked silently.
/// - E. neither found it: MISSING.
/// Then type checks (medicine vs lab row, pharmacy vs hospital, document vs
/// follow-up date). A model failure (timeout, bad JSON, empty reply) falls
/// back to the rules; a rules failure still returns a valid empty record.
///
/// The result is a suggestion: it must be verified by the user before it is
/// saved. Nothing is logged except counts.
class HybridMedicalExtractor implements MedicalInfoExtractor {
  HybridMedicalExtractor({
    required this.rules,
    required this.llm,
    this.classifier = const DocumentClassifier(),
    this.llmTimeout,
    this.skipLlm,
  });

  final MedicalInfoExtractor rules;

  /// Any LLM-backed extractor (e.g. Ollama in the benchmarks).
  final MedicalInfoExtractor llm;
  final DocumentClassifier classifier;

  /// Upper bound for the LLM; the rules result is used when it runs out.
  final Duration? llmTimeout;

  /// Completes when the user chooses not to wait for the LLM any longer;
  /// the rules result is then used straight away.
  final Future<void>? skipLlm;

  @override
  String get name => 'Hybrid';

  @override
  bool get sendsDataOffDevice => rules.sendsDataOffDevice || llm.sendsDataOffDevice;

  @override
  Future<ExtractorOutput> extract(String text, {ExtractionContext context = const ExtractionContext()}) async {
    ExtractorOutput? r;
    try {
      r = await rules.extract(text, context: context);
    } catch (e) {
      AppLogger.error('hybrid_rules', e);
    }

    ExtractorOutput? l;
    String? llmFailure;
    LlmFailure? failureKind;
    String? llmError;
    try {
      var pending = llm.extract(text, context: context);
      if (llmTimeout case final t?) pending = pending.timeout(t);
      if (skipLlm case final skip?) {
        pending = Future.any([pending, skip.then<ExtractorOutput>((_) => throw const _Skipped())]);
      }
      l = await pending;
      if (l.record.fieldCount == 0) {
        l = null;
        failureKind = LlmFailure.empty;
        llmFailure = currentL10n.rvAiEmpty;
      }
    } on TimeoutException {
      failureKind = LlmFailure.timeout;
      llmFailure = currentL10n.rvAiTimeout;
    } on _Skipped {
      failureKind = LlmFailure.skipped;
      llmFailure = currentL10n.rvAiSkipped;
    } on LlmException catch (e) {
      AppLogger.error('hybrid_llm', e);
      // parseJsonObject's messages: the reply was not (valid) JSON.
      failureKind = e.message.contains('JSON') ? LlmFailure.malformed : LlmFailure.error;
      llmError = e.message;
      llmFailure = currentL10n.rvAiFailed;
    } catch (e) {
      AppLogger.error('hybrid_llm', e);
      // A reply in an unexpected shape (wrong types) is malformed output.
      failureKind = e is TypeError || e is FormatException ? LlmFailure.malformed : LlmFailure.error;
      llmFailure = currentL10n.rvAiFailed;
    }

    if (l == null) {
      final record = r?.record ?? const ExtractedRecord.empty();
      return ExtractorOutput(
        record: record,
        rejectedValues: r?.rejectedValues ?? 0,
        fallbackReason: r == null ? currentL10n.rvExtractionFailed : llmFailure,
        llmFailure: failureKind,
        llmError: llmError,
        decisions: {for (final f in _fieldNames) f: _soloDecision(_present(record, f), DecisionSource.rules)},
      );
    }
    final merged = _Merge(
      text,
      context,
      classifier.classify(text),
      r?.record ?? const ExtractedRecord(type: ExtractedField.missing()),
      l.record,
    ).run();
    AppLogger.event(
      'hybrid_merged fields=${merged.record.fieldCount} uncertain=${merged.record.uncertainCount} '
      'rejected=${merged.rejected + l.rejectedValues}',
    );
    return ExtractorOutput(
      record: merged.record,
      rejectedValues: merged.rejected + l.rejectedValues + (r?.rejectedValues ?? 0),
      truncated: l.truncated,
      rawReply: l.rawReply,
      decisions: merged.decisions,
      fallbackReason: r == null
          ? 'Built-in rules failed; only AI values checked against the document are shown.'
          : null,
    );
  }

  /// The merge on its own, for a rules record and an LLM record already
  /// read from [text]. Used by the app's cloud reading, so the production
  /// result follows the same per-field rules as this extractor.
  static ExtractorOutput merge(
    String text,
    ExtractedRecord rules,
    ExtractedRecord llm, {
    ExtractionContext context = const ExtractionContext(),
    int llmRejected = 0,
    DocumentClassifier classifier = const DocumentClassifier(),
  }) {
    final m = _Merge(text, context, classifier.classify(text), rules, llm).run();
    return ExtractorOutput(record: m.record, rejectedValues: m.rejected + llmRejected, decisions: m.decisions);
  }

  static const _fieldNames = [
    'type', 'date', 'reportDate', 'doctor', 'hospital', 'facilityLocation', 'patient', 'patientAge', 'patientSex', //
    'department', 'diagnosis', 'notes', //
    'followUpDate', 'followUpTime', 'followUpInstructions', 'testsOrdered', 'title', 'medicines', 'labResults', 'imaging', 'bill',
  ];

  static bool _present(ExtractedRecord r, String f) => switch (f) {
    'medicines' => r.medicines.isNotEmpty,
    'labResults' => r.labResults.isNotEmpty,
    'type' => r.type.isFound,
    'date' => !r.date.isMissing,
    'doctor' => !r.doctor.isMissing,
    'hospital' => !r.hospital.isMissing,
    'patient' => !r.patientName.isMissing,
    'patientAge' => !r.patientAge.isMissing,
    'patientSex' => !r.patientSex.isMissing,
    'facilityLocation' => !r.facilityLocation.isMissing,
    'reportDate' => !r.reportDate.isMissing,
    'department' => !r.department.isMissing,
    'diagnosis' => !r.diagnosis.isMissing,
    'notes' => !r.notes.isMissing,
    'followUpDate' => !r.followUpDate.isMissing,
    'followUpTime' => !r.followUpTime.isMissing,
    'followUpInstructions' => !r.followUpInstructions.isMissing,
    'testsOrdered' => !r.testsOrdered.isMissing,
    'title' => !r.title.isMissing,
    'imaging' => !r.imaging.isMissing,
    'bill' => !r.bill.isMissing,
    _ => false,
  };

  static FieldDecision _soloDecision(bool present, DecisionSource s) => present
      ? FieldDecision(s, DecisionValidation.grounded, 'AI unavailable')
      : const FieldDecision(DecisionSource.none, DecisionValidation.missing);
}

class _Skipped implements Exception {
  const _Skipped();
}

/// One merge of a rules record and an LLM record over the same text.
class _Merge {
  _Merge(this.text, this.ctx, this.cls, this.r, this.l) : v = GroundingValidator(text, fromOcr: ctx.fromOcr);

  final String text;
  final ExtractionContext ctx;
  final Classification cls;
  final ExtractedRecord r;
  final ExtractedRecord l;
  final GroundingValidator v;
  final decisions = <String, FieldDecision>{};
  int rejected = 0;

  static String get _conflict => currentL10n.rvReasonConflict;
  static String get _notInText => currentL10n.rvReasonNotInText;

  ({ExtractedRecord record, Map<String, FieldDecision> decisions, int rejected}) run() {
    final type = _type();
    // On an appointment slip the appointment date is both the document
    // date and the next visit.
    final appointment = type.value == DocumentType.appointment;
    var date = _date('date', r.date, l.date, appointment ? null : r.followUpDate);
    final followUpDate = _date('followUpDate', r.followUpDate, l.followUpDate, null);
    // A document date equal to the follow-up date is often the follow-up
    // read twice. Never let it pass as the document date unchecked.
    if (!appointment &&
        date.value != null &&
        followUpDate.value != null &&
        _sameDay(date.value!, followUpDate.value!)) {
      date = ExtractedField.uncertain(date.value!, reason: currentL10n.rvReasonMaybeFollowUpDate);
    }
    var hospital = _text('hospital', r.hospital, l.hospital);
    // A lab or scan centre is the right facility for a lab or imaging
    // report; elsewhere it may be a pharmacy/lab printed on the page.
    final labOrScan = type.isFound && const {DocumentType.labReport, DocumentType.scan}.contains(type.value);
    if (hospital.value case final h? when !labOrScan && _notAHospital.hasMatch(h)) {
      hospital = ExtractedField.uncertain(h, reason: currentL10n.rvReasonMaybePharmacy);
    }
    final labs = _labs();
    final meds = _medicines(labs);
    final record = ExtractedRecord(
      type: type,
      title: _text('title', r.title, l.title),
      date: date,
      dateKind: _dateKind(date),
      doctor: _text('doctor', r.doctor, l.doctor),
      // The role comes only from a label written in the document.
      doctorRole: r.doctorRole ?? l.doctorRole,
      doctorSourceLabel: r.doctorRole != null ? r.doctorSourceLabel : l.doctorSourceLabel,
      hospital: hospital,
      patientName: _text('patient', r.patientName, l.patientName),
      patientAge: _text('patientAge', r.patientAge, l.patientAge),
      patientSex: _text('patientSex', r.patientSex, l.patientSex),
      facilityLocation: _text('facilityLocation', r.facilityLocation, l.facilityLocation),
      reportDate: _date('reportDate', r.reportDate, l.reportDate, null),
      department: _text('department', r.department, l.department),
      diagnosis: _text('diagnosis', r.diagnosis, l.diagnosis),
      notes: _text('notes', r.notes, l.notes),
      followUpDate: followUpDate,
      followUpTime: _time(r.followUpTime, l.followUpTime, followUpDate),
      followUpInstructions: _text('followUpInstructions', r.followUpInstructions, l.followUpInstructions),
      testsOrdered: _text('testsOrdered', r.testsOrdered, l.testsOrdered),
      medicines: meds,
      labResults: labs,
      imaging: _imaging(),
      bill: _bill(),
      // The AI reply has no discharge details: the rules' reading (each
      // value from its own printed label) is kept.
      discharge: r.discharge,
      // Other details only from the rules' reading of printed labels; the
      // AI reply never adds any.
      otherDetails: r.otherDetails,
    );
    return (record: RecordChecks.apply(record, text, context: ctx), decisions: decisions, rejected: rejected);
  }

  /// Visit time ("HH:mm"). Both extractors only return a time written in
  /// the document, so no text check here; a disagreement is uncertain.
  ExtractedField<String> _time(ExtractedField<String> a, ExtractedField<String> b, ExtractedField<DateTime> date) {
    const field = 'followUpTime';
    final x = a.value, y = b.value;
    if (date.isMissing || (x == null && y == null)) {
      decisions[field] = const FieldDecision(DecisionSource.none, DecisionValidation.missing);
      return const ExtractedField.missing();
    }
    if (x == null && !_timeWritten(y!)) {
      decisions[field] = const FieldDecision(DecisionSource.llm, DecisionValidation.rejected, 'time not in the text');
      rejected++;
      return const ExtractedField.missing();
    }
    if (x == null || y == null) {
      final f = x == null ? b : a;
      decisions[field] = FieldDecision(
        x == null ? DecisionSource.llm : DecisionSource.rules,
        f.isUncertain ? DecisionValidation.uncertain : DecisionValidation.grounded,
      );
      return f;
    }
    if (x == y) {
      final doubt = a.isUncertain ? a : (b.isUncertain ? b : null);
      decisions[field] = FieldDecision(
        DecisionSource.both,
        doubt == null ? DecisionValidation.grounded : DecisionValidation.uncertain,
        'agree',
      );
      return doubt ?? a;
    }
    decisions[field] = const FieldDecision(DecisionSource.rules, DecisionValidation.uncertain, 'disagree');
    return ExtractedField.uncertain(x, reason: _conflict);
  }

  bool _timeWritten(String t) => text
      .split(RegExp(r'\r?\n'))
      .any((line) => RuleBasedMedicalExtractor.parseTimeOfDay(line, labelled: true)?.time == t);

  // ------------------------------------------------------------ text fields

  ExtractedField<String> _text(String field, ExtractedField<String> a, ExtractedField<String> b) {
    final x = a.value, y = b.value;
    if (x == null && y == null) {
      decisions[field] = const FieldDecision(DecisionSource.none, DecisionValidation.missing);
      return const ExtractedField.missing();
    }
    if (y == null) return _single(field, a, DecisionSource.rules);
    if (x == null) return _single(field, b, DecisionSource.llm);

    // A. Same value.
    if (GroundingValidator.sameValue(x, y)) {
      final doubt = a.isUncertain ? a : (b.isUncertain ? b : null);
      decisions[field] = FieldDecision(
        DecisionSource.both,
        doubt == null ? DecisionValidation.grounded : DecisionValidation.uncertain,
        'agree',
      );
      return doubt == null ? ExtractedField.found(x) : ExtractedField.uncertain(x, reason: doubt.reason!);
    }

    // Same value with different boundaries ("Dr. A. Rao" / "Dr. A. Rao MBBS").
    final tx = GroundingValidator.tight(x), ty = GroundingValidator.tight(y);
    if (tx.contains(ty) || ty.contains(tx)) {
      final shorterIsX = tx.length <= ty.length;
      final shorter = shorterIsX ? a : b, longer = shorterIsX ? b : a;
      if (_qualifierTail(longer.value!, shorter.value!)) {
        decisions[field] = FieldDecision(
          shorterIsX ? DecisionSource.rules : DecisionSource.llm,
          shorter.isUncertain ? DecisionValidation.uncertain : DecisionValidation.grounded,
          'qualifiers trimmed',
        );
        return shorter;
      }
      decisions[field] = const FieldDecision(DecisionSource.both, DecisionValidation.uncertain, 'one is longer');
      return ExtractedField.uncertain(longer.value!, reason: _conflict);
    }

    // D. Disagreement: let the document decide.
    final gx = v.inSource(x), gy = v.inSource(y);
    if (gx != gy) {
      final keep = gx ? a : b;
      decisions[field] = FieldDecision(
        gx ? DecisionSource.rules : DecisionSource.llm,
        keep.isUncertain ? DecisionValidation.uncertain : DecisionValidation.grounded,
        'conflict, only one in the text',
      );
      rejected++;
      return keep;
    }
    // Both written (two candidates on the page) or neither: never picked
    // silently. The rules' value is kept for the user to confirm; a written
    // alternative is named in the reason. An unwritten AI value is never
    // shown.
    if (gx) {
      decisions[field] = const FieldDecision(DecisionSource.both, DecisionValidation.uncertain, 'conflict, both in the text');
      return ExtractedField.uncertain(x, reason: _alternative(y), alternative: y, alternativeSource: SuggestionSource.cloud);
    }
    decisions[field] = const FieldDecision(DecisionSource.rules, DecisionValidation.uncertain, 'conflict, neither in the text');
    rejected++;
    return ExtractedField.uncertain(x, reason: a.reason ?? _conflict, unreadable: true);
  }

  static String _alternative(String other) =>
      currentL10n.rvReasonAiAlternative(other);

  /// B / C: one extractor only. Kept when supported by the text.
  ExtractedField<String> _single(String field, ExtractedField<String> f, DecisionSource s) {
    final value = f.value!;
    if (v.inSource(value)) {
      decisions[field] = FieldDecision(s, f.isUncertain ? DecisionValidation.uncertain : DecisionValidation.grounded);
      return f;
    }
    if (s == DecisionSource.rules) {
      // Rules values are read from the text, sometimes joined across lines.
      decisions[field] = FieldDecision(s, DecisionValidation.uncertain, 'not verbatim');
      return ExtractedField.uncertain(value, reason: f.reason ?? _notInText);
    }
    decisions[field] = FieldDecision(s, DecisionValidation.rejected, 'not in the text');
    rejected++;
    return const ExtractedField.missing();
  }

  static final _degree = RegExp(
    r'^(?:mbbs|md|ms|dnb|dgo|dm|dch|mch|frcs|mrcp|bds|mds|do|da|dvd|dpm|ortho|paed|phd|consultant|gen\.?|med\.?)$',
    caseSensitive: false,
  );

  /// True when what [longer] adds to [shorter] is only qualifications, a
  /// parenthesis or a ", place" / "- unit" suffix.
  static bool _qualifierTail(String longer, String shorter) {
    final i = longer.toLowerCase().indexOf(shorter.toLowerCase());
    if (i != 0) return false;
    final tail = longer.substring(shorter.length).trim();
    if (tail.isEmpty) return true;
    if (RegExp(r'^[,(\-–/]').hasMatch(tail)) return true;
    return tail.split(RegExp(r'[\s,.]+')).where((w) => w.isNotEmpty).every(_degree.hasMatch);
  }

  // ----------------------------------------------------------------- dates

  /// The kind of the merged document date, only ever from a printed label:
  /// the rules' kind when the merged date is the date the rules read; the
  /// AI's kind (already grounded: its label is written next to that date)
  /// when the rules read no kind for that day or the date came from the AI
  /// only. Never from the document type.
  DocumentDateKind? _dateKind(ExtractedField<DateTime> date) {
    final d = date.value;
    if (d == null) return null;
    final fromRules = r.date.value != null && _sameDay(d, r.date.value!);
    final fromAi = l.date.value != null && _sameDay(d, l.date.value!);
    if (fromRules && r.dateKind != null) return r.dateKind;
    return fromAi ? l.dateKind : null;
  }

  ExtractedField<DateTime> _date(
    String field,
    ExtractedField<DateTime> a,
    ExtractedField<DateTime> b,
    ExtractedField<DateTime>? rulesFollowUp,
  ) {
    final x = a.value, y = b.value;
    if (x == null && y == null) {
      decisions[field] = const FieldDecision(DecisionSource.none, DecisionValidation.missing);
      return const ExtractedField.missing();
    }
    // Both extractors only return dates written in the document.
    if (y == null) {
      decisions[field] = FieldDecision(
        DecisionSource.rules,
        a.isUncertain ? DecisionValidation.uncertain : DecisionValidation.grounded,
      );
      return a;
    }
    if (x == null) {
      // The AI's document date is the rules' follow-up date: confusion.
      if (rulesFollowUp?.value case final fu? when _sameDay(fu, y)) {
        decisions[field] = const FieldDecision(
          DecisionSource.llm,
          DecisionValidation.rejected,
          'is the follow-up date',
        );
        rejected++;
        return const ExtractedField.missing();
      }
      // C. Only the AI: kept only if that calendar date is written.
      final written = _written[_day(y)];
      if (written == null) {
        decisions[field] = const FieldDecision(DecisionSource.llm, DecisionValidation.rejected, 'date not in the text');
        rejected++;
        return const ExtractedField.missing();
      }
      if (written && !b.isUncertain) {
        decisions[field] = const FieldDecision(DecisionSource.llm, DecisionValidation.uncertain, 'date may be misread');
        return ExtractedField.uncertain(y, reason: currentL10n.rvReasonDaySwap);
      }
      decisions[field] = FieldDecision(
        DecisionSource.llm,
        b.isUncertain ? DecisionValidation.uncertain : DecisionValidation.grounded,
      );
      return b;
    }
    if (_sameDay(x, y)) {
      final doubt = a.isUncertain ? a : (b.isUncertain ? b : null);
      decisions[field] = FieldDecision(
        DecisionSource.both,
        doubt == null ? DecisionValidation.grounded : DecisionValidation.uncertain,
        'agree',
      );
      return doubt == null ? ExtractedField.found(x) : ExtractedField.uncertain(x, reason: doubt.reason!);
    }
    if (rulesFollowUp?.value case final fu? when _sameDay(fu, y)) {
      decisions[field] = FieldDecision(
        DecisionSource.rules,
        a.isUncertain ? DecisionValidation.uncertain : DecisionValidation.grounded,
        'AI used the follow-up date',
      );
      rejected++;
      return a;
    }
    // D. Different dates: the document decides.
    final gx = _written.containsKey(_day(x)), gy = _written.containsKey(_day(y));
    if (gx != gy) {
      final keep = gx ? a : b;
      decisions[field] = FieldDecision(
        gx ? DecisionSource.rules : DecisionSource.llm,
        keep.isUncertain ? DecisionValidation.uncertain : DecisionValidation.grounded,
        'conflict, only one date in the text',
      );
      rejected++;
      return keep;
    }
    decisions[field] = const FieldDecision(DecisionSource.both, DecisionValidation.uncertain, 'conflict');
    if (!gy) rejected++;
    return ExtractedField.uncertain(
      x,
      alternative: gy ? y : null,
      alternativeSource: gy ? SuggestionSource.cloud : null,
      unreadable: !gx && !gy,
      reason: gy
          ? currentL10n.rvReasonDatesDifferAi(_ymd(y))
          : currentL10n.rvReasonDatesDiffer,
    );
  }

  /// Calendar dates written in the text (true: the reading is uncertain).
  late final Map<DateTime, bool> _written = RuleBasedMedicalExtractor.datesWritten(text);

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _ymd(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  // ------------------------------------------------------------------ type

  ExtractedField<DocumentType> _type() {
    final rt = r.type, lt = l.type;
    final rv = rt.isFound ? rt.value : null;
    final lv = lt.isFound && lt.value != DocumentType.other ? lt.value : null;
    double support(DocumentType t) => cls.scores[t] ?? 0;
    if (rt.value case final several? when rt.isUncertain && several != DocumentType.other) {
      // The rules saw several documents in one file: whatever the AI picks,
      // the user decides.
      decisions['type'] = const FieldDecision(DecisionSource.rules, DecisionValidation.uncertain, 'several documents');
      return ExtractedField.uncertain(lv ?? several, reason: rt.reason ?? currentL10n.rvReasonCheckType);
    }
    if (rv != null && lv != null) {
      if (rv == lv) {
        decisions['type'] = const FieldDecision(DecisionSource.both, DecisionValidation.grounded, 'agree');
        return ExtractedField.found(rv);
      }
      decisions['type'] = const FieldDecision(DecisionSource.both, DecisionValidation.uncertain, 'conflict');
      return ExtractedField.uncertain(
        support(lv) > support(rv) ? lv : rv,
        reason: currentL10n.rvReasonTypesDiffer,
      );
    }
    if (rv != null) {
      decisions['type'] = const FieldDecision(DecisionSource.rules, DecisionValidation.grounded);
      return rt;
    }
    if (lv != null) {
      // The AI may infer a type with no heading; the rules' keyword evidence
      // for that type is what makes it trustworthy.
      if (support(lv) > 0) {
        decisions['type'] = const FieldDecision(DecisionSource.llm, DecisionValidation.grounded, 'keyword support');
        return ExtractedField.found(lv);
      }
      decisions['type'] = const FieldDecision(DecisionSource.llm, DecisionValidation.uncertain, 'no keyword support');
      return ExtractedField.uncertain(lv, reason: currentL10n.rvReasonTypeSuggested);
    }
    decisions['type'] = const FieldDecision(DecisionSource.none, DecisionValidation.uncertain);
    return ExtractedField.uncertain(
      DocumentType.other,
      reason: currentL10n.rvReasonTypeUnclear,
    );
  }

  // ------------------------------------------------------- medicines / labs

  static final _medicineLine = RegExp(
    r'\b(?:tab|tabs|tablet|cap|caps|capsule|syp|syr|syrup|inj|injection|drops?|oint|ointment|cream|gel|susp|'
    r'inhaler|sachet|lotion)\b|\b\d+(?:\.\d+)?\s*(?:mg|mcg|ml|g|iu|units?)\b|\b\d\s*-\s*\d\s*-\s*\d\b|'
    r'\b(?:od|bd|bid|tds|tid|qid|hs|sos|stat|prn)\b',
    caseSensitive: false,
  );

  static final _notAHospital = RegExp(
    r'\b(?:pharmacy|pharma|chemists?|druggists?|drug\s+house|medicals?|medical\s+stores?|diagnostics?|labs?|'
    r'laboratory|laboratories|scan\s+centre|imaging\s+centre)\b',
    caseSensitive: false,
  );

  /// Lines of the source that mention [name].
  Iterable<String> _linesWith(String name) {
    final key = GroundingValidator.tight(name);
    return text.split(RegExp(r'\r?\n')).where((line) => key.isNotEmpty && GroundingValidator.tight(line).contains(key));
  }

  bool _looksLikeMedicine(String name) => _linesWith(name).any(_medicineLine.hasMatch);

  static String _key(String name) {
    // Punctuation is stripped per word: "Tab. Telmisartan" and "Telmisartan"
    // are the same medicine.
    final words = GroundingValidator.norm(name)
        .split(' ')
        .map((w) => w.replaceAll(RegExp('[^a-z0-9]'), ''))
        .where((w) => w.length >= 3 && !_form.hasMatch(w));
    return words.isEmpty ? GroundingValidator.tight(name) : words.first;
  }

  static final _form = RegExp(r'^(?:tab|tabs|tablet|cap|caps|syp|syr|syrup|inj|serum|blood|total)$');

  static bool _sameItem(String a, String b) {
    final ka = _key(a), kb = _key(b);
    return ka.length >= 3 && kb.length >= 3 && (ka.contains(kb) || kb.contains(ka));
  }

  /// Lab-row match key: normalised test name, a leading specimen word
  /// ("Serum Creatinine") ignored like a trailing one.
  static String _labKey(String name) => normalizeTestName(name.replaceFirst(_leadingSpecimen, ''));

  static final _leadingSpecimen = RegExp(r'^\s*(?:serum|plasma|blood|urine|s\.)\s+', caseSensitive: false);

  static bool _sameResult(LabResult a, LabResult b) =>
      a.value != null && b.value != null && GroundingValidator.sameValue(a.value!, b.value!);

  /// Supported by the text: written, or written with OCR look-alikes.
  bool _supported(String? s) => s != null && v.check(s) != GroundingMatch.none;

  static String get _ocrReason => currentL10n.rvReasonOcrUnclear;

  static String _listConflict(List<String> notes) =>
      currentL10n.rvReasonListConflict(notes.join('; '));

  List<ExtractedItem<LabResult>> _labs() {
    final out = <ExtractedItem<LabResult>>[];
    final used = <int>{};
    int? find(LabResult a, bool Function(LabResult a, LabResult b) same) => l.labResults.indexed
        .where((p) => !used.contains(p.$1) && same(a, p.$2.value))
        .map((p) => p.$1)
        .firstOrNull;
    bool sameName(LabResult a, LabResult b) => _labKey(a.testName) == _labKey(b.testName);
    for (final a in r.labResults) {
      // Rows are matched by normalised name, preferring the row with the same
      // result (a test printed twice, or for two specimens).
      final i = find(a.value, (x, y) => sameName(x, y) && _sameResult(x, y)) ??
          find(a.value, sameName) ??
          find(a.value, (x, y) => _sameItem(x.testName, y.testName) && _sameResult(x, y));
      if (i == null) {
        // B. Only the rules: kept; UNCERTAIN when not written as read.
        out.add(
          a.isUncertain || _supported(a.value.testName)
              ? a
              : ExtractedItem(a.value, uncertainReason: _notInText),
        );
        continue;
      }
      used.add(i);
      final b = l.labResults[i];
      final notes = <String>[];
      final alts = <String, String>{};
      final unreadable = <String>{};
      final value = _pick(a.value.value, b.value.value,
          preferFirst: true, label: currentL10n.rvFieldResult, notes: notes, part: 'value', alts: alts, unreadable: unreadable);
      final unit = _pick(a.value.unit, b.value.unit,
          preferFirst: true, label: currentL10n.rvFieldUnit, notes: notes, part: 'unit', alts: alts, unreadable: unreadable);
      final range = _pick(
        a.value.referenceRange,
        b.value.referenceRange,
        preferFirst: true,
        label: currentL10n.rvFieldRange,
        notes: notes,
        part: 'range',
        alts: alts,
        unreadable: unreadable,
      );
      final method = _pick(a.value.method, b.value.method,
          preferFirst: true, label: currentL10n.rvFieldMethod, notes: notes, part: 'method', alts: alts, unreadable: unreadable);
      out.add(
        ExtractedItem(
          LabResult(
            testName: _labName(a.value.testName, b.value.testName),
            value: value,
            unit: unit,
            referenceRange: range,
            flag: a.value.flag ?? (_supported(b.value.flag) ? b.value.flag : null),
            method: method,
          ),
          uncertainReason: a.uncertainReason ?? b.uncertainReason ?? (notes.isEmpty ? null : _listConflict(notes)),
          alternatives: alts,
          alternativeSource: alts.isEmpty ? null : SuggestionSource.cloud,
          unreadable: unreadable.contains('value'),
        ),
      );
    }
    for (final (i, b) in l.labResults.indexed) {
      if (used.contains(i)) continue;
      final t = b.value;
      // A lab row needs a result; a medicine line is not a lab row.
      final noResult = t.value == null || !RegExp(r'\d').hasMatch(t.value!);
      // A unit does not make a medicine line a lab row: a name either
      // extractor listed as a medicine, on a medicine line, is rejected.
      final listedAsMedicine = [...r.medicines, ...l.medicines].any((m) => _sameItem(m.value.name, t.testName));
      if (noResult || (_looksLikeMedicine(t.testName) && (listedAsMedicine || !_looksLikeLabRow(t)))) {
        rejected++;
        continue;
      }
      // C. Only the AI: the name and the result must be in the text.
      if (!_supported(t.testName) || !_supported(t.value)) {
        rejected++;
        continue;
      }
      String? sub(String? s) {
        if (s == null || _supported(s)) return s;
        rejected++;
        return null;
      }

      final ocr = !v.inSource(t.testName) || !v.inSource(t.value);
      out.add(
        ExtractedItem(
          LabResult(
            testName: t.testName,
            value: t.value,
            unit: sub(t.unit),
            referenceRange: sub(t.referenceRange),
            flag: sub(t.flag),
            method: sub(t.method),
          ),
          uncertainReason: b.uncertainReason ?? (ocr ? _ocrReason : null),
        ),
      );
    }
    decisions['labResults'] = _listDecision(r.labResults.length, l.labResults.length, out.length);
    return out;
  }

  bool _looksLikeLabRow(LabResult t) => t.unit != null || t.referenceRange != null;

  List<ExtractedItem<Medicine>> _medicines(List<ExtractedItem<LabResult>> labs) {
    final out = <ExtractedItem<Medicine>>[];
    final used = <int>{};
    for (final a in r.medicines) {
      final i = l.medicines.indexed
          .where((p) => !used.contains(p.$1) && _sameItem(a.value.name, p.$2.value.name))
          .map((p) => p.$1)
          .firstOrNull;
      if (i == null) {
        out.add(
          a.isUncertain || _supported(a.value.name) ? a : ExtractedItem(a.value, uncertainReason: _notInText),
        );
        continue;
      }
      used.add(i);
      final b = l.medicines[i];
      // Sub-values: the AI separates them better; the rules keep line text.
      final notes = <String>[];
      final dosage = _pick(a.value.dosage, b.value.dosage, preferFirst: false, label: currentL10n.rvFieldStrength, notes: notes);
      final frequency = _pick(
        a.value.frequency,
        b.value.frequency,
        preferFirst: false,
        label: currentL10n.rvFieldFrequency,
        notes: notes,
      );
      final duration = _pick(a.value.duration, b.value.duration, preferFirst: false, label: currentL10n.rvFieldDuration, notes: notes);
      final instructions = _pick(
        a.value.instructions,
        b.value.instructions,
        preferFirst: false,
        label: currentL10n.rvFieldInstructions,
        notes: notes,
      );
      out.add(
        ExtractedItem(
          Medicine(
            name: _shorter(a.value.name, b.value.name),
            dosage: dosage,
            frequency: frequency,
            duration: duration,
            instructions: instructions,
          ),
          uncertainReason: a.uncertainReason ?? b.uncertainReason ?? (notes.isEmpty ? null : _listConflict(notes)),
        ),
      );
    }
    for (final (i, b) in l.medicines.indexed) {
      if (used.contains(i)) continue;
      final m = b.value;
      // Not a medicine line, or already a lab test: wrong kind of value.
      if (!_looksLikeMedicine(m.name) || labs.any((t) => _sameItem(t.value.testName, m.name))) {
        rejected++;
        continue;
      }
      // C. Only the AI: the name must be in the text; sub-values too.
      if (!_supported(m.name)) {
        rejected++;
        continue;
      }
      String? sub(String? s) {
        if (s == null || _supported(s)) return s;
        rejected++;
        return null;
      }

      out.add(
        ExtractedItem(
          Medicine(
            name: m.name,
            dosage: sub(m.dosage),
            frequency: sub(m.frequency),
            duration: sub(m.duration),
            instructions: sub(m.instructions),
          ),
          uncertainReason: b.uncertainReason ?? (v.inSource(m.name) ? null : _ocrReason),
        ),
      );
    }
    decisions['medicines'] = _listDecision(r.medicines.length, l.medicines.length, out.length);
    return out;
  }

  static FieldDecision _listDecision(int rules, int llm, int merged) {
    if (merged == 0) return const FieldDecision(DecisionSource.none, DecisionValidation.missing);
    final source = rules > 0 && llm > 0 ? DecisionSource.both : (rules > 0 ? DecisionSource.rules : DecisionSource.llm);
    return FieldDecision(source, DecisionValidation.grounded, 'rules $rules, AI $llm, kept $merged');
  }

  /// Merges one sub-value of a matched row (rules [a], AI [b]) by the same
  /// cases as a field: agreement; one side only (an AI value only when it
  /// is in the text); a disagreement decided by the text. When both are in
  /// the text, the rules' value is kept and the AI's is named in [notes]
  /// (the row is then UNCERTAIN); when neither is, the rules' value is kept,
  /// flagged in [notes], and the AI's is never shown. [preferFirst] only
  /// chooses the spelling when both are the same value.
  String? _pick(
    String? a,
    String? b, {
    required bool preferFirst,
    required String label,
    required List<String> notes,
    String? part,
    Map<String, String>? alts,
    Set<String>? unreadable,
  }) {
    if (b == null) return a;
    if (a == null) {
      if (_supported(b)) return b;
      rejected++;
      return null;
    }
    if (GroundingValidator.sameValue(a, b)) return preferFirst ? a : b;
    final ta = GroundingValidator.tight(a), tb = GroundingValidator.tight(b);
    if (ta.contains(tb) || tb.contains(ta)) return _shorter(a, b);
    final ga = v.inSource(a), gb = v.inSource(b);
    if (ga != gb) {
      rejected++;
      return ga ? a : b;
    }
    if (ga) {
      // Both written: never picked silently. The rules' value is kept (it
      // was read from its own line) and the AI's reading is named.
      notes.add(currentL10n.rvNoteAiRead(label, b));
      if (part != null) alts?[part] = b;
      return a;
    }
    rejected++;
    notes.add(currentL10n.rvNoteDiffers(label));
    if (part != null) unreadable?.add(part);
    return a;
  }

  /// The shorter name, unless it is a known test's name cut off where it
  /// wrapped ("eGFR - ESTIMATED GLOMERULAR") and the longer one, written in
  /// the text, completes it.
  String _labName(String a, String b) {
    final short = _shorter(a, b);
    final long = identical(short, a) ? b : a;
    final ts = GroundingValidator.tight(short), tl = GroundingValidator.tight(long);
    final known = knownTestOf(short);
    if (known == null || known != knownTestOf(long) || tl.length <= ts.length || !tl.startsWith(ts)) return short;
    if (_specimenWord.hasMatch(tl.substring(ts.length))) return short;
    return v.inSource(long) ? long : short;
  }

  static final _specimenWord = RegExp(r'^(?:serum|plasma|wholeblood|blood|urine)$');

  static String _shorter(String a, String b) =>
      GroundingValidator.tight(a).length <= GroundingValidator.tight(b).length ? a : b;

  // --------------------------------------------------------- imaging / bill

  ExtractedField<ImagingReport> _imaging() {
    final a = r.imaging, b = l.imaging;
    // An AI imaging value is used only when it is written in the text.
    String? ai(String? s) {
      if (s == null || _supported(s)) return s;
      rejected++;
      return null;
    }

    final y = b.value == null
        ? null
        : ImagingReport(
            scanType: ai(b.value!.scanType),
            bodyPart: ai(b.value!.bodyPart),
            findings: ai(b.value!.findings),
            impression: ai(b.value!.impression),
          );
    if (a.value == null || y == null || y.isEmpty) {
      final keep = a.value != null
          ? a
          : (y == null || y.isEmpty)
          ? const ExtractedField<ImagingReport>.missing()
          : (b.isUncertain ? ExtractedField.uncertain(y, reason: b.reason!) : ExtractedField.found(y));
      decisions['imaging'] = keep.value == null
          ? const FieldDecision(DecisionSource.none, DecisionValidation.missing)
          : FieldDecision(
              a.value != null ? DecisionSource.rules : DecisionSource.llm,
              keep.isUncertain ? DecisionValidation.uncertain : DecisionValidation.grounded,
            );
      return keep;
    }
    final x = a.value!;
    final report = ImagingReport(
      scanType: x.scanType ?? y.scanType,
      bodyPart: x.bodyPart ?? y.bodyPart,
      findings: x.findings ?? y.findings,
      impression: x.impression ?? y.impression,
    );
    final doubt = a.isUncertain ? a : (b.isUncertain ? b : null);
    decisions['imaging'] = FieldDecision(
      DecisionSource.both,
      doubt == null ? DecisionValidation.grounded : DecisionValidation.uncertain,
    );
    return doubt == null ? ExtractedField.found(report) : ExtractedField.uncertain(report, reason: doubt.reason!);
  }

  ExtractedField<MedicalBill> _bill() {
    final a = r.bill, b = l.bill;
    // Amounts are deterministic table reads: the rules' bill wins.
    final keep = a.value != null ? a : b;
    decisions['bill'] = keep.value == null
        ? const FieldDecision(DecisionSource.none, DecisionValidation.missing)
        : FieldDecision(
            a.value != null ? DecisionSource.rules : DecisionSource.llm,
            keep.isUncertain ? DecisionValidation.uncertain : DecisionValidation.grounded,
          );
    return keep;
  }
}
