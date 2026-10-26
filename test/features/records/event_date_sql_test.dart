import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/records/data/drift_records_browser.dart';
import 'package:medrecords/features/records/domain/record_category.dart';

/// The SQL event date ([DriftRecordsBrowser.eventDateSql]) is the date
/// [relevantDateFor] files a record under, for every document type, every
/// date kind (and none) and every mix of stored dates. Synthetic only.
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('eventDateSql equals relevantDateFor(...).date for all types x kinds x dates', () async {
    final printed = DateTime(2026, 3, 5);
    final report = DateTime(2026, 3, 9);
    final followUp = DateTime(2026, 4, 1);
    final cases = <(int, DocumentType, DocumentDateKind?, DateTime?, DateTime?, DateTime?, bool)>[];
    var id = 0;
    for (final type in DocumentType.values) {
      for (final kind in <DocumentDateKind?>[null, ...DocumentDateKind.values]) {
        for (var mask = 0; mask < 8; mask++) {
          for (final withMedicine in [false, true]) {
            if (withMedicine && type != DocumentType.doctorVisit) continue;
            cases.add((
              ++id,
              type,
              kind,
              mask & 1 != 0 ? printed : null,
              mask & 2 != 0 ? report : null,
              mask & 4 != 0 ? followUp : null,
              withMedicine,
            ));
          }
        }
      }
    }
    await db.batch((b) {
      for (final (id, type, kind, doc, rep, follow, _) in cases) {
        b.insert(
          db.documents,
          DocumentsCompanion.insert(
            id: Value(id),
            documentType: type.name,
            title: 'Synthetic $id',
            filePath: 'f$id.pdf',
            fileKind: 'pdf',
            documentDate: Value(doc),
            documentDateKind: Value(kind?.dbValue),
            reportDate: Value(rep),
            followUpDate: Value(follow),
          ),
        );
      }
      for (final (id, _, _, _, _, _, med) in cases) {
        if (med) b.insert(db.medicines, MedicinesCompanion.insert(documentId: id, position: 0, name: 'Synthetic med'));
      }
    });
    final rows = await db.customSelect('SELECT d.id, ${DriftRecordsBrowser.eventDateSql} AS e FROM documents d').get();
    final sql = {for (final r in rows) r.read<int>('id'): r.readNullable<DateTime>('e')};
    expect(sql.length, cases.length);
    for (final (id, type, kind, doc, rep, follow, med) in cases) {
      final expected = relevantDateFor(
        RecordCategory.forType(type, hasMedicines: med),
        type: type,
        documentDate: doc,
        documentDateKind: kind,
        reportDate: rep,
        followUpDate: follow,
      ).date;
      expect(sql[id], expected, reason: '$type kind=$kind doc=$doc report=$rep followUp=$follow meds=$med');
    }
  });

  test('an unknown stored type is filed by its printed date only', () async {
    await db
        .into(db.documents)
        .insert(
          DocumentsCompanion.insert(
            documentType: 'retiredType',
            title: 'Synthetic',
            filePath: 'x.pdf',
            fileKind: 'pdf',
            reportDate: Value(DateTime(2026, 1, 2)),
            followUpDate: Value(DateTime(2026, 1, 3)),
          ),
        );
    final row = await db.customSelect('SELECT ${DriftRecordsBrowser.eventDateSql} AS e FROM documents d').getSingle();
    expect(row.readNullable<DateTime>('e'), isNull);
  });

  test('discharge summaries: the discharge date wins (SQL = Dart) for every kind x printed date', () async {
    final printed = DateTime(2026, 3, 5);
    final discharge = DateTime(2026, 3, 12);
    final admission = DateTime(2026, 3, 2);
    final cases = <(int, DocumentDateKind?, DateTime?, DateTime?)>[];
    var id = 0;
    for (final kind in <DocumentDateKind?>[null, ...DocumentDateKind.values]) {
      for (final doc in [null, printed]) {
        for (final dis in [null, discharge]) {
          cases.add((++id, kind, doc, dis));
        }
      }
    }
    await db.batch((b) {
      for (final (id, kind, doc, dis) in cases) {
        b.insert(
          db.documents,
          DocumentsCompanion.insert(
            id: Value(id),
            documentType: DocumentType.dischargeSummary.name,
            title: 'Synthetic $id',
            filePath: 'f$id.pdf',
            fileKind: 'pdf',
            documentDate: Value(doc),
            documentDateKind: Value(kind?.dbValue),
          ),
        );
        // The admission date files the record only without a discharge or
        // printed date.
        b.insert(
          db.dischargeDetails,
          DischargeDetailsCompanion.insert(documentId: Value(id), admissionDate: Value(admission), dischargeDate: Value(dis)),
        );
      }
    });
    final rows = await db.customSelect('SELECT d.id, ${DriftRecordsBrowser.eventDateSql} AS e FROM documents d').get();
    final sql = {for (final r in rows) r.read<int>('id'): r.readNullable<DateTime>('e')};
    for (final (id, kind, doc, dis) in cases) {
      final expected = relevantDateFor(
        RecordCategory.forType(DocumentType.dischargeSummary, hasMedicines: false),
        type: DocumentType.dischargeSummary,
        documentDate: doc,
        documentDateKind: kind,
        dischargeDate: dis,
        admissionDate: admission,
      );
      expect(sql[id], expected.date, reason: 'kind=$kind doc=$doc discharge=$dis');
      expect(expected.date, dis ?? doc ?? admission);
      if (dis != null) expect(expected.kind, DateKind.dischargeDate);
    }
  });
}
