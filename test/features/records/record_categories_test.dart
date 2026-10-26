import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/rule_based_medical_extractor.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';
import 'package:medrecords/features/records/domain/record_category.dart';

/// Data-driven record categories: derived from the stored document type
/// (never stored), the same in SQL and Dart, counted from the database for
/// one person or the unassigned records. Synthetic data only.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late DriftRecordsBrowser browser;
  const p1 = PersonFilter.person(1);
  const p2 = PersonFilter.person(2);
  var files = 0;

  Future<int> doc(
    String type, {
    int? person = 1,
    bool meds = false,
    DateTime? date,
    DateTime? report,
    DateTime? created,
  }) async {
    final id = await db.into(db.documents).insert(
          DocumentsCompanion.insert(
            documentType: type,
            title: 'Synthetic $type',
            filePath: 'f_${type}_${++files}.pdf',
            fileKind: 'pdf',
            personId: Value(person),
            documentDate: Value(date),
            reportDate: Value(report),
            createdAt: created == null ? const Value.absent() : Value(created),
          ),
        );
    if (meds) {
      await db.into(db.medicines).insert(MedicinesCompanion.insert(documentId: id, position: 0, name: 'Synthetol'));
    }
    return id;
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    browser = DriftRecordsBrowser(db);
    await db.into(db.people).insert(PeopleCompanion.insert(id: const Value(1), name: 'Synthetic One'));
    await db.into(db.people).insert(PeopleCompanion.insert(id: const Value(2), name: 'Synthetic Two'));
  });

  tearDown(() => db.close());

  test('the category is never stored: there is no category column', () {
    expect(db.documents.$columns.map((c) => c.name), isNot(contains('category')));
  });

  test('empty database: every category is zero, no family summary rows', () async {
    await db.delete(db.people).go();
    final counts = await browser.categoryCounts(PersonFilter.unassigned);
    expect(counts.keys, RecordCategory.values);
    expect(counts.values, everyElement(0));
    expect(await browser.everyoneSummary(), isEmpty);
    expect(await browser.entries(PersonFilter.unassigned), isEmpty);
  });

  test('SQL category = Dart category for every type, with and without medicines, and unknown types', () async {
    final expected = <int, RecordCategory>{};
    for (final t in DocumentType.values) {
      for (final meds in [false, true]) {
        expected[await doc(t.name, meds: meds)] = RecordCategory.forType(t, hasMedicines: meds);
      }
    }
    // Existing rows with a type name this version does not know (e.g. a
    // future "medicalCertificate") load as Other -> Other documents.
    expected[await doc('medicalCertificate')] = RecordCategory.otherDocuments;
    final entries = await browser.entries(p1);
    expect({for (final e in entries) e.id: e.category}, expected);
    for (final c in RecordCategory.values) {
      final ids = (await browser.entries(p1, category: c)).map((e) => e.id).toSet();
      expect(ids, {for (final MapEntry(:key, :value) in expected.entries) if (value == c) key}, reason: c.name);
    }
  });

  test('each category maps as documented', () async {
    final ids = {
      'lab': await doc('labReport'),
      'scan': await doc('scan'),
      'rx': await doc('prescription'),
      'visitMeds': await doc('doctorVisit', meds: true),
      'visit': await doc('doctorVisit'),
      'discharge': await doc('dischargeSummary'),
      'vaccine': await doc('vaccination'),
      'bill': await doc('invoice'),
      'slip': await doc('appointment'),
      'referral': await doc('referral'),
      'other': await doc('other'),
    };
    final byId = {for (final e in await browser.entries(p1)) e.id: e.category};
    expect(byId[ids['lab']], RecordCategory.labReports);
    expect(byId[ids['scan']], RecordCategory.imaging);
    expect(byId[ids['rx']], RecordCategory.prescriptions);
    expect(byId[ids['visitMeds']], RecordCategory.prescriptions);
    expect(byId[ids['visit']], RecordCategory.consultations);
    expect(byId[ids['discharge']], RecordCategory.dischargeSummaries);
    expect(byId[ids['vaccine']], RecordCategory.vaccinations);
    expect(byId[ids['bill']], RecordCategory.billsReceipts);
    for (final k in ['slip', 'referral', 'other']) {
      expect(byId[ids[k]], RecordCategory.otherDocuments, reason: k);
    }
  });

  test('counts match the database, per person and for unassigned; Everyone sums them', () async {
    await doc('labReport');
    await doc('labReport');
    await doc('scan');
    await doc('doctorVisit');
    await doc('labReport', person: 2);
    await doc('vaccination', person: null);
    await doc('other', person: null);

    Future<Map<RecordCategory, int>> fromDb(PersonFilter f) async {
      final counts = {for (final c in RecordCategory.values) c: 0};
      final rows = await (db.select(db.documents)
            ..where((d) => f.isUnassigned ? d.personId.isNull() : d.personId.equals(f.personId!)))
          .get();
      for (final r in rows) {
        final meds = await (db.select(db.medicines)..where((m) => m.documentId.equals(r.id))).get();
        final c = RecordCategory.forType(DocumentType.fromName(r.documentType), hasMedicines: meds.isNotEmpty);
        counts[c] = counts[c]! + 1;
      }
      return counts;
    }

    for (final f in [p1, p2, PersonFilter.unassigned]) {
      expect(await browser.categoryCounts(f), await fromDb(f), reason: '$f');
    }
    final one = await browser.categoryCounts(p1);
    expect(one[RecordCategory.labReports], 2);
    expect(one[RecordCategory.imaging], 1);
    expect(one[RecordCategory.consultations], 1);
    final unassigned = await browser.categoryCounts(PersonFilter.unassigned);
    expect(unassigned[RecordCategory.vaccinations], 1);
    expect(unassigned[RecordCategory.otherDocuments], 1, reason: 'no person is not the same as no category');

    final everyone = await browser.everyoneSummary();
    expect(everyone.map((s) => (s.personId, s.total)), [(1, 4), (2, 1), (null, 2)]);
  });

  test('assigning a record moves its count to the person; the category stays', () async {
    final id = await doc('scan', person: null);
    expect((await browser.categoryCounts(PersonFilter.unassigned))[RecordCategory.imaging], 1);
    await (db.update(db.documents)..where((d) => d.id.equals(id))).write(const DocumentsCompanion(personId: Value(2)));
    expect((await browser.categoryCounts(PersonFilter.unassigned))[RecordCategory.imaging], 0);
    expect((await browser.categoryCounts(p2))[RecordCategory.imaging], 1);
    expect((await browser.categoryCounts(p1))[RecordCategory.imaging], 0);
  });

  test('order is by event date, newest first, undated last; never by upload date', () async {
    final old = await doc('labReport', date: DateTime(2024, 1, 5), created: DateTime(2026, 10, 20));
    final recent = await doc('labReport', date: DateTime(2026, 3, 1), created: DateTime(2026, 3, 2));
    final reported = await doc('labReport', report: DateTime(2025, 6, 1), created: DateTime(2026, 10, 25));
    final undated = await doc('labReport', created: DateTime(2026, 10, 26));
    final entries = await browser.entries(p1, category: RecordCategory.labReports);
    expect(entries.map((e) => e.id), [recent, reported, old, undated]);
    final last = entries.last;
    expect(last.relevantDate.isUnknown, isTrue, reason: 'the upload date is not a medical date');
    expect(last.addedAt, DateTime(2026, 10, 26), reason: 'kept only to show "Uploaded on" as a labelled fallback');
  });

  test('unclear text is not guessed: type Other, to be confirmed in review, filed under Other documents', () {
    const vague = 'Hello\nSome notes about the weekend.';
    final c = const DocumentClassifier().classify(vague);
    expect(c.type, DocumentType.other);
    expect(c.confident, isFalse);
    final record = const RuleBasedMedicalExtractor().extractRecord(vague, c);
    expect(record.type.value, DocumentType.other);
    expect(record.type.status, ExtractionStatus.uncertain, reason: 'the review screen asks the user to confirm');
    expect(RecordCategory.forType(record.type.value!, hasMedicines: false), RecordCategory.otherDocuments);
  });
}
