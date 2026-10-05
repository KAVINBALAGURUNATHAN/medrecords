// TESTING/DEBUGGING ONLY: "Messy Document Test Mode".
//
// Runs the EXISTING, unmodified classifier + extractor over synthetic messy
// documents and scores every field against independently written ground
// truth. Failures are reported, never fixed or hidden.
//
// Not part of the normal suite (lives outside test/). Run with:
//   flutter test test_messy/messy_documents_test.dart
// Report: test_messy/REPORT.md
//
// CORPUS=real: the owner's PRIVATE real documents (real_corpus.dart, folder
// test_messy/real/ or REAL_DIR, ignored by git). The report is written INSIDE
// that folder as REPORT_REAL_RULES.md. See test_messy/REAL_DOCS_README.md.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';

import 'corpus.dart';
import 'corpus_pdf.dart';
import 'real_corpus.dart';
import 'schema.dart';

/// How one scored field turned out.
enum Outcome {
  correctFound('OK found'),
  correctMissing('OK missing'),
  correctUncertain('OK uncertain'),
  overCautious('OK (flagged uncertain)'),
  missed('MISSED'),
  wrongValue('WRONG VALUE'),
  extraText('VALUE + EXTRA TEXT'),
  hallucinated('HALLUCINATED'),
  falseCertainty('FALSE CERTAINTY');

  const Outcome(this.label);
  final String label;

  bool get isFailure => const {missed, wrongValue, extraText, hallucinated, falseCertainty}.contains(this);
}

class Row {
  Row(this.field, this.expected, this.extracted, this.status, this.outcome, this.reason);

  final String field;
  final String expected;
  final String extracted;
  final String status; // FOUND / MISSING / UNCERTAIN / -
  final Outcome? outcome; // null = informational, not scored
  final String reason;
}

class DocResult {
  DocResult(this.doc);

  final MessyDoc doc;
  final rows = <Row>[];
  String? crash;
  bool typeCorrect = false;
  String typeLine = '';

  Iterable<Row> get scored => rows.where((r) => r.outcome != null);
  bool get passed => crash == null && typeCorrect && !scored.any((r) => r.outcome!.isFailure);
}

// ------------------------------------------------------------- matching

String norm(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9஀-௿%/\-]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

bool same(String a, String b) {
  final x = norm(a), y = norm(b);
  if (x.isEmpty || y.isEmpty) return x == y;
  if (x == y || x.contains(y) || y.contains(x)) return true;
  // "10mg" vs "10 mg": spacing between a number and its unit is not an error.
  final tx = x.replaceAll(' ', ''), ty = y.replaceAll(' ', '');
  return tx == ty || tx.contains(ty) || ty.contains(tx);
}

/// Spelling similarity (0-1) from edit distance, for OCR-garbled items.
double similarity(String a, String b) {
  final x = norm(a).replaceAll(' ', ''), y = norm(b).replaceAll(' ', '');
  if (x.isEmpty || y.isEmpty) return 0;
  final prev = List<int>.generate(y.length + 1, (i) => i);
  for (var i = 1; i <= x.length; i++) {
    var diag = prev[0];
    prev[0] = i;
    for (var j = 1; j <= y.length; j++) {
      final tmp = prev[j];
      prev[j] = [prev[j] + 1, prev[j - 1] + 1, diag + (x[i - 1] == y[j - 1] ? 0 : 1)].reduce((a, b) => a < b ? a : b);
      diag = tmp;
    }
  }
  final longest = x.length > y.length ? x.length : y.length;
  return 1 - prev[y.length] / longest;
}

/// Lenient match used ONLY where ground truth marks the item as unreliable
/// OCR: the extractor should surface the text as read, not correct it, so a
/// close spelling counts as the same item. For numbers, OCR look-alikes
/// (O/o for 0, l/I for 1) count as the same characters: "72OO" is "7200"
/// as read, which spelling similarity alone scores too low for short values.
String _asDigits(String s) => norm(s).replaceAll(' ', '').replaceAll(RegExp('[o]'), '0').replaceAll(RegExp('[li]'), '1');

