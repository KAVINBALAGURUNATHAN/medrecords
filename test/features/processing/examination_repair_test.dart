import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/processing/application/examination_repair_job.dart';
import 'package:medrecords/features/processing/domain/examination_repair.dart';

/// Discharge summaries saved while the reader still moved "HR" / "BP" out
/// of "On examination" get the examination back as printed. SYNTHETIC
/// text only (replica of the cardiology summary layout).
String fixture(String name) => File('test/fixtures/synthetic_text/$name.txt').readAsStringSync();

void main() {
  // "0/E" as OCR read it (this replica prints no RS line), and a clean "O/E".
  final ocrText = fixture('2024-06-20_discharge_cardiology_table_e_ocr_split_dates')
      .replaceFirst('CVS- S1 S2+\n', 'CVS- S1 S2+\nRS- B/L AE +\n');
  final cleanText = fixture('2024-06-20_discharge_cardiology_table_a_cells_one_line');

  // What the old rule saved for these documents.
  const oldVitals = 'HR 63 bpm, BP 130/90 mmHg';
  const oldExam = 'Patient is conscious, oriented and afebrile.\nCVS- S1 S2+\nRS- B/L AE +';

  group('ExaminationRepair.examinationAsPrinted', () {
    test('an old-style record gets the printed block back, in printed order, with its labels', () {
      for (final (text, bp) in [(ocrText, 'BP - 130/90 mmHg'), (cleanText, 'BP – 130/90 mmHg')]) {
        final printed = ExaminationRepair.examinationAsPrinted(extractedText: text, examination: oldExam, vitals: oldVitals);
        expect(printed, 'O/E: Patient is conscious, oriented and afebrile.\nS/E: HR- 63bpm\n$bp\nCVS- S1 S2+\nRS- B/L AE +');
      }
    });

    test('spacing inside a line may differ; the words may not', () {
      expect(
        ExaminationRepair.examinationAsPrinted(
            extractedText: ocrText, examination: 'Patient is conscious,  oriented and afebrile.\nCVS-  S1 S2+\nRS- B/L AE +', vitals: oldVitals),
        isNotNull,
      );
      expect(
        ExaminationRepair.examinationAsPrinted(
            extractedText: ocrText, examination: 'Patient is conscious, oriented.\nCVS- S1 S2+\nRS- B/L AE +', vitals: oldVitals),
        isNull,
      );
    });

    test('anything the user may have changed, or not made by the old rule, is left alone', () {
      String? repair({String? text, String? exam = oldExam, String? vitals = oldVitals}) =>
          ExaminationRepair.examinationAsPrinted(extractedText: text ?? ocrText, examination: exam, vitals: vitals);
      expect(repair(vitals: null), isNull, reason: 'no vitals');
      expect(repair(vitals: ''), isNull, reason: 'blank vitals');
      expect(repair(vitals: 'HR 63 bpm'), isNull, reason: 'vitals edited');
      expect(repair(vitals: 'HR 64 bpm, BP 130/90 mmHg'), isNull, reason: 'vitals edited');
      expect(repair(vitals: 'Pulse 63 bpm, BP 130/90 mmHg'), isNull, reason: 'vitals edited');
      expect(repair(exam: '$oldExam\nP/A soft'), isNull, reason: 'examination edited');
      expect(repair(exam: null), isNull, reason: 'examination removed');
      expect(repair(text: ''), isNull, reason: 'no stored text');
      expect(repair(text: '$ocrText\nVITALS: HR 63 bpm\n'), isNull,
          reason: 'a printed Vitals heading');
      expect(repair(text: ocrText.replaceFirst('HR- 63bpm', 'HR- 72bpm')), isNull, reason: 'text does not give these vitals');
    });

    test('the old rule, as it was', () {
      final split = ExaminationRepair.legacyVitalsSplit(
          ExaminationRepair.legacyExamination('O/E: Afebrile\nS/E: HR- 63bpm\nBP - 130/90 mmHg,\nCVS- S1 S2+'));
      expect(split, (vitals: 'HR 63 bpm, BP 130/90 mmHg', rest: 'Afebrile\nCVS- S1 S2+'));
      expect(ExaminationRepair.legacyVitalsSplit('CVS- S1 S2+'), isNull);
    });
  });

  group('repairDischargeExaminations (startup)', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    var n = 0;
    Future<int> record({required String text, String? exam = oldExam, String? vitals = oldVitals, String? type}) async {
      final id = await db.into(db.documents).insert(DocumentsCompanion.insert(
            documentType: type ?? DocumentType.dischargeSummary.name,
            title: 'Synthetic discharge summary',
            filePath: 'synthetic_${n++}.pdf',
            fileKind: 'pdf',
            extractedText: Value(text),
          ));
      await db.into(db.dischargeDetails).insert(DischargeDetailsCompanion.insert(
            documentId: Value(id),
            examination: Value(exam),
            vitals: Value(vitals),
          ));
      return id;
    }

    Future<DischargeDetailsRow> details(int id) =>
        (db.select(db.dischargeDetails)..where((t) => t.documentId.equals(id))).getSingle();

    Future<List<FieldReviewRow>> reviews(int id) =>
        (db.select(db.fieldReviews)..where((t) => t.documentId.equals(id))..orderBy([(t) => OrderingTerm.asc(t.fieldKey)]))
            .get();

    test('old-style record repaired with a review entry; user-edited and other records untouched; idempotent',
        () async {
      final old = await record(text: ocrText);
      final edited = await record(text: ocrText, vitals: 'HR 63 bpm, BP 130/90 mmHg, SpO2 98%');
      final editedExam = await record(text: ocrText, exam: 'Patient is conscious.\nCVS- S1 S2+\nRS- B/L AE +');
      final printedVitals = await record(text: '$ocrText\nVital signs: HR 63 bpm\n');
      final notDischarge = await record(text: ocrText, type: DocumentType.doctorVisit.name);
      final reviewed = await record(text: ocrText);
      await db.into(db.fieldReviews).insert(FieldReviewsCompanion.insert(
            documentId: reviewed,
            fieldKey: FieldKeys.doc('vitals'),
            status: FieldReviewStatus.userVerified.dbValue,
            createdAt: DateTime(2026, 11, 2),
          ));

      expect(await repairDischargeExaminations(db), 1);

      final fixed = await details(old);
      expect(fixed.vitals, isNull);
      expect(fixed.examination,
          'O/E: Patient is conscious, oriented and afebrile.\nS/E: HR- 63bpm\nBP - 130/90 mmHg\nCVS- S1 S2+\nRS- B/L AE +');
      final trail = await reviews(old);
      expect([for (final r in trail) (r.fieldKey, r.status, r.method, r.originalValue, r.finalValue)], [
        ('doc.examination', 'auto_corrected', 'repair:examination_as_printed', oldExam, fixed.examination),
        ('doc.vitals', 'auto_corrected', 'repair:examination_as_printed', oldVitals, null),
      ]);

      for (final id in [edited, editedExam, printedVitals, notDischarge, reviewed]) {
        final d = await details(id);
        expect(d.vitals, isNotNull, reason: '$id untouched');
      }
      expect((await details(edited)).vitals, 'HR 63 bpm, BP 130/90 mmHg, SpO2 98%');
      expect((await details(editedExam)).examination, 'Patient is conscious.\nCVS- S1 S2+\nRS- B/L AE +');
      expect(await reviews(edited), isEmpty);

      // Again: nothing more is changed or recorded.
      expect(await repairDischargeExaminations(db), 0);
      expect((await details(old)).examination, fixed.examination);
      expect(await reviews(old), hasLength(2));
    });
  });
}
