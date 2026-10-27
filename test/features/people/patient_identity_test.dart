import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/people/domain/patient_identity.dart';
import 'package:medrecords/features/people/domain/person.dart';

// Synthetic names only. Never put real patient names in tests.

Person _p(int id, String name) => Person(id: id, name: name, createdAt: DateTime(2026, 1, id));

void main() {
  group('normalizePersonName', () {
    test('case, spacing and punctuation', () {
      expect(normalizePersonName('  TESTA   DEVI '), 'testa devi');
      expect(normalizePersonName('Testa-Devi,'), 'testa devi');
      expect(normalizePersonName('K.Testa'), 'k testa');
      expect(normalizePersonName('K. Testa'), 'k testa');
      expect(normalizePersonName('Testa (45/F)'), 'testa f', reason: 'digits go, a lone letter stays an initial');
    });

    test('titles, including Indian honorifics, only before a name', () {
      for (final t in ['Mr', 'MRS', 'Mrs.', 'Ms', 'Miss', 'Dr.', 'Smt.', 'Shri', 'Sri', 'Selvi', 'Thiru', 'Master', 'Baby']) {
        expect(normalizePersonName('$t Testa'), 'testa', reason: t);
      }
      expect(normalizePersonName('Smt. Dr. Testa'), 'testa');
      expect(normalizePersonName('திருமதி டெஸ்டா'), 'டெஸ்டா');
      expect(normalizePersonName('Selvi'), 'selvi', reason: 'a title word alone is the name');
    });

    test('relation suffixes are removed with the relative\'s name', () {
      expect(normalizePersonName('MRS TESTA W/O SAMPLE KUMAR'), 'testa');
      expect(normalizePersonName('Testa S/o. Sample'), 'testa');
      expect(normalizePersonName('Testa D/O Sample'), 'testa');
      expect(normalizePersonName('Testa C/o Sample'), 'testa');
      expect(normalizePersonName('Testa, wife of Sample'), 'testa');
      expect(normalizePersonName('B/O Testa'), '', reason: 'baby of Testa is not Testa');
    });
  });

  group('personNamesMatch', () {
    test('equal words in any order; initials are optional', () {
      expect(personNamesMatch('MRS TESTA', 'Testa'), isTrue);
      expect(personNamesMatch('K. Testa', 'Testa K'), isTrue);
      expect(personNamesMatch('K Testa', 'Testa'), isTrue);
      expect(personNamesMatch('Devi Testa', 'testa devi'), isTrue);
      expect(personNamesMatch('Smt. Testa W/o Sample', 'Testa'), isTrue);
    });

    test('initials alone, different initials or different names never match', () {
      expect(personNamesMatch('K', 'K Testa'), isFalse);
      expect(personNamesMatch('K.', 'K.'), isFalse);
      expect(personNamesMatch('K Testa', 'R Testa'), isFalse);
      expect(personNamesMatch('Testa', 'Testa Devi'), isFalse);
      expect(personNamesMatch('Testa', 'Sample'), isFalse);
      expect(personNamesMatch(null, 'Testa'), isFalse);
    });
  });

  group('checkIdentity', () {
    final mother = _p(1, 'Sample Mother');
    test('match, mismatch, unverified and no person', () {
      expect(checkIdentity('MRS SAMPLE MOTHER', person: mother), IdentityStatus.match);
      expect(checkIdentity('MRS TESTA', person: mother), IdentityStatus.mismatch);
      expect(checkIdentity(null, person: mother), IdentityStatus.unverified);
      expect(checkIdentity('  ', person: mother), IdentityStatus.unverified);
      expect(checkIdentity('Mrs.', person: mother), IdentityStatus.unverified, reason: 'a title alone is no name');
      expect(checkIdentity('MRS TESTA', uncertain: true, person: mother), IdentityStatus.unverified);
      expect(checkIdentity('MRS TESTA', person: null), IdentityStatus.noPerson);
    });

    test('every name on the record must match; any mismatch wins', () {
      expect(checkIdentityAll(['Testa', 'Sample Mother'], person: mother), IdentityStatus.mismatch,
          reason: 'editing the field to the profile name does not hide the name read');
      expect(checkIdentityAll([null, 'Sample Mother'], person: mother), IdentityStatus.match);
      expect(checkIdentityAll([null, ''], person: mother), IdentityStatus.unverified);
    });

    test('candidates are suggestions of matching members, in order', () {
      final people = [mother, _p(2, 'Testa'), _p(3, 'K Testa'), _p(4, 'R Testa')];
      expect(identityCandidates('Mrs. K. Testa', people).map((p) => p.id), [2, 3]);
      expect(identityCandidates(null, people), isEmpty);
    });

    test('autoOwner: the one matching member, else nobody (Unassigned)', () {
      final lalitha = _p(2, 'Lalitha');
      final people = [mother, lalitha];
      for (final printed in ['LALITHA', 'Mrs. LALITHA', 'K. Lalitha', 'Smt. K. LALITHA', 'Lalitha W/o Ravi']) {
        expect(autoOwner(printed, people)?.id, 2, reason: printed);
      }
      expect(autoOwner('MRS TESTA', people), isNull, reason: 'no member matches');
      expect(autoOwner(null, people), isNull, reason: 'no name');
      expect(autoOwner('Mrs.', people), isNull, reason: 'a title alone is no name');
      expect(autoOwner('Lalitha', people, uncertain: true), isNull, reason: 'read with doubt');
      expect(autoOwner('Lalitha', [...people, _p(3, 'Lalitha')]), isNull, reason: 'several members match');
      expect(autoOwner('Lalitha', const []), isNull);
    });
  });

  group('enforceIdentity', () {
    final mother = _p(1, 'Sample Mother');
    IdentityResolution r(IdentityDecision d, {int? personId = 1}) => IdentityResolution(d, personId: personId);

    test('mismatch needs the explicit confirmation for this same person', () {
      expect(() => enforceIdentity(person: mother, savedName: 'MRS TESTA', resolution: null),
          throwsA(isA<IdentityNotResolvedException>()));
      for (final d in [IdentityDecision.verifiedMatch, IdentityDecision.userChoseOtherPerson,
          IdentityDecision.userConfirmedUnverified, IdentityDecision.manualEntry]) {
        expect(() => enforceIdentity(person: mother, savedName: 'MRS TESTA', resolution: r(d)),
            throwsA(isA<IdentityNotResolvedException>()), reason: d.name);
      }
      expect(
        () => enforceIdentity(
            person: mother, savedName: 'MRS TESTA', resolution: r(IdentityDecision.userConfirmedDespiteMismatch, personId: 2)),
        throwsA(isA<IdentityNotResolvedException>()),
      );
      expect(
        enforceIdentity(person: mother, savedName: 'MRS TESTA', resolution: r(IdentityDecision.userConfirmedDespiteMismatch)),
        IdentityStatus.mismatch,
      );
    });

    test('the name as read is checked even if the saved name was edited', () {
      expect(
        () => enforceIdentity(
          person: mother,
          savedName: 'Sample Mother',
          resolution: const IdentityResolution(IdentityDecision.verifiedMatch, personId: 1, documentName: 'MRS TESTA'),
        ),
        throwsA(isA<IdentityNotResolvedException>()),
      );
    });

    test('no name needs a choice or confirmation; manual entry only without a name', () {
      expect(() => enforceIdentity(person: mother, savedName: null, resolution: null),
          throwsA(isA<IdentityNotResolvedException>()));
      expect(enforceIdentity(person: mother, savedName: null, resolution: r(IdentityDecision.manualEntry)),
          IdentityStatus.unverified);
      expect(enforceIdentity(person: mother, savedName: null, resolution: r(IdentityDecision.userConfirmedUnverified)),
          IdentityStatus.unverified);
      expect(
        () => enforceIdentity(
          person: mother,
          savedName: 'Testa',
          resolution: const IdentityResolution(IdentityDecision.manualEntry, personId: 1, nameUncertain: true),
        ),
        throwsA(isA<IdentityNotResolvedException>()),
      );
    });

    test('autoUnassigned: accepted for no person whatever the name; never covers a person', () {
      const auto = IdentityResolution(IdentityDecision.autoUnassigned, personId: null, documentName: 'MRS TESTA');
      expect(enforceIdentity(person: null, savedName: 'MRS TESTA', resolution: auto), IdentityStatus.noPerson);
      expect(enforceIdentity(person: null, savedName: null, resolution: auto), IdentityStatus.noPerson);
      expect(
        enforceIdentity(
          person: null,
          savedName: 'Testa',
          resolution: const IdentityResolution(IdentityDecision.autoUnassigned, personId: null, nameUncertain: true),
        ),
        IdentityStatus.noPerson,
      );
      for (final name in ['MRS TESTA', null, 'Sample Mother']) {
        expect(() => enforceIdentity(person: mother, savedName: name, resolution: r(IdentityDecision.autoUnassigned)),
            throwsA(isA<IdentityNotResolvedException>()), reason: '$name');
      }
      expect(decisionCovers(IdentityDecision.autoUnassigned, IdentityStatus.mismatch, documentHasName: true), isFalse);
      expect(decisionCovers(IdentityDecision.autoUnassigned, IdentityStatus.unverified, documentHasName: false), isFalse);
    });

    test('a match and no person need nothing', () {
      expect(enforceIdentity(person: mother, savedName: 'Mrs Sample Mother', resolution: null), IdentityStatus.match);
      expect(enforceIdentity(person: null, savedName: 'Testa', resolution: null), IdentityStatus.noPerson);
    });
  });

  group('repository enforcement (cannot be bypassed by any screen)', () {
    late Directory tmp;
    late AppDatabase db;
    late DriftDocumentRepository documents;
    late DriftPersonRepository people;
    final pdf = Uint8List.fromList('%PDF-1.4 synthetic identity test'.codeUnits);

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('medrecords_identity');
      db = AppDatabase(NativeDatabase.memory());
      documents = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
      people = DriftPersonRepository(db);
    });

    tearDown(() async {
      await db.close();
      await tmp.delete(recursive: true);
    });

    var n = 0;
    String source() => (File('${tmp.path}/src${n++}.pdf')..writeAsBytesSync(pdf)).path;
    int storedFiles() {
      final dir = Directory('${tmp.path}/store');
      return dir.existsSync() ? dir.listSync(recursive: true).whereType<File>().length : 0;
    }

    NewDocumentMetadata meta({String? name, int? personId, IdentityResolution? identity, String hash = 'h1'}) =>
        NewDocumentMetadata(
          type: DocumentType.labReport,
          title: 'Synthetic panel',
          patientName: name,
          personId: personId,
          contentHash: hash,
          identity: identity,
        );

    test('a mismatched import is refused: no row, no stored file; duplicate check still works on retry', () async {
      final mother = await people.add(name: 'Sample Mother', relation: 'Mother');
      final src = source();
      await expectLater(
        documents.importDocument(sourcePath: src, metadata: meta(name: 'MRS TESTA', personId: mother.id)),
        throwsA(isA<IdentityNotResolvedException>()),
      );
      // A screen claiming a match is not believed: the names are checked.
      await expectLater(
        documents.importDocument(
          sourcePath: src,
          metadata: meta(
            name: 'MRS TESTA',
            personId: mother.id,
            identity: IdentityResolution(IdentityDecision.verifiedMatch, personId: mother.id),
          ),
        ),
        throwsA(isA<IdentityNotResolvedException>()),
      );
      expect(await documents.watchAll().first, isEmpty);
      expect(storedFiles(), 0);
      expect(await documents.findByContentHash('h1'), isNull, reason: 'a refused save leaves nothing to be a duplicate of');

      // Retried under a matching person: exactly one record.
      final testa = await people.add(name: 'Testa');
      final saved = await documents.importDocument(
        sourcePath: src,
        metadata: meta(name: 'MRS TESTA', personId: testa.id, identity: IdentityResolution(IdentityDecision.verifiedMatch, personId: testa.id)),
      );
      expect(saved.personId, testa.id);
      expect((await documents.watchAll().first).length, 1);
      expect((await documents.findByContentHash('h1'))?.id, saved.id, reason: 'a later import of the same file is flagged');
    });

    test('explicit confirmation despite mismatch is accepted (for that person only)', () async {
      final mother = await people.add(name: 'Sample Mother');
      final other = await people.add(name: 'Sample Other');
      final confirmed = IdentityResolution(IdentityDecision.userConfirmedDespiteMismatch, personId: other.id);
      await expectLater(
        documents.importDocument(sourcePath: source(), metadata: meta(name: 'MRS TESTA', personId: mother.id, identity: confirmed)),
        throwsA(isA<IdentityNotResolvedException>()),
      );
      final doc = await documents.importDocument(
        sourcePath: source(),
        metadata: meta(
          name: 'MRS TESTA',
          personId: mother.id,
          identity: IdentityResolution(IdentityDecision.userConfirmedDespiteMismatch, personId: mother.id),
        ),
      );
      expect(doc.personId, mother.id);
    });

    test('no name: needs a choice or manual entry; unassigned and matches need nothing', () async {
      final mother = await people.add(name: 'Sample Mother');
      await expectLater(
        documents.importDocument(sourcePath: source(), metadata: meta(personId: mother.id)),
        throwsA(isA<IdentityNotResolvedException>()),
      );
      final manual = await documents.importDocument(
        sourcePath: source(),
        metadata: meta(personId: mother.id, hash: 'h2', identity: IdentityResolution(IdentityDecision.manualEntry, personId: mother.id)),
      );
      expect(manual.personId, mother.id);
      final unassigned = await documents.importDocument(sourcePath: source(), metadata: meta(name: 'MRS TESTA', hash: 'h3'));
      expect(unassigned.personId, isNull);
      final match = await documents.importDocument(
          sourcePath: source(), metadata: meta(name: 'Smt. Sample Mother', personId: mother.id, hash: 'h4'));
      expect(match.personId, mother.id);
    });

    test('autoUnassigned imports are saved with no person; a silent mismatch is still refused', () async {
      final mother = await people.add(name: 'Sample Mother');
      const auto = IdentityResolution(IdentityDecision.autoUnassigned, personId: null, documentName: 'MRS TESTA');
      final doc = await documents.importDocument(sourcePath: source(), metadata: meta(name: 'MRS TESTA', identity: auto));
      expect(doc.personId, isNull);
      final noName = await documents.importDocument(
        sourcePath: source(),
        metadata: meta(hash: 'h2', identity: const IdentityResolution(IdentityDecision.autoUnassigned, personId: null)),
      );
      expect(noName.personId, isNull);
      // Never a way to put it under someone the document does not name.
      await expectLater(
        documents.importDocument(
          sourcePath: source(),
          metadata: meta(
            name: 'MRS TESTA',
            personId: mother.id,
            hash: 'h3',
            identity: IdentityResolution(IdentityDecision.autoUnassigned, personId: mother.id),
          ),
        ),
        throwsA(isA<IdentityNotResolvedException>()),
      );
      // Assigning it later runs the usual check.
      await expectLater(documents.assignPerson(doc.id, mother.id), throwsA(isA<IdentityNotResolvedException>()));
      final testa = await people.add(name: 'Testa');
      await documents.assignPerson(doc.id, testa.id);
      expect((await documents.findById(doc.id))!.personId, testa.id);
    });

    test('assigning (Assign records, the record\'s "For") goes through the same check', () async {
      final mother = await people.add(name: 'Sample Mother');
      final testa = await people.add(name: 'Testa');
      final doc = await documents.importDocument(sourcePath: source(), metadata: meta(name: 'MRS TESTA'));

      await expectLater(documents.assignPerson(doc.id, mother.id), throwsA(isA<IdentityNotResolvedException>()));
      await expectLater(
        documents.assignPerson(doc.id, mother.id,
            identity: IdentityResolution(IdentityDecision.userChoseOtherPerson, personId: mother.id)),
        throwsA(isA<IdentityNotResolvedException>()),
      );
      expect((await documents.findById(doc.id))!.personId, isNull);

      await documents.assignPerson(doc.id, testa.id); // the name matches
      expect((await documents.findById(doc.id))!.personId, testa.id);

      await documents.assignPerson(doc.id, mother.id,
          identity: IdentityResolution(IdentityDecision.userConfirmedDespiteMismatch, personId: mother.id));
      expect((await documents.findById(doc.id))!.personId, mother.id);

      await documents.assignPerson(doc.id, null); // unassigning is always allowed
      expect((await documents.findById(doc.id))!.personId, isNull);
    });

    test('editing: moving to a mismatched person needs confirmation; other edits do not', () async {
      final mother = await people.add(name: 'Sample Mother');
      final testa = await people.add(name: 'Testa');
      final doc = await documents.importDocument(
          sourcePath: source(), metadata: meta(name: 'MRS TESTA', personId: testa.id));

      await expectLater(
        documents.updateDocument(doc, meta(name: 'MRS TESTA', personId: mother.id)),
        throwsA(isA<IdentityNotResolvedException>()),
      );
      // Typing the profile name over the document's name is no way round it.
      await expectLater(
        documents.updateDocument(doc, meta(name: 'Sample Mother', personId: mother.id)),
        throwsA(isA<IdentityNotResolvedException>()),
      );
      expect((await documents.findById(doc.id))!.personId, testa.id);

      final retitled = await documents.updateDocument(
          doc, const NewDocumentMetadata(type: DocumentType.labReport, title: 'Renamed').copyFor(doc));
      expect(retitled.title, 'Renamed');

      final moved = await documents.updateDocument(
        doc,
        meta(
          name: 'MRS TESTA',
          personId: mother.id,
          identity: IdentityResolution(IdentityDecision.userConfirmedDespiteMismatch, personId: mother.id),
        ),
      );
      expect(moved.personId, mother.id);
    });
  });
}

extension on NewDocumentMetadata {
  /// This metadata with [doc]'s person and patient name (an edit that does
  /// not touch whose record it is).
  NewDocumentMetadata copyFor(MedicalDocument doc) =>
      NewDocumentMetadata(type: type, title: title, patientName: doc.patientName, personId: doc.personId);
}
