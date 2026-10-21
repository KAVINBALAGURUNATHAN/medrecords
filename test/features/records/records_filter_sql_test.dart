import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/documents/domain/document_query.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';
import 'package:medrecords/features/records/domain/record_browse.dart';
import 'package:medrecords/features/records/domain/record_category.dart';

/// The Records filters (DocumentQuery) applied in SQL by [filteredEntries]
/// agree with [DocumentQuery.matchesEntry], and "Checked by you" needs
/// checked details. Synthetic data only.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late DriftRecordsBrowser browser;
  late int h1;
  final ids = <String, int>{};
  const p1 = PersonFilter.person(1);
  final now = DateTime(2026, 5, 20, 9);

  Future<int> doc(
    String key, {
    int? person = 1,
    int? hospital,
    DocumentType type = DocumentType.labReport,
    DateTime? date,
    DateTime? report,
    String? source = 'pdfText',
    String? lab,
    String? medicine,
    String? doctor,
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
            extractionSource: Value(source),
            doctor: Value(doctor),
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
    db = AppDatabase(NativeDatabase.memory());
    browser = DriftRecordsBrowser(db);
    await db.into(db.people).insert(PeopleCompanion.insert(id: const Value(1), name: 'Synthetic One'));
    await db.into(db.people).insert(PeopleCompanion.insert(id: const Value(2), name: 'Synthetic Two'));
    h1 = await db.into(db.hospitals).insert(HospitalsCompanion.insert(name: 'Synthetic Hospital', matchKey: 'synthetic'));
    final h2 = await db.into(db.hospitals).insert(HospitalsCompanion.insert(name: 'Synthetic Clinic', matchKey: 'clinic'));
    await doc('before', hospital: h1, date: DateTime(2026, 4, 30), lab: 'Lab');
    await doc('start', hospital: h1, date: DateTime(2026, 5, 1), lab: 'Lab');
    await doc('reportOnly', hospital: h1, report: DateTime(2026, 5, 10), lab: 'Lab');
    await doc('bill', hospital: h1, type: DocumentType.invoice, date: DateTime(2026, 5, 15));
    await doc('end', hospital: h1, type: DocumentType.prescription, date: DateTime(2026, 6, 1), medicine: 'Med');
    await doc('clinic', hospital: h2, date: DateTime(2026, 5, 12), lab: 'Lab');
    await doc('noHospital', date: DateTime(2026, 5, 5), lab: 'Lab');
    await doc('undated', type: DocumentType.prescription, medicine: 'Med');
    await doc('undatedAtH1', hospital: h1, type: DocumentType.other);
    // The other person, same hospital and dates: never in person 1's lists.
    await doc('other', person: 2, hospital: h1, date: DateTime(2026, 5, 5), lab: 'Lab');
    // "Save file only": source manual, no details.
    await doc('fileOnly', type: DocumentType.other, source: 'manual');
    // Typed by hand (no text could be read): source manual with details.
    await doc('manualTyped', type: DocumentType.other, source: 'manual', doctor: 'Dr. Synthetic');
    await doc('manualLab', source: 'manual', lab: 'Lab', date: DateTime(2026, 3, 1));
    // Saved before v2 (no source) with a date.
    await doc('legacy', source: null, type: DocumentType.other, date: DateTime(2026, 2, 1));
  });

  tearDown(() => db.close());

  Future<List<int>> sql(DocumentQuery q, {RecordCategory? category, HospitalRef? hospital}) async => [
    for (final e in await filteredEntries(
      browser,
      p1,
      q,
      category: category,
      hospital: hospital,
      lockCategory: category != null,
      lockHospital: hospital != null,
      now: now,
    ))
      e.id,
  ];

  Future<List<int>> dart(DocumentQuery q) async => [
    for (final e in await browser.entries(p1))
      if (q.matchesEntry(e, now: now)) e.id,
  ];

  group('combined filters in SQL', () {
    test('person + hospital + category + custom range, start and end inclusive days', () async {
      final q = DocumentQuery(
        category: RecordCategory.labTests,
        hospitalId: h1,
        dateFilter: DateFilter.custom,
        customStart: DateTime(2026, 5, 1),
        customEnd: DateTime(2026, 5, 31),
      );
      expect(await sql(q), [ids['reportOnly'], ids['start']], reason: 'not 30 Apr, not 1 Jun, not the clinic or person 2');
      expect(await sql(q), await dart(q));
    });

    test('Date not known only', () async {
      const q = DocumentQuery(dateFilter: DateFilter.unknown);
      expect(await sql(q), containsAll([ids['undated'], ids['undatedAtH1'], ids['fileOnly'], ids['manualTyped']]));
      expect(await sql(q), isNot(contains(ids['reportOnly'])), reason: 'a report date dates a lab report');
      expect(await sql(q), await dart(q));
    });

    test('Hospital not known only; never merged with a named hospital', () async {
      const q = DocumentQuery(unknownHospital: true, category: RecordCategory.labTests);
      expect(await sql(q), [ids['noHospital'], ids['manualLab']]);
      expect(await sql(q), await dart(q));
    });

    test('type, this month, and parity for every simple filter', () async {
      final queries = [
        const DocumentQuery(type: DocumentType.invoice),
        const DocumentQuery(type: DocumentType.other),
        const DocumentQuery(dateFilter: DateFilter.thisMonth),
        const DocumentQuery(dateFilter: DateFilter.last3Months),
        const DocumentQuery(dateFilter: DateFilter.thisYear),
        DocumentQuery(hospitalId: h1, dateFilter: DateFilter.unknown),
        const DocumentQuery(category: RecordCategory.prescriptionsMedicines, unknownHospital: true),
      ];
      for (final q in queries) {
        expect(await sql(q), await dart(q), reason: '$q');
      }
      expect(await sql(const DocumentQuery(type: DocumentType.invoice)), [ids['bill']]);
    });

    test('a locked category / hospital replaces the query\'s own', () async {
      const q = DocumentQuery(category: RecordCategory.billsReceipts, unknownHospital: true);
      expect(
        await sql(q, category: RecordCategory.labTests, hospital: HospitalRef.hospital(h1)),
        [ids['reportOnly'], ids['start'], ids['before']],
      );
    });
  });

  test('hasDetails: a file saved without details is not "checked"', () async {
    final byId = {for (final e in await browser.entries(p1)) e.id: e.hasDetails};
    expect(byId[ids['fileOnly']], isFalse);
    expect(byId[ids['manualTyped']], isTrue);
    expect(byId[ids['manualLab']], isTrue);
    expect(byId[ids['legacy']], isTrue);
    expect(byId[ids['undatedAtH1']], isTrue, reason: 'read from the PDF text and reviewed');
  });
}
