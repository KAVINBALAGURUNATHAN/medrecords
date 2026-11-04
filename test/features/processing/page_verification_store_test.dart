import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/processing/data/drift_page_verification_store.dart';
import 'package:medrecords/features/processing/domain/page_quality.dart';
import 'package:medrecords/features/processing/domain/page_verification.dart';
import 'package:medrecords/features/processing/domain/page_verification_store.dart';

/// Queue and cache of cloud page checks. Synthetic values.
void main() {
  late AppDatabase db;
  late DriftPageVerificationStore store;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    store = DriftPageVerificationStore(db);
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

  const result = PageCheck(
    page: 1,
    readability: 'clear',
    rows: [RowCheck(id: 'p1r0', status: RowStatus.differs, imageText: 'UHID: SYN-0042 Creatinine 1.1', box: PageBox(1, 2, 300, 40))],
    fields: [FieldCheck(fieldKey: 'lab:creatinine#0.value', status: FieldCheckStatus.differs, imageValue: '1.1')],
  );

  test('a finished page is reused by page hash (any record), never sent twice', () async {
    await store.enqueue(documentId: 1, page: 1, pageHash: 'h1', scope: 'page', mode: VerificationMode.balanced, targetsJson: '{}');
    expect((await store.pending()).single.page, 1);
    await store.saveResult(
      documentId: 1, page: 1, pageHash: 'h1', scope: 'page', mode: VerificationMode.balanced, result: result, model: 'm',
    );
    expect(await store.pending(), isEmpty);
    final hit = await store.cached(pageHash: 'h1', scope: 'regions:x');
    expect(hit, isNotNull, reason: 'a whole-page check answers any scope');
    expect(hit!.result!.fields.single.imageValue, '1.1');
    expect(await store.cached(pageHash: 'other', scope: 'page'), isNull);
  });

  test('stored results have hospital identifiers redacted', () async {
    await store.saveResult(
      documentId: 1, page: 1, pageHash: 'h1', scope: 'page', mode: VerificationMode.balanced, result: result, model: 'm',
    );
    final text = (await store.ofDocument(1)).single.result!.rows.single.imageText!;
    expect(text, isNot(contains('SYN-0042')));
    expect(text, contains('Creatinine 1.1'));
  });

  test('a region check does not answer a different region', () async {
    await store.saveResult(
      documentId: 1, page: 1, pageHash: 'h1', scope: 'regions:a', mode: VerificationMode.economy, result: result, model: 'm',
    );
    expect(await store.cached(pageHash: 'h1', scope: 'regions:a'), isNotNull);
    expect(await store.cached(pageHash: 'h1', scope: 'regions:b'), isNull);
  });

  test('failures count attempts; giving up marks the page failed', () async {
    await store.enqueue(documentId: 2, page: 1, pageHash: 'h2', scope: 'page', mode: VerificationMode.balanced, targetsJson: '{}');
    await store.markFailed(2, 1, 'page', VerificationFailure.rateLimited, giveUp: false);
    var p = (await store.ofDocument(2)).single;
    expect((p.status, p.attempts, p.errorCode), (PageCheckState.pending, 1, 'rate_limited'));
    await store.markFailed(2, 1, 'page', VerificationFailure.timeout, giveUp: true);
    p = (await store.ofDocument(2)).single;
    expect((p.status, p.attempts, p.errorCode), (PageCheckState.failed, 2, 'timeout'));
  });

  test('a check left running (app closed) goes back to pending', () async {
    await store.enqueue(documentId: 2, page: 1, pageHash: 'h2', scope: 'page', mode: VerificationMode.balanced, targetsJson: '{}');
    await store.markRunning(2, 1, 'page');
    expect(await store.pending(), isEmpty);
    expect(await store.resetRunning(), 1);
    expect((await store.pending()).single.documentId, 2);
  });

  test('page checks are deleted with their record', () async {
    await store.enqueue(documentId: 2, page: 1, pageHash: 'h2', scope: 'page', mode: VerificationMode.balanced, targetsJson: '{}');
    await db.customStatement('PRAGMA foreign_keys = ON');
    await (db.delete(db.documents)..where((d) => d.id.equals(2))).go();
    expect(await store.ofDocument(2), isEmpty);
  });
}
