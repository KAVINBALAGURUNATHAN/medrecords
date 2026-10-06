// TESTING/BENCHMARK ONLY: Rules vs Gemini vs Ollama on the SAME
// documents, the SAME input text and the SAME ground truth.
//
// Every extractor implements MedicalInfoExtractor and receives exactly the
// text and ExtractionContext the rule-based extractor gets. Every LLM goes
// through the same structured prompt and the same grounding guard. Nothing
// is saved anywhere; production code is not changed by running this.
//
// Extractors (env EXTRACTORS, comma separated, default "rules,gemini"):
//   rules   RuleBasedMedicalExtractor (production rules).
//   gemini  GeminiMedicalExtractor. Needs GEMINI_API_KEY (read at runtime,
//           never printed or written). Optional GEMINI_MODEL.
//   gemini-hybrid  HybridMedicalExtractor = rules + the same Gemini client
//           (the production design: rules + cloud AI merged per field).
//           Shares the gemini reply cache.
//   ollama  a model served by Ollama on this PC (OLLAMA_MODEL, default qwen2.5:7b);
//           ollama-hybrid = HybridMedicalExtractor with it.
//   (local / hybrid, the flutter_gemma on-device engines, were removed on
//   2026-10-06 with the on-device model; their reports are kept.)
//   fake    canned replies for 2 docs: HARNESS SELF-TEST, not a model.
// CORPUS=heldout: the held-out set (corpus_heldout.dart), never used for tuning.
// Optional: LLM_DOCS=id1,id2, LLM_DOC_LIMIT=N.
//
// CORPUS=real: the owner's PRIVATE real documents (real_corpus.dart, folder
//   test_messy/real/ or REAL_DIR; refuses to run if not ignored by git).
//   Default EXTRACTORS=rules. Report: <real folder>/REPORT_REAL.md (inside
//   the ignored folder); LLM reply cache: <real folder>/.llm_cache/.
//   Cloud engines (gemini) send the document text off this PC and the kit
//   has NO automatic de-identification, so they run on real documents only
//   with REAL_ALLOW_CLOUD=1. See test_messy/REAL_DOCS_README.md.
//
// Other corpora are synthetic data only.
// Report: test_messy/REPORT_COMPARISON.md

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/grounding_validator.dart';
import 'package:medrecords/features/processing/domain/hybrid_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/structured_llm_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';

import 'corpus.dart';
import 'corpus_heldout.dart';
import 'corpus_pdf.dart';
import 'gemini_medical_extractor.dart';
import 'ollama_llm_client.dart';
import 'real_corpus.dart';
import 'llm_benchmark_test.dart' as bench;
import 'messy_documents_test.dart' as harness;
import 'schema.dart';

// ------------------------------------------------------------- running

class Run {
  Run(this.doc, this.result);

  final MessyDoc doc;
  final harness.DocResult result;
  Duration latency = Duration.zero;
  String? error; // safe message only
  int rejected = 0;
  bool truncated = false;
  String? reply;
  Map<String, FieldDecision> decisions = const {};
  String? fallback;

  /// Hybrid only: why the LLM part was not used.
  LlmFailure? llmFailure;

  /// Values shown as FOUND that are not written in the document text.
  int ungroundedFound = 0;

  /// Malformed model reply (plain LLM: the run failed; hybrid: fell back).
  bool get parseFailure => llmFailure == LlmFailure.malformed || (error?.contains('JSON') ?? false);
}

/// Values the user would see as FOUND that are not written in [text]
/// (text compared after harmless normalisation; dates as calendar dates;
/// list items checked on every sub-value). The hallucination count.
int ungroundedFound(ExtractedRecord r, String text) {
  final v = GroundingValidator(text);
  final dates = RuleBasedMedicalExtractor.datesWritten(text);
  var n = 0;
  for (final f in [
    r.title, r.doctor, r.hospital, r.patientName, r.patientAge, r.patientSex, r.patientIdNumber, r.visitId, //
    r.facilityLocation, r.department, r.diagnosis, r.notes, r.followUpInstructions, r.testsOrdered,
  ]) {
    if (f.isFound && !v.inSource(f.value)) n++;
  }
  for (final f in [r.date, r.reportDate, r.followUpDate]) {
    final d = f.value;
    if (f.isFound && d != null && !dates.containsKey(DateTime(d.year, d.month, d.day))) n++;
  }
  bool bad(List<String?> parts) => parts.any((s) => s != null && s.trim().isNotEmpty && !v.inSource(s));
  for (final t in r.labResults) {
    final x = t.value;
    if (!t.isUncertain && bad([x.testName, x.value, x.unit, x.referenceRange])) n++;
  }
  for (final m in r.medicines) {
    final x = m.value;
    if (!m.isUncertain && bad([x.name, x.dosage, x.frequency, x.duration])) n++;
  }
  return n;
}

