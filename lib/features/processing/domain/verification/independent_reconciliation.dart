import '../../../../l10n/l10n.dart';
import '../../../documents/domain/field_review.dart';
import '../../../documents/domain/medical_details.dart';
import '../debug/field_provenance.dart';
import '../extracted_record.dart';
import '../grounding_validator.dart';
import '../medical_info_extractor.dart';
import '../medical_label_registry.dart';
import '../text_extraction.dart';
import 'field_verification.dart';
import 'gemini_full_reading.dart';
import 'independent_reading.dart';
import 'rule_first.dart';

/// Method name on review drafts made by independent reconciliation.
const independentMethod = 'gemini_independent';

/// The five outcomes of comparing the phone's reading with cloud AI's.
enum FieldAgreement {
  /// Same value.
  agreement,

  /// The phone read it; cloud AI did not.
  phoneOnly,

  /// Cloud AI read it; the phone did not (a discovery).
  geminiOnly,

  /// Different values.
  conflict,

  /// Neither read it. Reported only for the app's known fields: nobody can
  /// list what both readers failed to notice.
  notExtracted,
}

/// What reconciliation did with a field.
enum ReconcileAction {
  /// The phone's value stands, unchanged.
  keptPhone,

  /// Enough evidence: the discovery is in the record.
  autoAdded,

  /// Cloud AI's value waits for the user (conflict, uncertain or not enough
  /// evidence). The phone's value, if any, stays.
  needsUser,

  /// Nothing to do.
  none,

  /// A repeat of a value cloud AI already gave under a named field.
  duplicateOfNamed,
}

/// How two values compare.
enum ValueDifference {
  same,

  /// Only case, spacing or a comma / colon differs; no letter or digit does.
  formatOnly,
  different,
}

/// Comparison of two readings, in app code. Look-alikes are NOT folded: "ll"
/// and "II" are different, and so are "1.5" and "15".
abstract final class ValueComparison {
  static final _listNumber = RegExp(r'^\s*\d+[.)]\s+');

  static String _lines(String s) =>
      s.split(RegExp(r'\r?\n')).map((l) => l.replaceFirst(_listNumber, '')).join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _loose(String s) => _lines(s)
      .toLowerCase()
      .replaceAll(RegExp(r'(?<=\d)\s+(?=\d)'), '\u0001')
      .replaceAll(RegExp(r'(?<=\d),(?=\d)'), '\u0002')
      .replaceAll(RegExp(r'[\s,;:]+'), '')
      .replaceAll(RegExp(r'\.$'), '');

  /// [strict]: a lab result; only line breaks and spaces may differ.
  static ValueDifference compare(String a, String b, {bool strict = false}) {
    final x = _lines(a), y = _lines(b);
    if (x == y) return ValueDifference.same;
    if (strict) return ValueDifference.different;
    return _loose(a) == _loose(b) ? ValueDifference.formatOnly : ValueDifference.different;
  }

  /// Share of the shorter text's words also in the other (0-1).
  static double overlap(String a, String b) {
    Set<String> words(String s) => {
          for (final w in s.toLowerCase().split(RegExp(r'[^a-z0-9.%]+')))
            if (w.isNotEmpty) w,
        };
    final x = words(a), y = words(b);
    if (x.isEmpty || y.isEmpty) return 0;
    final (small, large) = x.length <= y.length ? (x, y) : (y, x);
    return small.where(large.contains).length / small.length;
  }
}

/// When is a value cloud AI alone read good enough to add without asking?
/// All of: cloud AI did not mark it unclear; it quoted its source; the
/// phone's own read of the document also has it (every token holding a digit,
/// and at least 90% of the words); no OCR look-alike characters in it; a date
/// matches the date in the quote. Otherwise it waits for the user.
class EvidenceCheck {
  EvidenceCheck(String sourceText)
      : _spaced = sourceText.toLowerCase().replaceAll(RegExp(r'\s+'), ''),
        _tight = GroundingValidator.tight(sourceText);

  final String _spaced, _tight;

  /// Null when sufficient, otherwise a value-free reason code.
  String? problem(String value, {String? evidence, bool uncertain = false, bool isDate = false}) {
    if (uncertain) return 'gemini_marked_uncertain';
    final quote = evidence?.trim() ?? '';
    if (quote.isEmpty) return 'no_quoted_evidence';
    if (RuleFirstVerification.ocrSuspicious(value)) return 'ocr_lookalike_characters';
    if (isDate) {
      final d = DateTime.tryParse(value.trim());
      final written = RuleBasedMedicalExtractor.datesWritten(quote);
      if (d == null || !written.keys.any((x) => x.year == d.year && x.month == d.month && x.day == d.day)) {
        return 'date_differs_from_quote';
      }
      return _inSource(quote) ? null : 'not_in_phone_text';
    }
    return _inSource(value) ? null : 'not_in_phone_text';
  }