bool fuzzySame(String expected, String actual) =>
    same(expected, actual) ||
    (RegExp(r'\d').hasMatch(expected) && _asDigits(actual) == _asDigits(expected)) ||
    norm(actual).split(' ').any((w) => similarity(expected, w) >= 0.7) ||
    similarity(expected, actual) >= 0.7;

String iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String statusOf(ExtractedField<Object> f) => switch (f.status) {
  ExtractionStatus.found => 'FOUND',
  ExtractionStatus.missing => 'MISSING',
  ExtractionStatus.uncertain => 'UNCERTAIN',
};

/// Scores a scalar field. [actual] is the extracted value rendered as text.
Row scoreField(
  String name,
  Expect e,
  String? actual,
  ExtractionStatus status,
  String? reason, {
  bool Function(String expected, String actual)? match,
  bool strict = false,
}) {
  final m = match ?? same;
  final st = switch (status) {
    ExtractionStatus.found => 'FOUND',
    ExtractionStatus.missing => 'MISSING',
    ExtractionStatus.uncertain => 'UNCERTAIN',
  };
  final shown = actual ?? 'null';
  final why = reason ?? (status == ExtractionStatus.missing ? 'Extractor found nothing' : 'Extracted as written');
  switch (e.kind) {
    case ExpectKind.ignore:
      return Row(name, '(not scored)', shown, st, null, why);
    case ExpectKind.missing:
      return Row(
        name,
        'MISSING',
        shown,
        st,
        actual == null ? Outcome.correctMissing : Outcome.hallucinated,
        actual == null ? 'Correctly not invented' : 'Value not in document was produced ($why)',
      );
    case ExpectKind.found:
      if (actual == null) return Row(name, e.value!, shown, st, Outcome.missed, 'Clearly written but not extracted');
      if (!m(e.value!, actual)) return Row(name, e.value!, shown, st, Outcome.wrongValue, why);
      // Strict fields: the right value buried in extra text still needs
      // manual cleanup, so it is not counted as correct.
      if (strict && norm(actual).length > norm(e.value!).length + 3 && norm(actual).contains(norm(e.value!))) {
        return Row(name, e.value!, shown, st, Outcome.extraText, 'Correct value plus unrelated text');
      }
      return Row(
        name,
        e.value!,
        shown,
        st,
        status == ExtractionStatus.uncertain ? Outcome.overCautious : Outcome.correctFound,
        why,
      );
    case ExpectKind.uncertain:
      final exp = 'UNCERTAIN${e.value == null ? '' : ' (${e.value})'}';
      if (actual == null) return Row(name, exp, shown, st, Outcome.missed, 'Unclear value not surfaced for review');
      if (status == ExtractionStatus.found) {
        return Row(name, exp, shown, st, Outcome.falseCertainty, 'Unreliable value reported as certain');
      }
      return Row(name, exp, shown, st, Outcome.correctUncertain, why);
  }
}

// --------------------------------------------------------------- running

DocResult runDoc(MessyDoc doc) {
  final result = DocResult(doc);
  final ExtractedRecord r;
  final Classification c;
  try {
    c = const DocumentClassifier().classify(doc.text);
    r = const RuleBasedMedicalExtractor().extractRecord(
      doc.text,
      c,
      context: ExtractionContext(fromOcr: doc.fromOcr, ocrQuality: textQuality(doc.text)),
    );
  } catch (e, st) {
    result.crash = '$e\n${st.toString().split('\n').take(4).join('\n')}';
    return result;
  }
  final scores = c.scores.entries.where((e) => e.value > 0).map((e) => '${e.key.name}=${e.value}').join(', ');
  return scoreRecord(doc, r, typeDetail: 'Keyword scores: ${scores.isEmpty ? 'none' : scores}');
}

