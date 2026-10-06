import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_query.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';

import '../helpers/synthetic_records.dart';

/// Dev benchmark: 500 synthetic records with 20 lab rows each in an
/// in-memory database. Prints timings only; no time limits are asserted
/// (machines differ). Run: flutter test test/perf/list_benchmark_test.dart
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('list and search timings with 500 records', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${Directory.systemTemp.path}/mr_bench_unused')));
    addTearDown(db.close);

    final insert = Stopwatch()..start();
    await insertSyntheticRecords(db);
    insert.stop();

    Future<int> firstEmission(Stream<List<MedicalDocument>> s) async {
      final sw = Stopwatch()..start();
      final list = await s.first;
      expect(list, hasLength(500));
      return sw.elapsedMilliseconds;
    }

    // Warm-up (query compilation, JIT), then measured runs.
    await repo.watchAll().first;
    final watchAll = await firstEmission(repo.watchAll());
    final summaries = await firstEmission(repo.watchSummaries());

    // The search screen: one stream per (debounced) query; the previous
    // stream is cancelled as the next one is listened to.
    final search = LocalDocumentSearch(repo);
    StreamSubscription<List<MedicalDocument>>? previous;
    final sw = Stopwatch()..start();
    var hits = 0;
    for (final q in syntheticQueries) {
      final done = Completer<List<MedicalDocument>>();
      final old = previous;
      previous = search.search(DocumentQuery(text: q)).listen((r) {
        if (!done.isCompleted) done.complete(r);
      });
      unawaited(old?.cancel());
      hits += (await done.future).length;
    }
    final searches = sw.elapsedMilliseconds;
    await previous?.cancel();

    // ignore: avoid_print
    print('BENCH insert_ms=${insert.elapsedMilliseconds} watchAll_first_ms=$watchAll '
        'watchSummaries_first_ms=$summaries search_20_ms=$searches total_hits=$hits');
  });
}
