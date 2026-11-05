import '../../../documents/domain/document_type.dart';
import '../../../documents/domain/field_review.dart';
import '../../../documents/domain/medical_details.dart';
import '../extracted_record.dart';
import '../grounding_validator.dart';
import '../local_verifier.dart';
import '../medical_info_extractor.dart';
import '../reconciliation_service.dart';
import 'extraction_json.dart';

/// DEVELOPER ONLY. One value of a record, flattened for comparison.
class FlatValue {
  const FlatValue({this.value, this.status = 'missing', this.reason, this.confidence, this.alternative});

  final String? value;

  /// 'found' / 'uncertain' / 'missing' (ExtractionStatus.name).
  final String status;
  final String? reason;

  /// Native engine confidence (ML Kit) when the engine reported one; never
  /// made up.
  final double? confidence;

  /// A second reading kept next to [value] for the user.
  final String? alternative;

  bool get present => value != null && value!.trim().isNotEmpty;

  Map<String, Object?> toJson() => {
        'value': value,
        'status': status,
        if (reason != null) 'reason': reason,
        if (confidence != null) 'confidence': confidence,
        if (alternative != null) 'alternative': alternative,
      };
}

/// Every value of [r] by a stable key: `doc.<field>` for scalar fields,
/// `lab:<test>#n.<part>`, `med:<name>#n.<part>`, `discharge.<field>`,
/// `discharge.<kind>#n.<part>` and `other:<label>#n`.
Map<String, FlatValue> flattenRecord(ExtractedRecord r) {
  final out = <String, FlatValue>{};
  String? text(Object? v) => switch (v) {
        null => null,
        final DateTime d => ExtractionJson.date(d),
        final DocumentType t => t.name,
        final ImagingReport i => [
            if (i.scanType != null) 'scan: ${i.scanType}', // l10n-ignore: developer data key
            if (i.bodyPart != null) 'part: ${i.bodyPart}', // l10n-ignore: developer data key
            if (i.findings != null) 'findings: ${i.findings}', // l10n-ignore: developer data key
            if (i.impression != null) 'impression: ${i.impression}', // l10n-ignore: developer data key
          ].join(' | '),
        final MedicalBill b => 'total: ${b.totalAmount ?? '-'}', // l10n-ignore: developer data key
        _ => v.toString(),
      };
  void field(String key, ExtractedField<Object?> f) {
    out[key] = FlatValue(
      value: text(f.value),
      status: f.status.name,
      reason: f.reason,
      confidence: f.confidence,
      alternative: text(f.alternative),
    );
  }

  for (final MapEntry(:key, :value) in scalarFieldsOf(r).entries) {
    field(FieldKeys.doc(key), value);
  }
  field('doc.imaging', r.imaging);
  field('doc.bill', r.bill);

  void item(String key, String? value, ExtractedItem<Object?> i, [String? part]) {
    out[key] = FlatValue(
      value: value,
      status: value == null ? 'missing' : (i.isUncertain ? 'uncertain' : 'found'),
      reason: i.uncertainReason,
      alternative: part == null ? null : i.alternatives[part],
    );
  }

  final labKeys = FieldKeys.labRowKeys(r.labResults.map((l) => l.value.testName));
  for (final (n, l) in r.labResults.indexed) {
    final k = labKeys[n];
    final v = l.value;
    item(FieldKeys.lab(k, 'name'), v.testName, l);
    item(FieldKeys.lab(k, 'value'), v.value, l, 'value');
    item(FieldKeys.lab(k, 'unit'), v.unit, l, 'unit');
    item(FieldKeys.lab(k, 'range'), v.referenceRange, l, 'range');
    item(FieldKeys.lab(k, 'method'), v.method, l, 'method');
  }
  final medCount = <String, int>{};
  for (final m in r.medicines) {
    final v = m.value;
    final base = FieldKeys.medRow(v.name, 0).split('#').first;
    final n = medCount[base] = (medCount[base] ?? -1) + 1;
    final k = FieldKeys.medRow(v.name, n);
    item(FieldKeys.med(k, 'name'), v.name, m);
    item(FieldKeys.med(k, 'dosage'), v.dosage, m, 'dosage');
    item(FieldKeys.med(k, 'frequency'), v.frequency, m, 'frequency');
    item(FieldKeys.med(k, 'duration'), v.duration, m, 'duration');
    item(FieldKeys.med(k, 'instructions'), v.instructions, m, 'instructions');
  }
  final d = r.discharge;
  for (final (name, f) in [
    ('admissionDate', d.admissionDate),
    ('dischargeDate', d.dischargeDate),
    ('ward', d.ward),
    ('briefHistory', d.briefHistory),
    ('presentingComplaints', d.presentingComplaints),
    ('pastHistory', d.pastHistory),
    ('hospitalCourse', d.hospitalCourse),
    ('examination', d.examination),
    ('vitals', d.vitals),
    ('dischargeCondition', d.dischargeCondition),
  ]) {
    field('discharge.$name', f);
  }
  final kindCount = <DischargeItemKind, int>{};
  for (final i in d.items) {
    final v = i.value;
    final n = kindCount[v.kind] = (kindCount[v.kind] ?? -1) + 1;
    final k = 'discharge.${v.kind.dbValue}#$n';
    item('$k.text', v.text, i);
    item('$k.detail', v.detail, i, 'detail');
    item('$k.date', ExtractionJson.date(v.date), i);
  }
  final otherCount = <String, int>{};
  for (final o in r.otherDetails) {
    final label = o.value.label.toLowerCase().trim();
    final n = otherCount[label] = (otherCount[label] ?? -1) + 1;
    item('other:$label#$n', o.value.value, o);
  }
  out.removeWhere((k, v) => v.value == null && v.status == 'missing' && !k.startsWith('doc.'));
  return out;
}

