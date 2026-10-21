import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/identity.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/people/domain/person.dart';

/// Synthetic data only. Never put real names or documents in tests.
final _fakePdf = Uint8List.fromList('%PDF-1.4 fake test document'.codeUnits);

void main() {
  late Directory tmp;
  late AppDatabase db;
  late DriftDocumentRepository documents;
  late DriftPersonRepository people;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_people');
    db = AppDatabase(NativeDatabase.memory());
    documents = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
    people = DriftPersonRepository(db);
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  var n = 0;
  Future<MedicalDocument> addDoc({int? personId}) async {
    final f = File('${tmp.path}/doc${n++}.pdf')..writeAsBytesSync(_fakePdf);
    return documents.importDocument(
      sourcePath: f.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.labReport,
        title: 'Report $n',
        documentDate: DateTime(2026, 9, n),
        personId: personId, identity: chosenBy(personId),
      ),
    );
  }

  test('add, rename and watch people in the order added', () async {
    final a = await people.add(name: '  Test Parent ', relation: 'Mother');
    final b = await people.add(name: 'Test Self', relation: ' ');
    expect(a.name, 'Test Parent');
    expect(a.displayName, 'Test Parent (Mother)');
    expect(b.relation, isNull, reason: 'blank relation is stored as NULL');

    await people.rename(b.id, name: 'Test Me', relation: 'Me');
    final list = await people.watchAll().first;
    expect(list.map((p) => p.name), ['Test Parent', 'Test Me']);
    expect(list.last.relation, 'Me');
  });

  test('blank names are rejected', () async {
    expect(() => people.add(name: '   '), throwsArgumentError);
  });

  test('records are unassigned by default and can be assigned and cleared', () async {
    final p = await people.add(name: 'Test Child');
    final doc = await addDoc();
    expect(doc.personId, isNull);

    await documents.assignPerson(doc.id, p.id, identity: chosenBy(p.id));
    expect((await documents.findById(doc.id))!.personId, p.id);

    await documents.assignPerson(doc.id, null);
    expect((await documents.findById(doc.id))!.personId, isNull);
  });

  test('import and update persist personId', () async {
    final p = await people.add(name: 'Test Parent');
    final q = await people.add(name: 'Test Other');
    final doc = await addDoc(personId: p.id);
    expect(doc.personId, p.id);

    final updated = await documents.updateDocument(
      doc,
      NewDocumentMetadata(type: doc.type, title: 'Edited', personId: q.id, identity: chosenBy(q.id)),
    );
    expect(updated.personId, q.id);
    expect(updated.title, 'Edited');
  });

  test('deleting a person keeps their records, now unassigned', () async {
    final p = await people.add(name: 'Test Parent');
    final doc = await addDoc(personId: p.id);
    final other = await addDoc();

    final emitted = <List<MedicalDocument>>[];
    final sub = documents.watchAll().listen(emitted.add);
    await pumpEventQueue();

    await people.delete(p.id);
    await pumpEventQueue();
    await sub.cancel();

    expect(await people.watchAll().first, isEmpty);
    final all = await documents.watchAll().first;
    expect(all.map((d) => d.id).toSet(), {doc.id, other.id});
    expect(all.every((d) => d.personId == null), isTrue);
    expect(emitted.last.every((d) => d.personId == null), isTrue,
        reason: 'the timeline stream sees the change');
  });

  test('PersonFilter matches all, unassigned and one person', () {
    MedicalDocument d(int? personId) => MedicalDocument(
          id: 1,
          type: DocumentType.other,
          title: 'x',
          fileRef: 'x.pdf',
          fileKind: DocumentFileKind.pdf,
          createdAt: DateTime(2026),
          personId: personId,
        );
    expect(PersonFilter.all.matches(d(null)), isTrue);
    expect(PersonFilter.unassigned.matches(d(null)), isTrue);
    expect(PersonFilter.unassigned.matches(d(3)), isFalse);
    expect(const PersonFilter.person(3).matches(d(3)), isTrue);
    expect(const PersonFilter.person(3).matches(d(4)), isFalse);
    expect(const PersonFilter.person(3), const PersonFilter.person(3));
  });
}
