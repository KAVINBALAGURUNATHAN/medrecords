import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/verification_status.dart';
import 'package:medrecords/features/people/data/drift_person_repository.dart';
import 'package:medrecords/features/people/domain/patient_identity.dart';

final _fakePdf = Uint8List.fromList('%PDF-1.4 synthetic test document'.codeUnits);

void main() {
  late Directory tmp;
  late AppDatabase db;
  late DriftDocumentRepository repo;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('reading_repo_test');
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  /// A file-only upload, waiting for its type and date.
  Future<int> upload(String name, {DocumentType type = DocumentType.other, DateTime? date}) async {
    final f = File('${tmp.path}/$name.pdf')..writeAsBytesSync([..._fakePdf, ...name.codeUnits]);
    final d = await repo.importDocument(
      sourcePath: f.path,
      metadata: NewDocumentMetadata(
        type: type,
        title: type.label,
        documentDate: date,
        extractionSource: ExtractionSource.manual,
        verificationStatus: DocumentVerificationStatus.pending,
      ),
    );
    return d.id;
  }

  test('waiting records are listed until read; reading stores only type and date', () async {
    final id = await upload('a');
    expect([for (final d in await repo.awaitingReading()) d.id], [id]);

    await repo.saveTypeAndDate(id, type: DocumentType.labReport, date: DateTime(2026, 3, 12), dateKind: DocumentDateKind.collection);
    final d = (await repo.findById(id))!;
    expect(d.type, DocumentType.labReport);
    expect(d.title, 'Lab Report');
    expect(d.documentDate, DateTime(2026, 3, 12));
    expect(d.documentDateKind, DocumentDateKind.collection);
    expect(d.extractionEngine, ExtractionEngine.cloudAi);
    expect(d.verificationStatus, DocumentVerificationStatus.cloudChecked);
    expect(d.doctor, isNull);
    expect(d.hospital, isNull);
    expect(d.patientName, isNull);
    expect(d.extractedText, isNull);
    expect(d.labResults, isEmpty);
    expect(d.medicines, isEmpty);
    expect(await repo.awaitingReading(), isEmpty);
  });

  test('nothing found: marked read, still Other with no date', () async {
    final id = await upload('b');
    await repo.saveTypeAndDate(id);
    final d = (await repo.findById(id))!;
    expect(d.type, DocumentType.other);
    expect(d.documentDate, isNull);
    expect(await repo.awaitingReading(), isEmpty);
  });

  test('never over a type or date already set, and never a second time', () async {
    final id = await upload('c', type: DocumentType.prescription, date: DateTime(2025, 1, 5));
    await repo.saveTypeAndDate(id, type: DocumentType.labReport, date: DateTime(2026, 3, 12));
    var d = (await repo.findById(id))!;
    expect(d.type, DocumentType.prescription);
    expect(d.documentDate, DateTime(2025, 1, 5));

    final other = await upload('d');
    await repo.saveTypeAndDate(other, type: DocumentType.scan);
    await repo.saveTypeAndDate(other, type: DocumentType.labReport, date: DateTime(2026, 3, 12));
    d = (await repo.findById(other))!;
    expect(d.type, DocumentType.scan);
    expect(d.documentDate, isNull);
  });

  group('printed patient name (synthetic names)', () {
    test('is stored for confirmation and never assigns the record', () async {
      final asha = await DriftPersonRepository(db).add(name: 'Asha Kumar');
      final id = await upload('e');
      await repo.saveTypeAndDate(id, type: DocumentType.labReport, patientName: '  Mrs. Asha Kumar ');
      final d = (await repo.findById(id))!;
      expect(d.patientName, 'Mrs. Asha Kumar');
      expect(d.personId, isNull, reason: 'a matching name (member ${asha.id}) is only a suggestion');
    });

    test('never changes a record already filed for someone, nor a stored name', () async {
      final people = DriftPersonRepository(db);
      final asha = await people.add(name: 'Asha Kumar');
      final id = await upload('f');
      await repo.assignPerson(id, asha.id, identity: IdentityResolution(IdentityDecision.userChoseOtherPerson, personId: asha.id));
      await repo.saveTypeAndDate(id, patientName: 'Meena Raj');
      final d = (await repo.findById(id))!;
      expect(d.personId, asha.id);
      expect(d.patientName, 'Meena Raj');

      final named = await upload('g');
      await repo.saveTypeAndDate(named, patientName: 'Meena Raj');
      await repo.saveTypeAndDate(named, patientName: 'Asha Kumar'); // read before: ignored
      expect((await repo.findById(named))!.patientName, 'Meena Raj');
    });

    test('assigning to a member the printed name does not match needs the explicit confirmation', () async {
      final asha = await DriftPersonRepository(db).add(name: 'Asha Kumar');
      final id = await upload('h');
      await repo.saveTypeAndDate(id, patientName: 'Meena Raj');
      for (final d in [IdentityDecision.userChoseOtherPerson, IdentityDecision.verifiedMatch, IdentityDecision.manualEntry]) {
        await expectLater(
          repo.assignPerson(id, asha.id, identity: IdentityResolution(d, personId: asha.id)),
          throwsA(isA<IdentityNotResolvedException>()),
          reason: d.name,
        );
      }
      await expectLater(repo.assignPerson(id, asha.id), throwsA(isA<IdentityNotResolvedException>()));
      expect((await repo.findById(id))!.personId, isNull);
      await repo.assignPerson(id, asha.id,
          identity: IdentityResolution(IdentityDecision.userConfirmedDespiteMismatch, personId: asha.id));
      expect((await repo.findById(id))!.personId, asha.id);
    });
  });
}
