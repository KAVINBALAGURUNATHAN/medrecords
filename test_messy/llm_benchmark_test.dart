// TESTING/DEBUGGING ONLY: LLM extraction benchmark on the messy corpus.
//
// Runs the production LlmMedicalExtractor (prompt + JSON parsing + grounding
// guard) over the SAME synthetic corpus and the SAME scoring as
// messy_documents_test.dart, and compares against the rule-based baseline.
// Synthetic data only. Nothing in lib/ is modified; failures are reported.
//
// Engines (env var LLM_ENGINE):
//   fake    (default) deterministic canned replies for 3 docs. HARNESS
//           SELF-TEST ONLY - not a model result.
//   ondevice  Qwen2.5-1.5B-Instruct (.litertlm) through flutter_gemma +
//           LiteRT-LM, via the production OnDeviceLlmClient. Needs
//           LLM_MODEL_PATH (absolute path to the .litertlm file) and the
//           LiteRT-LM DLLs on PATH (see test_messy/README in the report).
//   cloud   Claude via the production CloudLlmClient. Needs ANTHROPIC_API_KEY
//           in the environment (read at runtime, never printed or written).
// Optional: LLM_DOCS=id1,id2 (subset), LLM_DOC_LIMIT=N (first N docs).
//
// Run:
//   flutter test test_messy/llm_benchmark_test.dart
//   LLM_ENGINE=cloud ANTHROPIC_API_KEY=... flutter test test_messy/llm_benchmark_test.dart
// Report: test_messy/REPORT_LLM_<engine>.md

import 'dart:io';

import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:flutter_gemma_litertlm/flutter_gemma_litertlm.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/processing/data/cloud_ai_settings.dart';
import 'package:medrecords/features/processing/data/cloud_llm_client.dart';
import 'package:medrecords/features/processing/data/on_device_llm_client.dart';
import 'package:medrecords/features/processing/data/on_device_model_manager.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/llm_medical_extractor.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

import 'corpus.dart';
import 'corpus_pdf.dart';
import 'messy_documents_test.dart' as harness;
import 'schema.dart';

// ------------------------------------------------------------ run records

class LlmRun {
  LlmRun(this.doc);

  final MessyDoc doc;
  late harness.DocResult llmOnly;
  late harness.DocResult withFallback;
  String? error; // LlmException / other failure (safe message)
  int rejected = 0;
  bool truncated = false;
  Duration latency = Duration.zero;
  String? reply; // raw model reply (synthetic data only)

  /// Scalar fields the model returned as a bare value instead of the
  /// requested {"value","evidence","unclear"} object. LlmMedicalExtractor
  /// treats these as MISSING without counting them as rejected.
  int bareFields = 0;
  bool get usedFallback => error != null;
}

/// Records the raw reply so it can go in the report (never the console).
class RecordingClient implements LlmClient {
  RecordingClient(this.inner);

  final LlmClient inner;
  String? lastReply;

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
    lastReply = null;
    final r = await inner.complete(system: system, prompt: prompt, maxOutputTokens: maxOutputTokens);
    lastReply = r;
    return r;
  }
}

ExtractionContext _ctx(MessyDoc d) => ExtractionContext(fromOcr: d.fromOcr, ocrQuality: textQuality(d.text));

