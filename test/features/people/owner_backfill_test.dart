import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person_name_key.dart';
import 'package:medrecords/features/people/application/owner_backfill.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/people/domain/patient_identity.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';

import '../../helpers/memory_secret_store.dart';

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

    // Changed: records are no longer linked in bulk. Each suggestion is
    // assigned only when the user confirms it (confirmSuggestion).
    test('suggests only the unambiguous record; confirming one assigns it and keeps the record', () async {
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

      expect(suggestions.single.title, 'Synthetic panel');
      expect(await documents.confirmSuggestion(suggestions.single), isTrue);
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

      expect(await documents.confirmSuggestion(suggestions.single), isFalse, reason: 'already assigned');
      expect(await documents.suggestOwnersForUnassigned(), isEmpty);
      expect(await owner(early.id), testa.id);
    });

    // Changed: adding or renaming a member used to link the record at once
    // (and show "1 record linked"). Now it only suggests; person_id stays
    // null until the user confirms.
    test('adding (or renaming) a member suggests, never changes person_id; confirm assigns; counts update',
        () async {
      final browser = DriftRecordsBrowser(db);
      final kavin = await people.add(name: 'Sample Kavi');
      await save('Sample Kavi', personId: kavin.id);
      final early = await save('Ms. Mrs Testa');
      await save('Mr. Sample Stranger');

      final backfill = OwnerBackfill(matcher: documents, people: people, store: MemorySecretStore())..start();
      addTearDown(backfill.dispose);
      await pumpEventQueue();
      await backfill.idle;
      expect(backfill.suggestions.value, isEmpty, reason: 'no matching member yet');

      Future<int> total(PersonFilter f) async => (await browser.categoryCounts(f)).values.fold<int>(0, (a, b) => a + b);
      Future<Map<int?, int>> totals() async => {
            for (final p in await people.watchAll().first) p.id: await total(PersonFilter.person(p.id)),
            null: await total(PersonFilter.unassigned),
          };

      final testa = await people.add(name: 'Sample Testi');
      await pumpEventQueue();
      await backfill.idle;
      expect(backfill.suggestions.value, isEmpty, reason: 'a different name');

      await people.rename(testa.id, name: 'Testa');
      await pumpEventQueue();
      await backfill.idle;
      expect([for (final s in backfill.suggestions.value) (s.documentId, s.person.id)], [(early.id, testa.id)]);
      expect(await owner(early.id), isNull, reason: 'suggested only: never linked by itself');
      expect(await totals(), {kavin.id: 1, testa.id: 0, null: 2});

      expect(await backfill.confirm(backfill.suggestions.value.single), isTrue);
      expect(backfill.suggestions.value, isEmpty);
      expect(await owner(early.id), testa.id);
      expect(await totals(), {kavin.id: 1, testa.id: 1, null: 1});
      final kavinDocs = await documents.watchSummaries(person: PersonFilter.person(kavin.id)).first;
      expect(kavinDocs.map((d) => d.personId).toSet(), {kavin.id});

      // A second member with the same name is refused (v26: names are
      // unique), and nothing is moved again.
      await expectLater(people.add(name: 'Testa'), throwsA(isA<DuplicatePersonNameException>()));
      await pumpEventQueue();
      await backfill.idle;
      expect(await owner(early.id), testa.id);
    });

    test('keep unassigned: hidden, remembered in the secure store, record unchanged', () async {
      final early = await save('Ms. Mrs Testa');
      final store = MemorySecretStore();
      final backfill = OwnerBackfill(matcher: documents, people: people, store: store)..start();
      addTearDown(backfill.dispose);
      await people.add(name: 'Testa');
      await pumpEventQueue();
      await backfill.idle;
      final s = backfill.suggestions.value.single;
      await backfill.dismiss(s);
      expect(backfill.suggestions.value, isEmpty);
      expect(await owner(early.id), isNull);
      expect(store.values[OwnerBackfill.dismissedKey], s.key);

      // A later session (same store) does not offer it again.
      final again = OwnerBackfill(matcher: documents, people: people, store: store);
      addTearDown(again.dispose);
      expect(await again.run(), isEmpty);
    });
  });
}