/// Scores an already-extracted record against [doc]'s ground truth. Shared
/// by the rule-based run above and the LLM benchmark (llm_benchmark_test.dart).
DocResult scoreRecord(MessyDoc doc, ExtractedRecord r, {required String typeDetail}) {
  final result = DocResult(doc);

  // Type
  final got = r.type.value ?? DocumentType.other;
  final needsReview = r.type.isUncertain;
  final gotLabel = needsReview ? 'Other / Needs review' : got.label;
  if (doc.typeClear) {
    result.typeCorrect = !needsReview && got == doc.expectedType;
  } else {
    // Ambiguous by design: correct answer is "needs review"; the true type
    // picked confidently is tolerated, a wrong confident type is not.
    result.typeCorrect = needsReview || got == doc.expectedType;
  }
  final expType = doc.typeClear ? doc.expectedType.label : 'Other / Needs review (true: ${doc.expectedType.label})';
  result.typeLine = '$gotLabel (expected $expType)';
  result.rows.add(
    Row(
      'Document type',
      expType,
      gotLabel,
      statusOf(r.type),
      result.typeCorrect ? Outcome.correctFound : Outcome.wrongValue,
      '$typeDetail${r.type.reason == null ? '' : ' | ${r.type.reason}'}',
    ),
  );

  // Common fields
  result.rows
    ..add(scoreField('Doctor', doc.doctor, r.doctor.value, r.doctor.status, r.doctor.reason, strict: true))
    ..add(
      scoreField('Hospital/clinic', doc.hospital, r.hospital.value, r.hospital.status, r.hospital.reason, strict: true),
    )
    ..add(
      scoreField('Patient', doc.patient, r.patientName.value, r.patientName.status, r.patientName.reason, strict: true),
    )
    ..add(
      scoreField(
        'Date',
        doc.date,
        r.date.value == null ? null : iso(r.date.value!),
        r.date.status,
        r.date.reason,
        match: (a, b) => a == b,
      ),
    )
    ..add(
      scoreField('Diagnosis', doc.diagnosis, r.diagnosis.value, r.diagnosis.status, r.diagnosis.reason, strict: true),
    );

  // Follow-up: a date, or an interval/instruction text.
  final fuDate = r.followUpDate.value == null ? null : iso(r.followUpDate.value!);
  final fuText = r.followUpInstructions.value;
  final fuActual = fuDate ?? fuText;
  final fuStatus = r.followUpDate.isMissing ? r.followUpInstructions.status : r.followUpDate.status;
  result.rows.add(
    scoreField(
      'Follow-up',
      doc.followUp,
      fuActual,
      fuStatus,
      r.followUpDate.reason ?? r.followUpInstructions.reason,
      match: (e, a) => RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(e) ? e == a : same(e, a),
      strict: true,
    ),
  );
  result.rows.add(
    scoreField(
      'Visit time',
      doc.followUpTime,
      r.followUpTime.value,
      r.followUpTime.status,
      r.followUpTime.reason,
      match: (e, a) => e == a,
    ),
  );

  _scoreMedicines(doc, r, result);
  _scoreLabs(doc, r, result);

  // Other extracted fields (informational).
  void info(String name, ExtractedField<Object> f, String? Function(Object) show) {
    if (f.isMissing) return;
    result.rows.add(Row(name, '(not scored)', show(f.value!) ?? 'null', statusOf(f), null, f.reason ?? ''));
  }

  info('Title', r.title, (v) => '$v');
  info('Department', r.department, (v) => '$v');
  info('Notes', r.notes, (v) => '$v');
  info('Tests ordered', r.testsOrdered, (v) => '$v');
  info('Imaging', r.imaging, (v) {
    final i = v as ImagingReport;
    return [
      i.scanType,
      i.bodyPart,
      if (i.impression != null) 'impression: ${i.impression}',
    ].whereType<String>().join(' | ');
  });
  info('Bill', r.bill, (v) {
    final b = v as MedicalBill;
    return 'no: ${b.billNumber} | total: ${b.totalAmount} | ${b.items.length} items';
  });
  return result;
}