Future<LlmRun> runLlmDoc(MessyDoc doc, RecordingClient client) async {
  final run = LlmRun(doc);
  final watch = Stopwatch()..start();
  try {
    final x = await const LlmMedicalExtractor().extract(doc.text, client, context: _ctx(doc));
    run.latency = watch.elapsed;
    run.rejected = x.rejectedValues;
    run.truncated = x.truncated;
    run.reply = client.lastReply;
    run.bareFields = countBareFields(run.reply);
    run.llmOnly = harness.scoreRecord(doc, x.record, typeDetail: 'LLM');
    run.withFallback = run.llmOnly;
  } catch (e) {
    run.latency = watch.elapsed;
    run.reply = client.lastReply;
    // Only safe messages: LlmException never carries document text.
    run.error = e is LlmException ? e.toString() : e.runtimeType.toString();
    // LLM-only: nothing usable was extracted. Score an empty record so the
    // document's fields count as missed (same denominators as the rules run).
    run.llmOnly = harness.scoreRecord(doc, const ExtractedRecord.empty(), typeDetail: 'LLM failed')
      ..crash = 'LLM extraction failed: ${run.error}';
    // Production (DocumentProcessingService.analyze): any on-device AI
    // failure falls back to the built-in rules.
    run.withFallback = harness.runDoc(doc);
  }
  return run;
}

const _fFields = [
  'title', 'date', 'doctor', 'hospital', 'patient_name', 'department', 'diagnosis', 'notes', //
  'follow_up_date', 'follow_up_instructions', 'tests_ordered',
];

int countBareFields(String? reply) {
  if (reply == null) return 0;
  try {
    final j = LlmMedicalExtractor.parseJsonObject(reply);
    return _fFields.where((k) => j[k] != null && j[k] is! Map).length;
  } catch (_) {
    return 0;
  }
}

// ---------------------------------------------------------------- metrics

class Metrics {
  Metrics.of(List<harness.DocResult> results) {
    final all = results.expand((d) => d.scored).toList();
    count = (o) => all.where((r) => r.outcome == o).length;
    bool isType(harness.Row r) => r.field == 'Document type';
    final fieldRows = all.where((r) => !isType(r)).toList();
    final present = fieldRows.where((r) => r.expected != 'MISSING' && r.expected != 'none').toList();
    presentOk = present
        .where(
          (r) => const {
            harness.Outcome.correctFound,
            harness.Outcome.overCautious,
            harness.Outcome.correctUncertain,
          }.contains(r.outcome),
        )
        .length;
    presentN = present.length;
    final missing = fieldRows.where((r) => r.expected == 'MISSING').toList();
    missingOk = missing.where((r) => r.outcome == harness.Outcome.correctMissing).length;
    missingN = missing.length;
    final unc = fieldRows.where((r) => r.expected.startsWith('UNCERTAIN')).toList();
    uncertainOk = unc.where((r) => r.outcome == harness.Outcome.correctUncertain).length;
    uncertainN = unc.length;
    crashes = results.where((d) => d.crash != null).length;
    emptyRuns = results.where((d) {
      final s = d.scored.where((r) => !isType(r));
      return d.crash == null &&
          s.any((r) => r.outcome == harness.Outcome.correctFound || r.outcome == harness.Outcome.missed) &&
          !s.any(
            (r) => const {
              harness.Outcome.correctFound,
              harness.Outcome.overCautious,
              harness.Outcome.correctUncertain,
              harness.Outcome.wrongValue,
            }.contains(r.outcome),
          );
    }).length;
    passed = results.where((d) => d.passed).length;
    typeOk = results.where((d) => d.typeCorrect).length;
    n = results.length;
  }

  late int Function(harness.Outcome) count;
  late int presentOk, presentN, missingOk, missingN, uncertainOk, uncertainN, crashes, emptyRuns, passed, typeOk, n;
}

String _ms(Duration d) => '${(d.inMilliseconds / 1000).toStringAsFixed(1)} s';