class Engine {
  Engine(this.extractor, this.detail, {this.dispose, this.cache, this.label, this.gemini});

  /// The Gemini client, to stop at once when its daily quota is used up.
  final GeminiLlmClient? gemini;

  /// Column name when several engines share an extractor name ("Hybrid").
  final String? label;

  /// LLM reply cache; a cached reply's ORIGINAL generation time is added to
  /// the document's latency so replays do not look faster than they are.
  final CachingLlmClient? cache;

  final MedicalInfoExtractor extractor;
  String detail;
  final Future<void> Function()? dispose;
  final runs = <Run>[];

  String get name => label ?? extractor.name;
  List<harness.DocResult> get results => [for (final r in runs) r.result];
}

Future<Run> runOne(MessyDoc doc, MedicalInfoExtractor x) async {
  // Exactly what the rule-based harness gives the rules.
  final ctx = ExtractionContext(fromOcr: doc.fromOcr, ocrQuality: textQuality(doc.text));
  final watch = Stopwatch()..start();
  try {
    final out = await x.extract(doc.text, context: ctx);
    return Run(doc, harness.scoreRecord(doc, out.record, typeDetail: x.name))
      ..latency = watch.elapsed
      ..rejected = out.rejectedValues
      ..truncated = out.truncated
      ..reply = out.rawReply
      ..decisions = out.decisions
      ..fallback = out.fallbackReason
      ..llmFailure = out.llmFailure
      ..error = out.llmError
      ..ungroundedFound = ungroundedFound(out.record, doc.text);
  } catch (e) {
    final error = e is LlmException ? e.message : e.runtimeType.toString();
    // Parsing/model failure: nothing extracted, same denominators.
    return Run(
        doc,
        harness.scoreRecord(doc, const ExtractedRecord.empty(), typeDetail: '${x.name} failed')
          ..crash = 'Extraction failed: $error',
      )
      ..latency = watch.elapsed
      ..error = error;
  }
}

// -------------------------------------------------------------- report

String ok(harness.Row r) => r.outcome == null ? '-' : (r.outcome!.isFailure ? 'fail' : 'ok');

/// Short cell text for the per-document table.
String cell(harness.Row? r) {
  if (r == null) return '-';
  final o = r.outcome;
  final got = harness.esc(r.extracted.length > 40 ? '${r.extracted.substring(0, 40)}...' : r.extracted);
  return switch (o) {
    null => 'n/s',
    harness.Outcome.correctFound => 'Correct',
    harness.Outcome.correctMissing => 'Correct (missing)',
    harness.Outcome.correctUncertain => 'Correct (uncertain: $got)',
    harness.Outcome.overCautious => 'Correct, flagged uncertain',
    harness.Outcome.missed => '**Missed**',
    harness.Outcome.wrongValue => '**Wrong**: $got',
    harness.Outcome.extraText => '**Extra text**: $got',
    harness.Outcome.hallucinated => '**Unsupported**: $got',
    harness.Outcome.falseCertainty => '**False certainty**: $got',
  };
}

/// Stable row keys so rows line up across extractors: sub-rows are keyed
/// under their medicine; extra rows are numbered.
List<(String, harness.Row)> keyed(harness.DocResult d) {
  final out = <(String, harness.Row)>[];
  var parent = '';
  final seen = <String, int>{};
  for (final r in d.rows) {
    if (r.outcome == null) continue;
    final String key;
    if (r.field.startsWith('  ')) {
      key = '$parent / ${r.field.trim()}';
    } else {
      parent = r.field;
      key = r.field;
    }
    final n = seen.update(key, (v) => v + 1, ifAbsent: () => 0);
    out.add((n == 0 ? key : '$key #${n + 1}', r));
  }
  return out;
}

/// Field family for the per-field table.
String family(harness.Row r, String key) {
  if (key.contains(' / ')) {
    final sub = key.split(' / ').last;
    return key.startsWith('Medicine') ? 'Medicine $sub${sub == 'dosage' ? ' (strength)' : ''}' : sub;
  }
  if (r.field.startsWith('Medicine "')) return 'Medicine (name / presence)';
  if (r.field.startsWith('Lab "')) return 'Lab result (row)';
  return r.field;
}