void _scoreMedicines(MessyDoc doc, ExtractedRecord r, DocResult result) {
  final extracted = [...r.medicines];
  final expected = doc.medicines;
  if (expected == null) {
    for (final m in extracted) {
      result.rows.add(
        Row(
          'Medicine',
          '(not scored)',
          _medText(m.value),
          m.isUncertain ? 'UNCERTAIN' : 'FOUND',
          null,
          m.uncertainReason ?? '',
        ),
      );
    }
    return;
  }
  final used = <int>{};
  for (final e in expected) {
    bool nameMatches(Medicine m) =>
        m.name.toLowerCase().contains(e.nameKey) || (e.uncertain && fuzzySame(e.nameKey, m.name));
    final idx = extracted.indexed
        .where((p) => !used.contains(p.$1) && nameMatches(p.$2.value))
        .map((p) => p.$1)
        .firstOrNull;
    final label = 'Medicine "${e.nameKey}"';
    if (idx == null) {
      result.rows.add(
        Row(
          label,
          e.uncertain ? 'UNCERTAIN' : 'FOUND',
          'not extracted',
          'MISSING',
          Outcome.missed,
          'No extracted medicine name contains "${e.nameKey}"',
        ),
      );
      continue;
    }
    used.add(idx);
    final m = extracted[idx];
    final st = m.isUncertain ? 'UNCERTAIN' : 'FOUND';
    final Outcome presence = e.uncertain
        ? (m.isUncertain ? Outcome.correctUncertain : Outcome.falseCertainty)
        : (m.isUncertain ? Outcome.overCautious : Outcome.correctFound);
    result.rows.add(
      Row(
        label,
        e.uncertain ? 'UNCERTAIN' : 'FOUND',
        m.value.name,
        st,
        presence,
        m.uncertainReason ?? 'Medicine line parsed',
      ),
    );
    final s = m.isUncertain ? ExtractionStatus.uncertain : ExtractionStatus.found;
    ExtractionStatus st2(String? v) => v == null ? ExtractionStatus.missing : s;
    final sub = e.uncertain ? fuzzySame : same;
    result.rows
      ..add(scoreField('  dosage', e.dosage, m.value.dosage, st2(m.value.dosage), null, match: sub))
      ..add(scoreField('  frequency', e.frequency, m.value.frequency, st2(m.value.frequency), null, match: sub))
      ..add(scoreField('  duration', e.duration, m.value.duration, st2(m.value.duration), null, match: sub))
      ..add(
        scoreField('  instructions', e.instructions, m.value.instructions, st2(m.value.instructions), null, match: sub),
      );
  }
  for (final (i, m) in extracted.indexed) {
    if (used.contains(i)) continue;
    result.rows.add(
      Row(
        'Medicine (extra)',
        'none',
        _medText(m.value),
        m.isUncertain ? 'UNCERTAIN' : 'FOUND',
        Outcome.hallucinated,
        'Extracted a medicine that the ground truth does not contain',
      ),
    );
  }
}