String buildLlmReport({
  required String engine,
  required String engineDetail,
  required bool selfTest,
  required List<LlmRun> runs,
  required List<harness.DocResult> rules,
}) {
  final llm = runs.map((r) => r.llmOnly).toList();
  final fb = runs.map((r) => r.withFallback).toList();
  final mR = Metrics.of(rules), mL = Metrics.of(llm), mF = Metrics.of(fb);
  final pct = harness.pct;

  final lat = runs.where((r) => r.error == null).map((r) => r.latency.inMilliseconds).toList()..sort();
  final allLat = runs.map((r) => r.latency.inMilliseconds).toList()..sort();
  String median(List<int> l) => l.isEmpty
      ? 'n/a'
      : _ms(Duration(milliseconds: l.length.isOdd ? l[l.length ~/ 2] : (l[l.length ~/ 2 - 1] + l[l.length ~/ 2]) ~/ 2));
  String mean(List<int> l) => l.isEmpty ? 'n/a' : _ms(Duration(milliseconds: l.reduce((a, b) => a + b) ~/ l.length));
  final failures = runs.where((r) => r.error != null).toList();
  final failureKinds = <String, int>{};
  for (final r in failures) {
    failureKinds.update(r.error!, (v) => v + 1, ifAbsent: () => 1);
  }

  final s = StringBuffer();
  if (selfTest) {
    s
      ..writeln(
        '> **HARNESS SELF-TEST - NOT A MODEL RESULT.** Replies come from a deterministic fake LlmClient with '
        'hand-written JSON for a few documents (one includes a deliberately invented value to exercise the '
        'grounding guard, one is deliberately invalid JSON to exercise the failure + rules-fallback path). '
        'The numbers below say nothing about any model\'s quality.',
      )
      ..writeln();
  }
  s
    ..writeln('Engine: **$engine** - $engineDetail  ')
    ..writeln(
      'Documents: ${runs.length}. Same corpus, ground truth and scoring as `REPORT.md` '
      '(`test_messy/messy_documents_test.dart`). The rules column is recomputed live on the same documents.',
    )
    ..writeln()
    ..writeln('## LLM vs rules (side by side)')
    ..writeln()
    ..writeln(
      '*LLM-only*: an LLM failure (exception / invalid JSON / timeout) is scored as a crash with nothing '
      'extracted. *LLM + rules fallback*: what the production pipeline (`DocumentProcessingService.analyze`) '
      'shows the user - on any LLM failure the rule-based extractor is used instead.',
    )
    ..writeln()
    ..writeln('| Metric | Rules (baseline) | LLM-only | LLM + rules fallback |')
    ..writeln('|---|---|---|---|');
  void row(String name, String Function(Metrics m) f) => s.writeln('| $name | ${f(mR)} | ${f(mL)} | ${f(mF)} |');
  row('Passed (every scored field correct)', (m) => '${m.passed}/${m.n}');
  row('Classification accuracy', (m) => pct(m.typeOk, m.n));
  row('Field extraction accuracy', (m) => pct(m.presentOk, m.presentN));
  row('Missing fields correctly detected', (m) => pct(m.missingOk, m.missingN));
  row('Uncertain fields correctly flagged', (m) => pct(m.uncertainOk, m.uncertainN));
  row('False certainty', (m) => '${m.count(harness.Outcome.falseCertainty)}');
  row('Hallucinated / invented values', (m) => '${m.count(harness.Outcome.hallucinated)}');
  row('Wrong values', (m) => '${m.count(harness.Outcome.wrongValue)}');
  row('Right value + extra text', (m) => '${m.count(harness.Outcome.extraText)}');
  row('Missed values', (m) => '${m.count(harness.Outcome.missed)}');
  row(
    'Parsing failures (crash/LLM failure + empty runs)',
    (m) => '${m.crashes + m.emptyRuns} (failures: ${m.crashes}, empty: ${m.emptyRuns})',
  );
  s
    ..writeln()
    ..writeln('## LLM-specific metrics')
    ..writeln()
    ..writeln('| Metric | Result |')
    ..writeln('|---|---|')
    ..writeln('| LLM failures (fell back to rules in production) | ${failures.length}/${runs.length} |')
    ..writeln(
      '| Failure kinds | ${failureKinds.isEmpty ? 'none' : failureKinds.entries.map((e) => '${harness.esc(e.key)} x${e.value}').join('; ')} |',
    )
    ..writeln(
      '| Values discarded by the grounding guard (not in document text / unlabelled diagnosis) | '
      '${runs.fold<int>(0, (a, r) => a + r.rejected)} (in ${runs.where((r) => r.rejected > 0).length} docs) |',
    )
    ..writeln(
      '| Schema violations: scalar fields returned as a bare value instead of {value, evidence, unclear} '
      '(silently treated as MISSING by LlmMedicalExtractor, NOT counted as rejected) | '
      '${runs.fold<int>(0, (a, r) => a + r.bareFields)} (in ${runs.where((r) => r.bareFields > 0).length} docs) |',
    )
    ..writeln('| Truncated documents (longer than maxInputChars) | ${runs.where((r) => r.truncated).length} |')
    ..writeln('| Latency per doc, successful runs: mean / median | ${mean(lat)} / ${median(lat)} |')
    ..writeln(
      '| Latency per doc, all runs: mean / median / max | ${mean(allLat)} / ${median(allLat)} / '
      '${allLat.isEmpty ? 'n/a' : _ms(Duration(milliseconds: allLat.last))} |',
    )
    ..writeln();

  // The standard report (summary, failures-by-field, per-doc tables) for
  // the LLM-only run, with LLM run details spliced into each document.
  var body = harness.buildReport(llm);
  body = body
      .replaceFirst('# Messy Document Test Report', '# Messy Document Test Report - LLM extraction ($engine)')
      .replaceFirst(
        RegExp(r'Generated by `test_messy/messy_documents_test\.dart`[^\n]*\n'),
        'Generated by `test_messy/llm_benchmark_test.dart`: production `LlmMedicalExtractor` (prompt, JSON '
        'parsing, grounding guard) with the engine below, scored by the unmodified messy-document harness. '
        'Synthetic data only. Failures are reported as-is; nothing was fixed.\n\n${s.toString()}'
        '## Standard report (LLM-only run)\n',
      )
      .replaceFirst('## Summary', '### Summary (LLM-only)');
  for (final r in runs) {
    final head = RegExp('### (PASS|FAIL): `${RegExp.escape(r.doc.id)}`').firstMatch(body);
    if (head == null) continue;
    final at = body.indexOf('<details><summary>Original text', head.end);
    if (at < 0) continue;
    final detail = StringBuffer()
      ..writeln(
        'LLM run: latency ${_ms(r.latency)} | rejected by grounding: ${r.rejected} | '
        'bare (schema-violating) fields dropped: ${r.bareFields} | '
        'truncated: ${r.truncated ? 'yes' : 'no'} | '
        '${r.error == null ? 'LLM result used' : 'LLM FAILED (${harness.esc(r.error!)}) -> production falls back to '
                  'rules (rules result: ${r.withFallback.passed ? 'PASS' : 'FAIL'})'}',
      )
      ..writeln()
      ..writeln('<details><summary>Raw model reply</summary>')
      ..writeln()
      ..writeln('```')
      ..writeln(r.reply ?? '(no reply)')
      ..writeln('```')
      ..writeln()
      ..writeln('</details>')
      ..writeln();
    body = body.replaceRange(at, at, detail.toString());
  }
  return body;
}

