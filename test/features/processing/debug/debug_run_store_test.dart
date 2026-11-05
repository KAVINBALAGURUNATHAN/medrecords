import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/processing/data/drift_debug_run_store.dart';
import 'package:medrecords/features/processing/domain/debug/field_provenance.dart';
import 'package:medrecords/features/processing/domain/debug/hybrid_debug.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';

/// v23 developer tables: save / load, cascade with the record, 30-day
/// pruning. Synthetic values.
void main() {
  late AppDatabase db;
  late DriftDebugRunStore store;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customStatement('PRAGMA foreign_keys = ON');
    store = DriftDebugRunStore(db);
    for (final id in [1, 2]) {
      await db.into(db.documents).insert(DocumentsCompanion.insert(
            documentType: 'labReport',
            title: 'Synthetic $id',
            filePath: 'f$id.jpg',
            fileKind: 'image',
          ));
    }
  });
  tearDown(() => db.close());

  DebugRun run(String id, DateTime at, {DebugRunMode mode = DebugRunMode.phone}) {
    const type = ExtractedField<DocumentType>.found(DocumentType.labReport);
    final fields = const ReconciliationAuditor().audit(
      rules: const ExtractedRecord(type: type, hospital: ExtractedField.found('Synthetic Lab')),
      finalRecord: const ExtractedRecord(type: type, hospital: ExtractedField.uncertain('Synthetic Lab', reason: 'x')),
    );
    return DebugRun(
      runId: id,
      createdAt: at,
      mode: mode,
      documentType: 'labReport',
      inputKind: 'photo',
      stages: [DebugStageRecord(stage: DebugStage.ocr, startedAt: at, durationMs: 12, ok: true, payload: '{"text":"x"}')],
      fields: fields,
      finalJson: '{"document_id":"final"}',
      totalMs: 40,
    );
  }

  test('a saved run loads back with its stages, fields and scored JSON', () async {
    await store.saveRuns(1, [run('phone-a', DateTime(2026, 10, 1)), run('hybrid-a', DateTime(2026, 10, 1, 0, 1), mode: DebugRunMode.hybrid)]);
    final headers = await store.runsFor(1);
    expect(headers.map((h) => h.runId), ['hybrid-a', 'phone-a']);
    expect(headers.first.documentTitle, 'Synthetic 1');
    expect(headers.first.uncertainCount, 1);
    final r = (await store.load('phone-a'))!;
    expect((r.mode, r.documentId, r.inputKind, r.totalMs), (DebugRunMode.phone, 1, 'photo', 40));
    expect(r.stages.single.durationMs, 12);
    expect(r.fields.firstWhere((f) => f.fieldKey == 'doc.hospital').finalValue!.status, 'uncertain');
    expect(r.finalPrediction!['document_id'], 'final');
    final rows = await db.select(db.debugFieldProvenance).get();
    expect(rows.where((x) => x.fieldKey == 'doc.hospital').map((x) => x.geminiConfidence), [null, null]);
  });

  test('saving the same run twice keeps one', () async {
    await store.saveRuns(1, [run('phone-a', DateTime(2026, 10, 1))]);
    expect(await store.saveRuns(1, [run('phone-a', DateTime(2026, 10, 1))]), 0);
    expect(await store.recentRuns(), hasLength(1));
  });

  test('runs and their fields go with their record', () async {
    await store.saveRuns(1, [run('phone-a', DateTime(2026, 10, 1))]);
    await store.saveRuns(2, [run('phone-b', DateTime(2026, 10, 1))]);
    await (db.delete(db.documents)..where((d) => d.id.equals(1))).go();
    expect((await store.recentRuns()).map((h) => h.runId), ['phone-b']);
    expect((await db.select(db.debugFieldProvenance).get()).every((f) => f.documentId == 2), isTrue);
  });

  test('pruning deletes runs older than 30 days only', () async {
    await withClock(Clock.fixed(DateTime(2026, 11, 5)), () async {
      final saved = debugAppClockOverride;
      debugAppClockOverride = Clock.fixed(DateTime(2026, 11, 5));
      addTearDown(() => debugAppClockOverride = saved);
      await store.saveRuns(1, [
        run('old', DateTime(2026, 10, 1)),
        run('recent', DateTime(2026, 10, 20)),
      ]);
      expect(await store.prune(debugRunRetention), 1);
      expect((await store.recentRuns()).map((h) => h.runId), ['recent']);
      expect((await db.select(db.debugFieldProvenance).get()).map((f) => f.runId).toSet(), hasLength(1));
    });
  });
}