String buildComparison(List<Engine> engines, {required bool selfTest, bool realDocs = false}) {
  final s = StringBuffer();
  final pct = harness.pct;
  final docs = engines.first.runs.map((r) => r.doc).toList();
  String ms(Duration d) => '${(d.inMilliseconds / 1000).toStringAsFixed(1)} s';

  s
    ..writeln('# Extractor Comparison: ${engines.map((e) => e.name).join(' vs ')}')
    ..writeln()
    ..writeln(
      'Generated by `test_messy/extractor_comparison_test.dart`. Same ${docs.length} '
      '${realDocs ? 'PRIVATE REAL documents (never commit or share this report)' : 'synthetic documents'}, same input '
      'text and OCR context, same ground truth and scoring as `REPORT.md`. Every LLM uses the same structured '
      'prompt (`StructuredLlmMedicalExtractor`) and the same grounding guard (values must be written in the '
      'document, dates must match a written date, diagnosis needs an explicit label). The LLM\'s own status is '
      'never trusted to upgrade a value to FOUND. Failures are reported as-is; nothing was fixed.',
    )
    ..writeln();
  if (selfTest) {
    s
      ..writeln('> **Includes the HARNESS SELF-TEST engine (`fake`). Its numbers are not a model result.**')
      ..writeln();
  }
  s.writeln('| Extractor | Details |');
  s.writeln('|---|---|');
  for (final e in engines) {
    s.writeln('| ${e.name} | ${harness.esc(e.detail)} |');
  }

  // 1. Overall metrics.
  final metrics = {for (final e in engines) e.name: bench.Metrics.of(e.results)};
  s
    ..writeln()
    ..writeln('## 1. Overall metrics')
    ..writeln()
    ..writeln('| Metric | ${engines.map((e) => e.name).join(' | ')} |')
    ..writeln('|---|${engines.map((_) => '---').join('|')}|');
  void row(String name, String Function(bench.Metrics m, Engine e) f) =>
      s.writeln('| $name | ${engines.map((e) => f(metrics[e.name]!, e)).join(' | ')} |');
  row('Documents passed (every scored field correct)', (m, _) => '${m.passed}/${m.n}');
  row('1. Document classification accuracy', (m, _) => pct(m.typeOk, m.n));
  row('2. Field extraction accuracy (present fields)', (m, _) => pct(m.presentOk, m.presentN));
  row('3. Missing-field detection accuracy', (m, _) => pct(m.missingOk, m.missingN));
  row('4. Uncertain-field detection accuracy', (m, _) => pct(m.uncertainOk, m.uncertainN));
  row(
    '5. Unsupported / incorrect extractions (total)',
    (m, _) =>
        '${m.count(harness.Outcome.hallucinated) + m.count(harness.Outcome.wrongValue) + m.count(harness.Outcome.falseCertainty) + m.count(harness.Outcome.extraText)}',
  );
  row(
    '&nbsp;&nbsp;unsupported (value not in document / extra item)',
    (m, _) => '${m.count(harness.Outcome.hallucinated)}',
  );
  row('&nbsp;&nbsp;wrong value', (m, _) => '${m.count(harness.Outcome.wrongValue)}');
  row(
    '&nbsp;&nbsp;false certainty (unreliable value marked FOUND)',
    (m, _) => '${m.count(harness.Outcome.falseCertainty)}',
  );
  row('&nbsp;&nbsp;right value + extra text', (m, _) => '${m.count(harness.Outcome.extraText)}');
  row('Missed values', (m, _) => '${m.count(harness.Outcome.missed)}');
  row(
    '6. Parsing failures (failed runs + empty runs)',
    (m, _) => '${m.crashes + m.emptyRuns} (failed ${m.crashes}, empty ${m.emptyRuns})',
  );
  row(
    'LLM parse failures (malformed reply; hybrid: fell back to rules)',
    (_, e) => '${e.runs.where((r) => r.parseFailure).length}',
  );
  row(
    'LLM timeouts / errors (hybrid: fell back to rules)',
    (_, e) =>
        '${e.runs.where((r) => r.llmFailure == LlmFailure.timeout || r.llmFailure == LlmFailure.error).length}',
  );
  row(
    'Hallucinations (value not written in the document shown as FOUND)',
    (_, e) => '${e.runs.fold<int>(0, (a, r) => a + r.ungroundedFound)}',
  );
  row('Values discarded by grounding guard (grounding rejections)', (_, e) => '${e.runs.fold<int>(0, (a, r) => a + r.rejected)}');
  row('Fell back to rules (LLM failed / empty)', (_, e) => '${e.runs.where((r) => r.fallback != null).length}');
  row('Mean latency per document', (_, e) {
    if (e.runs.isEmpty) return 'n/a';
    return ms(Duration(milliseconds: e.runs.fold<int>(0, (a, r) => a + r.latency.inMilliseconds) ~/ e.runs.length));
  });

  // Per-field comparison on a common answer key: for each document, every
  // expected row any extractor produced. A medicine missed outright still
  // counts its strength/frequency/... as failures, so an extractor is not
  // rewarded with a smaller denominator. Extra (invented) items count
  // against the extractor that produced them.
  final fams = <String>[];
  final famStats = <String, Map<String, (int, int)>>{};
  void tally(String f, String engine, bool good) {
    if (!fams.contains(f)) fams.add(f);
    final m = famStats.putIfAbsent(f, () => {});
    final (g, all) = m[engine] ?? (0, 0);
    m[engine] = (g + (good ? 1 : 0), all + 1);
  }

  for (var i = 0; i < docs.length; i++) {
    final perEngine = [
      for (final e in engines) {for (final (k, row) in keyed(e.runs[i].result)) k: row},
    ];
    final answerKey = <String, harness.Row>{};
    for (final m in perEngine) {
      m.forEach((k, row) {
        if (!row.field.contains('(extra)')) answerKey.putIfAbsent(k, () => row);
      });
    }
    for (final (j, e) in engines.indexed) {
      answerKey.forEach((k, ref) {
        final row = perEngine[j][k];
        // Absent sub-row: its medicine/test was not found. Correct only if
        // the answer is "not in the document".
        tally(family(ref, k), e.name, row == null ? ref.expected == 'MISSING' : !row.outcome!.isFailure);
      });
      perEngine[j].forEach((k, row) {
        if (row.field.contains('(extra)')) tally(family(row, k), e.name, false);
      });
    }
  }
  final keyScore = {
    for (final e in engines)
      e.name: famStats.values.where((m) => m[e.name] != null).fold<(int, int)>((
        0,
        0,
      ), (a, m) => (a.$1 + m[e.name]!.$1, a.$2 + m[e.name]!.$2)),
  };
  s
    ..writeln()
    ..writeln('## 2. Per-field comparison (correct / scored)')
    ..writeln()
    ..writeln(
      'Same answer key for every extractor (a medicine that was not found counts all its sub-fields as failures). '
      'Invented extra items count against the extractor that produced them.',
    )
    ..writeln()
    ..writeln(
      '**All scored fields, common answer key:** '
      '${engines.map((e) => '${e.name} ${pct(keyScore[e.name]!.$1, keyScore[e.name]!.$2)}').join(' | ')}',
    )
    ..writeln()
    ..writeln('| Field | ${engines.map((e) => e.name).join(' | ')} |')
    ..writeln('|---|${engines.map((_) => '---').join('|')}|');
  for (final f in fams) {
    final m = famStats[f]!;
    s.writeln(
      '| ${harness.esc(f)} | ${engines.map((e) {
        final v = m[e.name];
        return v == null ? '-' : pct(v.$1, v.$2);
      }).join(' | ')} |',
    );
  }

  // Wins / losses vs rules.
  final rules = engines.where((e) => e.name == 'Rules').firstOrNull;
  if (rules != null) {
    for (final e in engines.where((e) => e != rules)) {
      final gained = <String>[], lost = <String>[];
      for (final (i, r) in e.runs.indexed) {
        final base = {for (final (k, row) in keyed(rules.runs[i].result)) k: row};
        for (final (k, row) in keyed(r.result)) {
          final b = base[k];
          if (b == null) continue;
          final line =
              '`${r.doc.id}` - ${harness.esc(k)}: expected ${harness.esc(row.expected)}; '
              '${rules.name}: ${cell(b)}; ${e.name}: ${cell(row)}';
          if (!row.outcome!.isFailure && b.outcome!.isFailure) gained.add(line);
          if (row.outcome!.isFailure && !b.outcome!.isFailure) lost.add(line);
        }
      }
      s
        ..writeln()
        ..writeln('## 3. ${e.name} succeeded, rules failed (${gained.length})')
        ..writeln()
        ..writeAll(gained.map((l) => '- $l\n'))
        ..writeln()
        ..writeln('## 4. Rules succeeded, ${e.name} failed (${lost.length})')
        ..writeln()
        ..writeAll(lost.map((l) => '- $l\n'));
    }
  }

  // Failures and unsupported/incorrect extractions, per extractor.
  const incorrect = {
    harness.Outcome.hallucinated,
    harness.Outcome.wrongValue,
    harness.Outcome.falseCertainty,
    harness.Outcome.extraText,
  };
  for (final e in engines) {
    final failed = [
      for (final r in e.runs)
        for (final (k, row) in keyed(r.result))
          if (row.outcome!.isFailure) (r, k, row),
    ];
    final parse = e.runs.where((r) => r.error != null).toList();
    s
      ..writeln()
      ..writeln(
        '## 5. ${e.name}: unsupported / incorrect extractions (${failed.where((f) => incorrect.contains(f.$3.outcome)).length})',
      )
      ..writeln()
      ..writeln('| Document | Field | Outcome | Expected | Extracted | Why |')
      ..writeln('|---|---|---|---|---|---|');
    for (final (r, k, row) in failed.where((f) => incorrect.contains(f.$3.outcome))) {
      s.writeln(
        '| `${r.doc.id}` | ${harness.esc(k)} | ${row.outcome!.label} | ${harness.esc(row.expected)} | '
        '${harness.esc(row.extracted)} | ${harness.esc(row.reason)} |',
      );
    }
    s
      ..writeln()
      ..writeln(
        '## 6. ${e.name}: missed values (${failed.where((f) => f.$3.outcome == harness.Outcome.missed).length})',
      )
      ..writeln()
      ..writeln(
        failed
            .where((f) => f.$3.outcome == harness.Outcome.missed)
            .map((f) => '`${f.$1.doc.id}` ${harness.esc(f.$2)}')
            .join('; '),
      )
      ..writeln();
    if (parse.isNotEmpty) {
      s
        ..writeln('Parsing/model failures: ${parse.map((r) => '`${r.doc.id}` (${harness.esc(r.error!)})').join('; ')}')
        ..writeln();
    }
  }

  // Hybrid merge decisions (provenance; no values).
  for (final e in engines.where((e) => e.runs.any((r) => r.decisions.isNotEmpty))) {
    final counts = <String, int>{};
    final resolved = <String>[];
    for (final r in e.runs) {
      r.decisions.forEach((field, d) {
        counts.update('${d.source.name} / ${d.validation.name}', (v) => v + 1, ifAbsent: () => 1);
        if (d.source != DecisionSource.none && d.note.isNotEmpty && d.note != 'agree' && !d.note.startsWith('rules ')) {
          final row = r.result.rows.where((x) => x.field.toLowerCase().startsWith(_scoredName(field))).firstOrNull;
          resolved.add('`${r.doc.id}` $field: $d${row?.outcome == null ? '' : ' -> scored ${row!.outcome!.label}'}');
        }
      });
    }
    s
      ..writeln()
      ..writeln('## 8. ${e.name}: merge decisions')
      ..writeln()
      ..writeln('| Source / validation | Fields |')
      ..writeln('|---|---|')
      ..writeAll(
        (counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).map((c) => '| ${c.key} | ${c.value} |'),
        _nl,
      )
      ..writeln()
      ..writeln()
      ..writeln('Disagreements and corrections (${resolved.length}):')
      ..writeln()
      ..writeAll(resolved.map((l) => '- ${harness.esc(l)}'), _nl)
      ..writeln();
  }

  // Per-document comparison.
  s
    ..writeln()
    ..writeln('## 7. Per-document comparison')
    ..writeln()
    ..writeln(
      'Cells: Correct / Missed / Wrong / Extra text / Unsupported (value not in the document) / '
      'False certainty. "-" = row not produced (e.g. the medicine itself was not found).',
    );
  for (final (i, d) in docs.indexed) {
    final perEngine = [
      for (final e in engines) {for (final (k, row) in keyed(e.runs[i].result)) k: row},
    ];
    final keys = <String>[];
    for (final m in perEngine) {
      for (final k in m.keys) {
        if (!keys.contains(k)) keys.add(k);
      }
    }
    final verdict = engines.map((e) => '${e.name} ${e.runs[i].result.passed ? 'PASS' : 'FAIL'}').join(', ');
    s
      ..writeln()
      ..writeln('### `${d.id}` ($verdict)')
      ..writeln()
      ..writeln('${harness.esc(d.description)}  ')
      ..writeln(
        'Source: ${d.fromOcr ? 'simulated OCR' : 'text'} | OCR-quality score: ${textQuality(d.text).toStringAsFixed(2)}',
      )
      ..writeln()
      ..writeln('| Field | Expected | ${engines.map((e) => e.name).join(' | ')} |')
      ..writeln('|---|---|${engines.map((_) => '---').join('|')}|');
    for (final k in keys) {
      final expected = perEngine.map((m) => m[k]?.expected).whereType<String>().first;
      s.writeln('| ${harness.esc(k)} | ${harness.esc(expected)} | ${perEngine.map((m) => cell(m[k])).join(' | ')} |');
    }
    // Why each extractor failed.
    final why = <String>[];
    for (final e in engines) {
      final r = e.runs[i];
      if (r.error != null) {
        why.add('- **${e.name}**: run failed (${harness.esc(r.error!)}); scored as nothing extracted.');
      }
      for (final (k, row) in keyed(r.result)) {
        if (row.outcome!.isFailure) {
          why.add('- **${e.name}** ${harness.esc(k)}: ${row.outcome!.label} - ${harness.esc(row.reason)}');
        }
      }
      if (r.rejected > 0) {
        why.add('- **${e.name}**: grounding guard discarded ${r.rejected} value(s) not written in the document.');
      }
    }
    if (why.isNotEmpty) {
      s
        ..writeln()
        ..writeln('Why:')
        ..writeAll(why.map((w) => '$w\n'));
    }
    for (final e in engines.where((e) => e.runs[i].reply != null)) {
      s
        ..writeln()
        ..writeln('<details><summary>${e.name} raw reply (${ms(e.runs[i].latency)})</summary>')
        ..writeln()
        ..writeln('```json')
        ..writeln(e.runs[i].reply)
        ..writeln('```')
        ..writeln()
        ..writeln('</details>');
    }
    s
      ..writeln()
      ..writeln('<details><summary>Input text (unchanged)</summary>')
      ..writeln()
      ..writeln('```')
      ..writeln(d.text)
      ..writeln('```')
      ..writeln()
      ..writeln('</details>');
  }
  return s.toString();
}