void _scoreLabs(MessyDoc doc, ExtractedRecord r, DocResult result) {
  final extracted = [...r.labResults];
  final expected = doc.labResults;
  if (expected == null) {
    for (final t in extracted) {
      result.rows.add(
        Row(
          'Lab result',
          '(not scored)',
          _labText(t.value),
          t.isUncertain ? 'UNCERTAIN' : 'FOUND',
          null,
          t.uncertainReason ?? '',
        ),
      );
    }
    return;
  }
  final used = <int>{};
  for (final e in expected) {
    bool nameMatches(LabResult t) =>
        t.testName.toLowerCase().contains(e.nameKey) || (e.uncertain && fuzzySame(e.nameKey, t.testName));
    final idx = extracted.indexed
        .where((p) => !used.contains(p.$1) && nameMatches(p.$2.value))
        .map((p) => p.$1)
        .firstOrNull;
    final label = 'Lab "${e.nameKey}"';
    final exp = '${e.value}${e.unit == null ? '' : ' ${e.unit}'}${e.range == null ? '' : ' [${e.range}]'}';
    if (idx == null) {
      result.rows.add(Row(label, exp, 'not extracted', 'MISSING', Outcome.missed, 'Table row not recognised'));
      continue;
    }
    used.add(idx);
    final t = extracted[idx];
    final st = t.isUncertain ? 'UNCERTAIN' : 'FOUND';
    final valueOk =
        norm(t.value.value ?? '') == norm(e.value) || (e.uncertain && fuzzySame(e.value, t.value.value ?? ''));
    final m = e.uncertain ? fuzzySame : same;
    final unitOk = e.unit == null || m(e.unit!, t.value.unit ?? '');
    final rangeOk = e.range == null || m(e.range!, t.value.referenceRange ?? '');
    Outcome o;
    if (!valueOk || !unitOk || !rangeOk) {
      o = Outcome.wrongValue;
    } else if (e.uncertain) {
      o = t.isUncertain ? Outcome.correctUncertain : Outcome.falseCertainty;
    } else {
      o = t.isUncertain ? Outcome.overCautious : Outcome.correctFound;
    }
    final problems = [if (!valueOk) 'value', if (!unitOk) 'unit', if (!rangeOk) 'range'];
    result.rows.add(
      Row(
        label,
        exp,
        _labText(t.value),
        st,
        o,
        problems.isEmpty ? (t.uncertainReason ?? 'Row parsed') : 'Mismatch in ${problems.join(', ')}',
      ),
    );
  }
  for (final (i, t) in extracted.indexed) {
    if (used.contains(i)) continue;
    result.rows.add(
      Row(
        'Lab result (extra)',
        'none',
        _labText(t.value),
        t.isUncertain ? 'UNCERTAIN' : 'FOUND',
        Outcome.hallucinated,
        'Extracted a test the ground truth does not contain',
      ),
    );
  }
}

String _medText(Medicine m) =>
    [m.name, m.dosage, m.frequency, m.duration, m.instructions].whereType<String>().join(' | ');

String _labText(LabResult t) =>
    '${t.testName}: ${t.value ?? ''}${t.unit == null ? '' : ' ${t.unit}'}'
    '${t.referenceRange == null ? '' : ' [${t.referenceRange}]'}';

// ---------------------------------------------------------------- report

String esc(String s) => s.replaceAll('|', r'\|').replaceAll('\n', ' ');

String pct(int a, int b) => b == 0 ? 'n/a' : '${(100 * a / b).toStringAsFixed(1)}% ($a/$b)';

