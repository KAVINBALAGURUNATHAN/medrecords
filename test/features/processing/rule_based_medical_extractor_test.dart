import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';


/// Fixtures are the real pdfrx text output of SYNTHETIC test PDFs
/// (fictional patient, doctors and hospitals). Never add real records here.
String fixture(String name) =>
    File('test/fixtures/synthetic_text/$name.txt').readAsStringSync();

ExtractedRecord run(String text, {ExtractionContext context = const ExtractionContext()}) {
  final c = const DocumentClassifier().classify(text);
  return const RuleBasedMedicalExtractor().extractRecord(text, c, context: context);
}

void main() {
  group('classification', () {
    final expected = {
      '2025-11-12_lab_report_hba1c': DocumentType.labReport,
      '2026-09-15_lab_report_cbc_lipid': DocumentType.labReport,
      '2026-09-15_prescription_dr_arjun_menon': DocumentType.prescription,
      '2026-08-02_chest_xray_report': DocumentType.scan,
      '2026-06-20_discharge_summary': DocumentType.dischargeSummary,
      '2026-06-20_hospital_bill': DocumentType.invoice,
      '2026-10-10_appointment_confirmation': DocumentType.appointment,
    };
    for (final e in expected.entries) {
      test(e.key, () {
        final c = const DocumentClassifier().classify(fixture(e.key));
        expect(c.type, e.value);
        expect(c.confident, isTrue);
      });
    }

    test('unclear text is not guessed', () {
      final c = const DocumentClassifier().classify('Hello\nSome notes about the weekend.');
      expect(c.type, DocumentType.other);
      expect(c.confident, isFalse);
    });
  });

  test('lab report: common fields and every test row', () {
    final r = run(fixture('2026-09-15_lab_report_cbc_lipid'));
    expect(r.title.value, 'Laboratory Report');
    expect(r.hospital.value, 'Greenfield Diagnostics Laboratory');
    expect(r.doctor.value, 'Dr. Arjun Menon');
    expect(r.patientName.value, 'Test Patient (Synthetic)');
    expect(r.date.value, DateTime(2026, 9, 15));
    expect(r.date.status, ExtractionStatus.found);
    expect(r.labResults.map((i) => i.value).map((t) => t.testName), [
      'Haemoglobin', 'Total WBC count', 'Neutrophils', 'Lymphocytes', 'Platelet count',
      'RBC count', 'MCV', 'Total cholesterol', 'Triglycerides', 'HDL cholesterol',
      'LDL cholesterol (calc.)', 'VLDL',
    ]);
    final hb = r.labResults.first.value;
    expect(hb.value, '13.1');
    expect(hb.flag, 'L');
    expect(hb.unit, 'g/dL');
    expect(hb.referenceRange, '13.5 - 17.5');
    expect(r.labResults[1].value.value, '7,800');
    expect(r.labResults[1].value.unit, 'cells/µL');
    expect(r.notes.value, startsWith('Mildly low haemoglobin'));
    expect(r.diagnosis.value, isNull, reason: 'an interpretation is not a diagnosis');
  });

  test('HbA1c report keeps complex reference ranges as written', () {
    final r = run(fixture('2025-11-12_lab_report_hba1c'));
    expect(r.date.value, DateTime(2025, 11, 12));
    expect(r.title.value, 'Laboratory Report - Diabetes Panel');
    final a1c = r.labResults.first.value;
    expect(a1c.testName, 'HbA1c');
    expect(a1c.value, '7.4');
    expect(a1c.unit, '%');
    expect(a1c.referenceRange, '< 5.7 normal; 5.7 - 6.4 prediabetes');
    expect(r.labResults, hasLength(5));
  });

  test('prescription: medicines, diagnosis as written, follow-up date', () {
    final r = run(fixture('2026-09-15_prescription_dr_arjun_menon'));
    expect(r.doctor.value, 'Dr. Arjun Menon');
    expect(r.hospital.value, 'Lakeview Family Clinic');
    expect(r.date.value, DateTime(2026, 9, 15));
    expect(r.followUpDate.value, DateTime(2026, 10, 10));
    expect(r.diagnosis.value, startsWith('Dyslipidaemia; Type 2 diabetes mellitus'));
    expect(r.medicines.map((i) => i.value).map((m) => m.name), [
      'Atorvastatin 10 mg tablet',
      'Metformin 500 mg tablet',
      'Ferrous ascorbate + folic acid',
      'Vitamin D3 60,000 IU capsule',
    ]);
    final atorva = r.medicines.first.value;
    // Strength as written in the name, then the amount per dose.
    expect(atorva.dosage, '10 mg, 1 tablet');
    expect(atorva.frequency, 'Once daily, at night');
    expect(atorva.duration, '90 days');
    expect(r.medicines[1].value.instructions, 'after meals');
    expect(r.medicines[3].value.frequency, 'Once weekly');
    expect(r.medicines[3].value.duration, '8 weeks');
    expect(r.notes.value, contains('Low-fat'));
  });

  test('imaging: type, body part, findings and impression', () {
    final r = run(fixture('2026-08-02_chest_xray_report'));
    expect(r.date.value, DateTime(2026, 8, 2));
    expect(r.hospital.value, 'Riverside Imaging Centre');
    expect(r.doctor.value, 'Dr. Arjun Menon');
    expect(r.imaging.value!.scanType, 'X-Ray');
    expect(r.imaging.value!.bodyPart, 'Chest');
    expect(r.imaging.value!.findings, startsWith('Both lung fields are clear.'));
    expect(r.imaging.value!.findings, endsWith('bony thorax is unremarkable.'));
    expect(r.imaging.value!.impression, 'No active cardiopulmonary disease.');
  });

  test('discharge summary: discharge date, department, diagnosis, medicines', () {
    final r = run(fixture('2026-06-20_discharge_summary'));
    expect(r.date.value, DateTime(2026, 6, 20));
    expect(r.doctor.value, 'Dr. Rahul Nair');
    expect(r.department.value, 'Internal Medicine');
    expect(r.hospital.value, 'Sunrise Multispecialty Hospital');
    expect(r.diagnosis.value, startsWith('Acute gastroenteritis'));
    expect(r.followUpInstructions.value, startsWith('Review in OPD with Dr. Rahul Nair'));
    expect(r.medicines.map((i) => i.value).map((m) => m.name),
        ['ORS sachet', 'Ondansetron 4 mg', 'Probiotic capsule', 'Metformin 500 mg']);
    expect(r.medicines[1].value.frequency, 'Only if vomiting');
    expect(r.medicines[3].value.duration, 'Continue');
  });

  test('bill: number, items and total', () {
    final r = run(fixture('2026-06-20_hospital_bill'));
    expect(r.date.value, DateTime(2026, 6, 20));
    expect(r.bill.value!.billNumber, 'SMH-INV-26-08831');
    expect(r.bill.value!.totalAmount, '18,475.00');
    expect(r.bill.value!.items.map((i) => i.description), [
      'Room charges - general ward', 'Consultation - Dr. Rahul Nair', 'Nursing charges',
      'Laboratory investigations', 'IV fluids & consumables', 'Pharmacy',
    ]);
    expect(r.bill.value!.items.first.amount, '7,500.00');
    expect(r.labResults, isEmpty, reason: 'bill rows are not lab tests');
  });

  test('appointment: appointment date, not the booking date', () {
    final r = run(fixture('2026-10-10_appointment_confirmation'));
    expect(r.date.value, DateTime(2026, 10, 10));
    expect(r.doctor.value, 'Dr. Arjun Menon');
    expect(r.title.value, 'Appointment Confirmation');
  });

  test('OCR-style prescription photo (one line per row, colons)', () {
    const ocr = '''
Lakeview Family Clinic
Fictional clinic for app testing
Prescription
Patient: Test Patient (Synthetic) 45 Y / M
Date: 28 September 2026
Doctor: Dr. Arjun Menon, General Physician
Rx
1. Azithromycin 500 mg
1 tablet once daily x 3 days
2. Paracetamol 650 mg
1 tablet if fever > 100 F, max 3/day
3. Levocetirizine 5 mg
1 tablet at night x 5 days
Advice
Warm fluids, rest. Review if not better in 5 days.
SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD''';
    final r = run(ocr);
    expect(r.type.value, DocumentType.prescription);
    expect(r.patientName.value, 'Test Patient (Synthetic)');
    expect(r.date.value, DateTime(2026, 9, 28));
    expect(r.doctor.value, 'Dr. Arjun Menon');
    expect(r.medicines.map((i) => i.value).map((m) => m.name),
        ['Azithromycin 500 mg', 'Paracetamol 650 mg', 'Levocetirizine 5 mg']);
    expect(r.medicines[0].value.duration, 'x 3 days');
    expect(r.medicines[1].value.frequency, startsWith('if fever'));
    expect(r.medicines[2].value.frequency, 'at night');
  });

  test('OCR-style thyroid report with bracketed ranges', () {
    const ocr = '''
Greenfield Diagnostics
Thyroid Function Test
Patient: Test Patient (Synthetic) ID SYN-000123
Collected: 05 March 2026
Results
TSH 2.8 mIU/L (0.4 - 4.0)
Free T4 1.2 ng/dL (0.8 - 1.8)
Free T3 3.1 pg/mL (2.3 - 4.2)
Impression
Thyroid function within normal limits.''';
    final r = run(ocr);
    expect(r.type.value, DocumentType.labReport);
    expect(r.date.value, DateTime(2026, 3, 5));
    expect(r.labResults.map((i) => i.value).map((t) => '${t.testName}=${t.value} ${t.unit} [${t.referenceRange}]'), [
      'TSH=2.8 mIU/L [0.4 - 4.0]',
      'Free T4=1.2 ng/dL [0.8 - 1.8]',
      'Free T3=3.1 pg/mL [2.3 - 4.2]',
    ]);
  });

  group('dates are never guessed', () {
    test('no labelled date and several dates: null', () {
      final r = run('Lab Report\nGreenfield Diagnostics\nSeen 01/02/2026 and again 03/04/2026');
      expect(r.date.value, isNull);
    });

    test('ambiguous numeric date is flagged', () {
      final r = run('Prescription\nDate: 05/06/2026\nTablet once daily');
      expect(r.date.value, DateTime(2026, 6, 5));
      expect(r.date.status, ExtractionStatus.uncertain);
    });

    test('unambiguous numeric date', () {
      final r = run('Prescription\nDate: 28/09/2026');
      expect(r.date.value, DateTime(2026, 9, 28));
      expect(r.date.status, ExtractionStatus.found);
    });

    test('invalid calendar date is rejected', () {
      expect(RuleBasedMedicalExtractor.parseFirstDate('31/02/2026'), isNull);
    });
  });

  test('empty text extracts nothing', () {
    final r = run('   \n  ');
    expect(r.fieldCount, 0);
    expect(r.type.value, DocumentType.other);
    expect(r.type.status, ExtractionStatus.uncertain);
  });

  // ------------------------------------------------------------------
  // FOUND / MISSING / UNCERTAIN (synthetic text only)
  // ------------------------------------------------------------------
  group('extraction states', () {
    test('1: complete lab report -> all relevant fields FOUND', () {
      final r = run(fixture('2026-09-15_lab_report_cbc_lipid'));
      expect(r.type.status, ExtractionStatus.found);
      expect(r.date.status, ExtractionStatus.found);
      expect(r.doctor.status, ExtractionStatus.found);
      expect(r.hospital.status, ExtractionStatus.found);
      expect(r.labResults, isNotEmpty);
      expect(r.labResults.every((i) => !i.isUncertain), isTrue);
      expect(r.uncertainCount, 0);
    });

    test('2: lab results without doctor or hospital -> MISSING (null)', () {
      final r = run('Lab Report\nCollected: 28/09/2026\nGlucose 96 mg/dL 70 - 100\nHaemoglobin 13.2 g/dL 12 - 16');
      expect(r.doctor.status, ExtractionStatus.missing);
      expect(r.doctor.value, isNull);
      expect(r.hospital.status, ExtractionStatus.missing);
      expect(r.hospital.value, isNull);
      expect(r.labResults.map((i) => i.value.testName), ['Glucose', 'Haemoglobin']);
    });

    test('3: OCR misread doctor name -> UNCERTAIN, kept exactly as read', () {
      final r = run('Prescription\nDoctor: Dr. Aru?\nDate: 28/09/2026\nParacetamol 650 mg 1 tablet twice daily',
          context: const ExtractionContext(fromOcr: true, ocrQuality: 0.9));
      expect(r.doctor.status, ExtractionStatus.uncertain);
      expect(r.doctor.value, 'Dr. Aru?', reason: 'never "corrected" to a guess');
      expect(r.doctor.reason, isNotNull);
      expect(r.uncertainCount, greaterThan(0));
    });

    test('3b: OCR line reported as low confidence -> UNCERTAIN', () {
      final r = run('Lakeview Family Clinic\nPrescription\nDoctor: Dr. Arjun Menon',
          context: const ExtractionContext(
              fromOcr: true, ocrQuality: 0.95, lowConfidenceLines: {'Doctor: Dr. Arjun Menon'}));
      expect(r.doctor.status, ExtractionStatus.uncertain);
      expect(r.hospital.status, ExtractionStatus.found);
    });

    test('4: no date in the document -> MISSING, never the import date', () {
      final r = run('Lab Report\nGreenfield Diagnostics\nGlucose 96 mg/dL 70 - 100');
      expect(r.date.status, ExtractionStatus.missing);
      expect(r.date.value, isNull);
    });

    test('4b: a single unlabelled date is offered only as UNCERTAIN', () {
      final r = run('Lab Report\nGreenfield Diagnostics\nPrinted 28 September 2026\nGlucose 96 mg/dL 70 - 100');
      expect(r.date.status, ExtractionStatus.uncertain);
      expect(r.date.value, DateTime(2026, 9, 28));
    });

    test('5: medicine with only a strength -> FOUND, dosage is the strength, nothing invented', () {
      final r = run('Prescription\nDoctor: Dr. Test Name\nRx\n1. Amoxicillin 500 mg capsule');
      expect(r.medicines, hasLength(1));
      final med = r.medicines.single;
      expect(med.isUncertain, isFalse);
      expect(med.value.name, 'Amoxicillin 500 mg capsule');
      expect(med.value.dosage, '500 mg');
      expect(med.value.frequency, isNull);
      expect(med.value.duration, isNull);
    });

    test('5b: medicine without strength or dose -> dosage null', () {
      final r = run('Prescription\nRx\n1. Amoxicillin capsule');
      expect(r.medicines.single.value.dosage, isNull);
    });

    test('6: poor-quality OCR -> fields UNCERTAIN, not guessed', () {
      const garbled = 'Lakev1ew Fam|ly Cl1nic\nPrescr1pt1on\nDoctor: Dr. Arj~n Men0n\n'
          'Date: 28/09/2026\n1. Az1thromyc|n 500 mg\n1 tablet once daily x 3 days\n'
          '%% ## ~~ | ,, ;; ..';
      final r = run(garbled, context: const ExtractionContext(fromOcr: true, ocrQuality: 0.35));
      expect(r.doctor.status, ExtractionStatus.uncertain);
      expect(r.doctor.value, 'Dr. Arj~n Men0n');
      expect(r.date.status, ExtractionStatus.uncertain);
      for (final m in r.medicines) {
        expect(m.isUncertain, isTrue);
      }
      expect(r.uncertainCount, greaterThan(2));
    });
  });

  // ------------------------------------------------------------------
  // Indian clinic formats (synthetic text, fictional names only)
  // ------------------------------------------------------------------
  group('Indian clinic formats', () {
    test('patient name stops at the next column (age/sex, date, ID)', () {
      expect(run('Pt: Test Person 34/M Date: 15/09/2026').patientName.value, 'Test Person');
      expect(run('Patient: Test Person     F / 52').patientName.value, 'Test Person');
      expect(run('Name: Test Person S Age: 6 yrs Date: 19/09/2026').patientName.value, 'Test Person S');
      final r = run('Patient Name: Test Person IP No: 26-00001 Age/Sex: 34/M\nDate: 15/09/2026');
      expect(r.patientName.value, 'Test Person');
      expect(r.patientName.status, ExtractionStatus.found);
      expect(run('Patient: Test Person UHID: FIC-00001').patientName.value, 'Test Person');
      expect(run('Name: Test Person வயது: 34').patientName.value, 'Test Person');
      expect(run('Patient: Test Person M').patientName.value, 'Test Person M', reason: 'a trailing initial is kept');
    });

    test('OCR patient name with a digit stays UNCERTAIN, as read', () {
      final r = run('Pt : Te5t Person', context: const ExtractionContext(fromOcr: true, ocrQuality: 0.9));
      expect(r.patientName.value, 'Te5t Person');
      expect(r.patientName.status, ExtractionStatus.uncertain);
    });

    test('bilingual labels are read from their English half', () {
      final r = run('நோயாளி / Patient : Test Person\n'
          'மருத்துவர் / Doctor : Dr. P. Testdoc (General Medicine)\nதேதி / Date : 22-10-2026');
      expect(r.patientName.value, 'Test Person');
      expect(r.doctor.value, 'Dr. P. Testdoc');
      expect(r.doctor.status, ExtractionStatus.found);
      expect(r.date.value, DateTime(2026, 10, 22));
    });

    test('letterhead doctor: initials kept, degrees dropped, FOUND with no role', () {
      final r = run('Dr. S. Testdoc MBBS MD\nReg No. FIC-00000\nPt: Test Person');
      expect(r.doctor.value, 'Dr. S. Testdoc');
      expect(r.doctor.status, ExtractionStatus.found, reason: 'no speculation about why the name appears');
      expect(r.doctorRole, isNull, reason: 'no role is written, so none is inferred');
      expect(r.doctorSourceLabel, isNull);
      expect(run('Dr . A . Testdoc    M.B.B.S\nRx').doctor.value, 'Dr . A . Testdoc');
      expect(run('Consultant: Dr. N. Testdoc MD (General Medicine)').doctor.value, 'Dr. N. Testdoc');
    });

    test('letterhead clinic name without city, phone or doctor', () {
      expect(run('Testville Family Clinic, Salem\nRx').hospital.value, 'Testville Family Clinic');
      expect(run('Testville Health Centre - Ph 0000\nRx').hospital.value, 'Testville Health Centre');
      expect(run('Testville Hospital: Booking confirmed.').hospital.value, 'Testville Hospital');
      expect(run('Testville Family Clinic Dr. A. Testdoc\nMBBS').hospital.value, 'Testville Family Clinic');
      expect(run('TESTVILLE SCANS\nUSG ABDOMEN').hospital.value, 'TESTVILLE SCANS');
      expect(run('Lab No : FIC-26-001\nTest | Result').hospital.value, isNull,
          reason: '"Lab No" is a field, not an organisation');
    });

    test('OCR-garbled clinic name is surfaced as read and UNCERTAIN', () {
      final r = run('TESTV1LLE CL1NIC\nRx', context: const ExtractionContext(fromOcr: true, ocrQuality: 0.9));
      expect(r.hospital.value, 'TESTV1LLE CL1NIC');
      expect(r.hospital.status, ExtractionStatus.uncertain);
    });

    test('Rx shorthand: strength, dose line, syrup strength, SOS condition, review line', () {
      final r = run('Rx\n'
          'Tab Testformin 500   1-0-1 after food x 30d\n'
          'Tab Fictorva 10mg\n'
          '0-0-1 x 3 months\n'
          'Syp Testcough (125mg/5ml)   5ml  TDS  x 5d\n'
          'Tab Testdolo 650   1 tab SOS (if temp > 100 F)\n'
          'Syp Testondem 2ml SOS for vomiting\n'
          'Review after 4 wks');
      final meds = r.medicines.map((i) => i.value).toList();
      expect(meds.map((m) => m.name),
          ['Tab Testformin 500', 'Tab Fictorva 10mg', 'Syp Testcough (125mg/5ml)', 'Tab Testdolo 650', 'Syp Testondem']);
      expect(meds.map((m) => m.dosage), ['500', '10mg', '125mg/5ml, 5ml', '650, 1 tab', '2ml']);
      expect(meds[0].frequency, '1-0-1');
      expect(meds[0].duration, 'x 30d');
      expect(meds[0].instructions, 'after food');
      expect(meds[1].frequency, '0-0-1');
      expect(meds[1].duration, 'x 3 months');
      expect(meds[3].frequency, 'SOS');
      expect(meds[3].instructions, 'if temp > 100 F');
      expect(meds[4].instructions, 'for vomiting');
      expect(r.followUpInstructions.value, '4 wks');
      expect(r.followUpDate.isMissing, isTrue);
    });

    test('medicine slip without an Rx heading: lines starting with Tab/Cap/Syp', () {
      final r = run('Tab Testpan 40   OD  before food  x 2 wks\nCap Testcosules   1 OD  x 1 month\nWalk daily');
      final meds = r.medicines.map((i) => i.value).toList();
      expect(meds.map((m) => m.name), ['Tab Testpan 40', 'Cap Testcosules 1']);
      expect(meds[0].dosage, '40');
      expect(meds[0].duration, 'x 2 wks');
      expect(meds[0].instructions, 'before food');
    });

    test('"Adv:" / "Plan:" yield only dosage-form lines, read from the form', () {
      final r = run('C/O cough x 1 wk\nAdv:\nSyp Testcoril LS  5ml  TDS x 5d\nSteam inhalation BD\n'
          'Plan: Continue Tab Testthyro 50 mcg OD before food');
      final meds = r.medicines.map((i) => i.value).toList();
      expect(meds.map((m) => m.name), ['Syp Testcoril LS', 'Tab Testthyro 50 mcg']);
      expect(meds[1].dosage, '50 mcg');
      expect(meds[1].duration, isNull, reason: '"Continue" before the name is not a duration');
    });

    test('discharge medicine table with a Days column', () {
      final r = run('Medications on discharge\nS.No Drug Dose Freq Days\n'
          '1 Tab Testamol 500 mg TDS 5\n2 Tab Testprazole 40 mg OD 5 (before breakfast)');
      final meds = r.medicines.map((i) => i.value).toList();
      expect(meds.map((m) => m.name), ['Tab Testamol 500 mg', 'Tab Testprazole 40 mg']);
      expect(meds.map((m) => m.duration), ['5', '5']);
      expect(meds[1].instructions, 'before breakfast');
    });

    test('instruction in Tamil with an English gloss on the next line', () {
      final r = run('1. Syp Testamol 250mg/5ml 5ml 1-1-1 x 3 days\nஉணவுக்குப் பின் (after food)\n'
          '2. Syp Testcet 5ml 0-0-1 HS x 5 days\nஇரவு மட்டும் (night only)');
      final meds = r.medicines.map((i) => i.value).toList();
      expect(meds.map((m) => m.instructions), ['after food', 'night only']);
      expect(meds[0].dosage, '250mg/5ml, 5ml');
    });

    test('OCR line breaks inside a medicine row are joined', () {
      final r = run('Rx\nTab Testclav 625 1-0-1\nx 5 d after\nfood\nTab Testpan 40 OD');
      final meds = r.medicines.map((i) => i.value).toList();
      expect(meds.map((m) => m.name), ['Tab Testclav 625', 'Tab Testpan 40']);
      expect(meds[0].duration, 'x 5 d');
      expect(meds[0].instructions, 'after food');
    });

    test('a review line after a medicine is not joined into it', () {
      final r = run('Tab Testpan 40 OD\nreview after 1 week');
      expect(r.medicines.single.value.duration, isNull);
      expect(r.followUpInstructions.value, '1 week');
    });

    test('follow-up: interval or a date on a "Review" line', () {
      expect(run('Name: Test Person\nNext 2 wks').followUpInstructions.value, '2 wks');
      expect(run('Rx\nTab Testpan 40 OD\n(Review after 1 week)').followUpInstructions.value, '1 week');
      final r = run('Review in Medicine OPD on 28/09/2026 with CBC report');
      expect(r.followUpDate.value, DateTime(2026, 9, 28));
      expect(r.followUpDate.status, ExtractionStatus.found);
      final ambiguous = run('Review in OPD on 05/06/2026');
      expect(ambiguous.followUpDate.status, ExtractionStatus.uncertain);
      expect(run('Repeat TSH after 6 weeks').followUpInstructions.isMissing, isTrue);
    });

    test('diagnosis: labelled line only; impression offered as UNCERTAIN', () {
      final d = run('Diagnosis: Testitis\nTSH 6.8 (07-Sep-2026). Feels tired.\nPlan: review');
      expect(d.diagnosis.value, 'Testitis');
      expect(d.diagnosis.status, ExtractionStatus.found);
      expect(run('C/O fever\nDx: Acute pharyngitis\nAdv:').diagnosis.value, 'Acute pharyngitis');

      final imp = run('C/O fever x 3 days\nImp: Viral fever\nAdv:');
      expect(imp.diagnosis.value, 'Viral fever');
      expect(imp.diagnosis.status, ExtractionStatus.uncertain);

      final usg = run('USG ABDOMEN\nIMPRESSION: Grade I fatty liver. No other significant abnormality.');
      expect(usg.diagnosis.value, 'Grade I fatty liver.');
      expect(usg.diagnosis.status, ExtractionStatus.uncertain);

      expect(run('X-RAY CHEST\nImpression: No abnormality detected.').diagnosis.isMissing, isTrue);
      expect(run('Impression\nThyroid function within normal limits.').diagnosis.isMissing, isTrue);
    });

    test('a single OCR-spaced date is offered only as UNCERTAIN', () {
      final r = run('Name  Test Person   Date 2 7 / 0 8 / 2026\nRx');
      expect(r.date.value, DateTime(2026, 8, 27));
      expect(r.date.status, ExtractionStatus.uncertain);
    });
  });

  group('lab table layouts', () {
    String rows(ExtractedRecord r) => r.labResults
        .map((i) => '${i.value.testName}=${i.value.value} ${i.value.unit} [${i.value.referenceRange}]')
        .join('; ');

    test('pipe table with an empty flag cell', () {
      final r = run('Investigation | Result | Flag | Unit | Reference Range\n'
          'Fasting Plasma Glucose | 142 | H | mg/dL | 70 - 100\n'
          'Serum Creatinine | 0.9 | | mg/dL | 0.7 - 1.3');
      expect(rows(r), 'Fasting Plasma Glucose=142 mg/dL [70 - 100]; Serum Creatinine=0.9 mg/dL [0.7 - 1.3]');
      expect(r.labResults.first.value.flag, 'H');
    });

    test('reference range column before the result', () {
      final r = run('Parameter Biological Ref Range Observed Value Unit\n'
          'T3 0.8 - 2.0 1.2 ng/mL\nTSH 0.27 - 4.20 6.8 uIU/mL');
      expect(rows(r), 'T3=1.2 ng/mL [0.8 - 2.0]; TSH=6.8 uIU/mL [0.27 - 4.20]');
    });

    test('result column first, and "Name : value (Ref: x - y)"', () {
      final r = run('Result Test Biological Ref. Interval\n210 mg/dL Total Cholesterol < 200\n'
          'Fasting Blood Sugar : 126 mg/dL (Ref: 70 - 110)');
      expect(rows(r), 'Total Cholesterol=210 mg/dL [< 200]; Fasting Blood Sugar=126 mg/dL [70 - 110]');
    });

    test('written results only for specimen tests', () {
      final r = run('Urine Sugar Nil\nAllergies: Nil\nHbA1c 7.8 % 4.0 - 5.6');
      expect(r.labResults.map((i) => '${i.value.testName}=${i.value.value}'), ['Urine Sugar=Nil', 'HbA1c=7.8']);
    });

    test('medicine, review and time lines are not lab results', () {
      final r = run('Tab Testaspirin 75 mg 0-1-0 after food\nReview after 1 week\nCollect after 5 PM\nBP: 130/84');
      expect(r.labResults, isEmpty);
    });

    test('columns read one after another are rebuilt only as UNCERTAIN', () {
      final r = run('LIPID PROFILE\nTotal Cholesterol\nTriglycerides\n212\n180\nmg/dL\nmg/dL\n< 200\n< 150');
      expect(rows(r), 'Total Cholesterol=212 mg/dL [< 200]; Triglycerides=180 mg/dL [< 150]');
      expect(r.labResults.every((i) => i.isUncertain), isTrue);
    });

    test('a gap inside an OCR number keeps it as read and UNCERTAIN', () {
      final r = run('Test Name Result Units Bio. Ref. Interval\nHae moglobin 12 .8 g/dL 12.0 - 15.5\n'
          'Platelet Count 2.5 lakhs/cumm 1.5 - 4.5');
      expect(r.labResults.first.value.value, '12 .8');
      expect(r.labResults.first.isUncertain, isTrue);
      expect(r.labResults[1].isUncertain, isFalse);
    });

    test('OCR letters inside a number: row shown as read, UNCERTAIN, never corrected', () {
      final r = run('Test Name Result Units Bio. Ref. Interval\nTotal WBC Count 72OO cells/cumm 4000 - 11000\n'
          'ESR l8 mm/hr 0 - 20');
      expect(r.labResults.map((i) => i.value.value), ['72OO', 'l8']);
      expect(r.labResults.every((i) => i.isUncertain), isTrue);
    });

    test('pipe-table borders are not unreadable characters', () {
      final r = run('Test | Result | Unit | Range\nHaemoglobin | 13.1 | g/dL | 12.0 - 15.0');
      expect(r.labResults.single.value.value, '13.1');
      expect(r.labResults.single.isUncertain, isFalse);
    });

    test('a patient name after a wide column gap, without a colon', () {
      expect(run('Name      Test Person\nAge  34').patientName.value, 'Test Person');
      expect(run('Name of the test: Haemoglobin').patientName.isMissing, isTrue);
    });
  });

  group('multi-page lab chain report (rows first, header repeated per page)', () {
    final r = run(fixture('2026-03-14_lab_report_multipage_chain'));
    String rows(ExtractedRecord r) => r.labResults
        .map((i) => '${i.value.testName}=${i.value.value} ${i.value.unit} [${i.value.referenceRange}]')
        .join('; ');
    LabResult row(String name) => r.labResults.map((i) => i.value).firstWhere((l) => l.testName == name);

    test('type and patient', () {
      expect(r.type.value, DocumentType.labReport);
      expect(r.patientName.value, 'Ms.TEST PERSON');
    });

    test('1 date is the sample collection date written dd/Mon/yyyy', () {
      expect(r.date.value, DateTime(2026, 3, 14));
      expect(r.date.status, ExtractionStatus.found);
      expect(RuleBasedMedicalExtractor.parseFirstDate('Collected : 14/Mar/2026 07:10AM')?.$1, DateTime(2026, 3, 14));
      expect(RuleBasedMedicalExtractor.parseFirstDate('05-JUN-2026')?.$1, DateTime(2026, 6, 5));
      expect(RuleBasedMedicalExtractor.parseFirstDate('5-jun-2026')?.$2, isFalse);
      final labelled = run('Patient Name : Test Person\nCollected : 05-Jun-2026 09:00AM\n'
          'Reported : 07-Jun-2026 10:00AM\nHaemoglobin 13.1 g/dL 12.0 - 15.0');
      expect(labelled.date.value, DateTime(2026, 6, 5));
    });

    test('2 hospital is the organisation the test was performed at', () {
      expect(r.hospital.value, 'Testville Health & Lifestyle Ltd');
      expect(r.hospital.status, ExtractionStatus.found);
      final processed = run('Haemoglobin 13.1 g/dL 12.0 - 15.0\n'
          'Sample processed at Example Diagnostics Pvt Ltd, Main Lab, Sometown');
      expect(processed.hospital.value, 'Example Diagnostics Pvt Ltd');
      expect(run('Haemoglobin 13.1 g/dL 12.0 - 15.0\nThis test was performed at Room temperature').hospital.isMissing,
          isTrue);
    });

    test('3 department from a "Department of X" heading', () {
      expect(r.department.value, 'BIOCHEMISTRY');
      expect(run('Dept. of Pathology\nHaemoglobin 13.1 g/dL 12.0 - 15.0').department.value, 'Pathology');
    });

    test('4 the Method column is not part of the range or unit', () {
      expect(row('UREA. , SERUM').referenceRange, '17-49');
      expect(row('POTASSIUM').referenceRange, '3.5-5.1');
      final ratio = row('BUN / CREATININE RATIO');
      expect((ratio.value, ratio.unit, ratio.referenceRange), ('13.89', null, null));
      final ag = row('A/G RATIO');
      expect((ag.value, ag.unit, ag.referenceRange), ('1.40', null, '0.9-2.0'));
    });

    test('5 a test name wrapped over two lines is joined with its result', () {
      final egfr = row('eGFR - ESTIMATED GLOMERULAR FILTRATION RATE');
      expect((egfr.value, egfr.unit, egfr.referenceRange), ('88.10', 'mL/min/1.73m²', '>60'));
      // Never across a table header.
      final split = run('Test Name Result Unit Bio. Ref. Interval Method\nESTIMATED GLOMERULAR\n'
          'Test Name Result Unit Bio. Ref. Interval Method\n88.10 mL/min/1.73m² >60 Formula');
      expect(split.labResults, isEmpty);
    });

    test('6 every row is kept in document order, repeats included', () {
      expect(rows(r), 'UREA. , SERUM=21.40 mg/dL [17-49]; '
          'BLOOD UREA NITROGEN , SERUM=10.0 mg/dL [8.0 - 23.0]; '
          'BLOOD UREA NITROGEN=10.0 mg/dL [8.0 - 23.0]; '
          'CREATININE=0.72 mg/dL [0.5-1]; '
          'eGFR - ESTIMATED GLOMERULAR FILTRATION RATE=88.10 mL/min/1.73m² [>60]; '
          'BUN / CREATININE RATIO=13.89 null [null]; '
          'CREATININE , SERUM=0.72 mg/dL [0.5-1]; '
          'eGFR - ESTIMATED GLOMERULAR FILTRATION RATE , SERUM=88.10 mL/min/1.73m² [>60]; '
          'SODIUM=139 mmol/L [136-145]; POTASSIUM=4.2 mmol/L [3.5-5.1]; CHLORIDE=103 mmol/L [98-107]; '
          'CREATININE=0.72 mg/dL [0.5-1]; '
          'eGFR - ESTIMATED GLOMERULAR FILTRATION RATE=88.10 mL/min/1.73m² [>60]; '
          'PROTEIN, TOTAL=7.02 g/dL [6.2-8.1]; ALBUMIN=4.10 g/dL [3.97-4.94]; '
          'GLOBULIN=2.92 g/dL [2.0-3.5]; A/G RATIO=1.40 null [0.9-2.0]');
      final creatinine = r.labResults.where((i) => i.value.testName.startsWith('CREATININE'));
      expect(creatinine.map((i) => '${i.value.value} ${i.value.unit}'), ['0.72 mg/dL', '0.72 mg/dL', '0.72 mg/dL']);
      final repeated = run('Test Name Result Unit Bio. Ref. Interval\nCREATININE , SERUM 0.72 mg/dL 0.5-1\n'
          'CREATININE 0.91 mg/dL 0.5-1\nCREATININE , SERUM 0.72 mg/dL 0.5-1');
      expect(repeated.labResults.map((i) => '${i.value.testName}=${i.value.value}'),
          ['CREATININE , SERUM=0.72', 'CREATININE=0.91', 'CREATININE , SERUM=0.72']);
    });

    test('7 panel headings without a value are not rows', () {
      final names = r.labResults.map((i) => i.value.testName.toUpperCase()).toList();
      expect(names.where((n) => n.contains('ELECTROLYTES') || n.contains('(EGFR)') || n.contains('(PROTEIN')),
          isEmpty);
      expect(names.where((n) => n.startsWith('BUN/CREATININE RATIO , SERUM')), isEmpty);
    });

    test('8 the CKD category table under "Comment:" is not results', () {
      expect(r.labResults.where((i) => RegExp(r'^G\d').hasMatch(i.value.testName)), isEmpty);
      final notes = run('Test Name Result Unit Bio. Ref. Interval Method\n'
          'CREATININE 0.72 mg/dL 0.5-1 Jaffe\nComment:\nG1 Normal or high 90 mL/min/1.73m² >90\n'
          'Test Name Result Unit Bio. Ref. Interval Method\nSODIUM 139 mmol/L 136-145 ISE');
      expect(notes.labResults.map((i) => i.value.testName), ['CREATININE', 'SODIUM']);
    });

    test('9 the referring doctor is kept exactly as written, with its stated role', () {
      expect(r.doctor.value, 'Dr.SELF');
      expect(r.doctor.isFound, isTrue);
      expect(r.doctorRole, 'Referring doctor');
      expect(r.doctorSourceLabel, 'Ref Doctor');
      expect(run('Referred by: Dr. Asha Testdoc\nHaemoglobin 13.1 g/dL 12.0 - 15.0').doctor.value, 'Dr. Asha Testdoc');
    });

    test('age and gender are separate, as written', () {
      expect(r.patientAge.value, '61 Y 4 M 2 D');
      expect(r.patientSex.value, 'F');
    });

    test('identifiers, location and report date', () {
      expect(r.patientIdNumber.value, 'TST1.0000000001');
      expect(r.visitId.value, 'TSTOPV00001');
      expect(r.facilityLocation.value, 'Sampletown,Testville');
      expect(r.date.value, DateTime(2026, 3, 14), reason: 'collection date is the document date');
      expect(r.reportDate.value, DateTime(2026, 3, 14));
    });

    test('method column is kept separately', () {
      expect(row('CREATININE').method, 'Jaffe');
      expect(row('SODIUM').method, 'ISE (Indirect)');
      expect(row('SODIUM').referenceRange, '136-145');
      expect(row('BUN / CREATININE RATIO').method, 'Calculated');
      expect(row('BUN / CREATININE RATIO').unit, isNull);
    });
  });

  group('doctor role is only what the document states', () {
    test('labels map to roles; the label is kept as written', () {
      for (final (text, role, label) in [
        ('Ref Doctor : Dr. A. Testdoc\nHaemoglobin 13.1 g/dL 12.0 - 15.0', 'Referring doctor', 'Ref Doctor'),
        ('Treating doctor: Dr. A. Testdoc\nRx', 'Treating doctor', 'Treating doctor'),
        ('Attending Doctor: Dr. A. Testdoc\nRx', 'Attending doctor', 'Attending Doctor'),
        ('Consultant: Dr. A. Testdoc\nRx', 'Consultant', 'Consultant'),
      ]) {
        final r = run(text);
        expect(r.doctor.isFound, isTrue, reason: text);
        expect(r.doctorRole, role, reason: text);
        expect(r.doctorSourceLabel, label, reason: text);
      }
    });

    test('several unlabelled doctors: UNCERTAIN, it is unclear which one', () {
      final r = run('Dr. A. Testdoc MBBS\nDr. B. Mockname MD\nRx\nTab Testamol 500 mg 1-0-1');
      expect(r.doctor.isUncertain, isTrue);
      expect(r.doctorRole, isNull);
    });

    test('a labelled doctor wins over other names without a warning', () {
      final r = run('Dr. B. Mockname MD\nDoctor: Dr. A. Testdoc\nRx');
      expect(r.doctor.value, 'Dr. A. Testdoc');
      expect(r.doctor.isFound, isTrue);
      expect(r.doctorRole, 'Doctor');
    });
  });

  group('age / sex', () {
    test('combined formats are split', () {
      final a = run('Patient: Test Person Age/Sex: 34/M\nRx\nTab Testamol 500 mg 1-0-1');
      expect(a.patientAge.value, '34');
      expect(a.patientSex.value, 'M');
      final b = run('Patient Name: Test Person\nAge / Sex: F / 52\nRx\nTab Testamol 500 mg 1-0-1');
      expect(b.patientAge.value, '52');
      expect(b.patientSex.value, 'F');
    });

    test('sex is never taken from a title or name', () {
      final r = run('Patient Name: Ms. Test Person\nAge: 40 Yrs\nRx\nTab Testamol 500 mg 1-0-1');
      expect(r.patientAge.value, '40 Yrs');
      expect(r.patientSex.isMissing, isTrue);
    });

    test('a non-sex value is not a gender', () {
      expect(run('Patient: Test Person\nGender: see notes\nRx').patientSex.isMissing, isTrue);
    });
  });

  group('classification of Indian clinic documents', () {
    DocumentType type(String text) => const DocumentClassifier().classify(text).type;

    test('OPD note with C/O and O/E is a doctor visit, even with medicines', () {
      expect(type('Testville Clinic\nC/O cough x 1 wk\nO/E: Temp 99.4 F, SpO2 98%, chest clear\nAdv:\n'
          'Syp Testcoril 5ml TDS\nTab Testcet 5mg HS'), DocumentType.doctorVisit);
    });

    test('slip of Tab/Cap/Syp lines is a prescription', () {
      expect(type('Tab Testpan 40 OD\nCap Testcosules 1 OD\nSyp Testlax 15ml HS'), DocumentType.prescription);
    });

    test('tests advised in a prescription do not make it a lab report', () {
      expect(type('Rx\nTab Testformin 500mg BD after food\nTab Testrosu 10 HS\nTab Testcal 500 OD\n\n'
          'Investigations advised:\nFBS, PPBS, HbA1c\nLipid profile\nUrine routine'), DocumentType.prescription);
    });

    test('lab slip with units and results is a lab report', () {
      expect(type('Name: Test Person\nBlood Sugar (Random) 182 mg/dL 70 - 140\nHbA1c 7.8 % 4.0 - 5.6\n'
          'Continue same medicines.'), DocumentType.labReport);
    });

    test('vitals fragment stays unclassified', () {
      final c = const DocumentClassifier().classify('Name: Test Person\nBP 130/84 Pulse 78\nWt 72 kg\nNext 2 wks');
      expect(c.confident, isFalse);
    });
  });
}