/// Line separator for writeAll.
final _nl = String.fromCharCode(10);

/// Harness row name for a decision field key.
String _scoredName(String field) => switch (field) {
  'type' => 'document type',
  'hospital' => 'hospital',
  'patient' => 'patient',
  'followUpDate' || 'followUpInstructions' => 'follow-up',
  _ => field.toLowerCase(),
};

// -------------------------------------------------------------- engines

/// HARNESS SELF-TEST: canned replies in the structured schema. Not a model.
class FakeStructuredClient implements LlmClient {
  static const docIds = ['rx_no_heading_2digit_year', 'opd_note_imp_month_name_date'];

  @override
  String get displayName => 'Fake (self-test)';
  @override
  bool get isCloud => false;
  @override
  int get maxInputChars => 60000;
  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<String> complete({required String system, required String prompt, int maxOutputTokens = 2048}) async {
    Map<String, Object?> f(String? v, [String? ev, String status = 'FOUND']) => v == null
        ? {'status': 'MISSING', 'value': null, 'evidence': null}
        : {'status': status, 'value': v, 'evidence': ev ?? v};
    if (prompt.contains('Tab Metformin 500')) {
      return jsonEncode({
        'document_type': {'status': 'FOUND', 'value': 'prescription'},
        'doctor': f('Dr. S. Kumar'),
        'patient': f('Kavin'),
        // Deliberately invented: must be discarded by the grounding guard.
        'hospital': f('City Hospital'),
        'document_date': f('2026-09-15', 'Date: 15/09/26'),
        'follow_up_date': f(null),
        'follow_up_interval': f('4 wks', 'Review after 4 wks'),
        'diagnosis': f(null),
        'advice': f(null),
        'medicines': [
          {
            'name': 'Metformin',
            'strength': '500',
            'dosage': null,
            'frequency': '1-0-1',
            'duration': '30d',
            'instructions': 'after food',
            'evidence': 'Tab Metformin 500',
            'status': 'FOUND',
          },
        ],
        'lab_results': <Object>[],
        'imaging': null,
      });
    }
    return 'not json'; // exercises the parsing-failure path
  }
}

