// BENCHMARK ONLY (synthetic data): scores the replies cached by
// test_messy/handwriting/run_benchmark.py against
// test_messy/handwriting/answer_key.json, through the app's own image
// pipeline (DocumentProcessingService.fromImages: every value UNCERTAIN,
// evidence boxes validated, medicines cross-checked across pages), with and
// without on-device medicine-name matching (MedicineNameMatcher: every
// "Did you mean" suggestion taken, as if the user tapped each one).
//
//   python test_messy/handwriting/run_benchmark.py gemini   # step 1 (network)
//   flutter test test_messy/handwriting_score_test.dart     # step 2 (offline)
//
// Report: test_messy/REPORT_HANDWRITING.md. Nothing is sent anywhere here.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/evidence_box.dart';
import 'package:medrecords/features/processing/domain/medicine_name_matcher.dart';

const _keyPath = 'test_messy/handwriting/answer_key.json';
const _cacheDir = 'test_messy/.llm_cache/handwriting';
const _reportPath = 'test_messy/REPORT_HANDWRITING.md';

String _n(String s) => MedicineNameMatcher.normalise(s);
String _dose(String? s) => (s ?? '').toLowerCase().replaceAll('½', '1/2').replaceAll(RegExp(r'[\s.]'), '');
String _dur(String? s) => (s ?? '')
    .toLowerCase()
    .replaceAll(RegExp(r'\bdays?\b'), 'd')
    .replaceAll(RegExp(r'\bweeks?\b'), 'w')
    .replaceAll(RegExp(r'\bmonths?\b'), 'm')
    .replaceAll(RegExp(r'[^a-z0-9]'), '')
    .replaceFirst(RegExp('^(?:x|for)'), '');

class _Score {
  int docs = 0, answered = 0, keyMeds = 0, names = 0, doseKey = 0, doses = 0, durKey = 0, durs = 0;
  int halluc = 0, predicted = 0, boxesKey = 0, boxHits = 0, crossKey = 0, crossHits = 0;
  int suggestions = 0, goodSuggestions = 0, badSuggestions = 0;
  final ms = <int>[];
  final errors = <String>[];

  String pct(int a, int b) => b == 0 ? '-' : '${(100 * a / b).toStringAsFixed(0)}% ($a/$b)';
}

