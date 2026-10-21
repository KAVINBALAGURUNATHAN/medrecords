import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_query.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person.dart';

MedicalDocument _doc(int id, String title) => MedicalDocument(
      id: id,
      type: DocumentType.labReport,
      title: title,
      fileRef: 'ref$id',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026),
    );

/// Counts list subscriptions; extracted-text hits come from [textHits].
class _CountingRepository implements DocumentRepository {
  final controller = StreamController<List<MedicalDocument>>.broadcast();
  var listens = 0;
  var cancels = 0;
  final textHits = <String, Set<int>>{};
  final lookups = <String>[];

  /// Person filters asked for, in order.
  final persons = <PersonFilter>[];

  @override
  Stream<List<MedicalDocument>> watchSummaries({PersonFilter person = PersonFilter.all}) {
    persons.add(person);
    listens++;
    StreamSubscription<List<MedicalDocument>>? sub;
    late final StreamController<List<MedicalDocument>> c;
    c = StreamController(
      onListen: () => sub = controller.stream.listen(c.add),
      onCancel: () {
        cancels++;
        return sub?.cancel();
      },
    );
    return c.stream;
  }

  @override
  Future<Set<int>> idsWithExtractedTextContaining(String term, {PersonFilter person = PersonFilter.all}) async {
    lookups.add(term);
    return textHits[term] ?? const {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  test('consecutive searches share one list subscription and filter in memory', () async {
    final repo = _CountingRepository()..textHits['ferritin'] = {2};
    final search = LocalDocumentSearch(repo);

    final first = Completer<List<MedicalDocument>>();
    final a = search.search(const DocumentQuery(text: 'blood')).listen(first.complete);
    repo.controller.add([_doc(1, 'Blood test'), _doc(2, 'Thyroid')]);
    expect((await first.future).map((d) => d.id), [1]);

    // Like the search screen: the old stream is cancelled right before the
    // next one is listened to. The latest list is reused immediately.
    final second = Completer<List<MedicalDocument>>();
    unawaited(a.cancel());
    final b = search.search(const DocumentQuery(text: 'ferritin')).listen((r) {
      if (!second.isCompleted) second.complete(r);
    });
    expect((await second.future).map((d) => d.id), [2]); // extracted text only
    expect(repo.listens, 1);
    expect(repo.lookups, ['blood', 'ferritin']);

    // A change to the records reaches the open search.
    final updates = <List<int>>[];
    final c = search.search(const DocumentQuery(text: 'test')).listen((r) => updates.add([for (final d in r) d.id]));
    await pumpEventQueue();
    repo.controller.add([_doc(1, 'Blood test'), _doc(3, 'Urine test')]);
    await pumpEventQueue();
    expect(updates.last, [1, 3]);

    // The database is no longer watched once nobody listens.
    await b.cancel();
    await c.cancel();
    await pumpEventQueue();
    expect(repo.cancels, 1);
  });
}