Future<Engine> makeEngine(String id, Map<String, String> env) async {
  switch (id) {
    case 'rules':
      return Engine(const RuleBasedMedicalExtractor(), 'production RuleBasedMedicalExtractor (unchanged)');
    case 'fake':
      return Engine(
        StructuredLlmMedicalExtractor(FakeStructuredClient(), name: 'Fake'),
        'HARNESS SELF-TEST canned replies, not a model',
      );
    case 'gemini' || 'gemini-hybrid':
      final client = GeminiLlmClient(
        apiKey: env['GEMINI_API_KEY'] ?? '',
        model: env['GEMINI_MODEL'] ?? GeminiLlmClient.defaultModel,
        minInterval: Duration(seconds: int.tryParse(env['GEMINI_MIN_INTERVAL_S'] ?? '') ?? 7),
      );
      final gemini = StructuredLlmMedicalExtractor(CachingLlmClient(client, 'gemini-${client.model}'), name: 'Gemini');
      return Engine(
        id == 'gemini' ? gemini : HybridMedicalExtractor(rules: const RuleBasedMedicalExtractor(), llm: gemini),
        'Gemini API `${client.model}`, temperature 0, JSON response schema'
        '${id == 'gemini' ? '' : '; hybrid = production HybridMedicalExtractor (rules + this model)'}',
        label: id == 'gemini' ? null : 'Gemini hybrid',
        gemini: client,
        dispose: () async => client.close(),
      );
    case 'ollama' || 'ollama-hybrid':
      // A model served by Ollama on this computer (nothing leaves it).
      // OLLAMA_STRICT=1: reply locked to the extraction schema, longer reply budget.
      final strict = env['OLLAMA_STRICT'] == '1';
      final client = OllamaLlmClient(
        model: env['OLLAMA_MODEL'] ?? OllamaLlmClient.defaultModel,
        schema: strict ? OllamaLlmClient.fromGeminiSchema(GeminiLlmClient.responseSchema) : null,
        minReplyTokens: strict ? 4096 : 0,
      );
      if (!await client.isAvailable()) fail('Ollama is not running (http://localhost:11434)');
      final cached = CachingLlmClient(client, 'ollama-${client.model}${strict ? '-strict' : ''}');
      return Engine(
        id == 'ollama'
            ? StructuredLlmMedicalExtractor(cached, name: 'Ollama ${client.model}')
            : HybridMedicalExtractor(rules: const RuleBasedMedicalExtractor(), llm: LocalLLMMedicalExtractor(cached)),
        'Ollama `${client.model}` on this PC (GPU if available), temperature 0, JSON mode'
        '${id == 'ollama' ? '' : '; hybrid = production HybridMedicalExtractor with this model'}',
        cache: cached,
        label: '${id == 'ollama' ? 'Qwen 7B' : 'Hybrid 7B'}${strict ? ' (strict)' : ''}',
        dispose: () async => client.close(),
      );
    default:
      fail('Unknown extractor "$id" (rules | gemini | gemini-hybrid | ollama | ollama-hybrid | fake)');
  }
}