/// How the final value relates to what the rules read.
enum ProvenanceChange {
  /// The rules' value is the final value.
  preserved,

  /// The final value differs from the rules' value.
  modified,

  /// The rules read a value; the final record has none.
  removed,

  /// The rules read nothing; the final value came from elsewhere.
  added,

  /// Nobody read a value.
  missing,
}

/// Where the final value came from.
enum ProvenanceSource { rules, gemini, both, verifier, none, other }

/// Problems the reconciliation audit looks for (developer view only).
enum AuditIssue {
  /// A valid rules value replaced by null.
  nullOverwrite,

  /// A valid rules value replaced by an empty string.
  emptyOverwrite,

  /// Nobody read a field the document type needs.
  missingField,

  /// A Gemini value that is the rules' value of a different field.
  wrongMapping,

  /// The rules and Gemini read different values.
  conflict,

  /// The same row twice in the final record.
  duplicate,

  /// The final value is neither reading (and no verifier correction).
  unsupportedNormalisation,

  /// Both readers agree but the final value is still marked uncertain, or
  /// a found value was dropped although nobody disagreed.
  unnecessaryRejection,

  /// Gemini's reading replaced or removed a valid rules value without the
  /// rules' value being kept for the user.
  geminiRemovedRule,
}

/// DEVELOPER ONLY: where one value came from and what happened to it.
/// Confidence: [ruleConfidence] is the OCR engine's own (native) number
/// when it reported one; Gemini replies carry no confidence, so
/// [geminiConfidence] stays null. Nothing here is estimated.
class FieldProvenance {
  const FieldProvenance({
    required this.fieldKey,
    this.rule,
    this.verifier,
    this.gemini,
    this.finalValue,
    required this.selectedSource,
    required this.change,
    this.decision,
    this.reason,
    this.issues = const [],
    this.history = const [],
  });

  final String fieldKey;
  final FlatValue? rule;

  /// The local verifier's result for this value (rule name and status),
  /// null when it did not look at it.
  final String? verifier;
  final FlatValue? gemini;
  final FlatValue? finalValue;
  final ProvenanceSource selectedSource;
  final ProvenanceChange change;

  /// The merge's own decision ("both/uncertain (one is longer)").
  final String? decision;

  /// Why the final value is what it is, in words.
  final String? reason;
  final List<AuditIssue> issues;

  /// Every step this value went through, in order ("rules: found 'x'").
  final List<String> history;

  String? get ruleConfidenceKind => rule?.confidence == null ? null : 'native';

  bool get isConflict => issues.contains(AuditIssue.conflict);

  Map<String, Object?> toJson() => {
        'field': fieldKey,
        if (rule != null) 'rule': rule!.toJson(),
        if (verifier != null) 'verifier': verifier,
        if (gemini != null) 'gemini': gemini!.toJson(),
        if (finalValue != null) 'final': finalValue!.toJson(),
        'source': selectedSource.name,
        'change': change.name,
        if (decision != null) 'decision': decision,
        if (reason != null) 'reason': reason,
        'issues': [for (final i in issues) i.name],
        'history': history,
      };