// ---------------------------------------------------------------- engines

/// HARNESS SELF-TEST client: canned, hand-written replies. Not a model.
class FakeLlmClient implements LlmClient {
  static const docIds = ['rx_no_heading_2digit_year', 'rx_dash_date_with_diagnosis', 'opd_note_imp_month_name_date'];

  @override
  String get displayName => 'Fake (harness self-test)';
  @override
  bool get isCloud => false;
  @override
  int get maxInputChars => 5000;
  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<String> complete({required String system, required String prompt, int maxOutputTokens = 2048}) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    if (prompt.contains('Reg No. TN-00000')) return _rx1;
    if (prompt.contains('SRI LAKSHMI CLINIC')) return '```json\n$_rx2\n```\nHere is the JSON.';
    if (prompt.contains('Kaveri Family Clinic')) {
      return '{"document_type": "doctor_visit", "doctor": {"value": '; // cut off
    }
    throw const LlmException('No canned reply');
  }

  static const _n = '{"value": null, "evidence": null, "unclear": false}';

  // Realistic reply; "City Hospital" is DELIBERATELY invented (not in the
  // text) so the grounding guard must reject it.
  static const _rx1 =
      '''
{"document_type": "prescription", "type_unclear": false,
 "title": $_n,
 "date": {"value": "2026-09-15", "evidence": "Date: 15/09/26", "unclear": false},
 "doctor": {"value": "Dr. S. Kumar", "evidence": "Dr. S. Kumar MBBS MD", "unclear": false},
 "hospital": {"value": "City Hospital", "evidence": "City Hospital", "unclear": false},
 "patient_name": {"value": "Kavin", "evidence": "Pt: Kavin", "unclear": false},
 "department": $_n, "diagnosis": $_n, "notes": $_n, "follow_up_date": $_n,
 "follow_up_instructions": {"value": "Review after 4 wks", "evidence": "Review after 4 wks", "unclear": false},
 "tests_ordered": $_n,
 "medicines": [
  {"name": "Metformin", "dosage": "500", "frequency": "1-0-1", "duration": "x 30d", "instructions": "after food", "evidence": "Tab Metformin 500 1-0-1 after food x 30d", "unclear": false},
  {"name": "Atorva", "dosage": "10mg", "frequency": "0-0-1", "duration": "3 months", "instructions": null, "evidence": "Tab Atorva 10mg 0-0-1 x 3 months", "unclear": false}
 ],
 "lab_results": [], "imaging": null, "bill": null}''';

  static const _rx2 =
      '''
{"document_type": "prescription", "type_unclear": false,
 "title": {"value": "PRESCRIPTION", "evidence": "PRESCRIPTION", "unclear": false},
 "date": {"value": "2026-09-15", "evidence": "Date: 15-09-2026", "unclear": false},
 "doctor": {"value": "Dr. R. Priya", "evidence": "Dr. R. Priya MBBS, DNB (Family Medicine)", "unclear": false},
 "hospital": {"value": "SRI LAKSHMI CLINIC", "evidence": "SRI LAKSHMI CLINIC", "unclear": false},
 "patient_name": {"value": "Test Patient", "evidence": "Patient: Test Patient", "unclear": false},
 "department": {"value": "Family Medicine", "evidence": "DNB (Family Medicine)", "unclear": false},
 "diagnosis": {"value": "Acute pharyngitis", "evidence": "Diagnosis: Acute pharyngitis", "unclear": false},
 "notes": $_n, "follow_up_date": $_n,
 "follow_up_instructions": {"value": "Review after 5 days if fever persists", "evidence": "Review after 5 days if fever persists", "unclear": false},
 "tests_ordered": $_n,
 "medicines": [
  {"name": "Azithromycin", "dosage": "500mg", "frequency": "OD", "duration": "x 3 days", "instructions": "after food", "evidence": "Tab Azithromycin 500mg OD x 3 days after food", "unclear": false},
  {"name": "Paracetamol", "dosage": "650mg", "frequency": "TDS", "duration": "x 5d", "instructions": "after food", "evidence": "Tab Paracetamol 650mg TDS x 5d after food", "unclear": false},
  {"name": "Pantoprazole", "dosage": "40mg", "frequency": "OD", "duration": "x 5d", "instructions": "before food", "evidence": "Cap Pantoprazole 40mg OD x 5d before food", "unclear": false},
  {"name": "Betadine gargle", "dosage": null, "frequency": "TDS", "duration": null, "instructions": null, "evidence": "Betadine gargle TDS", "unclear": false}
 ],
 "lab_results": [], "imaging": null, "bill": null}''';
}