/// Stores each model reply on disk (test_messy/.llm_cache/, git-ignored,
/// synthetic data only) so a run limited by a free-tier daily quota can be
/// finished on a later day without spending requests again. The cache key
/// covers model, prompt and document text: any change asks the model anew.
class CachingLlmClient implements LlmClient {
  CachingLlmClient(this.inner, this.tag);

  final LlmClient inner;
  final String tag;
  /// Moved inside the private folder for CORPUS=real.
  static Directory dir = Directory('test_messy/.llm_cache');
  int hits = 0;

  /// Original generation time of replies served from the cache.
  Duration replayed = Duration.zero;

  @override
  String get displayName => inner.displayName;
  @override
  bool get isCloud => inner.isCloud;
  @override
  int get maxInputChars => inner.maxInputChars;
  @override
  Future<bool> isAvailable() => inner.isAvailable();

  @override
  Future<String> complete({required String system, required String prompt, int maxOutputTokens = 2048}) async {
    final key = sha256.convert(utf8.encode('$tag\n$system\n$prompt')).toString();
    final file = File('${dir.path}/$key.txt');
    final ms = File('${dir.path}/$key.ms');
    if (file.existsSync()) {
      hits++;
      replayed += Duration(milliseconds: int.tryParse(ms.existsSync() ? ms.readAsStringSync() : '') ?? 0);
      return file.readAsStringSync();
    }
    final watch = Stopwatch()..start();
    final reply = await inner.complete(system: system, prompt: prompt, maxOutputTokens: maxOutputTokens);
    dir.createSync(recursive: true);
    file.writeAsStringSync(reply);
    ms.writeAsStringSync('${watch.elapsedMilliseconds}');
    return reply;
  }
}

