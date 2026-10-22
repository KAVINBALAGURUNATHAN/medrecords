import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';

/// A SYNTHETIC cardiology discharge summary laid out like a real one read
/// on a device (letterhead with trust/address/phone, a doctor list, a
/// patient / admission table, numbered diagnoses that wrap, a procedure
/// sentence, examination lines with vitals, dated ECG / ECHO), in the line
/// orders OCR produces. All names, numbers and places are fictional.
String fixture(String name) => File('test/fixtures/synthetic_text/$name.txt').readAsStringSync();

ExtractedRecord run(String text) =>
    const RuleBasedMedicalExtractor().extractRecord(text, const DocumentClassifier().classify(text));

List<DischargeItem> items(ExtractedRecord r, DischargeItemKind kind) => [for (final i in r.discharge.of(kind)) i.value];

/// A small discharge summary with [body] under a heading.
String summary(String body) => 'SYNTHETIC TEST DATA\nTestville Hospital\nDISCHARGE SUMMARY\n$body\n';

void main() {
  const variants = {
    'cells on one line (wide gaps)': '2024-06-20_discharge_cardiology_table_a_cells_one_line',
    'one cell per line': '2024-06-20_discharge_cardiology_table_b_cell_per_line',
    'label and value on separate lines': '2024-06-20_discharge_cardiology_table_c_label_value_split',
    'letterhead merged with address / phone, single spaces': '2024-06-20_discharge_cardiology_table_d_merged_letterhead',
  };
  final june20 = DateTime(2024, 6, 20);

  for (final MapEntry(key: layout, value: file) in variants.entries) {
    group('table layout: $layout', () {
      final r = run(fixture(file));
      final d = r.discharge;

      test('type, title and hospital from the letterhead (not the doctor list)', () {
        expect(r.type.value, DocumentType.dischargeSummary);
        expect(r.title.value, anyOf('DISCHARGE SUMMARY', 'DEPARTMENT OF CARDIOLOGY DISCHARGE SUMMARY'));
        expect(r.hospital.value, 'Testvale Super Speciality Hospital');
        expect(r.department.value, 'CARDIOLOGY');
      });

      test('patient only from the NAME: cell, never a "Patient presented ..." sentence', () {
        expect(r.patientName.value, 'MRS. SYNTHIA TESTAMMAL');
        expect((r.patientAge.value, r.patientSex.value), ('70Y', 'F'));
        expect(d.ward.value, 'CATH ICU');
        expect(r.doctor.value, contains('FICTIVE KANNAN'));
      });

      test('DOA / DOD split from a shared line; DOD is the document date', () {
        expect(d.admissionDate.value, june20);
        expect(d.dischargeDate.value, june20);
        expect(r.date.value, june20);
        expect(r.date.isUncertain, isFalse);
        expect(r.dateKind, DocumentDateKind.discharge);
      });

      test('three diagnoses; the wrapped line stays with item 1', () {
        final dx = items(r, DischargeItemKind.diagnosis).map((i) => i.text).toList();
        expect(dx, hasLength(3));
        expect(dx[0], startsWith('CAG - Minimal Coronary Artery Disease, Slow flow in LAD & RCA'));
        expect(dx[0], endsWith('Normal LV Systolic Function (EF-60%)/ LBBB'));
        expect(dx.sublist(1), ["Parkinson's Disease", 'Hypothyroidism - S/P Thyroidectomy']);
      });

      test('one procedure: Coronary Angiogram, its date and findings (table CAG merged)', () {
        final p = items(r, DischargeItemKind.procedure);
        expect(p, hasLength(1));
        expect(p.single.text, 'Coronary Angiogram');
        expect(p.single.date, june20);
        expect(p.single.detail, 'Minimal Coronary Artery Disease, Slow flow in LAD & RCA');
      });

      test('ECG and ECHO with their bracketed dates; wrapped ECHO findings joined', () {
        final ecg = r.discharge.of(DischargeItemKind.ecg).single;
        expect((ecg.value.date, ecg.value.detail, ecg.isUncertain), (june20, 'NSR @ 63bpm, LBBB', false));
        final echo = items(r, DischargeItemKind.echo).single;
        expect(echo.date, june20);
        expect(echo.detail, startsWith('No RWMA, Normal LV Systolic Function (EF-60%)'));
        expect(echo.detail, contains('Sclerotic Aortic Valve'));
        expect(echo.detail, endsWith('No Clot/PE'));
      });

      test('history kept whole; complaints not mined from prose; vitals from the examination', () {
        expect(d.briefHistory.value, contains('Patient presented to outside hospital'));
        expect(d.briefHistory.value, contains('Referred here'));
        expect(d.presentingComplaints.isMissing, isTrue);
        expect(d.vitals.value, 'HR 63 bpm, BP 130/90 mmHg');
        expect(d.examination.value, 'Patient is conscious, oriented and afebrile.\nCVS- S1 S2+\nRS- B/L AE +');
      });

      test('the hospital number is never read', () {
        final all = [
          r.title.value, r.hospital.value, r.patientName.value, r.patientAge.value, r.notes.value,
          r.department.value, d.ward.value, for (final i in d.items) '${i.value.text} ${i.value.detail}',
        ].join(' ');
        expect(all, isNot(contains('0900123456')));
      });
    });
  }

  group('labels and wording', () {
    test('a sentence starting with "Patient" is not a name label', () {
      for (final body in [
        'Patient presented with chest pain for 15 days.',
        'Patient is conscious and oriented',
        'Patient was admitted for evaluation',
      ]) {
        expect(run(summary(body)).patientName.isMissing, isTrue, reason: body);
      }
      expect(run(summary('Name of Patient: Synthetic Kumar')).patientName.value, 'Synthetic Kumar');
      expect(run(summary('Patient Name - Synthetic Devi')).patientName.value, 'Synthetic Devi');
    });

    test('age / sex forms, alone and among other cells', () {
      for (final (line, age, sex) in [
        ('Age/Sex: 70 Y / F', '70 Y', 'F'),
        ('AGE/SEX:70Yrs/Female', '70Yrs', 'Female'),
        ('NAME: MR. SYNTH KUMAR AGE/SEX:58Y/M HOSP NO: 0900000000', '58Y', 'M'),
      ]) {
        final r = run(summary(line));
        expect((r.patientAge.value, r.patientSex.value), (age, sex), reason: line);
      }
    });

    test('procedure sentences: performed on / showed', () {
      final p = items(run(summary('Procedure Done: PTCA to LAD performed on 21.06.2024 which showed good flow')),
              DischargeItemKind.procedure)
          .single;
      expect((p.text, p.date, p.detail), ('PTCA to LAD', DateTime(2024, 6, 21), 'good flow'));
    });

    test('a list number OCR read without its dot is stripped', () {
      final dx = items(run(summary('Diagnosis:\n1 Coronary artery disease\n2 Hypertension')), DischargeItemKind.diagnosis);
      expect(dx.map((i) => i.text), ['Coronary artery disease', 'Hypertension']);
    });

    test('ECG / ECHO written "ECG -" and "ECHO showed" inside investigations', () {
      final r = run(summary('Investigations:\nECG - Sinus rhythm\nECHO showed EF 55%, no RWMA'));
      expect(items(r, DischargeItemKind.ecg).single.detail, 'Sinus rhythm');
      expect(items(r, DischargeItemKind.echo).single.detail, 'EF 55%, no RWMA');
      final prose = run(summary('Brief History: Chest pain. ECG showed LBBB.'));
      expect(prose.discharge.of(DischargeItemKind.ecg), isEmpty, reason: 'history prose is not an ECG item');
    });

    test('vitals with units from the examination; a printed Vitals label wins', () {
      final r = run(summary('On Examination:\nPR 88/min, BP 120/80 mmHg\nRR 18/min SpO2 97% Temp 98.6 F\nP/A soft'));
      expect(r.discharge.vitals.value, 'Pulse 88 /min, BP 120/80 mmHg, RR 18 /min, SpO2 97%, Temp 98.6 F');
      expect(r.discharge.examination.value, 'P/A soft');
      final labelled = run(summary('On Examination: Afebrile, HR 70 bpm\nVitals: BP 110/70 mmHg'));
      expect(labelled.discharge.vitals.value, 'BP 110/70 mmHg');
      expect(labelled.discharge.examination.value, 'Afebrile, HR 70 bpm');
    });

    test('presenting complaints only from their own label', () {
      expect(run(summary('C/O: Chest pain for 2 days')).discharge.presentingComplaints.value, 'Chest pain for 2 days');
      expect(run(summary('Brief History: Came with complaints of chest pain.')).discharge.presentingComplaints.isMissing,
          isTrue);
    });

    test('title without OCR noise from a merged phone number', () {
      expect(run('Testville Hospital\nlal nA700 0011 DISCHARGE SUMMARY\nDOD: 05.02.2026\nDiagnosis: Fever').title.value,
          'DISCHARGE SUMMARY');
    });
  });
}