/// On-device inference that loads the model from a local file (no
/// background downloader, which needs mobile platform channels). Otherwise
/// mirrors the production FlutterGemmaInference session settings.
class FileGemmaInference implements OnDeviceInference {
  FileGemmaInference(this.modelPath);

  final String modelPath;
  InferenceModel? _model;
  InferenceModelSession? _session;

  @override
  Future<String> generate({
    required OnDeviceModelSpec spec,
    required String system,
    required String prompt,
    required int maxOutputTokens,
  }) async {
    _model ??= await () async {
      await FlutterGemma.installModel(modelType: spec.modelType, fileType: spec.fileType).fromFile(modelPath).install();
      return FlutterGemma.getActiveModel(
        maxTokens: spec.contextTokens,
        preferredBackend: PreferredBackend.cpu,
        maxConcurrentSessions: 1,
      );
    }();
    final session = await _model!.createSession(
      temperature: 0.1,
      topK: 1,
      randomSeed: 1,
      systemInstruction: system,
      maxOutputTokens: maxOutputTokens,
    );
    _session = session;
    try {
      await session.addQueryChunk(Message.text(text: prompt, isUser: true));
      return await session.getResponse();
    } finally {
      _session = null;
      await session.close();
    }
  }

  @override
  Future<void> stop() async => _session?.stopGeneration();

