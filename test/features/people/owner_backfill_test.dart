import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/application/owner_backfill.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/people/domain/patient_identity.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';

// Synthetic names only. "Testa" stands in for a family member's first name.

Person _p(int id, String name) => Person(id: id, name: name, createdAt: DateTime(2026, 1, id));

void main() {
  group('stacked titles', () {
    test('every leading honorific is removed, repeatedly', () {
      for (final raw in ['Ms. Mrs Testa', 'Mrs. Ms. TESTA', 'Smt Mrs Testa', 'Dr. Mrs. Testa', 'Ms.Mrs.Testa', 'Mr. Mrs. Smt. Dr. Testa']) {
        expect(normalizePersonName(raw), 'testa', reason: raw);
        expect(personNamesMatch(raw, 'Testa'), isTrue, reason: raw);
      }
      expect(normalizePersonName('Ms. Mrs.'), '', reason: 'titles alone are no name');
    });

    test('autoOwner: one match -> that member; similar or several -> nobody', () {
      final testa = _p(1, 'Testa'), other = _p(2, 'Sample Other');
      expect(autoOwner('Ms. Mrs Testa', [testa, other]), testa);
      expect(autoOwner('Ms. Mrs Testa', [testa, _p(3, 'Testa K')]), isNull, reason: 'no initial on the document: either could be her');
      expect(autoOwner('Ms. Mrs Testa', [testa, _p(3, 'Testa')]), isNull, reason: 'two members with the same name');
      expect(autoOwner('Ms. Mrs Testa', [_p(4, 'K Testa'), _p(5, 'R Testa')]), isNull, reason: 'both could be her');
      expect(autoOwner('Ms. Mrs Testa', [other]), isNull);
      expect(autoOwner('Ms. Mrs Testa', [testa], uncertain: true), isNull);
    });
  });

  group('backfill of Unassigned records', () {
    late Directory tmp;
    late AppDatabase db;
    late DriftDocumentRepository documents;
    late DriftPersonRepository people;
    final pdf = Uint8List.fromList('%PDF-1.4 synthetic backfill test'.codeUnits);

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('medrecords_backfill');
      db = AppDatabase(NativeDatabase.memory());
      documents = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
      people = DriftPersonRepository(db);
    });

    tearDown(() async {
      await db.close();
      await tmp.delete(recursive: true);
    });

    var n = 0;
    Future<MedicalDocument> save(String? name, {int? personId}) => documents.importDocument(
          sourcePath: (File('${tmp.path}/src${n++}.pdf')..writeAsBytesSync([...pdf, n])).path,
          metadata: NewDocumentMetadata(
            type: DocumentType.labReport,
            title: 'Synthetic panel',
            patientName: name,
            personId: personId,
            contentHash: 'hash$n',
            identity: personId == null
                ? null
                : IdentityResolution(IdentityDecision.userConfirmedDespiteMismatch, personId: personId),
          ),
        );

    Future<int?> owner(int id) async => (await documents.findById(id))!.personId;

    test('a new import of "Ms. Mrs Testa" is saved under the one matching member', () async {
      final testa = await people.add(name: 'Testa');
      await people.add(name: 'Sample Other');
      final who = autoOwner('Ms. Mrs Testa', await people.watchAll().first)!;
      final doc = await documents.importDocument(
        sourcePath: (File('${tmp.path}/new.pdf')..writeAsBytesSync(pdf)).path,
        metadata: NewDocumentMetadata(
          type: DocumentType.labReport,
          title: 'Synthetic panel',
          patientName: 'Ms. Mrs Testa',
          personId: who.id,
          contentHash: 'new',
          identity: IdentityResolution(IdentityDecision.verifiedMatch, personId: who.id, documentName: 'Ms. Mrs Testa'),
        ),
      );
      expect(doc.personId, testa.id);
    });

    test('links only the unambiguous record; leaves the rest; idempotent; keeps the record', () async {
      final early = await save('Ms. Mrs Testa'); // imported before the member existed
      final noName = await save(null);
      final stranger = await save('Mr. Sample Stranger');
      final twin = await save('Mrs Sample Twin');
      final other = await people.add(name: 'Sample Other');
      final assigned = await save('Ms. Mrs Testa', personId: other.id); // the user chose this one

      final testa = await people.add(name: 'Testa');
      await people.add(name: 'Sample Twin');
      await people.add(name: 'Twin Sample');

      final before = await documents.findById(early.id);
      final suggestions = await documents.suggestOwnersForUnassigned();
      expect([for (final s in suggestions) (s.documentId, s.person.id)], [(early.id, testa.id)]);
      expect(await owner(early.id), isNull, reason: 'suggesting changes nothing');

      final linked = await documents.linkUnassignedByPrintedName();
      expect([for (final s in linked) s.documentId], [early.id]);
      expect(await owner(early.id), testa.id);
      expect(await owner(noName.id), isNull);
      expect(await owner(stranger.id), isNull, reason: 'no member matches');
      expect(await owner(twin.id), isNull, reason: 'two members match');
      expect(await owner(assigned.id), other.id, reason: 'already assigned records are never touched');

      final after = (await documents.findById(early.id))!;
      expect(after.fileRef, before!.fileRef);
      expect(after.extractedText, before.extractedText);
      expect(after.patientName, before.patientName);
      expect((await documents.watchAll().first).length, 5, reason: 'nothing duplicated or deleted');

      expect(await documents.linkUnassignedByPrintedName(), isEmpty, reason: 'idempotent');
      expect(await owner(early.id), testa.id);
    });

    test('adding (or renaming) a member triggers the backfill; counts update; no leakage', () async {
      final browser = DriftRecordsBrowser(db);
      final kavin = await people.add(name: 'Sample Kavi');
      await save('Sample Kavi', personId: kavin.id);
      final early = await save('Ms. Mrs Testa');
      await save('Mr. Sample Stranger');

      final backfill = OwnerBackfill(matcher: documents, people: people)..start();
      addTearDown(backfill.dispose);
      await pumpEventQueue();
      await backfill.idle;
      expect(await owner(early.id), isNull, reason: 'no matching member yet');

      Future<int> total(PersonFilter f) async => (await browser.categoryCounts(f)).values.fold<int>(0, (a, b) => a + b);
      Future<Map<int?, int>> totals() async => {
            for (final p in await people.watchAll().first) p.id: await total(PersonFilter.person(p.id)),
            null: await total(PersonFilter.unassigned),
          };
      expect(await totals(), {kavin.id: 1, null: 2});

      final unassignedWatch = documents.watchSummaries(person: PersonFilter.unassigned);
      final unassignedCounts = <int>[];
      final sub = unassignedWatch.listen((d) => unassignedCounts.add(d.length));
      addTearDown(sub.cancel);
      await pumpEventQueue();

      final testa = await people.add(name: 'Sample Testi');
      await pumpEventQueue();
      await backfill.idle;
      expect(await owner(early.id), isNull, reason: 'a different name');

      await people.rename(testa.id, name: 'Testa');
      await pumpEventQueue();
      await backfill.idle;
      expect(await owner(early.id), testa.id);
      expect([for (final s in backfill.notice.value) s.documentId], [early.id]);

      await pumpEventQueue();
      expect(unassignedCounts.last, 1, reason: 'the Unassigned list refreshes by itself');
      expect(await totals(), {kavin.id: 1, testa.id: 1, null: 1});
      final everyone = await documents.watchSummaries().first;
      expect(everyone.length, 3, reason: 'Everyone counts each record once');
      final kavinDocs = await documents.watchSummaries(person: PersonFilter.person(kavin.id)).first;
      expect(kavinDocs.map((d) => d.personId).toSet(), {kavin.id});
      final testaDocs = await documents.watchSummaries(person: PersonFilter.person(testa.id)).first;
      expect(testaDocs.map((d) => d.id), [early.id]);

      // A second member with the same name later: nothing is moved again.
      await people.add(name: 'Testa');
      await pumpEventQueue();
      await backfill.idle;
      expect(await owner(early.id), testa.id);
    });
  });
}
