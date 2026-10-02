import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';

/// Synthetic text only (fictional patients, doctors and clinics). Covers
/// OCR look-alike letters/digits, medicine instructions, lab layouts and
/// date formats as written in Indian clinic and lab documents.
ExtractedRecord run(String text, {ExtractionContext context = const ExtractionContext()}) {
  final c = const DocumentClassifier().classify(text);
  return const RuleBasedMedicalExtractor().extractRecord(text, c, context: context);
}

const ocr = ExtractionContext(fromOcr: true, ocrQuality: 0.9);
const lookalike = 'Letters and digits look mixed up';

String rows(ExtractedRecord r) => r.labResults
    .map((i) => '${i.value.testName}=${i.value.value} ${i.value.unit} [${i.value.referenceRange}]')
    .join('; ');

void main() {
  group('OCR look-alike letters and digits', () {
    test('medicine line: strength, frequency and duration read as written and UNCERTAIN', () {
      final r = run('Testville Clinic\nRx\nTab Testformin 5O0 mg 1-O-1 after food x 3Od', context: ocr);
      final m = r.medicines.single;
      expect(m.value.name, 'Tab Testformin 5O0 mg');
      expect(m.value.dosage, '5O0 mg');
      expect(m.value.frequency, '1-O-1');
      expect(m.value.duration, 'x 3Od');
      expect(m.value.instructions, 'after food');
      expect(m.uncertainReason, startsWith(lookalike));
    });

    test('a number with a look-alike letter is UNCERTAIN in typed text too', () {
      final r = run('Rx\nTab Testcal 5OO OD x 1O days');
      expect(r.medicines.single.value.dosage, '5OO');
      expect(r.medicines.single.value.duration, 'x 1O days');
      expect(r.medicines.single.isUncertain, isTrue);
    });

    test('a garbled date that still parses is UNCERTAIN, never FOUND', () {
      final r = run('Testville Clinic\nPt : Test Person\nDt: l5/09/2O26\nRx\nTab Testpan 40 OD', context: ocr);
      expect(r.date.value, DateTime(2026, 9, 15));
      expect(r.date.status, ExtractionStatus.uncertain);
      expect(r.date.reason, startsWith(lookalike));
    });

    test('a garbled date that does not parse offers nothing', () {
      final r = run('Testville Clinic\nDate: 3l/O9/2O26\nRx\nTab Testpan 40 OD', context: ocr);
      expect(r.date.isMissing, isTrue);
    });

    test('lab rows: a digit inside an OCR test name, a letter inside a range', () {
      final r = run('Test Name Result Units Bio. Ref. Interval\nHaemog1obin 13.2 g/dL 13.0 - 17.0\n'
          'Serum Creatinine 0.9 mg/dL 0.7 - l.3\nPlatelet Count 2.5 lakhs/cumm 1.5 - 4.5', context: ocr);
      expect(rows(r), 'Haemog1obin=13.2 g/dL [13.0 - 17.0]; Serum Creatinine=0.9 mg/dL [0.7 - l.3]; '
          'Platelet Count=2.5 lakhs/cumm [1.5 - 4.5]');
      expect(r.labResults.map((i) => i.isUncertain), [true, true, false]);
    });

    test('names: digits or an l for I inside capitals', () {
      final r = run('Testville CLINlC\nPatient Name: Test Pers0n\nDate: 15/09/2026\nRx\nTab Testpan 40 OD',
          context: ocr);
      expect(r.hospital.value, 'Testville CLINlC');
      expect(r.hospital.isUncertain, isTrue);
      expect(r.patientName.value, 'Test Pers0n');
      expect(r.patientName.isUncertain, isTrue);
      expect(r.date.isFound, isTrue);
    });

    test('no false alarms on real medical tokens, units and IDs', () {
      final r = run(
          'Testville Diagnostics\nPatient Name: Test Person\nUHID: SB1O023\nCollected: 15/09/2026\n'
          'Test Result Unit Reference Range\n'
          'HbA1c 6.2 % 4.0 - 5.6\nVitamin B12 450 pg/mL 200 - 900\nVitamin D3 32 ng/mL 30 - 100\n'
          'Free T4 1.2 ng/dL 0.8 - 1.8\nCA-125 18 U/mL < 35\neGFR 92 mL/min/1.73m² > 90\n'
          'Total WBC 7.2 10^3/uL 4.0 - 11.0\nPlatelets 250 x10³/µL 150 - 450\n'
          'Bicarbonate (CO2) 24 mmol/L 22 - 29\nG6PD 12.1 U/g 6.4 - 18.7',
          context: ocr);
      expect(r.labResults, hasLength(10));
      expect(r.labResults.where((i) => i.isUncertain).map((i) => i.value.testName), isEmpty);
      expect(r.patientIdNumber.value, 'SB1O023');
      expect(r.patientIdNumber.isFound, isTrue, reason: 'IDs mix letters and digits legitimately');
      expect(r.date.isFound, isTrue);
    });

    test('no false alarms on clinical shorthand in OCR text', () {
      final r = run(
          'Testville Clinic\nDate: 15/09/2026\nDiagnosis: T2DM with HTN, G2P1L1\n'
          'Notes: S1 S2 heard. SpO2 98% on room air. ESR 20 mm/1st hr. Bed No 12B.\n'
          'Rx\nTab Testdolo 650 1-0-1 x 5 days\nInj Testvit B12 1000 mcg IM weekly',
          context: ocr);
      expect(r.diagnosis.isFound, isTrue);
      expect(r.notes.isFound, isTrue);
      expect(r.date.isFound, isTrue);
      expect(r.medicines.where((m) => m.isUncertain), isEmpty);
    });

    test('no false alarms on medicine names and strengths with digits', () {
      final r = run('Rx\nCap Omega-3 1000 mg OD after food\nTab Testvit B12 1500 mcg OD\n'
          'Tab Testcal-D3 500 mg 1-0-1\nSyp Testzinc 5 ml BD x 10 days', context: ocr);
      expect(r.medicines, hasLength(4));
      expect(r.medicines.where((m) => m.isUncertain), isEmpty);
    });
  });

  group('medicine instructions', () {
    test('abbreviations and phrases, copied as written', () {
      final r = run('Rx\nTab Testformin 500 1-0-1 A/F x 5 days\nTab Testpan 40 OD B/F\nTab Testglim 1 mg AC\n'
          'Tab Testcal 500 1-0-0 with milk\nCap Testvit 1 OD after breakfast\nOint Testderm apply locally BD\n'
          'Testdine 10 ml gargle TDS\nTab Testthyro 50 mcg OD empty stomach\nTab Testzole 20 mg OD 30 min before food');
      final meds = r.medicines.map((i) => i.value).toList();
      expect(meds.map((m) => m.instructions), [
        'A/F', 'B/F', 'AC', 'with milk', 'after breakfast', 'apply locally', 'gargle', 'empty stomach',
        '30 min before food',
      ]);
      expect(meds.map((m) => m.frequency), ['1-0-1', 'OD', null, '1-0-0', 'OD', 'BD', 'TDS', 'OD', 'OD']);
      expect(meds[0].duration, 'x 5 days');
      expect(meds[5].name, 'Oint Testderm');
      expect(r.medicines.where((m) => m.isUncertain), isEmpty);
    });

    test('an instruction before the frequency ends the name', () {
      final m = run('Rx\nTab Testamol 650 after food 1-0-1 x 3 days').medicines.single.value;
      expect(m.name, 'Tab Testamol 650');
      expect(m.instructions, 'after food');
      expect(m.frequency, '1-0-1');
    });

    test('Tamil gloss in brackets after the English instruction is kept', () {
      final m = run('Rx\nTab Testamol 650 1-0-1 after food (உணவுக்குப் பின்) x 3 days').medicines.single.value;
      expect(m.instructions, 'after food (உணவுக்குப் பின்)');
      expect(m.duration, 'x 3 days');
    });

    test('instructions in their own table column', () {
      final r = run('Medicine | Dose | Frequency | Duration | Instructions\n'
          'Tab Testamol 500 mg | 1 tab | TDS | 5 days | Morning, after food\n'
          'Tab Testcet 10 mg | 1 tab | HS | 5 days | -\n'
          'Tab Testpan 40 mg | 1 tab | OD | 10 days | B/F');
      final meds = r.medicines.map((i) => i.value).toList();
      expect(meds.map((m) => m.name), ['Tab Testamol 500 mg', 'Tab Testcet 10 mg', 'Tab Testpan 40 mg']);
      expect(meds.map((m) => m.instructions), ['Morning, after food', null, 'B/F']);
      expect(meds.map((m) => m.frequency), ['TDS', 'HS', 'OD']);
      expect(meds.map((m) => m.duration), ['5 days', '5 days', '10 days']);
    });

    test('frequency, duration, review and avoid lines are not instructions', () {
      final r = run('Rx\nTab Testpan 40 OD x 5D\nTab Testcet 10 mg HS x 5 days\nTab Testflam AC\n'
          'Review after 5 days\nAvoid oily food');
      final meds = r.medicines.map((i) => i.value).toList();
      expect(meds.map((m) => m.name), ['Tab Testpan 40', 'Tab Testcet 10 mg', 'Tab Testflam AC']);
      expect(meds.map((m) => m.instructions), [null, null, null]);
      expect(meds[0].duration, 'x 5D');
      expect(meds[1].frequency, 'HS');
    });

    test('an OCR-misread instruction is kept as read and UNCERTAIN', () {
      final r = run('Rx\nTab Testpan 40 OD bef ore food x 5d\nTab Testamol 650 1-0-1 aftr food', context: ocr);
      expect(r.medicines.map((m) => m.value.instructions), ['bef ore food', 'aftr food']);
      expect(r.medicines.every((m) => m.isUncertain), isTrue);
    });
  });

  group('lab layouts', () {
    test('urine routine: written results, counts, unitless tests', () {
      final r = run('Testville Diagnostics\nURINE ROUTINE EXAMINATION\nTest Result Unit Reference Range\n'
          'Colour Pale Yellow Pale Yellow\nAppearance Clear Clear\nSpecific Gravity 1.015 1.005 - 1.030\n'
          'pH 6.0 4.6 - 8.0\nAlbumin Nil Nil\nSugar Nil\nKetone Bodies Absent Absent\n'
          'Pus Cells 2-3 /hpf 0 - 5\nRBCs 8 - 10 /hpf 0 - 2\nEpithelial Cells Occasional\nCasts Absent');
      expect(
          rows(r),
          'Colour=Pale Yellow null [Pale Yellow]; Appearance=Clear null [Clear]; '
          'Specific Gravity=1.015 null [1.005 - 1.030]; pH=6.0 null [4.6 - 8.0]; Albumin=Nil null [Nil]; '
          'Sugar=Nil null [null]; Ketone Bodies=Absent null [Absent]; Pus Cells=2-3 /hpf [0 - 5]; '
          'RBCs=8 - 10 /hpf [0 - 2]; Epithelial Cells=Occasional null [null]; Casts=Absent null [null]');
    });

    test('tests with no unit and no range: ratio, pH, specific gravity, INR', () {
      final r = run('Test Result\nA/G Ratio 1.4\nUrine pH 6.5\nSpecific Gravity 1.020\nINR 1.1');
      expect(r.labResults.map((i) => '${i.value.testName}=${i.value.value}'),
          ['A/G Ratio=1.4', 'Urine pH=6.5', 'Specific Gravity=1.020', 'INR=1.1']);
    });

    test('serology results', () {
      final r = run('HBsAg Non Reactive\nDengue NS1 Antigen Positive\nHIV I & II Antibody Non-Reactive Non-Reactive');
      expect(r.labResults.map((i) => '${i.value.testName}=${i.value.value}'),
          ['HBsAg=Non Reactive', 'Dengue NS1 Antigen=Positive', 'HIV I & II Antibody=Non-Reactive']);
    });

    test('unit after the reference range', () {
      final r = run('Investigation Result Reference Unit\nHaemoglobin 13.2 13.0 - 17.0 g/dL\nTSH 6.8 0.4 - 4.2 µIU/mL');
      expect(rows(r), 'Haemoglobin=13.2 g/dL [13.0 - 17.0]; TSH=6.8 µIU/mL [0.4 - 4.2]');
    });

    test('"Result: value" written under the test name', () {
      final r = run('Testville Diagnostics\nTest Name : Haemoglobin\nResult : 11.2 g/dL\n'
          'Reference Range : 12.0 - 15.0\n\nSERUM TSH\nResult: 6.8 µIU/mL\nNormal Range: 0.4 - 4.2\n\n'
          'Test: Widal\nResult: Negative');
      expect(rows(r), 'Haemoglobin=11.2 g/dL [12.0 - 15.0]; SERUM TSH=6.8 µIU/mL [0.4 - 4.2]; '
          'Widal=Negative null [null]');
    });

    test('vitals, header lines, medicines and exam findings are not lab rows', () {
      final r = run('Name: Test Person Age: 34 Yrs\nBP 130/80 mmHg\nPulse 78 /min\nSpO2 98%\nHeart Rate 78 bpm\n'
          'Temp 98.6 F\nWeight 60 kg\nPallor: Absent\nIcterus: Absent\nAllergies: Nil\n'
          'Metformin 500 mg BD x 5 days\nTestamol 650 mg 1-0-1 after food');
      expect(r.labResults, isEmpty);
    });

    test('an interpretation table is not results', () {
      final r = run('Test Result Unit Reference Range\nHbA1c 7.8 % 4.0 - 5.6\nInterpretation:\n'
          'Non-diabetic < 5.7 %\nPrediabetes 5.7 - 6.4 %\nDiabetes 6.5 % and above\n\n'
          'Total Cholesterol 210 mg/dL < 200\nDesirable < 200 mg/dL\nBorderline High 200 - 239 mg/dL');
      expect(r.labResults.map((i) => i.value.testName), ['HbA1c']);
    });

    test('an interpretation table with no heading is not results', () {
      final r = run('Test Result Unit Reference Range\nTotal Cholesterol 210 mg/dL < 200\n'
          'Desirable < 200 mg/dL\nBorderline High 200 - 239 mg/dL\nAdults 0.5 - 1.2 mg/dL');
      expect(r.labResults.map((i) => i.value.testName), ['Total Cholesterol']);
    });
  });

  group('dates as written', () {
    final formats = {
      '3rd Oct 2025': DateTime(2025, 10, 3),
      'Oct 3, 2025': DateTime(2025, 10, 3),
      '03 October, 2025': DateTime(2025, 10, 3),
      '3rd of October 2025': DateTime(2025, 10, 3),
      '2026/08/27': DateTime(2026, 8, 27),
      '27.08.26': DateTime(2026, 8, 27),
      '27-08-2026 10:30 AM': DateTime(2026, 8, 27),
      'Sep 7, 2026': DateTime(2026, 9, 7),
      '14-Mar-26': DateTime(2026, 3, 14),
    };
    for (final e in formats.entries) {
      test(e.key, () {
        final r = run('Testville Clinic\nDate: ${e.key}\nRx\nTab Testpan 40 OD');
        expect(r.date.value, e.value);
        expect(r.date.isFound, isTrue);
      });
    }

    test('a time after a month is not a two-digit year', () {
      final r = run('Testville Clinic\nDate: 3 Oct 10:30 AM\nRx\nTab Testpan 40 OD');
      expect(r.date.isMissing, isTrue);
    });

    test('date of birth is never the document date', () {
      expect(run('Testville Clinic\nName: Test Person\nDOB: 12/03/1980\nDate: 15/09/2026\nRx\nTab Testpan 40 OD')
          .date.value, DateTime(2026, 9, 15));
      expect(run('Testville Clinic\nDate of Birth: 12 Mar 1980\nRx\nTab Testpan 40 OD').date.isMissing, isTrue);
      expect(run('Testville Clinic\nPatient: Test Person D.O.B: 01/02/1990\nRx\nTab Testpan 40 OD').date.isMissing,
          isTrue);
      expect(run('Testville Clinic\nTest Person DOB 13/02/1990\nVisited 15 Sep 2026\nRx\nTab Testpan 40 OD').date.value,
          DateTime(2026, 9, 15));
    });

    test('a numeric date that reads either way stays UNCERTAIN', () {
      final r = run('Testville Clinic\nDate: 05/06/2026\nRx\nTab Testpan 40 OD');
      expect(r.date.isUncertain, isTrue);
    });
  });

  test('a lab row is not read as a medicine', () {
    final r = run('Haemoglobin 13.2 g/dL 13.0 - 17.0');
    expect(r.medicines, isEmpty);
    expect(r.labResults.single.value, isA<LabResult>());
  });
}