  @override
  Future<void> release() async {
    await _model?.close();
    _model = null;
  }
}

class InstalledModelBackend implements OnDeviceModelBackend {
  InstalledModelBackend(this.size);
  final int size;
  @override
  bool hasEngineFor(OnDeviceModelSpec spec) => true;
  @override
  Future<bool> isRegistered(OnDeviceModelSpec spec) async => true;
  @override
  Future<int?> fileSizeOnDisk(OnDeviceModelSpec spec) async => size;
  @override
  Future<void> install(
    OnDeviceModelSpec spec, {
    required void Function(int percent) onProgress,
    required CancelToken cancelToken,
    String? huggingFaceToken,
  }) => throw UnsupportedError('benchmark never downloads');
  @override
  Future<void> uninstall(OnDeviceModelSpec spec) => throw UnsupportedError('benchmark never deletes');
}

class TempPathProvider extends PathProviderPlatform {
  TempPathProvider(this.dir);
  final String dir;
  @override
  Future<String?> getApplicationDocumentsPath() async => dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir;
  @override
  Future<String?> getTemporaryPath() async => dir;
  @override
  Future<String?> getApplicationCachePath() async => dir;
}

/// Reads the key from the environment at call time; never stored or logged.
class _EnvSecretStore implements SecretStore {
  @override
  Future<String?> read(String key) async => Platform.environment['ANTHROPIC_API_KEY'];
  @override
  Future<void> write(String key, String value) async {}
  @override
  Future<void> delete(String key) async {}
}

// ------------------------------------------------------------------- main

