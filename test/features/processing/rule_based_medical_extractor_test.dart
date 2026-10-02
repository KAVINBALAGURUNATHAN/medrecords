import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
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
    expect(atorva.dosage, '1 tablet');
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

    test('5: medicine name without dosage -> medicine FOUND, dosage null', () {
      final r = run('Prescription\nDoctor: Dr. Test Name\nRx\n1. Amoxicillin 500 mg capsule');
      expect(r.medicines, hasLength(1));
      final med = r.medicines.single;
      expect(med.isUncertain, isFalse);
      expect(med.value.name, 'Amoxicillin 500 mg capsule');
      expect(med.value.dosage, isNull);
      expect(med.value.frequency, isNull);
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
}
