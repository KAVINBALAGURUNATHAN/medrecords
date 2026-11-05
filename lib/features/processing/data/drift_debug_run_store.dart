import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/app_clock.dart';
import '../domain/debug/debug_run_store.dart';
import '../domain/debug/field_provenance.dart';
import '../domain/debug/hybrid_debug.dart';

/// [DebugRunStore] in the encrypted database (v23 developer tables).
class DriftDebugRunStore implements DebugRunStore {
  DriftDebugRunStore(this._db);

  final AppDatabase _db;

  @override
  Future<int> saveRuns(int documentId, List<DebugRun> runs) async {
    if (runs.isEmpty) return 0;
    var saved = 0;
    await _db.transaction(() async {
      for (final run in runs) {
        final exists = await (_db.select(_db.debugRuns)..where((r) => r.runId.equals(run.runId))).getSingleOrNull();
        if (exists != null) continue;
        final s = run.summary;
        final id = await _db.into(_db.debugRuns).insert(
              DebugRunsCompanion.insert(
                runId: run.runId,
                documentId: documentId,
                mode: run.mode.name,
                documentType: Value(run.documentType),
                inputKind: Value(run.inputKind),
                status: run.status,
                model: Value(run.model),
                totalMs: Value(run.totalMs),
                fieldCount: Value(s.fields),
                uncertainCount: Value(s.uncertain),
                conflictCount: Value(s.conflicting),
                stagesJson: jsonEncode([for (final st in run.stages) st.toJson()]),
                finalJson: Value(run.finalJson),
                createdAt: run.createdAt,
              ),
            );
        saved++;
        await _db.batch((b) {
          b.insertAll(_db.debugFieldProvenance, [
            for (final f in run.fields)
              DebugFieldProvenanceCompanion.insert(
                runId: id,
                documentId: documentId,
                fieldKey: f.fieldKey,
                ruleValue: Value(f.rule?.value),
                ruleStatus: Value(f.rule?.status),
                ruleConfidence: Value(f.rule?.confidence),
                ruleConfidenceKind: Value(f.ruleConfidenceKind),
                verifierResult: Value(f.verifier),
                geminiValue: Value(f.gemini?.value),
                geminiStatus: Value(f.gemini?.status),
                // Gemini replies carry no confidence: never filled in.
                geminiConfidence: const Value(null),
                finalValue: Value(f.finalValue?.value),
                finalStatus: Value(f.finalValue?.status),
                selectedSource: f.selectedSource.name,
                changeKind: f.change.name,
                decision: Value(f.decision),
                reason: Value(f.reason),
                issues: Value(f.issues.map((i) => i.name).join(',')),
                detailJson: jsonEncode(f.toJson()),
              ),
          ]);
        });
      }
    });
    return saved;
  }

  Future<List<DebugRunHeader>> _headers(Expression<bool> Function($DebugRunsTable r)? where, {int? limit}) async {
    final q = _db.select(_db.debugRuns).join([
      leftOuterJoin(_db.documents, _db.documents.id.equalsExp(_db.debugRuns.documentId)),
    ]);
    if (where != null) q.where(where(_db.debugRuns));
    q.orderBy([OrderingTerm.desc(_db.debugRuns.createdAt), OrderingTerm.desc(_db.debugRuns.id)]);
    if (limit != null) q.limit(limit);
    final rows = await q.get();
    return [
      for (final row in rows)
        _header(row.readTable(_db.debugRuns), row.readTableOrNull(_db.documents)?.title),
    ];
  }

  static DebugRunHeader _header(DebugRunRow r, String? title) => DebugRunHeader(
        id: r.id,
        runId: r.runId,
        documentId: r.documentId,
        mode: DebugRunMode.fromDb(r.mode),
        createdAt: r.createdAt,
        status: r.status,
        documentTitle: title,
        documentType: r.documentType,
        inputKind: r.inputKind,
        model: r.model,
        totalMs: r.totalMs,
        fieldCount: r.fieldCount,
        uncertainCount: r.uncertainCount,
        conflictCount: r.conflictCount,
      );

  @override
  Future<List<DebugRunHeader>> recentRuns({int limit = 100}) => _headers(null, limit: limit);

  @override
  Future<List<DebugRunHeader>> runsFor(int documentId) => _headers((r) => r.documentId.equals(documentId));

  @override
  Future<DebugRun?> load(String runId) async {
    final r = await (_db.select(_db.debugRuns)..where((t) => t.runId.equals(runId))).getSingleOrNull();
    if (r == null) return null;
    final fields = await (_db.select(_db.debugFieldProvenance)
          ..where((t) => t.runId.equals(r.id))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    List<DebugStageRecord> stages;
    try {
      stages = [
        for (final s in jsonDecode(r.stagesJson) as List) DebugStageRecord.fromJson((s as Map).cast<String, Object?>()),
      ];
    } on FormatException {
      stages = const [];
    }
    return DebugRun(
      runId: r.runId,
      documentId: r.documentId,
      createdAt: r.createdAt,
      mode: DebugRunMode.fromDb(r.mode),
      documentType: r.documentType,
      inputKind: r.inputKind,
      model: r.model,
      stages: stages,
      fields: [
        for (final f in fields) FieldProvenance.fromJson((jsonDecode(f.detailJson) as Map).cast<String, Object?>()),
      ],
      finalJson: r.finalJson,
      totalMs: r.totalMs,
      status: r.status,
    );
  }

  @override
  Future<int> prune(Duration maxAge) =>
      (_db.delete(_db.debugRuns)..where((r) => r.createdAt.isSmallerThanValue(appNow().subtract(maxAge)))).go();
}