void main() {
  test('LLM extraction benchmark', () async {
    final env = Platform.environment;
    final engine = (env['LLM_ENGINE'] ?? 'fake').toLowerCase();
    var docs = [...messyCorpus, ...loadPdfCorpus()];

    late final LlmClient client;
    late final String name, detail;
    var selfTest = false;
    OnDeviceLlmClient? onDevice;
    switch (engine) {
      case 'fake':
        client = FakeLlmClient();
        name = 'fake-selftest';
        detail = 'deterministic canned replies (HARNESS SELF-TEST, not a model)';
        selfTest = true;
        docs = docs.where((d) => FakeLlmClient.docIds.contains(d.id)).toList();
      case 'ondevice':
        final path = env['LLM_MODEL_PATH'];
        if (path == null || !File(path).existsSync()) {
          fail('LLM_MODEL_PATH must point to the downloaded .litertlm file');
        }
        final tmp = Directory.systemTemp.createTempSync('llm_bench_');
        PathProviderPlatform.instance = TempPathProvider(tmp.path);
        // ignore: invalid_use_of_visible_for_testing_member
        SharedPreferences.setMockInitialValues({});
        await FlutterGemma.initialize(inferenceEngines: const [LiteRtLmEngine()]);
        const spec = OnDeviceModels.qwen25_1_5b;
        final manager = OnDeviceModelManager(
          backend: InstalledModelBackend(File(path).lengthSync()),
          // ignore: invalid_use_of_visible_for_testing_member
          isPlatformSupported: () => true,
        );
        onDevice = OnDeviceLlmClient(
          manager: manager,
          inference: FileGemmaInference(path),
          timeout: Duration(seconds: int.tryParse(env['LLM_TIMEOUT_S'] ?? '') ?? 300),
        );
        client = onDevice;
        name = 'ondevice-qwen25-1.5b';
        detail =
            '${spec.displayName} (${spec.fileName}), flutter_gemma + LiteRT-LM, CPU backend, '
            '${Platform.operatingSystem} host (${Platform.numberOfProcessors} logical CPUs), production '
            'OnDeviceLlmClient (maxInputChars ${onDevice.maxInputChars}, reply cap '
            '${OnDeviceLlmClient.maxReplyTokens} tokens)';
      case 'cloud':
        if ((env['ANTHROPIC_API_KEY'] ?? '').isEmpty) {
          markTestSkipped('ANTHROPIC_API_KEY not set; cloud benchmark skipped');
          return;
        }
        client = CloudLlmClient(CloudAiSettings(store: _EnvSecretStore()));
        name = 'cloud-${CloudLlmClient.model}';
        detail = 'production CloudLlmClient, model ${CloudLlmClient.model}';
      default:
        fail('Unknown LLM_ENGINE "$engine" (fake | ondevice | cloud)');
    }

    final only = env['LLM_DOCS']?.split(',').map((s) => s.trim()).toSet();
    if (only != null) docs = docs.where((d) => only.contains(d.id)).toList();
    final limit = int.tryParse(env['LLM_DOC_LIMIT'] ?? '');
    if (limit != null) docs = docs.take(limit).toList();
    expect(docs, isNotEmpty);

    final rec = RecordingClient(client);
    final runs = <LlmRun>[];
    for (final (i, d) in docs.indexed) {
      final r = await runLlmDoc(d, rec);
      runs.add(r);
      // Progress only: no document text or model output.
      // ignore: avoid_print
      print(
        '[${i + 1}/${docs.length}] ${d.id}: ${_ms(r.latency)}'
        '${r.error == null ? '' : ' FAILED ${r.error}'} rejected=${r.rejected} bare=${r.bareFields}',
      );
    }
    await onDevice?.dispose();

    final rules = docs.map(harness.runDoc).toList();
    final report = buildLlmReport(engine: name, engineDetail: detail, selfTest: selfTest, runs: runs, rules: rules);
    File('test_messy/REPORT_LLM_$name.md').writeAsStringSync(report);

    // Console: comparison tables only (synthetic data, no document text).
    // ignore: avoid_print
    print(report.substring(report.indexOf('## LLM vs rules'), report.indexOf('## Standard report')));

    if (selfTest) {
      // Harness self-test assertions.
      expect(runs.length, 3);
      final byId = {for (final r in runs) r.doc.id: r};
      expect(byId['rx_no_heading_2digit_year']!.rejected, greaterThanOrEqualTo(1)); // "City Hospital" dropped
      expect(byId['rx_no_heading_2digit_year']!.llmOnly.crash, isNull);
      expect(byId['rx_dash_date_with_diagnosis']!.error, isNull); // fenced JSON parsed
      expect(byId['opd_note_imp_month_name_date']!.error, contains('JSON'));
      expect(byId['opd_note_imp_month_name_date']!.withFallback.crash, isNull); // rules fallback ran
    }
  }, timeout: Timeout.none);
}