// ----------------------------------------------------------------- main

/// Engines that send document text off this PC. On CORPUS=real they need
/// REAL_ALLOW_CLOUD=1 (the kit does no de-identification).
const cloudEngines = {'gemini', 'gemini-hybrid'};

/// Why a CORPUS=real run with engines [ids] must not start, or null.
String? realCloudRefusal(List<String> ids, Map<String, String> env) {
  final cloud = ids.where(cloudEngines.contains).toList();
  if (cloud.isEmpty || env['REAL_ALLOW_CLOUD'] == '1') return null;
  return 'Refusing to send REAL documents to a cloud engine (${cloud.join(', ')}). The kit does not '
      'de-identify anything. Only if you have removed names/IDs yourself and accept the risk, '
      'set REAL_ALLOW_CLOUD=1.';
}

void main() {
  test('extractor comparison', () async {
    final env = Platform.environment;
    final corpus = (env['CORPUS'] ?? '').toLowerCase();
    // CORPUS=real: the owner's private documents (real_corpus.dart).
    final real = corpus == 'real';
    final ids = (env['EXTRACTORS'] ?? (real ? 'rules' : 'rules,gemini'))
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .toList();
    if (real) {
      final refusal = realCloudRefusal(ids, env);
      if (refusal != null) fail(refusal);
      assertPrivate(realDir());
      // Model replies contain document values: keep them in the private folder.
      CachingLlmClient.dir = Directory('${realDir()}${Platform.pathSeparator}.llm_cache');
    }
    if (ids.any(cloudEngines.contains) && (env['GEMINI_API_KEY'] ?? '').isEmpty) {
      markTestSkipped('GEMINI_API_KEY not set; Gemini comparison skipped');
      return;
    }
    // CORPUS=heldout: documents never used to tune any extractor.
    final heldOut = corpus == 'heldout';
    var docs = real
        ? await loadRealCorpus()
        : heldOut
        ? [...heldOutCorpus]
        : [...messyCorpus, ...loadPdfCorpus()];
    final selfTest = ids.contains('fake');
    if (selfTest) docs = docs.where((d) => FakeStructuredClient.docIds.contains(d.id)).toList();
    final only = env['LLM_DOCS']?.split(',').map((s) => s.trim()).toSet();
    if (only != null) docs = docs.where((d) => only.contains(d.id)).toList();
    final limit = int.tryParse(env['LLM_DOC_LIMIT'] ?? '');
    if (limit != null) docs = docs.take(limit).toList();
    expect(docs, isNotEmpty);

    final engines = <Engine>[];
    for (final id in ids) {
      final e = await makeEngine(id, env);
      for (final (i, d) in docs.indexed) {
        final before = e.cache?.replayed ?? Duration.zero;
        final r = await runOne(d, e.extractor);
        r.latency += (e.cache?.replayed ?? Duration.zero) - before;
        e.runs.add(r);
        // Progress only: no document text, values or replies.
        // ignore: avoid_print
        print(
          '[${e.name} ${i + 1}/${docs.length}] ${d.id}: ${(r.latency.inMilliseconds / 1000).toStringAsFixed(1)} s'
          '${r.error == null ? '' : ' FAILED (${r.error})'} rejected=${r.rejected}',
        );
        if (e.gemini?.quotaExhausted ?? false) {
          // Stop at once: no more requests against a used-up free tier.
          e.runs.removeLast(); // this document was not answered
          // ignore: avoid_print
          print('Gemini daily quota used up: stopping ${e.name} after ${e.runs.length} document(s).');
          break;
        }
      }
      engines.add(e);
      if (e.gemini?.quotaExhausted ?? false) break;
    }
    for (final e in engines) {
      if (e.extractor case StructuredLlmMedicalExtractor(client: CachingLlmClient(inner: final GeminiLlmClient c))) {
        final cache = (e.extractor as StructuredLlmMedicalExtractor).client as CachingLlmClient;
        e.detail =
            '${e.detail}; model version reported by the API: ${c.lastModelVersion ?? 'n/a (all replies cached)'}'
            '; ${cache.hits}/${e.runs.length} replies from the local cache of earlier runs';
      }
    }
    // Quota: report only the documents every engine answered, marked PARTIAL.
    final answered = engines.map((e) => e.runs.length).fold<int>(docs.length, (a, b) => a < b ? a : b);
    final partial = answered < docs.length || engines.length < ids.length;
    if (answered == 0) {
      // ignore: avoid_print
      print('Gemini daily quota used up before any document was answered. No report written.');
      return;
    }
    for (final e in engines) {
      e.runs.removeRange(answered, e.runs.length);
    }

    var report = buildComparison(engines, selfTest: selfTest, realDocs: real);
    if (partial) {
      report = report.replaceFirst(
        '\n',
        '\n\n> **PARTIAL RUN: the Gemini free-tier daily quota ran out. Only the first $answered of ${docs.length} '
            'documents are scored${engines.length < ids.length ? ', and engines after the quota stop were not run' : ''}.'
            ' Replies so far are cached; run again after the quota resets for the full set.**\n',
      );
    }
    final file = real
        // Inside the ignored folder, never a tracked path.
        ? '${realDir()}${Platform.pathSeparator}REPORT_REAL.md'
        : selfTest
        ? 'test_messy/REPORT_COMPARISON_selftest.md'
        : heldOut
        ? 'test_messy/REPORT_COMPARISON_heldout.md'
        : 'test_messy/REPORT_COMPARISON.md';
    File(file).writeAsStringSync(report);
    // ignore: avoid_print
    print(report.substring(report.indexOf('## 1. Overall'), report.indexOf('## 2. Per-field')));

    if (selfTest) {
      final fake = engines.firstWhere((e) => e.name == 'Fake');
      final rx = fake.runs.firstWhere((r) => r.doc.id == 'rx_no_heading_2digit_year');
      expect(rx.error, isNull);
      expect(rx.rejected, greaterThanOrEqualTo(1)); // "City Hospital" discarded
      final hospital = rx.result.rows.firstWhere((r) => r.field == 'Hospital/clinic');
      expect(hospital.outcome, harness.Outcome.correctMissing);
      final opd = fake.runs.firstWhere((r) => r.doc.id == 'opd_note_imp_month_name_date');
      expect(opd.error, isNotNull); // parsing failure recorded, not crashed
      expect(opd.result.crash, isNotNull);
    }
  }, timeout: Timeout.none);
}