  static FieldProvenance fromJson(Map<String, Object?> j) {
    FlatValue? flat(Object? o) => o is Map
        ? FlatValue(
            value: o['value'] as String?,
            status: (o['status'] as String?) ?? 'missing',
            reason: o['reason'] as String?,
            confidence: (o['confidence'] as num?)?.toDouble(),
            alternative: o['alternative'] as String?,
          )
        : null;
    return FieldProvenance(
      fieldKey: j['field']! as String,
      rule: flat(j['rule']),
      verifier: j['verifier'] as String?,
      gemini: flat(j['gemini']),
      finalValue: flat(j['final']),
      selectedSource: ProvenanceSource.values.byName((j['source'] as String?) ?? 'none'),
      change: ProvenanceChange.values.byName((j['change'] as String?) ?? 'missing'),
      decision: j['decision'] as String?,
      reason: j['reason'] as String?,
      issues: [
        for (final i in (j['issues'] as List?) ?? const [])
          ?AuditIssue.values.where((v) => v.name == i).firstOrNull,
      ],
      history: [for (final h in (j['history'] as List?) ?? const []) '$h'],
    );
  }
}

/// Builds the per-field provenance of one run and audits the
/// reconciliation. Pure: compares records, never changes them.
class ReconciliationAuditor {
  const ReconciliationAuditor();

  /// Fields every record should have; reported as [AuditIssue.missingField]
  /// when nobody read them.
  static const requiredKeys = ['doc.type', 'doc.date', 'doc.hospital', 'doc.patientName'];

  /// [rules]: what the rules read (after local reconciliation). [gemini]:
  /// Gemini's reply as the app understood it, before merging; null for a
  /// phone-only run. [finalRecord]: what the review screen shows.
  List<FieldProvenance> audit({
    required ExtractedRecord rules,
    ExtractedRecord? gemini,
    required ExtractedRecord finalRecord,
    Map<String, FieldDecision> decisions = const {},
    Map<String, FieldReview> reviews = const {},
    List<VerifierFinding> findings = const [],
  }) {
    final r = flattenRecord(rules);
    final g = gemini == null ? const <String, FlatValue>{} : flattenRecord(gemini);
    final f = flattenRecord(finalRecord);
    final keys = <String>{...r.keys, ...g.keys, ...f.keys};
    final verifierBy = <String, String>{
      for (final x in findings) x.fieldKey: '${x.status.dbValue}:${x.rule}',
    };
    final out = <FieldProvenance>[];
    for (final key in keys) {
      final rv = r[key], gv = g[key], fv = f[key];
      final rp = rv?.present ?? false, gp = gv?.present ?? false, fp = fv?.present ?? false;
      final review = reviews[key];
      final verifier = verifierBy[key] ?? verifierBy[_valueKey(key)];
      final autoCorrected = review?.status == FieldReviewStatus.autoCorrected;
      final sameRF = rp && fp && _same(rv!.value!, fv!.value!);
      final sameGF = gp && fp && _same(gv!.value!, fv!.value!);
      final sameRG = rp && gp && _same(rv!.value!, gv!.value!);
      final change = switch ((rp, fp)) {
        (true, true) => sameRF ? ProvenanceChange.preserved : ProvenanceChange.modified,
        (true, false) => ProvenanceChange.removed,
        (false, true) => ProvenanceChange.added,
        (false, false) => ProvenanceChange.missing,
      };
      final source = !fp
          ? ProvenanceSource.none
          : sameRF && sameGF
              ? ProvenanceSource.both
              : sameRF
                  ? ProvenanceSource.rules
                  : sameGF
                      ? ProvenanceSource.gemini
                      : autoCorrected
                          ? ProvenanceSource.verifier
                          : ProvenanceSource.other;
      final issues = <AuditIssue>[];
      final keptRule = rp &&
          ((fv?.alternative != null && _same(fv!.alternative!, rv!.value!)) ||
              (fv?.reason?.contains(rv!.value!) ?? false));
      if (rp && !fp) issues.add(fv?.value != null ? AuditIssue.emptyOverwrite : AuditIssue.nullOverwrite);
      if (rp && gp && !sameRG) issues.add(AuditIssue.conflict);
      if (fp && !sameRF && !sameGF && !autoCorrected && (rp || gp)) {
        issues.add(AuditIssue.unsupportedNormalisation);
      }
      if (rp && gemini != null && !keptRule && ((fp && sameGF && !sameRF) || (!fp && gp))) {
        issues.add(AuditIssue.geminiRemovedRule);
      }
      if (sameRG && fv != null && fv.status == 'uncertain' && rv.status == 'found' && fv.alternative == null) {
        issues.add(AuditIssue.unnecessaryRejection);
      }
      if (rp && !fp && !gp && rv!.status == 'found') issues.add(AuditIssue.unnecessaryRejection);
      if (!rp && !gp && !fp && requiredKeys.contains(key)) issues.add(AuditIssue.missingField);
      if (gp && !sameRG) {
        final elsewhere = r.entries.any((e) => e.key != key && e.value.present && _same(e.value.value!, gv!.value!));
        if (elsewhere && !(rp && sameRG)) issues.add(AuditIssue.wrongMapping);
      }
      final history = <String>[
        if (rv != null) 'rules: ${rv.status} ${_q(rv.value)}', // l10n-ignore: developer trace
        if (verifier != null) 'verifier: $verifier', // l10n-ignore: developer trace
        if (gv != null) 'gemini: ${gv.status} ${_q(gv.value)}', // l10n-ignore: developer trace
        if (_topDecision(decisions, key) case final d?) 'merge: $d', // l10n-ignore: developer trace
        if (review != null) 'review: ${review.status.dbValue} ${review.reason ?? ''}'.trim(), // l10n-ignore: developer trace
        if (fv != null) 'final: ${fv.status} ${_q(fv.value)}${fv.alternative == null ? '' : ' (alt ${_q(fv.alternative)})'}', // l10n-ignore: developer trace
      ];
      out.add(FieldProvenance(
        fieldKey: key,
        rule: rv,
        verifier: verifier,
        gemini: gv,
        finalValue: fv,
        selectedSource: source,
        change: change,
        decision: _topDecision(decisions, key),
        reason: fv?.reason ?? review?.reason,
        issues: issues,
        history: history,
      ));
    }
    // Duplicate rows: the same lab test with the same result, or the same
    // medicine, listed twice in the final record.
    final seen = <String, String>{};
    for (final e in f.entries) {
      final m = RegExp(r'^(lab|med):(.+)#\d+\.(value|name)$').firstMatch(e.key);
      if (m == null || !e.value.present) continue;
      final sig = '${m[1]}:${m[2]}=${GroundingValidator.tight(e.value.value!)}';
      final first = seen[sig];
      if (first == null) {
        seen[sig] = e.key;
        continue;
      }
      final i = out.indexWhere((p) => p.fieldKey == e.key);
      if (i >= 0) out[i] = _withIssue(out[i], AuditIssue.duplicate);
    }
    out.sort((a, b) => _order(a.fieldKey).compareTo(_order(b.fieldKey)));
    return out;
  }

