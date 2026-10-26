import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/appointments/data/drift_appointment_repository.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/data/drift_hospital_visit_repository.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';
import 'package:medrecords/features/records/domain/record_browse.dart';
import 'package:medrecords/features/records/domain/record_category.dart';

import '../../helpers/identity.dart';

/// Records every SELECT so its query plan can be checked.
class _SelectLog extends QueryInterceptor {
  final selects = <(String, List<Object?>)>[];
  bool recording = false;

  @override
  Future<List<Map<String, Object?>>> runSelect(QueryExecutor executor, String statement, List<Object?> args) {
    if (recording) selects.add((statement, List.of(args)));
    return super.runSelect(executor, statement, args);
  }
}

/// Person-scoped queries in SQL: Records browse filters AND-ed, document
/// summaries and details per person, ownership on open. Synthetic only.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;
  late AppDatabase db;
  late _SelectLog log;
  late DriftDocumentRepository documents;
  late DriftRecordsBrowser browser;

  const p1 = PersonFilter.person(1);
  const p2 = PersonFilter.person(2);
  late int h1;
  final ids = <String, int>{};

  Future<int> doc(
    String key, {
    int? person,
    int? hospital,
    DocumentType type = DocumentType.labReport,
    DateTime? date,
    DateTime? report,
    DateTime? followUp,
    String? text,
    String? lab,
    String? medicine,
  }) async {
    final id = await db
        .into(db.documents)
        .insert(
          DocumentsCompanion.insert(
            documentType: type.name,
            title: 'Synthetic $key',
            filePath: 'f_$key.pdf',
            fileKind: 'pdf',
            personId: Value(person),
            hospitalId: Value(hospital),
            documentDate: Value(date),
            reportDate: Value(report),
            followUpDate: Value(followUp),
            extractedText: Value(text),
          ),
        );
    if (lab != null) {
      await db.into(db.labResults).insert(LabResultsCompanion.insert(documentId: id, position: 0, testName: lab));
    }
    if (medicine != null) {
      await db.into(db.medicines).insert(MedicinesCompanion.insert(documentId: id, position: 0, name: medicine));
    }
    return ids[key] = id;
  }

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('medrecords_scoped');
    log = _SelectLog();
    db = AppDatabase(NativeDatabase.memory().interceptWith(log));
    documents = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
    browser = DriftRecordsBrowser(db);
    await db.into(db.people).insert(PeopleCompanion.insert(id: const Value(1), name: 'Synthetic One'));
    await db.into(db.people).insert(PeopleCompanion.insert(id: const Value(2), name: 'Synthetic Two'));
    // Both people use the same hospital.
    h1 = await db
        .into(db.hospitals)
        .insert(HospitalsCompanion.insert(name: 'Synthetic Hospital', matchKey: 'synthetic'));
    await doc('before', person: 1, hospital: h1, date: DateTime(2026, 4, 30), lab: 'Lab before');
    await doc('start', person: 1, hospital: h1, date: DateTime(2026, 5, 1), lab: 'Lab start', text: 'ferritin one');
    // Lab with only a report date: dated by it.
    await doc('labReportOnly', person: 1, hospital: h1, report: DateTime(2026, 5, 10), lab: 'Lab report only');
    // Appointment slip with only its stated appointment day: dated by it.
    await doc('slip', person: 1, hospital: h1, type: DocumentType.appointment, followUp: DateTime(2026, 5, 31));
    await doc(
      'end',
      person: 1,
      hospital: h1,
      type: DocumentType.prescription,
      date: DateTime(2026, 6, 1),
      medicine: 'Med one',
    );
    // Undated, unknown hospital; a prescription's report date never dates it.
    await doc(
      'undated',
      person: 1,
      type: DocumentType.prescription,
      report: DateTime(2026, 5, 5),
      medicine: 'Med undated',
    );
    await doc(
      'other',
      person: 2,
      hospital: h1,
      date: DateTime(2026, 5, 5),
      lab: 'Lab other',
      medicine: 'Med other',
      text: 'ferritin two',
    );
    await doc('unassigned', hospital: h1, date: DateTime(2026, 5, 2), lab: 'Lab unassigned', text: 'ferritin none');
    await doc('unassignedNoHospital', date: DateTime(2026, 5, 3));
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<List<int>> entryIds(
    PersonFilter f, {
    RecordCategory? category,
    HospitalRef? hospital,
    DateTime? from,
    DateTime? to,
    bool undated = false,
  }) async => [
    for (final e in await browser.entries(
      f,
      category: category,
      hospital: hospital,
      from: from,
      toExclusive: to,
      undatedOnly: undated,
    ))
      e.id,
  ];

  group('RecordsBrowser.entries: every filter AND-ed in SQL', () {
    test('person + hospital + [start, end) boundaries, event-date order', () async {
      expect(
        await entryIds(p1, hospital: HospitalRef.hospital(h1), from: DateTime(2026, 5, 1), to: DateTime(2026, 6, 1)),
        [ids['slip'], ids['labReportOnly'], ids['start']],
        reason: 'start inclusive, end exclusive; the other person at the same hospital is left out',
      );
      expect(
        await entryIds(
          p1,
          category: RecordCategory.labReports,
          hospital: HospitalRef.hospital(h1),
          from: DateTime(2026, 5, 1),
          to: DateTime(2026, 6, 1),
        ),
        [ids['labReportOnly'], ids['start']],
      );
      expect(await entryIds(p2, hospital: HospitalRef.hospital(h1)), [ids['other']]);
    });

    test('order: newest event date first, undated last', () async {
      expect(await entryIds(p1), [
        ids['end'], ids['slip'], ids['labReportOnly'], ids['start'], ids['before'], ids['undated'], //
      ]);
    });

    test('undated only: lab with a report date and slip with a follow-up date count as dated', () async {
      expect(await entryIds(p1, undated: true), [ids['undated']]);
      expect(await entryIds(p2, undated: true), isEmpty);
    });

    test('unknown hospital bucket, and unassigned records', () async {
      expect(await entryIds(p1, hospital: const HospitalRef.unknown()), [ids['undated']]);
      expect(await entryIds(PersonFilter.unassigned, hospital: HospitalRef.hospital(h1)), [ids['unassigned']]);
      expect(await entryIds(PersonFilter.unassigned, hospital: const HospitalRef.unknown()), [
        ids['unassignedNoHospital'],
      ]);
      expect(await entryIds(PersonFilter.unassigned, from: DateTime(2026, 5, 3)), [ids['unassignedNoHospital']]);
    });

    test('PersonFilter.all is rejected', () async {
      expect(() => browser.entries(PersonFilter.all), throwsArgumentError);
      expect(() => browser.entries(PersonFilter.all, hospital: HospitalRef.hospital(h1)), throwsArgumentError);
    });

    test('dateGroups and records use the hospital and date in SQL', () async {
      final groups = await browser.dateGroups(p1, RecordCategory.labReports, HospitalRef.hospital(h1));
      expect(groups.map((g) => g.date), [DateTime(2026, 5, 10), DateTime(2026, 5, 1), DateTime(2026, 4, 30)]);
      expect(
        (await browser.records(
          p1,
          RecordCategory.labReports,
          HospitalRef.hospital(h1),
          DateTime(2026, 5, 10),
        )).map((e) => e.id),
        [ids['labReportOnly']],
      );
      expect(
        (await browser.records(
          p1,
          RecordCategory.otherDocuments,
          HospitalRef.hospital(h1),
          DateTime(2026, 5, 31),
        )).map((e) => e.id),
        [ids['slip']],
      );
      expect(
        (await browser.records(
          p1,
          RecordCategory.prescriptions,
          const HospitalRef.unknown(),
          null,
        )).map((e) => e.id),
        [ids['undated']],
      );
      expect(
        await browser.records(p2, RecordCategory.labReports, HospitalRef.hospital(h1), DateTime(2026, 5, 10)),
        isEmpty,
      );
    });
  });

  group('DocumentRepository person scope', () {
    test('watchSummaries(person: P1) never emits P2 or unassigned documents, labs or medicines', () async {
      final mine = await documents.watchSummaries(person: p1).first;
      expect(mine.map((d) => d.personId).toSet(), {1});
      expect(mine.length, 6);
      final labs = {
        for (final d in mine)
          for (final l in d.labResults) l.testName,
      };
      final meds = {
        for (final d in mine)
          for (final m in d.medicines) m.name,
      };
      expect(labs, {'Lab before', 'Lab start', 'Lab report only'});
      expect(meds, {'Med one', 'Med undated'});

      final theirs = await documents.watchSummaries(person: p2).first;
      expect(theirs.map((d) => d.title), ['Synthetic other']);
      expect(theirs.single.labResults.map((l) => l.testName), ['Lab other']);
      expect(theirs.single.medicines.map((m) => m.name), ['Med other']);

      final unassigned = await documents.watchSummaries(person: PersonFilter.unassigned).first;
      expect(unassigned.map((d) => d.personId).toSet(), {null});
      expect(unassigned.length, 2);

      final everyone = await documents.watchSummaries().first;
      expect(everyone.length, 9, reason: 'Everyone mode still sees all');
      expect(everyone.every((d) => d.extractedText == null), isTrue);
    });

    test('extracted-text search is person-scoped', () async {
      expect(await documents.idsWithExtractedTextContaining('ferritin', person: p1), {ids['start']});
      expect(await documents.idsWithExtractedTextContaining('ferritin', person: p2), {ids['other']});
      expect(await documents.idsWithExtractedTextContaining('ferritin', person: PersonFilter.unassigned), {
        ids['unassigned'],
      });
      expect(await documents.idsWithExtractedTextContaining('ferritin'), hasLength(3));
    });

    test('findOwned: another person\'s record is null; all skips the check', () async {
      expect(await documents.findOwned(ids['other']!, p1), isNull);
      expect((await documents.findOwned(ids['other']!, p2))?.id, ids['other']);
      expect((await documents.findOwned(ids['other']!, PersonFilter.all))?.id, ids['other']);
      expect(await documents.findOwned(ids['unassigned']!, p1), isNull);
      expect((await documents.findOwned(ids['unassigned']!, PersonFilter.unassigned))?.id, ids['unassigned']);
      expect(await documents.findOwned(ids['start']!, PersonFilter.unassigned), isNull);
      expect(await documents.findOwned(99999, PersonFilter.all), isNull);
      final full = await documents.findOwned(ids['start']!, p1);
      expect(full?.extractedText, 'ferritin one', reason: 'the complete record');
      expect(full?.labResults.single.testName, 'Lab start');
    });

    test('after assignPerson the record moves between people', () async {
      final id = ids['start']!;
      final p1Stream = documents.watchSummaries(person: p1);
      await documents.assignPerson(id, 2, identity: chosenBy(2));
      expect((await p1Stream.first).map((d) => d.id), isNot(contains(id)));
      final p2Docs = await documents.watchSummaries(person: p2).first;
      expect(p2Docs.map((d) => d.id), contains(id));
      expect(p2Docs.firstWhere((d) => d.id == id).labResults.single.testName, 'Lab start');
      expect(await documents.findOwned(id, p1), isNull);
      expect((await documents.findOwned(id, p2))?.id, id);
      expect(await entryIds(p1), isNot(contains(id)));
      expect(await entryIds(p2), contains(id));
    });

    test('watchHasAny: false when empty, true after a record is added', () async {
      await db.delete(db.documents).go();
      final values = <bool>[];
      final sub = documents.watchHasAny().listen(values.add);
      await pumpEventQueue();
      await doc('new', person: 1);
      await pumpEventQueue();
      await doc('second', person: 1);
      await pumpEventQueue();
      await sub.cancel();
      expect(values, [false, true], reason: 'distinct: a second record emits nothing new');
    });
  });

  test('hospital visit contents are ordered by event date', () async {
    final visits = DriftHospitalVisitRepository(db, documents, DriftAppointmentRepository(db));
    final visit = await visits.create(personId: 1, hospitalId: h1);
    for (final k in ['start', 'labReportOnly', 'slip', 'before']) {
      await visits.linkDocument(visit.id, ids[k]!);
    }
    final contents = await visits.contents(visit.id);
    expect(contents!.documents.map((d) => d.id), [ids['slip'], ids['labReportOnly'], ids['start'], ids['before']]);
  });

  test('person-scoped queries search documents by index (no SCAN documents)', () async {
    log.recording = true;
    await documents.watchSummaries(person: p1).first;
    await documents.watchSummaries(person: PersonFilter.unassigned).first;
    await documents.idsWithExtractedTextContaining('ferritin', person: p1);
    await documents.findOwned(ids['start']!, p1);
    await browser.entries(
      p1,
      category: RecordCategory.labReports,
      hospital: HospitalRef.hospital(h1),
      from: DateTime(2026, 5, 1),
      toExclusive: DateTime(2026, 6, 1),
    );
    await browser.entries(PersonFilter.unassigned, undatedOnly: true);
    log.recording = false;
    final statements = [
      for (final s in log.selects)
        if (RegExp(r'\bdocuments\b').hasMatch(s.$1)) s,
    ];
    expect(statements.length, greaterThanOrEqualTo(10));
    for (final (sql, args) in statements) {
      final plan = await db.executor.runSelect('EXPLAIN QUERY PLAN $sql', args);
      final details = [for (final r in plan) r['detail'] as String];
      final docSteps = details.where((d) => RegExp(r'^(SCAN|SEARCH) (documents|d)\b').hasMatch(d)).toList();
      expect(docSteps, isNotEmpty, reason: '$sql\n$details');
      for (final step in docSteps) {
        expect(step, startsWith('SEARCH'), reason: 'documents must be found by index:\n$sql\n$details');
      }
    }
  });
}