  bool _inSource(String v) {
    final tokens = v.split(RegExp(r'[\s,;:()\[\]]+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return false;
    var found = 0, words = 0;
    for (final t in tokens) {
      final bare = t.toLowerCase().replaceAll(RegExp(r'^[^a-z0-9]+|[^a-z0-9%+]+$'), '');
      if (bare.isEmpty) continue;
      if (RegExp(r'\d').hasMatch(bare)) {
        if (!_spaced.contains(bare)) return false;
        continue;
      }
      words++;
      if (_tight.contains(GroundingValidator.tight(bare))) found++;
    }
    return words == 0 || found / words >= 0.9;
  }
}

/// One field, with both readings and the decision. Never shown to anyone but
/// a developer; the whole list is stored with the debug run.
class ReconciledField {
  const ReconciledField({
    required this.key,
    required this.label,
    this.section,
    this.phone,
    this.phoneStatus,
    this.geminiOriginal,
    this.gemini,
    this.geminiUncertain = false,
    this.evidence,
    this.page,
    required this.agreement,
    this.difference,
    required this.action,
    required this.reason,
    this.category,
    this.occurrence,
  });

  final String key, label;
  final String? section;
  final String? phone, phoneStatus;

  /// What cloud AI returned, untouched; [gemini] is its cleaned value.
  final String? geminiOriginal, gemini;
  final bool geminiUncertain;
  final String? evidence;
  final int? page;
  final FieldAgreement agreement;
  final ValueDifference? difference;
  final ReconcileAction action;

  /// Value-free reason code.
  final String reason;
  final DiscoveryCategory? category;
  final DiscoveryOccurrence? occurrence;

  Map<String, Object?> toJson() => {
        'field': key,
        'label': label,
        if (section != null) 'section': section,
        'phone': phone,
        if (phoneStatus != null) 'phone_status': phoneStatus,
        'gemini_original': geminiOriginal,
        'gemini_cleaned': gemini,
        'gemini_uncertain': geminiUncertain,
        'evidence': evidence,
        if (page != null) 'page': page,
        'agreement': agreement.name,
        if (difference != null) 'difference': difference!.name,
        'action': action.name,
        'reason': reason,
        if (category != null) 'category': category!.name,
        if (occurrence != null) 'occurrence': occurrence!.name,
      };
}

/// Everything independent reading produced. The phone's reading ([phone]),
/// cloud AI's raw and cleaned replies and the reconciled record are separate.
class IndependentOutcome {
  const IndependentOutcome({
    required this.phone,
    required this.reading,
    required this.gemini,
    required this.rule,
    required this.fields,
  });

  final ExtractedRecord phone;
  final CleanedReading reading;

  /// Cloud AI's cleaned reading on its own, discoveries included.
  final ExtractedRecord gemini;

  /// The reconciled record and its review drafts.
  final RuleFirstOutcome rule;
  final List<ReconciledField> fields;

  ExtractedRecord get reconciled => rule.record;

  int count(FieldAgreement a) => fields.where((f) => f.agreement == a).length;
  int countAction(ReconcileAction a) => fields.where((f) => f.action == a).length;
}

/// Cloud AI's cleaned reading on its own, its discoveries as other details.
ExtractedRecord geminiRecordWithDiscoveries(CleanedReading reading) {
  final base = GeminiFullReading.toRecord(reading.cleaned);
  return base.copyWith(otherDetails: [
    for (final d in reading.discoveries)
      ExtractedItem(_detailOf(d), uncertainReason: currentL10n.rfAddedReason),
  ]);
}

OtherDetail _detailOf(DiscoveredField d) => OtherDetail(
      label: d.label ??
          (d.category == DiscoveryCategory.heading ? currentL10n.iaPageHeading : d.section ?? currentL10n.iaDocumentNote),
      value: d.value,
      section: d.section,
      page: d.pages.isEmpty ? null : d.pages.first,
    );

/// INDEPENDENT RECONCILIATION, in app code; cloud AI never decides anything.
///
/// | Phone | Cloud AI | Result                                                 |
/// |-------|----------|--------------------------------------------------------|
/// | value | same     | Agreement; "checked by cloud AI"                       |
/// | value | none     | Phone-only; unchanged                                  |
/// | none  | value    | Discovery; added if [EvidenceCheck] passes, else to check |
/// | value | other    | Conflict; the phone's value stays, the other beside it |
/// | none  | none     | Not extracted                                          |
///
/// No value the phone read is ever replaced or emptied here.
class IndependentReconciler {
  IndependentReconciler(this.phone, this.extraction, this.reading)
      : _rf = RuleFirstVerification(phone, extraction),
        _evidence = EvidenceCheck(extraction.text),
        gemini = GeminiFullReading.toRecord(reading.cleaned);

  final ExtractedRecord phone;
  final TextExtractionResult extraction;
  final CleanedReading reading;
  final ExtractedRecord gemini;
  final RuleFirstVerification _rf;
  final EvidenceCheck _evidence;

  static const _docPaths = {
    'doc.title': 'title',
    'doc.date': 'document_date',
    'doc.reportDate': 'report_date',
    'doc.doctor': 'doctor',
    'doc.hospital': 'hospital',
    'doc.patientName': 'patient',
    'doc.patientAge': 'patient_age',
    'doc.patientSex': 'patient_sex',
    'doc.facilityLocation': 'facility_location',
    'doc.department': 'department',
    'doc.diagnosis': 'diagnosis',
    'doc.followUpDate': 'follow_up_date',
    'doc.followUpInstructions': 'follow_up_interval',
  };
  static const _dischargePaths = {
    'discharge.admissionDate': 'admission_date',
    'discharge.dischargeDate': 'discharge_date',
    'discharge.ward': 'ward',
    'discharge.briefHistory': 'brief_history',
    'discharge.presentingComplaints': 'presenting_complaints',
    'discharge.pastHistory': 'past_history',
    'discharge.hospitalCourse': 'hospital_course',
    'discharge.examination': 'examination',
    'discharge.dischargeCondition': 'condition_at_discharge',
  };

  Map<Object?, Object?>? _meta(String key) {
    final doc = _docPaths[key];
    if (doc != null) return reading.cleaned[doc] is Map ? reading.cleaned[doc]! as Map : null;
    final ds = _dischargePaths[key];
    final d = reading.cleaned['discharge'];
    if (ds != null && d is Map) return d[ds] is Map ? d[ds] as Map : null;
    return null;
  }

  static bool _isDate(String key) => key.endsWith('date') || key.endsWith('Date') || key == 'doc.date';

  IndependentOutcome reconcile({Map<String, FieldReview> previousReviews = const {}}) {
    final out = <ReconciledField>[];
    final reviews = {...previousReviews};
    final decisions = <String, VerificationDecision>{};
    final sent = <FieldAssessment>[];
    final g = flattenRecord(gemini);
    var r = phone;
    final agreements = <(FieldAssessment, String?)>[];
    final conflicts = <(FieldAssessment, String, String?)>[];

    void draft(String key, FieldReviewStatus status, String reason, {String? original, String? suggested, String? evidence, int? page}) {
      reviews[key] = FieldReview(
        fieldKey: key,
        status: status,
        originalValue: original,
        suggestedValue: suggested,
        suggestionSource: suggested == null ? null : SuggestionSource.cloud,
        evidenceText: evidence,
        page: page,
        reason: reason,
        method: independentMethod,
      );
    }

    // ------------------------------------------------- one field, both readers
    void compare(
      FieldAssessment a, {
      String? geminiValue,
      String? original,
      String? evidence,
      bool uncertain = false,
      bool strict = false,
      bool place = true,
    }) {
      final pv = a.value?.trim().isEmpty ?? true ? null : a.value;
      final gv = geminiValue?.trim().isEmpty ?? true ? null : geminiValue;
      sent.add(a);
      ReconciledField row(FieldAgreement ag, ReconcileAction act, String reason, [ValueDifference? diff]) => ReconciledField(
            key: a.key,
            label: a.label,
            phone: pv,
            phoneStatus: a.need == VerificationNeed.reliable ? 'reliable' : a.reason,
            geminiOriginal: original ?? gv,
            gemini: gv,
            geminiUncertain: uncertain,
            evidence: evidence,
            agreement: ag,
            difference: diff,
            action: act,
            reason: reason,
          );
      if (pv == null && gv == null) {
        decisions[a.key] = VerificationDecision.insufficientEvidence;
        sent.removeLast();
        out.add(row(FieldAgreement.notExtracted, ReconcileAction.none, 'neither_read_it'));
        return;
      }
      if (gv == null) {
        decisions[a.key] = VerificationDecision.insufficientEvidence;
        out.add(row(FieldAgreement.phoneOnly, ReconcileAction.keptPhone, 'gemini_did_not_read_it'));
        return;
      }
      if (pv == null) {
        final why = _evidence.problem(gv, evidence: evidence, uncertain: uncertain, isDate: _isDate(a.key));
        final auto = why == null;
        final next = place ? _rf.applyDecision(r, a, VerificationDecision.missingValueFound, gv, auto: auto) : r;
        if (next == null) {
          decisions[a.key] = VerificationDecision.insufficientEvidence;
          out.add(row(FieldAgreement.geminiOnly, ReconcileAction.none, 'value_could_not_be_placed'));
          return;
        }
        r = next;
        decisions[a.key] = VerificationDecision.missingValueFound;
        final reason = auto ? 'discovery_added_with_evidence' : 'discovery_to_check_$why';
        draft(a.key, auto ? FieldReviewStatus.passed : FieldReviewStatus.needsReview, reason, suggested: gv, evidence: evidence);
        out.add(row(FieldAgreement.geminiOnly, auto ? ReconcileAction.autoAdded : ReconcileAction.needsUser, reason));
        return;
      }
      final diff = _isDate(a.key)
          ? (DateTime.tryParse(pv) != null && DateTime.tryParse(pv) == DateTime.tryParse(gv)
              ? ValueDifference.same
              : ValueDifference.different)
          : ValueComparison.compare(pv, gv, strict: strict);
      if (diff == ValueDifference.different) {
        conflicts.add((a, gv, evidence));
        decisions[a.key] = VerificationDecision.correctionSuggested;
        out.add(row(FieldAgreement.conflict, ReconcileAction.needsUser, 'readings_differ', diff));
        return;
      }
      agreements.add((a, evidence));
      decisions[a.key] = VerificationDecision.confirmed;
      out.add(row(FieldAgreement.agreement, ReconcileAction.keptPhone,
          diff == ValueDifference.same ? 'same_value' : 'same_letters_and_digits_format_differs', diff));
    }

    // ------------------------------------------------- named fields
    for (final a in _rf.assessments) {
      if (a.key.contains('#') || a.key.startsWith('lab:')) continue;
      final m = _meta(a.key);
      compare(
        a,
        geminiValue: g[a.key]?.value,
        original: m?['original_value'] as String?,
        evidence: m?['evidence'] as String?,
        uncertain: '${m?['status']}'.toUpperCase() == 'UNCERTAIN',
      );
    }

    // ------------------------------------------------- discharge rows
    final gItems = gemini.discharge.items;
    final rawItems = () {
      final d = reading.cleaned['discharge'];
      final list = d is Map && d['items'] is List ? d['items'] as List : const <Object?>[];
      return [
        for (final i in list)
          if (i is Map && DischargeItemKind.fromDb('${i['kind']}') != null && i['text'] is String && '${i['text']}'.trim().isNotEmpty) i,
      ];
    }();
    final usedG = <int>{};
    final seenKind = <DischargeItemKind, int>{};
    final itemConfirm = <String, bool>{};
    for (final p in phone.discharge.items) {
      final v = p.value;
      final n = seenKind[v.kind] = (seenKind[v.kind] ?? -1) + 1;
      final base = 'discharge.${v.kind.dbValue}#$n';
      // Same kind, closest words; a single test of its kind pairs by kind.
      var best = -1;
      var score = 0.0;
      final candidates = [
        for (final (i, x) in gItems.indexed)
          if (!usedG.contains(i) && x.value.kind == v.kind) i,
      ];
      final phoneOfKind = phone.discharge.items.where((x) => x.value.kind == v.kind).length;
      for (final i in candidates) {
        final x = gItems[i].value;
        final s = ValueComparison.overlap('${v.text} ${v.detail ?? ''}', '${x.text} ${x.detail ?? ''}');
        if (s > score) {
          score = s;
          best = i;
        }
      }
      final single = phoneOfKind == 1 && candidates.length == 1 && v.kind != DischargeItemKind.diagnosis;
      if (single) best = candidates.single;
      if (best < 0 || (score < 0.5 && !single)) {
        final a = FieldAssessment(
            key: '$base.text', label: '${v.kind.dbValue} ${n + 1}', value: v.text, need: VerificationNeed.reliable, reason: 'reliable');
        compare(a);
        continue;
      }
      usedG.add(best);
      final x = gItems[best].value;
      final raw = best < rawItems.length ? rawItems[best] : null;
      final evidence = raw?['evidence'] as String?;
      final uncertain = '${raw?['status']}'.toUpperCase() == 'UNCERTAIN';
      FieldAssessment part(String name, String? value) => _rf.assessments.where((a) => a.key == '$base.$name').firstOrNull ??
          FieldAssessment(
            key: '$base.$name',
            label: '${v.kind.dbValue} ${n + 1} $name',
            value: value,
            need: value == null ? VerificationNeed.missing : VerificationNeed.reliable,
            reason: value == null ? 'missing' : 'reliable',
          );
      final testName = v.kind == DischargeItemKind.ecg || v.kind == DischargeItemKind.echo;
      if (!testName) {
        compare(part('text', v.text),
            geminiValue: x.text, original: raw?['original_text'] as String?, evidence: evidence, uncertain: uncertain);
      }
      if (v.kind != DischargeItemKind.diagnosis && v.kind != DischargeItemKind.followUpInstruction) {
        compare(part('detail', v.detail),
            geminiValue: x.detail, original: raw?['original_detail'] as String?, evidence: evidence, uncertain: uncertain);
        if (x.date != null || v.date != null) {
          compare(part('date', v.date == null ? null : _ymd(v.date!)),
              geminiValue: x.date == null ? null : _ymd(x.date!), evidence: evidence, uncertain: uncertain);
        }
      }
      itemConfirm[base] = true;
    }
    // Rows only cloud AI read: every row, kept in printed order after the
    // phone's own.
    final extraItems = <ExtractedItem<DischargeItem>>[];
    final extraCount = <DischargeItemKind, int>{};
    for (final (i, x) in gItems.indexed) {
      if (usedG.contains(i)) continue;
      final v = x.value;
      final raw = i < rawItems.length ? rawItems[i] : null;
      final n = extraCount[v.kind] = (extraCount[v.kind] ?? -1) + 1;
      final evidence = raw?['evidence'] as String?;
      final uncertain = '${raw?['status']}'.toUpperCase() == 'UNCERTAIN';
      final check = [v.text, ?v.detail].join(' ');
      final why = _evidence.problem(check, evidence: evidence ?? (v.text.isEmpty ? null : check), uncertain: uncertain);
      final auto = why == null && evidence != null;
      extraItems.add(ExtractedItem(v, uncertainReason: auto ? null : currentL10n.rfAddedReason, suggested: !auto));
      final key = 'discharge.${v.kind.dbValue}+$n';
      decisions[key] = VerificationDecision.missingValueFound;
      final reason = auto ? 'discovery_added_with_evidence' : 'discovery_to_check_${why ?? 'no_quoted_evidence'}';
      draft(key, auto ? FieldReviewStatus.passed : FieldReviewStatus.needsReview, reason, suggested: check, evidence: evidence);
      out.add(ReconciledField(
        key: key,
        label: '${v.kind.dbValue} (+${n + 1})',
        gemini: check,
        geminiOriginal: raw == null ? check : [raw['original_text'] ?? raw['text'], ?(raw['original_detail'] ?? raw['detail'])].join(' '),
        geminiUncertain: uncertain,
        evidence: evidence,
        agreement: FieldAgreement.geminiOnly,
        action: auto ? ReconcileAction.autoAdded : ReconcileAction.needsUser,
        reason: reason,
      ));
    }

    // ------------------------------------------------- lab rows
    final labKeys = FieldKeys.labRowKeys(phone.labResults.map((l) => l.value.testName));
    final rawLabs = reading.cleaned['lab_results'] is List
        ? [for (final x in reading.cleaned['lab_results']! as List) if (x is Map) x]
        : const <Map<Object?, Object?>>[];
    final usedLab = <int>{};
    int pairLab(LabResult l) {
      String name(LabResult x) => x.testName.toLowerCase().replaceAll(RegExp(r',?\s*serum\b|[.,]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
      for (final (i, x) in gemini.labResults.indexed) {
        if (!usedLab.contains(i) && name(x.value) == name(l)) return i;
      }
      for (final (i, x) in gemini.labResults.indexed) {
        if (!usedLab.contains(i) && x.value.value == l.value && ValueComparison.overlap(name(x.value), name(l)) >= 0.6) return i;
      }
      return -1;
    }

    for (final (n, l) in phone.labResults.indexed) {
      final v = l.value;
      final i = pairLab(v);
      final k = labKeys[n];
      FieldAssessment labPart(String part, String? value) => FieldAssessment(
            key: FieldKeys.lab(k, part),
            label: '${v.testName}: $part', // l10n-ignore: developer trace
            value: value,
            need: value == null ? VerificationNeed.missing : VerificationNeed.reliable,
            reason: value == null ? 'missing' : 'reliable',
          );
      if (i < 0) {
        compare(labPart('value', v.value));
        continue;
      }
      usedLab.add(i);
      final x = gemini.labResults[i].value;
      final raw = i < rawLabs.length ? rawLabs[i] : null;
      final evidence = raw?['evidence'] as String?;
      final uncertain = '${raw?['status']}'.toUpperCase() == 'UNCERTAIN';
      compare(labPart('value', v.value), geminiValue: x.value, evidence: evidence, uncertain: uncertain, strict: true);
      compare(labPart('unit', v.unit), geminiValue: x.unit, evidence: evidence, uncertain: uncertain);
      compare(labPart('range', v.referenceRange), geminiValue: x.referenceRange, evidence: evidence, uncertain: uncertain);
      compare(labPart('method', v.method), geminiValue: x.method, evidence: evidence, uncertain: uncertain);
    }
    final extraLabs = <ExtractedItem<LabResult>>[];
    for (final (i, x) in gemini.labResults.indexed) {
      if (usedLab.contains(i)) continue;
      final v = x.value;
      final raw = i < rawLabs.length ? rawLabs[i] : null;
      final evidence = raw?['evidence'] as String?;
      final uncertain = '${raw?['status']}'.toUpperCase() == 'UNCERTAIN';
      final check = [v.testName, ?v.value, ?v.unit].join(' ');
      final why = _evidence.problem(check, evidence: evidence, uncertain: uncertain);
      final auto = why == null;
      extraLabs.add(ExtractedItem(v, uncertainReason: auto ? null : currentL10n.rfAddedReason, suggested: !auto));
      final key = FieldKeys.lab('${FieldKeys.labRow(v.testName, 0)}+$i', 'row');
      decisions[key] = VerificationDecision.missingValueFound;
      final reason = auto ? 'discovery_added_with_evidence' : 'discovery_to_check_$why';
      out.add(ReconciledField(
        key: key,
        label: v.testName,
        gemini: check,
        evidence: evidence,
        geminiUncertain: uncertain,
        agreement: FieldAgreement.geminiOnly,
        action: auto ? ReconcileAction.autoAdded : ReconcileAction.needsUser,
        reason: reason,
      ));
    }

    // ------------------------------------------------- medicines
    final meds = [...phone.medicines];
    final usedMed = <int>{};
    final rawMeds = reading.cleaned['medicines'] is List
        ? [for (final x in reading.cleaned['medicines']! as List) if (x is Map) x]
        : const <Map<Object?, Object?>>[];
    for (final (n, m) in phone.medicines.indexed) {
      final v = m.value;
      var best = -1;
      for (final (i, x) in gemini.medicines.indexed) {
        if (!usedMed.contains(i) && ValueComparison.overlap(v.name, x.value.name) >= 0.6) {
          best = i;
          break;
        }
      }
      final key = 'med:$n';
      if (best < 0) {
        out.add(ReconciledField(key: key, label: v.name, phone: v.name, agreement: FieldAgreement.phoneOnly, action: ReconcileAction.keptPhone, reason: 'gemini_did_not_read_it'));
        continue;
      }
      usedMed.add(best);
      final x = gemini.medicines[best].value;
      final alternatives = <String, String>{};
      void part(String name, String? a, String? b) {
        if (b == null || b.trim().isEmpty) return;
        final d = a == null ? null : ValueComparison.compare(a, b, strict: name == 'dosage');
        if (a == null || d == ValueDifference.different) alternatives[name] = b;
        out.add(ReconciledField(
          key: '$key.$name',
          label: '${v.name}: $name', // l10n-ignore: developer trace
          phone: a,
          gemini: b,
          agreement: a == null
              ? FieldAgreement.geminiOnly
              : d == ValueDifference.different
                  ? FieldAgreement.conflict
                  : FieldAgreement.agreement,
          difference: d,
          action: a == null || d == ValueDifference.different ? ReconcileAction.needsUser : ReconcileAction.keptPhone,
          reason: a == null ? 'discovery_to_check_medicine_part' : d == ValueDifference.different ? 'readings_differ' : 'same_value',
        ));
      }

      part('name', v.name, x.name);
      part('dosage', v.dosage, x.dosage);
      part('frequency', v.frequency, x.frequency);
      part('duration', v.duration, x.duration);
      part('instructions', v.instructions, x.instructions);
      if (alternatives.isNotEmpty) {
        meds[n] = ExtractedItem(v,
            uncertainReason: m.uncertainReason ?? currentL10n.rfCheckReason,
            alternatives: {...m.alternatives, ...alternatives},
            alternativeSource: SuggestionSource.cloud);
      }
    }
    final extraMeds = <ExtractedItem<Medicine>>[];
    for (final (i, x) in gemini.medicines.indexed) {
      if (usedMed.contains(i)) continue;
      final v = x.value;
      final raw = i < rawMeds.length ? rawMeds[i] : null;
      final evidence = raw?['evidence'] as String?;
      final uncertain = '${raw?['status']}'.toUpperCase() == 'UNCERTAIN';
      final why = _evidence.problem([v.name, ?v.dosage].join(' '), evidence: evidence, uncertain: uncertain);
      final auto = why == null;
      extraMeds.add(ExtractedItem(v, uncertainReason: auto ? null : currentL10n.rfAddedReason, suggested: !auto));
      final key = 'med+$i';
      decisions[key] = VerificationDecision.missingValueFound;
      out.add(ReconciledField(
        key: key,
        label: v.name,
        gemini: v.name,
        evidence: evidence,
        geminiUncertain: uncertain,
        agreement: FieldAgreement.geminiOnly,
        action: auto ? ReconcileAction.autoAdded : ReconcileAction.needsUser,
        reason: auto ? 'discovery_added_with_evidence' : 'discovery_to_check_$why',
      ));
    }

    // ------------------------------------------------- discoveries
    final others = [...phone.otherDetails];
    final phoneOtherAt = <String, int>{};
    for (final (i, o) in phone.otherDetails.indexed) {
      phoneOtherAt.putIfAbsent(_labelKey(o.value.label), () => i);
    }
    final phoneValues = [
      for (final v in flattenRecord(phone).values)
        if (v.present) v.value!,
    ];
    final namedValues = [
      for (final e in g.entries)
        if (e.value.present && !e.key.startsWith('other:')) e.value.value!,
    ];
    final matchedOthers = <int>{};
    final extraOthers = <ExtractedItem<OtherDetail>>[];
    var noteCount = 0;
    for (final d in reading.discoveries) {
      final detail = _detailOf(d);
      final page = d.pages.isEmpty ? null : d.pages.first;
      final key = 'other:${_labelKey(detail.label)}#${noteCount++}';
      ReconciledField row(FieldAgreement a, ReconcileAction act, String reason, {String? p, ValueDifference? diff}) => ReconciledField(
            key: key,
            label: detail.label,
            section: d.section,
            phone: p,
            geminiOriginal: d.original,
            gemini: d.value,
            geminiUncertain: d.uncertain,
            evidence: d.evidence,
            page: page,
            agreement: a,
            difference: diff,
            action: act,
            reason: reason,
            category: d.category,
            occurrence: d.occurrence,
          );
      // A value cloud AI also gave under a named field, under a label the app
      // knows (or none): the same information, not a discovery.
      final known = d.label != null && MedicalLabelRegistry.atLineStart('${d.label}: ${d.value}') != null;
      final dated = d.date != null;
      if ((d.category != DiscoveryCategory.labelled || (known && !dated)) &&
          namedValues.any((v) => ValueComparison.compare(v, d.value) != ValueDifference.different)) {
        out.add(row(FieldAgreement.agreement, ReconcileAction.duplicateOfNamed, 'same_as_a_named_field'));
        continue;
      }
      final at = d.label == null ? null : phoneOtherAt[_labelKey(d.label!)];
      if (at != null && !matchedOthers.contains(at)) {
        matchedOthers.add(at);
        final pv = phone.otherDetails[at].value.value;
        final diff = ValueComparison.compare(pv, d.value);
        if (diff == ValueDifference.different) {
          others[at] = ExtractedItem(phone.otherDetails[at].value,
              uncertainReason: RuleFirstVerification.suggestionReason(d.value),
              alternatives: {'value': d.value},
              alternativeSource: SuggestionSource.cloud);
          draft(key, FieldReviewStatus.conflicting, 'gemini_correction_suggested', original: pv, suggested: d.value, evidence: d.evidence, page: page);
          out.add(row(FieldAgreement.conflict, ReconcileAction.needsUser, 'readings_differ', p: pv, diff: diff));
        } else {
          out.add(row(FieldAgreement.agreement, ReconcileAction.keptPhone, 'same_value', p: pv, diff: diff));
        }
        continue;
      }
      // Long text the phone already holds inside another field.
      final tight = GroundingValidator.tight(d.value);
      final holder = tight.length < 20
          ? null
          : phoneValues.where((v) => GroundingValidator.tight(v).contains(tight)).firstOrNull;
      if (holder != null) {
        out.add(row(FieldAgreement.agreement, ReconcileAction.keptPhone, 'inside_a_phone_field', p: holder));
        continue;
      }
      final why = _evidence.problem(d.value, evidence: d.evidence, uncertain: d.uncertain);
      final auto = why == null;
      extraOthers.add(ExtractedItem(detail, uncertainReason: auto ? null : currentL10n.rfAddedReason, suggested: !auto));
      final reason = auto ? 'discovery_added_with_evidence' : 'discovery_to_check_$why';
      draft(key, auto ? FieldReviewStatus.passed : FieldReviewStatus.needsReview, reason, suggested: d.value, evidence: d.evidence, page: page);
      decisions[key] = VerificationDecision.missingValueFound;
      out.add(row(FieldAgreement.geminiOnly, auto ? ReconcileAction.autoAdded : ReconcileAction.needsUser, reason));
    }

    // ------------------------------------------------- apply, agreements first
    for (final (a, evidence) in agreements) {
      if (a.key.startsWith('lab:')) continue; // a row stays as the phone read it
      final m = RegExp(r'^(discharge\.\w+#\d+)\.').firstMatch(a.key);
      if (m != null && conflicts.any((c) => c.$1.key.startsWith('${m[1]}.'))) continue;
      r = _rf.applyDecision(r, a, VerificationDecision.confirmed, null) ?? r;
      draft(a.key, FieldReviewStatus.geminiVerified, 'gemini_independent_agreement', original: a.value, evidence: evidence);
    }
    for (final (a, gv, evidence) in conflicts) {
      final next = _rf.applyDecision(r, a, VerificationDecision.correctionSuggested, gv);
      if (next == null) continue;
      r = next;
      draft(a.key, FieldReviewStatus.conflicting, 'gemini_correction_suggested', original: a.value, suggested: gv, evidence: evidence);
    }
    r = r.copyWith(
      labResults: [...r.labResults, ...extraLabs],
      medicines: [
        for (final (i, m) in r.medicines.indexed) i < meds.length && meds[i].alternatives.isNotEmpty ? meds[i] : m,
        ...extraMeds,
      ],
      otherDetails: [...others, ...extraOthers],
      discharge: extraItems.isEmpty ? null : r.discharge.mapText((t) => t, items: [...r.discharge.items, ...extraItems]),
    );
    return IndependentOutcome(
      phone: phone,
      reading: reading,
      gemini: geminiRecordWithDiscoveries(reading),
      fields: out,
      rule: RuleFirstOutcome(
        record: r,
        reviews: reviews,
        sent: sent,
        decisions: decisions,
        reply: const FieldVerificationReply(provider: '', model: '', results: []),
        gemini: gemini,
        addedByGemini: [
          for (final f in out)
            if (f.action == ReconcileAction.autoAdded) f.key,
        ],
        reliableAgrees: agreements.length,
      ),
    );
  }

  static String _labelKey(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s:]+'), ' ').trim();

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// DEVELOPER ONLY: the printed lines of a separate full transcript that no
/// field of either reader holds. The closest available measure of how
/// complete a reading is. Never affects the record.
abstract final class CompletenessAudit {
  static Map<String, Object?> audit(Map<String, Object?> transcript, Iterable<String> captured) {
    final corpus = GroundingValidator.tight(captured.join(' '));
    var total = 0;
    final missed = <Map<String, Object?>>[];
    for (final p in (transcript['pages'] is List ? transcript['pages']! as List : const <Object?>[])) {
      if (p is! Map || p['lines'] is! List) continue;
      for (final l in p['lines'] as List) {
        if (l is! String || l.trim().isEmpty) continue;
        total++;
        final words = l.split(RegExp(r'\s+')).map(GroundingValidator.tight).where((w) => w.isNotEmpty).toList();
        final held = words.where(corpus.contains).length;
        if (words.isEmpty || held / words.length < 0.8) missed.add({'page': p['page'], 'line': l});
      }
    }
    return {
      'lines_total': total,
      'lines_captured': total - missed.length,
      'lines_not_captured': missed,
    };
  }
}
