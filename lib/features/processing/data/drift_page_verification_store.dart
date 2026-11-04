import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/app_clock.dart';
import '../../documents/domain/hospital_identifiers.dart';
import '../domain/page_verification.dart';
import '../domain/page_verification_store.dart';

/// [PageVerificationStore] in the encrypted database. Results are stored
/// with labelled hospital identifiers redacted, like the record's text.
class DriftPageVerificationStore implements PageVerificationStore {
  DriftPageVerificationStore(this._db);

  final AppDatabase _db;

  $PageVerificationsTable get _t => _db.pageVerifications;

  @override
  Future<StoredPageCheck?> cached({required String pageHash, required String scope}) async {
    final rows = await (_db.select(_t)
          ..where((r) =>
              r.pageHash.equals(pageHash) &
              r.pipelineVersion.equals(verificationPipelineVersion) &
              r.status.equals(PageCheckState.done) &
              (r.scope.equals(scope) | r.scope.equals('page')))
          ..orderBy([(r) => OrderingTerm.desc(r.updatedAt)])
          ..limit(1))
        .get();
    return rows.isEmpty ? null : _of(rows.single);
  }

  @override
  Future<void> enqueue({
    required int documentId,
    required int page,
    required String pageHash,
    required String scope,
    required VerificationMode mode,
    required String targetsJson,
  }) async {
    final now = appNow();
    await _db.into(_t).insert(
          PageVerificationsCompanion.insert(
            documentId: documentId,
            page: page,
            pageHash: pageHash,
            pipelineVersion: verificationPipelineVersion,
            scope: scope,
            mode: mode.dbValue,
            status: PageCheckState.pending,
            targetsJson: Value(targetsJson),
            createdAt: now,
            updatedAt: now,
          ),
          onConflict: DoUpdate(
            (_) => PageVerificationsCompanion(
              status: const Value(PageCheckState.pending),
              pageHash: Value(pageHash),
              mode: Value(mode.dbValue),
              targetsJson: Value(targetsJson),
              updatedAt: Value(now),
            ),
            target: [_t.documentId, _t.page, _t.pipelineVersion, _t.scope],
          ),
        );
  }

  Expression<bool> _key($PageVerificationsTable r, int documentId, int page, String scope) =>
      r.documentId.equals(documentId) &
      r.page.equals(page) &
      r.scope.equals(scope) &
      r.pipelineVersion.equals(verificationPipelineVersion);

  @override
  Future<void> markRunning(int documentId, int page, String scope) =>
      (_db.update(_t)..where((r) => _key(r, documentId, page, scope))).write(
        PageVerificationsCompanion(status: const Value(PageCheckState.running), updatedAt: Value(appNow())),
      );

  @override
  Future<void> saveResult({
    required int documentId,
    required int page,
    required String pageHash,
    required String scope,
    required VerificationMode mode,
    required PageCheck result,
    required String model,
    String? targetsJson,
  }) async {
    final now = appNow();
    final json = redactHospitalIdentifiers(jsonEncode(result.toJson()));
    await _db.into(_t).insert(
          PageVerificationsCompanion.insert(
            documentId: documentId,
            page: page,
            pageHash: pageHash,
            pipelineVersion: verificationPipelineVersion,
            scope: scope,
            mode: mode.dbValue,
            status: PageCheckState.done,
            model: Value(model),
            resultJson: Value(json),
            targetsJson: Value(targetsJson),
            createdAt: now,
            updatedAt: now,
          ),
          onConflict: DoUpdate(
            (_) => PageVerificationsCompanion(
              status: const Value(PageCheckState.done),
              pageHash: Value(pageHash),
              mode: Value(mode.dbValue),
              model: Value(model),
              resultJson: Value(json),
              errorCode: const Value(null),
              updatedAt: Value(now),
            ),
            target: [_t.documentId, _t.page, _t.pipelineVersion, _t.scope],
          ),
        );
  }

  @override
  Future<void> markFailed(int documentId, int page, String scope, VerificationFailure failure, {required bool giveUp}) async {
    final row = await (_db.select(_t)..where((r) => _key(r, documentId, page, scope))).getSingleOrNull();
    if (row == null) return;
    await (_db.update(_t)..where((r) => r.id.equals(row.id))).write(
      PageVerificationsCompanion(
        status: Value(giveUp ? PageCheckState.failed : PageCheckState.pending),
        attempts: Value(row.attempts + 1),
        errorCode: Value(failure.code),
        updatedAt: Value(appNow()),
      ),
    );
  }

  @override
  Future<List<StoredPageCheck>> pending() async => [
        for (final r in await (_db.select(_t)
              ..where((r) => r.status.equals(PageCheckState.pending) & r.pipelineVersion.equals(verificationPipelineVersion))
              ..orderBy([(r) => OrderingTerm.asc(r.createdAt), (r) => OrderingTerm.asc(r.id)]))
            .get())
          _of(r),
      ];

  @override
  Future<List<StoredPageCheck>> ofDocument(int documentId) async => [
        for (final r in await (_db.select(_t)
              ..where((r) => r.documentId.equals(documentId))
              ..orderBy([(r) => OrderingTerm.asc(r.page)]))
            .get())
          _of(r),
      ];

  @override
  Future<int> resetRunning() => (_db.update(_t)..where((r) => r.status.equals(PageCheckState.running))).write(
        PageVerificationsCompanion(status: const Value(PageCheckState.pending), updatedAt: Value(appNow())),
      );

  static StoredPageCheck _of(PageVerificationRow r) {
    PageCheck? result;
    if (r.resultJson case final j?) {
      try {
        result = PageCheck.fromJson(jsonDecode(j));
      } on FormatException {
        result = null;
      }
    }
    return StoredPageCheck(
      documentId: r.documentId,
      page: r.page,
      pageHash: r.pageHash,
      scope: r.scope,
      mode: VerificationMode.fromDb(r.mode),
      status: r.status,
      attempts: r.attempts,
      errorCode: r.errorCode,
      model: r.model,
      result: result,
      targetsJson: r.targetsJson,
      updatedAt: r.updatedAt,
    );
  }
}