String buildReport(List<DocResult> results, {bool realDocs = false}) {
  final all = results.expand((d) => d.scored).toList();
  int count(Outcome o) => all.where((r) => r.outcome == o).length;
  bool isType(Row r) => r.field == 'Document type';
  final fieldRows = all.where((r) => !isType(r)).toList();

  final expectPresent = fieldRows.where((r) => r.expected != 'MISSING' && r.expected != 'none').toList();
  final presentOk = expectPresent
      .where((r) => const {Outcome.correctFound, Outcome.overCautious, Outcome.correctUncertain}.contains(r.outcome))
      .length;
  final expectMissing = fieldRows.where((r) => r.expected == 'MISSING').toList();
  final missingOk = expectMissing.where((r) => r.outcome == Outcome.correctMissing).length;
  final expectUncertain = fieldRows.where((r) => r.expected.startsWith('UNCERTAIN')).toList();
  final uncertainOk = expectUncertain.where((r) => r.outcome == Outcome.correctUncertain).length;
  final crashes = results.where((d) => d.crash != null).length;
  final emptyRuns = results
      .where(
        (d) =>
            d.crash == null &&
            d.scored
                .where((r) => !isType(r))
                .any((r) => r.outcome == Outcome.correctFound || r.outcome == Outcome.missed) &&
            !d.scored
                .where((r) => !isType(r))
                .any(
                  (r) => const {
                    Outcome.correctFound,
                    Outcome.overCautious,
                    Outcome.correctUncertain,
                    Outcome.wrongValue,
                  }.contains(r.outcome),
                ),
      )
      .length;
  final passed = results.where((d) => d.passed).length;
  final typeOk = results.where((d) => d.typeCorrect).length;

  final b = StringBuffer()
    ..writeln('# Messy Document Test Report')
    ..writeln()
    ..writeln(
      'Generated by `test_messy/messy_documents_test.dart` against the **unmodified** production '
      'classifier and extractor. '
      '${realDocs ? 'PRIVATE REAL DOCUMENTS: never commit or share this report.' : 'Synthetic data only.'} '
      'Failures are reported as-is; nothing was fixed.',
    )
    ..writeln()
    ..writeln('## Summary')
    ..writeln()
    ..writeln('| Metric | Result |')
    ..writeln('|---|---|')
    ..writeln('| Total documents | ${results.length} |')
    ..writeln('| Passed (every scored field correct) | $passed |')
    ..writeln('| Failed | ${results.length - passed} |')
    ..writeln('| Classification accuracy | ${pct(typeOk, results.length)} |')
    ..writeln(
      '| Field extraction accuracy (present fields extracted correctly) | ${pct(presentOk, expectPresent.length)} |',
    )
    ..writeln('| Missing fields correctly detected | ${pct(missingOk, expectMissing.length)} |')
    ..writeln('| Uncertain fields correctly flagged | ${pct(uncertainOk, expectUncertain.length)} |')
    ..writeln('| False certainty (unreliable value reported as FOUND) | ${count(Outcome.falseCertainty)} |')
    ..writeln('| Hallucinated / invented values | ${count(Outcome.hallucinated)} |')
    ..writeln('| Wrong values | ${count(Outcome.wrongValue)} |')
    ..writeln('| Right value buried in extra text (needs manual cleanup) | ${count(Outcome.extraText)} |')
    ..writeln('| Missed values | ${count(Outcome.missed)} |')
    ..writeln(
      '| Parsing failures (crash, or nothing extracted from a document with clear fields) | '
      '${crashes + emptyRuns} (crashes: $crashes, empty runs: $emptyRuns) |',
    )
    ..writeln()
    ..writeln(
      'Definitions: *Field extraction accuracy* counts fields whose ground truth is FOUND or UNCERTAIN; '
      'a FOUND field flagged UNCERTAIN counts as correct (over-cautious). *Hallucinated* = a value produced '
      'for a field the document does not contain (including extra medicines/tests). *False certainty* = an '
      'unreliable value reported as FOUND. For items the ground truth itself marks as unreliable OCR, names '
      'and values are matched by spelling similarity (>= 70%), and numbers also by treating OCR look-alikes O/o as 0 and l/I as 1, because the extractor is required to surface '
      'garbled text as read rather than correct it; clearly written items require an exact (normalised) match.',
    )
    ..writeln();

  // Failures by field
  final byField = <String, Map<Outcome, int>>{};
  for (final r in fieldRows.where((r) => r.outcome!.isFailure)) {
    final key = r.field.trim().startsWith('Medicine')
        ? 'Medicine'
        : r.field.trim().startsWith('Lab')
        ? 'Lab result'
        : r.field.trim();
    byField.putIfAbsent(key, () => {}).update(r.outcome!, (v) => v + 1, ifAbsent: () => 1);
  }
  b
    ..writeln('## Failures by field')
    ..writeln()
    ..writeln('| Field | Missed | Wrong value | Value + extra text | Hallucinated | False certainty |')
    ..writeln('|---|---|---|---|---|---|');
  for (final e in byField.entries.toList()..sort((a, b) => a.key.compareTo(b.key))) {
    int n(Outcome o) => e.value[o] ?? 0;
    b.writeln(
      '| ${e.key} | ${n(Outcome.missed)} | ${n(Outcome.wrongValue)} | ${n(Outcome.extraText)} | '
      '${n(Outcome.hallucinated)} | '
      '${n(Outcome.falseCertainty)} |',
    );
  }
  final typeFails = results.where((d) => !d.typeCorrect && d.crash == null).toList();
  b
    ..writeln()
    ..writeln(
      'Document type wrong in ${typeFails.length} document(s): '
      '${typeFails.map((d) => '`${d.doc.id}`').join(', ')}',
    )
    ..writeln()
    ..writeln('## Documents')
    ..writeln()
    ..writeln('| # | Document | Scenarios | Result | Failed fields |')
    ..writeln('|---|---|---|---|---|');
  for (final (i, d) in results.indexed) {
    final failed = d.crash != null
        ? 'CRASH'
        : [
            if (!d.typeCorrect) 'type',
            ...d.scored
                .where((r) => r.outcome!.isFailure && r.field != 'Document type')
                .map((r) => '${r.field.trim()} (${r.outcome!.label})'),
          ].join('; ');
    b.writeln(
      '| ${i + 1} | `${d.doc.id}` | ${d.doc.categories.join(', ')} | ${d.passed ? 'PASS' : '**FAIL**'} | '
      '${esc(failed)} |',
    );
  }

  b
    ..writeln()
    ..writeln('## Per-document detail')
    ..writeln();
  for (final d in results) {
    b
      ..writeln('### ${d.passed ? 'PASS' : 'FAIL'}: `${d.doc.id}`')
      ..writeln()
      ..writeln('${d.doc.description}  ')
      ..writeln(
        'Scenarios: ${d.doc.categories.join(', ')} | Source: ${d.doc.fromOcr ? 'simulated OCR' : 'text'}'
        ' | OCR-quality score: ${textQuality(d.doc.text).toStringAsFixed(2)}',
      )
      ..writeln();
    if (d.crash != null) {
      b
        ..writeln('**Extractor crashed:**')
        ..writeln('```')
        ..writeln(d.crash)
        ..writeln('```');
    } else {
      b
        ..writeln('| Field | Expected | Extracted value | Status | Outcome | Reason |')
        ..writeln('|---|---|---|---|---|---|');
      for (final r in d.rows) {
        final o = r.outcome == null ? 'info' : (r.outcome!.isFailure ? '**${r.outcome!.label}**' : r.outcome!.label);
        b.writeln(
          '| ${esc(r.field)} | ${esc(r.expected)} | ${esc(r.extracted)} | ${r.status} | $o | ${esc(r.reason)} |',
        );
      }
    }
    b
      ..writeln()
      ..writeln('<details><summary>Original text (unchanged)</summary>')
      ..writeln()
      ..writeln('```')
      ..writeln(d.doc.text)
      ..writeln('```')
      ..writeln()
      ..writeln('</details>')
      ..writeln();
  }
  return b.toString();
}

void main() {
  test('messy document robustness report', () async {
    final real = (Platform.environment['CORPUS'] ?? '').toLowerCase() == 'real';
    final docs = real ? await loadRealCorpus() : [...messyCorpus, ...loadPdfCorpus()];
    expect(docs, isNotEmpty);
    final results = docs.map(runDoc).toList();
    final report = buildReport(results, realDocs: real);
    // Real documents: the report stays inside the private (ignored) folder.
    File(
      real ? '${realDir()}${Platform.pathSeparator}REPORT_REAL_RULES.md' : 'test_messy/REPORT.md',
    ).writeAsStringSync(report);

    // Console summary: counts only.
    final summary = report.substring(report.indexOf('## Summary'), report.indexOf('## Failures by field'));
    // ignore: avoid_print
    print(summary);
    // Report-only: this test never fails because of extraction quality.
  }, timeout: const Timeout(Duration(minutes: 10)));
}