void main() {
  test('handwriting benchmark score', () async {
    final keyFile = File(_keyPath);
    final cache = Directory(_cacheDir);
    if (!cache.existsSync()) {
      markTestSkipped('No cached replies; run test_messy/handwriting/run_benchmark.py first');
      return;
    }
    final key = jsonDecode(keyFile.readAsStringSync()) as Map<String, Object?>;
    final docs = (key['documents'] as List).cast<Map<String, Object?>>();
    final matcher = MedicineNameMatcher.fromListText(File(MedicineNameMatcher.assetPath).readAsStringSync());
    final statuses = {
      for (final f in cache.listSync().whereType<File>().where((f) => f.path.contains('status_')))
        f.uri.pathSegments.last: f.readAsStringSync(),
    };

    final rows = <String, _Score>{};
    for (final dir in cache.listSync().whereType<Directory>()) {
      final engine = dir.uri.pathSegments.where((s) => s.isNotEmpty).last;
      for (final matching in [false, true]) {
        final s = rows['$engine|${matching ? 'with name matching' : 'raw'}'] = _Score();
        for (final doc in docs) {
          s.docs++;
          final pages = (doc['pages'] as List).length;
          final keyMeds = (doc['medicines'] as List).cast<Map<String, Object?>>();
          final distinct = <String, Map<String, Object?>>{};
          for (final m in keyMeds) {
            distinct.putIfAbsent(_n(m['name'] as String), () => m);
          }
          final f = File('${dir.path}/${doc['id']}.json');
          if (!f.existsSync()) {
            s.errors.add('${doc['id']}: no reply');
            continue;
          }
          // Accuracy is over the documents that were answered.
          s.keyMeds += distinct.length;
          final cached = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
          s.answered++;
          s.ms.add(cached['ms'] as int);
          final reply = (cached['reply'] as Map).cast<String, Object?>();
          final evidence = EvidenceIndex.fromReply(reply, pageCount: pages);
          final x = DocumentProcessingService.fromImages(reply, evidence);
          final keyNames = distinct.keys.toList();
          final matched = <String>{};
          for (final item in x.record.medicines) {
            // The strength may come back separately ("Rozavel" + "10").
            final dosage = item.value.dosage ?? '';
            final raw = !RegExp(r'\d').hasMatch(item.value.name) && RegExp(r'^\s*\d+\s*(?:mg)?\s*$').hasMatch(dosage)
                ? '${item.value.name} ${dosage.replaceAll(RegExp('[^0-9]'), '')}'
                : item.value.name;
            var name = _n(raw);
            if (matching) {
              final sug = matcher.suggest(raw);
              if (sug != null) {
                s.suggestions++;
                final good = keyNames.contains(_n(sug.name));
                if (good) s.goodSuggestions++;
                if (!good) s.badSuggestions++;
                name = _n(sug.name);
              }
            }
            s.predicted++;
            final best = keyNames.map((k) => MedicineNameMatcher.similarity(k, raw)).fold(0.0, max);
            if (best < 0.6) s.halluc++;
            if (!keyNames.contains(name) || !matched.add(name)) continue;
            s.names++;
            final k = distinct[name]!;
            s.doseKey++;
            if (_dose(item.value.frequency) == _dose(k['frequency'] as String?)) s.doses++;
            if (k['duration'] != null) {
              s.durKey++;
              if (_dur(item.value.duration) == _dur(k['duration'] as String?)) s.durs++;
            }
            // Evidence box: does the model's box contain the centre of the
            // written name?
            final kb = (k['name_box'] as List).cast<num>();
            s.boxesKey++;
            final box = evidence.medicine(item.value.name);
            if (box != null && box.page == k['page']) {
              final cx = (kb[0] + kb[2]) / 2, cy = (kb[1] + kb[3]) / 2;
              if (cx >= box.x0 && cx <= box.x1 && cy >= box.y0 && cy <= box.y1) s.boxHits++;
            }
            // Cross-check: the medicine is written on page 2 too.
            if (keyMeds.any((m) => m['repeat_of'] != null && _n(m['name'] as String) == name)) {
              s.crossKey++;
              if ((item.uncertainReason ?? '').contains('Also written on page 2')) s.crossHits++;
            }
          }
        }
      }
    }

    final b = StringBuffer()
      ..writeln('# Handwriting benchmark (SYNTHETIC prescriptions)')
      ..writeln()
      ..writeln('Generated by `test_messy/handwriting_score_test.dart` from replies cached by '
          '`test_messy/handwriting/run_benchmark.py`. ${docs.length} synthetic documents '
          '(${docs.fold<int>(0, (a, d) => a + (d['pages'] as List).length)} page images, 3 of them two pages) drawn with '
          'handwriting fonts (Caveat, Homemade Apple, Nanum Pen Script, Reenie Beanie) plus jitter, rotation, blur and '
          'speckle. No real patient data.')
      ..writeln()
      ..writeln('Scoring goes through the app pipeline for image input (`DocumentProcessingService.fromImages`): '
          'every value UNCERTAIN, evidence boxes validated, the same medicine on two pages merged with '
          '"Also written on page N". "With name matching" = every on-device "Did you mean ...?" suggestion '
          'accepted (upper bound of what a user tapping them would get).')
      ..writeln()
      ..writeln('| engine | variant | answered | medicine names | dose pattern | duration | hallucinated rows | '
          'box on name | cross-check | suggestions (right/wrong) | latency median / mean |')
      ..writeln('|---|---|---|---|---|---|---|---|---|---|---|');
    for (final MapEntry(key: k, value: s) in rows.entries) {
      final parts = k.split('|');
      final sorted = [...s.ms]..sort();
      final lat = sorted.isEmpty
          ? '-'
          : '${(sorted[sorted.length ~/ 2] / 1000).toStringAsFixed(1)} s / '
              '${(sorted.reduce((a, c) => a + c) / sorted.length / 1000).toStringAsFixed(1)} s';
      b.writeln('| ${parts[0]} | ${parts[1]} | ${s.answered}/${s.docs} | ${s.pct(s.names, s.keyMeds)} | '
          '${s.pct(s.doses, s.doseKey)} | ${s.pct(s.durs, s.durKey)} | ${s.pct(s.halluc, s.predicted)} | '
          '${s.pct(s.boxHits, s.boxesKey)} | ${s.pct(s.crossHits, s.crossKey)} | '
          '${parts[1] == 'raw' ? '-' : '${s.goodSuggestions}/${s.badSuggestions}'} | $lat |');
    }
    b
      ..writeln()
      ..writeln('Columns: *medicine names* = distinct key medicines read with the exact name (after normalising case, '
          'spacing, "Tab"/"Cap" and units); *dose pattern* and *duration* are scored on the medicines whose name was '
          'right; *hallucinated rows* = predicted medicines not similar (< 0.6) to any medicine in the key; *box on '
          'name* = the evidence box contains the centre of the written name; *cross-check* = the repeated medicine on '
          'page 2 was merged and noted.')
      ..writeln()
      ..writeln('## Runs and failures')
      ..writeln();
    for (final MapEntry(key: name, value: text) in statuses.entries) {
      b.writeln('- `$name`: `${text.replaceAll(RegExp(r'\s+'), ' ')}`');
    }
    for (final MapEntry(key: k, value: s) in rows.entries) {
      if (k.endsWith('raw') && s.errors.isNotEmpty) b.writeln('- $k missing: ${s.errors.join(', ')}');
    }
    // Hand-written analysis below the marker is kept across re-runs.
    const marker = '<!-- notes: kept when this report is regenerated -->';
    final old = File(_reportPath).existsSync() ? File(_reportPath).readAsStringSync() : '';
    final notes = old.contains(marker) ? old.substring(old.indexOf(marker)) : '$marker\n';
    b
      ..writeln()
      ..write(notes);
    File(_reportPath).writeAsStringSync(b.toString());
    // ignore: avoid_print
    print(b);
  });
}