  static FieldProvenance _withIssue(FieldProvenance p, AuditIssue issue) => FieldProvenance(
        fieldKey: p.fieldKey,
        rule: p.rule,
        verifier: p.verifier,
        gemini: p.gemini,
        finalValue: p.finalValue,
        selectedSource: p.selectedSource,
        change: p.change,
        decision: p.decision,
        reason: p.reason,
        issues: [...p.issues, issue],
        history: p.history,
      );

  static String _order(String key) =>
      '${key.startsWith('doc.') ? 0 : key.startsWith('discharge') ? 1 : key.startsWith('lab') ? 2 : key.startsWith('med') ? 3 : 4}$key';

  static String _q(String? v) => v == null ? '-' : "'${v.length > 80 ? '${v.substring(0, 80)}…' : v}'";

  static bool _same(String a, String b) =>
      a.trim() == b.trim() || GroundingValidator.sameValue(a, b);

  /// `lab:x#0.unit` -> `lab:x#0.value` (the verifier reports per row).
  static String _valueKey(String key) => key.replaceFirst(RegExp(r'\.(unit|range|method|name)$'), '.value');

  /// The merge decision for [key]'s top-level field.
  static String? _topDecision(Map<String, FieldDecision> d, String key) {
    if (d.isEmpty) return null;
    final name = key.startsWith('doc.')
        ? switch (key.substring(4)) {
            'patientName' => 'patient',
            final n => n,
          }
        : key.startsWith('lab:')
            ? 'labResults'
            : key.startsWith('med:')
                ? 'medicines'
                : key.startsWith('discharge')
                    ? 'discharge'
                    : null;
    return name == null ? null : d[name]?.toString();
  }
}

/// Summary counts of an audit, for the debugger's overview.
class AuditSummary {
  AuditSummary(List<FieldProvenance> fields)
      : fields = fields.where((f) => f.finalValue?.present ?? false).length,
        uncertain = fields.where((f) => f.finalValue?.status == 'uncertain').length,
        conflicting = fields.where((f) => f.isConflict).length,
        preserved = fields.where((f) => f.change == ProvenanceChange.preserved).length,
        modified = fields.where((f) => f.change == ProvenanceChange.modified).length,
        removed = fields.where((f) => f.change == ProvenanceChange.removed).length,
        added = fields.where((f) => f.change == ProvenanceChange.added).length,
        issues = {
          for (final i in AuditIssue.values) i: fields.where((f) => f.issues.contains(i)).length,
        };

  final int fields, uncertain, conflicting, preserved, modified, removed, added;
  final Map<AuditIssue, int> issues;
}
