import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/hospital_identifiers.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/field_relevance.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/record_checks.dart';
import 'package:medrecords/l10n/l10n.dart';

/// Relevance-aware extraction: KEEP / OPTIONAL / EXCLUDE per printed
/// label, "Other details found", identifiers and letterhead branding never
/// kept. SYNTHETIC documents only (fictional people, hospitals, numbers).
ExtractedRecord run(String text) =>
    const RuleBasedMedicalExtractor().extractRecord(text, const DocumentClassifier().classify(text));

String fixture(String name) => File('test/fixtures/synthetic_text/$name.txt').readAsStringSync();

Map<String, String> others(ExtractedRecord r) => {for (final o in r.otherDetails) o.value.label: o.value.value};

/// Every text value of [r] (fields, items, other details), one per line.
String allValues(ExtractedRecord r) => [
      r.title.value, r.doctor.value, r.hospital.value, r.patientName.value, r.patientAge.value, r.patientSex.value,
      r.facilityLocation.value, r.department.value, r.diagnosis.value, r.notes.value, r.followUpInstructions.value,
      r.testsOrdered.value,
      for (final f in r.discharge.scalars) if (f.value is String) f.value,
      for (final i in r.discharge.items) ...[i.value.text, i.value.detail],
      for (final o in r.otherDetails) '${o.value.label}: ${o.value.value}',
      for (final l in r.labResults) '${l.value.testName} ${l.value.value}',
      for (final m in r.medicines) m.value.name,
    ].whereType<String>().join('\n');

const identifierLabels = [
  'HOSP NO', 'Hosp.No.', 'Hosp. No', 'UHID', 'U.H.I.D', 'MRN', 'MR No', 'MRD No', 'IP NO', 'IP No.', 'OP No',
  'Reg. No', 'Patient ID', 'Lab ID', 'Barcode', 'Sample ID', 'Accession No', 'IPD No', 'Visit ID',
];

void main() {
  group('classifier', () {
    test('identifier variants (OCR spacing and dots) are EXCLUDE and redacted', () {
      for (final label in identifierLabels) {
        final d = FieldRelevanceClassifier.field(label, 'SYN-0042');
        expect(d.relevance, FieldRelevance.exclude, reason: label);
        expect(d.reason, RelevanceReason.hospitalIdentifier, reason: label);
        expect(redactHospitalIdentifiers('$label: SYN-0042 Hb 13.2 g/dL'), isNot(contains('SYN-0042')), reason: label);
        expect(redactHospitalIdentifiers('$label: SYN-0042 Hb 13.2 g/dL'), contains('Hb 13.2 g/dL'));
      }
      expect(redactHospitalIdentifiers('HOSP NO: 0900 123 456'), isNot(contains('123')));
      expect(redactHospitalIdentifiers('Ward 3 bed 12, no IP mentioned'), 'Ward 3 bed 12, no IP mentioned');
    });

    test('contact, page, branding, address, signature and boilerplate are EXCLUDE', () {
      const lines = {
        'Ph: 044 2222 3333': RelevanceReason.contactDetail,
        'Email: help@synthetic-hospital.in': RelevanceReason.contactDetail,
        'www.synthetic-hospital.in': RelevanceReason.contactDetail,
        'Page 1 of 3': RelevanceReason.pageNumber,
        'Empowering Every Breath': RelevanceReason.branding,
        'A Unit of Fictiva Health Trust': RelevanceReason.branding,
        '12 Sample Salai, Fictional Nagar, TN - 603100': RelevanceReason.address,
        'Authorised signatory': RelevanceReason.signature,
        'This is a computer generated report': RelevanceReason.signature,
        'Kindly correlate clinically': RelevanceReason.boilerplate,
        '~~ ** ~~': RelevanceReason.scanArtefact,
      };
      for (final MapEntry(key: line, value: reason) in lines.entries) {
        final d = FieldRelevanceClassifier.line(line);
        expect((d.relevance, d.reason), (FieldRelevance.exclude, reason), reason: line);
      }
      expect(FieldRelevanceClassifier.line('Coronary artery disease').excluded, isFalse);
      expect(FieldRelevanceClassifier.line('Known case of diabetes since 2015').excluded, isFalse);
      expect(FieldRelevanceClassifier.field('Mobile', '98400 00000').reason, RelevanceReason.contactDetail);
      expect(FieldRelevanceClassifier.field('Address', '12 Sample Salai').reason, RelevanceReason.address);
      expect(FieldRelevanceClassifier.field('Disclaimer', 'Not for medico-legal use').excluded, isTrue);
    });

    test('KEEP for clinical labels, OPTIONAL for context, unrecognised labels OPTIONAL', () {
      for (final l in ['Blood Group', 'Allergies', 'Diet', 'Smoker', 'Weight', 'Final Diagnosis', 'Date of Procedure']) {
        expect(FieldRelevanceClassifier.field(l, 'x1').relevance, FieldRelevance.keep, reason: l);
      }
      for (final l in ['Department', 'Specimen', 'Sample Type', 'Method', 'Ref. Doctor', 'Bed', "Father's Name"]) {
        expect(FieldRelevanceClassifier.field(l, 'x1').relevance, FieldRelevance.optional, reason: l);
      }
      expect(FieldRelevanceClassifier.field('Zone Colour', 'Green').reason, RelevanceReason.unrecognised);
      expect(FieldRelevanceClassifier.field('Blood Group', '').reason, RelevanceReason.emptyValue);
    });

    test('titles: tagline, phone and noise removed; a specific title kept', () {
      expect(FieldRelevanceClassifier.cleanTitle('DISCHARGE SUMMARY Empowering Every Breath'), 'DISCHARGE SUMMARY');
      expect(FieldRelevanceClassifier.cleanTitle('DISCHARGE SUMMARY Ph: 044 2222 3333'), 'DISCHARGE SUMMARY');
      expect(FieldRelevanceClassifier.cleanTitle('Caring for Life PRESCRIPTION'), 'PRESCRIPTION');
      expect(FieldRelevanceClassifier.cleanTitle('LAB REPORT Excellence in Diagnostics'), 'LAB REPORT');
      expect(FieldRelevanceClassifier.cleanTitle('Lipid Profile'), 'Lipid Profile');
      expect(FieldRelevanceClassifier.cleanTitle('MRI Brain'), 'MRI Brain');
      expect(FieldRelevanceClassifier.cleanTitle('Empowering Every Breath'), isNull);
      // A heading that is only the type shows the canonical type label.
      expect(DocumentType.dischargeSummary.displayTitle(FieldRelevanceClassifier.cleanTitle(
              'DISCHARGE SUMMARY Empowering Every Breath')!),
          DocumentType.dischargeSummary.displayLabel);
    });

    test('hospital names: no tagline, address, phone or trust', () {
      expect(FieldRelevanceClassifier.cleanHospital('Testvale Chest Hospital Empowering Every Breath'),
          'Testvale Chest Hospital');
      expect(FieldRelevanceClassifier.cleanHospital('Testvale Chest Hospital, 12 Sample Salai, Ph 044 2222 3333'),
          'Testvale Chest Hospital');
      expect(FieldRelevanceClassifier.cleanHospital('Testvale Hospital (A Unit of Fictiva Trust)'), 'Testvale Hospital');
      expect(FieldRelevanceClassifier.cleanHospital('Empowering Every Breath'), isNull);
      expect(FieldRelevanceClassifier.cleanHospital('Caring Hands Hospital'), 'Caring Hands Hospital');
    });
  });

  group('other details found', () {
    const discharge = '''SYNTHETIC TEST DATA
Testvale Chest Hospital
DISCHARGE SUMMARY
Patient Name: Synthetic Person
Age/Sex: 58/M
HOSP NO: 0900123456
Hosp.No. SYN-77
UHID: SYN-UHID-1
MRN: 55501
MR No: 66602
MRD No.: 77703
IP NO: IP/26/0412
IP No.: IP-9
OP No: OP-1
Reg. No: REG-8
Patient ID: PID-1
Lab ID: LB-5501
Barcode: 889900112233
Blood Group: B+
Allergies: NKDA
Smoker: No
DOA: 01.02.2026
DOD: 05.02.2026
Diagnosis:
1. Community acquired pneumonia
Advice:
Diet: Low salt
Review after 1 week
''';

    test('unseen labels are kept; identifiers are nowhere', () {
      final r = run(discharge);
      expect(r.type.value, DocumentType.dischargeSummary);
      final o = others(r);
      expect(o['Blood Group'], 'B+');
      expect(o['Allergies'], 'NKDA');
      expect(o['Smoker'], 'No');
      expect(r.otherDetails.where((i) => i.value.label == 'Blood Group').single.isUncertain, isFalse);
      // "Diet" under Advice stays a follow-up instruction.
      expect(r.discharge.of(DischargeItemKind.followUpInstruction).map((i) => i.value.text), contains('Diet: Low salt'));
      final values = allValues(r);
      for (final id in ['0900123456', 'SYN-77', 'SYN-UHID-1', '55501', '66602', '77703', 'IP/26/0412', 'IP-9', 'OP-1',
        'REG-8', 'PID-1', 'LB-5501', '889900112233']) {
        expect(values, isNot(contains(id)), reason: id);
      }
      expect(r.discharge.admissionDate.value, DateTime(2026, 2, 1));
    });

    test('different document types keep their own unseen labels', () {
      final rx = run('SYNTHETIC TEST DATA\nLakeview Family Clinic\nPRESCRIPTION\nPatient Name: Test Person\n'
          'Date: 12/03/2026\nAllergies: Penicillin\nWeight: 62 kg\nRx\nTab Paracetamol 500 mg 1-0-1 x 3 days\n');
      expect(rx.type.value, DocumentType.prescription);
      expect(others(rx), containsPair('Allergies', 'Penicillin'));
      expect(others(rx), containsPair('Weight', '62 kg'));
      final lab = run('SYNTHETIC TEST DATA\nGreenfield Diagnostics Laboratory\nLaboratory Report\n'
          'Patient Name: Test Person\nCollected On: 12/03/2026\nSpecimen: Serum\nSample ID: SMP-0001\n'
          'Haemoglobin 13.2 g/dL 12.0 - 15.0\n');
      expect(others(lab), containsPair('Specimen', 'Serum'));
      expect(allValues(lab), isNot(contains('SMP-0001')));
      expect(lab.otherDetails.map((o) => o.value.label), isNot(contains('Haemoglobin')),
          reason: 'a lab row is a result, not an other detail');
    });

    test('an unrecognised label is kept for checking', () {
      final r = run('SYNTHETIC TEST DATA\nLakeview Family Clinic\nPRESCRIPTION\nPatient Name: Test Person\n'
          'Zone Colour: Green\n');
      final z = r.otherDetails.where((i) => i.value.label == 'Zone Colour').single;
      expect(z.isUncertain, isTrue);
      expect(z.uncertainReason, currentL10n.rvReasonOtherDetailUnrecognised);
    });
  });

  group('letterhead, title and hospital', () {
    const letterhead = '''SYNTHETIC TEST DATA
Testvale Chest Hospital Empowering Every Breath
A Unit of Fictiva Health Trust
12 Sample Salai, Fictional Nagar, TN - 603100 Ph: 044 2222 3333
www.testvale-synthetic.in
DISCHARGE SUMMARY Empowering Every Breath
Dr. A Synthcard MD - Consultant Pulmonologist
Dr. B Fictiva MD - Consultant Pulmonologist
Patient Name: Synthetic Person
DOA: 01.02.2026
DOD: 05.02.2026
Brief History:
Patient presented with cough for 5 days.
Page 1 of 2
''';

    test('hospital and title are clean; branding is never a name', () {
      final r = run(letterhead);
      expect(r.type.value, DocumentType.dischargeSummary);
      expect(r.hospital.value, 'Testvale Chest Hospital');
      expect(r.title.value, 'DISCHARGE SUMMARY');
      expect(DocumentType.dischargeSummary.displayTitle(r.title.value!), 'Discharge Summary');
      expect(r.patientName.value, 'Synthetic Person');
      expect(r.doctor.value, isNull, reason: 'letterhead doctors are not the consultant');
      final values = allValues(r);
      for (final noise in ['Empowering', 'Unit of', '2222', 'Salai', 'www', 'Page 1']) {
        expect(values, isNot(contains(noise)), reason: noise);
      }
    });

    test('several document types: a type heading with a tagline is the type', () {
      final rx = run('SYNTHETIC TEST DATA\nLakeview Family Clinic\nPRESCRIPTION Caring for Life\nDate: 12/03/2026\n'
          'Tab Paracetamol 500 mg 1-0-1 x 3 days\n');
      expect(rx.title.value, 'PRESCRIPTION');
      final lab = run('SYNTHETIC TEST DATA\nGreenfield Diagnostics\nLAB REPORT Excellence in Diagnostics\n'
          'Collected On: 12/03/2026\nHaemoglobin 13.2 g/dL 12.0 - 15.0\n');
      expect(lab.title.value, 'LAB REPORT');
      final lipid = run('SYNTHETIC TEST DATA\nGreenfield Diagnostics\nLipid Profile Report\n'
          'Collected On: 12/03/2026\nTotal Cholesterol 180 mg/dL < 200\n');
      expect(lipid.title.value, 'Lipid Profile Report', reason: 'a specific title is kept');
    });

    test('missing title, doctor and hospital stay missing (no slogan fills them)', () {
      final r = run('SYNTHETIC TEST DATA\nEmpowering Every Breath\nPatient Name: Test Person\n'
          'Haemoglobin 13.2 g/dL 12.0 - 15.0\n');
      expect(r.title.isMissing, isTrue);
      expect(r.hospital.isMissing, isTrue);
      expect(r.doctor.isMissing, isTrue);
    });

    test('a "Patient presented ..." sentence is never the patient name', () {
      final r = run(fixture('2024-06-20_discharge_cardiology_table_c_label_value_split'));
      expect(r.patientName.value, 'MRS. SYNTHIA TESTAMMAL');
      expect(r.doctor.value, contains('FICTIVE KANNAN'));
    });
  });

  group('admission date when OCR splits the table', () {
    String doc(String table) => 'SYNTHETIC TEST DATA\nTestville Hospital\nDISCHARGE SUMMARY\n$table\n'
        'DIAGNOSIS:\n1. Pneumonia\n';

    test('label and date on separate lines, without a colon', () {
      final r = run(doc('Patient Name: Synthetic Person\nDOA\n20.06.2024\nDOD\n24.06.2024'));
      expect(r.discharge.admissionDate.value, DateTime(2024, 6, 20));
      expect(r.discharge.dischargeDate.value, DateTime(2024, 6, 24));
    });

    test('labels column then values column: paired when the counts match', () {
      final r = run(doc('NAME:\nAGE/SEX:\nDOA:\nDOD:\nMRS. SYNTHIA TESTAMMAL\n70Y/F\n20.06.2024\n24.06.2024'));
      expect(r.patientName.value, 'MRS. SYNTHIA TESTAMMAL');
      expect(r.discharge.admissionDate.value, DateTime(2024, 6, 20));
      expect(r.discharge.dischargeDate.value, DateTime(2024, 6, 24));
    });

    test('an ambiguous block is not guessed', () {
      // Three labels, two values: nothing is paired.
      final r = run(doc('NAME:\nDOA:\nDOD:\n20.06.2024\n24.06.2024'));
      expect(r.discharge.admissionDate.value, isNot(DateTime(2024, 6, 24)));
      expect(r.patientName.value, isNot('20.06.2024'));
      // A date label whose paired value is no date: nothing is paired.
      final s = run(doc('DOA:\nDOD:\nMRS. SYNTHIA\n24.06.2024'));
      expect(s.discharge.admissionDate.isMissing, isTrue);
    });
  });

  group('clinical meaning', () {
    test('reference range is not a result; an explanation is not a diagnosis', () {
      final r = run('SYNTHETIC TEST DATA\nGreenfield Diagnostics\nLaboratory Report\nCollected On: 12/03/2026\n'
          'HbA1c 7.2 % 4.0 - 5.6\nInterpretation:\nKindly correlate clinically.\n'
          'An HbA1c of 6.5% or more is used to diagnose diabetes.\n');
      expect(r.labResults.single.value.value, '7.2');
      expect(r.labResults.single.value.referenceRange, contains('4.0'));
      expect(r.diagnosis.isMissing, isTrue);
      expect(r.notes.value ?? '', isNot(contains('Kindly correlate')));
    });

    test('procedure name and findings kept apart', () {
      final r = run('SYNTHETIC TEST DATA\nTestville Hospital\nDISCHARGE SUMMARY\nPatient Name: Synthetic Person\n'
          'PROCEDURE DONE: Coronary Angiogram was done on 20.06.2024 which revealed Minimal CAD\n');
      final p = r.discharge.of(DischargeItemKind.procedure).single.value;
      expect((p.text, p.detail, p.date), ('Coronary Angiogram', 'Minimal CAD', DateTime(2024, 6, 20)));
    });

    test('an unlabelled date stays UNCERTAIN', () {
      final r = run('SYNTHETIC TEST DATA\nLakeview Family Clinic\nPRESCRIPTION\n15/09/2026\n'
          'Tab Paracetamol 500 mg 1-0-1 x 3 days\n');
      expect(r.date.isUncertain, isTrue);
      expect(r.date.reason, currentL10n.rvReasonUnlabelledDate);
    });

    test('a missing value is missing, never a neighbouring label', () {
      final r = run('SYNTHETIC TEST DATA\nTestville Hospital\nDISCHARGE SUMMARY\nPatient Name: Synthetic Person\n'
          'Blood Group:\nAllergies: NKDA\n');
      expect(others(r).containsKey('Blood Group'), isFalse);
      expect(others(r)['Allergies'], 'NKDA');
    });
  });

  group('no fallback brings excluded content back', () {
    test('a cloud-style reading is cleaned like the rules reading', () {
      const source = 'Testvale Chest Hospital\nDISCHARGE SUMMARY Empowering Every Breath\nUHID: SYN-1\n';
      final dirty = ExtractedRecord(
        type: const ExtractedField.found(DocumentType.dischargeSummary),
        title: const ExtractedField.found('DISCHARGE SUMMARY Empowering Every Breath'),
        hospital: const ExtractedField.found('Testvale Chest Hospital, 12 Sample Salai, Ph 044 2222 3333'),
        doctor: const ExtractedField.found('Empowering Every Breath'),
        notes: const ExtractedField.found('UHID: SYN-1\nTake rest\nPage 1 of 2'),
        otherDetails: const [
          ExtractedItem(OtherDetail(label: 'MRN', value: 'SYN-2')),
          ExtractedItem(OtherDetail(label: 'Diet', value: 'Low salt')),
        ],
      );
      final r = RecordChecks.apply(dirty, source);
      expect(r.title.value, 'DISCHARGE SUMMARY');
      expect(r.hospital.value, 'Testvale Chest Hospital');
      expect(r.doctor.isMissing, isTrue);
      expect(r.notes.value, 'Take rest');
      expect(others(r), {'Diet': 'Low salt'});
      expect(RecordChecks.apply(r, source).notes.value, 'Take rest', reason: 'idempotent');
    });
  });

  group('clinical prose is never dropped by the filter', () {
    const falsePositives = [
      'Post op platelet count 150000',
      'ST elevation; troponin 1.2; platelets 210000',
      'Patient was stable.In view of fever, antibiotics were continued.',
      'Hb 9.2 g/dl.On day 3 transfused.',
      'Dose 2.In the evening reviewed.',
      'Certified fit to resume duty',
      'BP 120/80 mmHg',
      '120/80',
      '90/60',
      'Caring family support; excellence of recovery noted',
      'Near total occlusion of LAD 400001',
    ];

    test('scrub keeps every false-positive line as written', () {
      for (final l in falsePositives) {
        expect(FieldRelevanceClassifier.scrub(l), l, reason: l);
      }
    });

    test('identifiers, phone, e-mail, URL and real page markers are still cut out', () {
      expect(FieldRelevanceClassifier.scrub('Fever settled. UHID: SYN-1 Review in OPD'), 'Fever settled. Review in OPD');
      expect(FieldRelevanceClassifier.scrub('Call Ph: 044 2222 3333 if breathless'), 'Call if breathless');
      expect(FieldRelevanceClassifier.scrub('Mail help@synthetic-hospital.in for reports'), 'Mail for reports');
      expect(FieldRelevanceClassifier.scrub('See www.synthetic-hospital.in for diet'), 'See for diet');
      expect(FieldRelevanceClassifier.scrub('Results on https://synthetic.example/r/1 tomorrow'), 'Results on tomorrow');
      expect(FieldRelevanceClassifier.scrub('Take rest\nPage 2 of 3\nPg 2\n2 of 3'), 'Take rest');
      expect(FieldRelevanceClassifier.scrub('Take rest Page 2 of 3'), 'Take rest');
      expect(FieldRelevanceClassifier.scrub('UHID:\nTake rest'), 'Take rest');
    });

    test('a record keeps clinical text in every prose field and item', () {
      final notes = falsePositives.join('\n');
      final r = RecordChecks.withoutExcluded(ExtractedRecord(
        type: const ExtractedField.found(DocumentType.dischargeSummary),
        diagnosis: const ExtractedField.found('Post op platelet count 150000'),
        notes: ExtractedField.found('$notes\nMRN: 55501'),
        followUpInstructions: const ExtractedField.found('Certified fit to resume duty'),
        discharge: const ExtractedDischarge(
          hospitalCourse: ExtractedField.found('Patient was stable.In view of fever, antibiotics were continued.'),
          examination: ExtractedField.found('BP 120/80 mmHg\nST elevation; troponin 1.2; platelets 210000'),
          items: [
            ExtractedItem(DischargeItem(
                kind: DischargeItemKind.investigation,
                text: 'Platelets 210000',
                detail: 'Post op platelet count 150000')),
            ExtractedItem(DischargeItem(kind: DischargeItemKind.followUpInstruction, text: 'Certified fit to resume duty')),
          ],
        ),
      ));
      expect(r.diagnosis.value, 'Post op platelet count 150000');
      expect(r.notes.value, notes, reason: 'only the identifier is cut out');
      expect(r.followUpInstructions.value, 'Certified fit to resume duty');
      expect(r.discharge.hospitalCourse.value, 'Patient was stable.In view of fever, antibiotics were continued.');
      expect(r.discharge.examination.value, 'BP 120/80 mmHg\nST elevation; troponin 1.2; platelets 210000');
      expect(r.discharge.items.map((i) => (i.value.text, i.value.detail)), [
        ('Platelets 210000', 'Post op platelet count 150000'),
        ('Certified fit to resume duty', null),
      ]);
    });

    test('line rules: web, address and page shapes are narrow', () {
      for (final l in ['Patient was stable.In view of fever', 'Hb 9.2 g/dl.On day 3', 'Dose 2.In the evening',
        'Post op platelet count 150000', 'ST elevation; troponin 1.2; platelets 210000', '120/80', '90/60']) {
        expect(FieldRelevanceClassifier.line(l).excluded, isFalse, reason: l);
      }
      expect(FieldRelevanceClassifier.line('2/3').reason, RelevanceReason.pageNumber, reason: 'a footer line alone');
      expect(FieldRelevanceClassifier.line('PIN: 603100').reason, RelevanceReason.address);
      expect(FieldRelevanceClassifier.line('testvale-synthetic.in').reason, RelevanceReason.contactDetail);
      expect(FieldRelevanceClassifier.field('Ratio', '2/3').excluded, isFalse, reason: 'never a page number in a value');
      expect(FieldRelevanceClassifier.field('BP', '120/80').excluded, isFalse);
    });

    test('other details: pH, notes, comments, status and a year are not excluded', () {
      expect(FieldRelevanceClassifier.field('pH', '6.5').excluded, isFalse);
      expect(FieldRelevanceClassifier.field('Ph', '044 2222 3333').reason, RelevanceReason.contactDetail);
      for (final l in ['Note', 'Comments', 'Interpretation', 'Status', 'Pathologist']) {
        expect(FieldRelevanceClassifier.field(l, 'Mild anaemia').excluded, isFalse, reason: l);
      }
      expect(FieldRelevanceClassifier.field('Past surgery', 'Appendicectomy (2018)').excluded, isFalse);
      expect(FieldRelevanceClassifier.field('Reference', 'ADA Guidelines 2018').excluded, isTrue);
      expect(FieldRelevanceClassifier.field('Remarks', 'Smith et al').excluded, isTrue);
      expect(FieldRelevanceClassifier.field('Remarks', 'Certified fit to resume duty').excluded, isFalse);
    });

    test('an identifier value never swallows the lab value after it', () {
      expect(stripHospitalIdentifiers('Lab No: 2345 150 mg/dL'), '150 mg/dL');
      expect(stripHospitalIdentifiers('Lab No: 2345 150 mg/dl fasting'), '150 mg/dl fasting');
      expect(redactHospitalIdentifiers('HOSP NO: 0900 123 456'), 'HOSP NO: $removedIdentifier');
      expect(FieldRelevanceClassifier.scrub('Lab No: 2345 150 mg/dL'), '150 mg/dL');
    });

    test('a stand-alone attribute inside Examination keeps the lines after it in the section', () {
      final r = run('SYNTHETIC TEST DATA\nTestville Hospital\nDISCHARGE SUMMARY\nPatient Name: Synthetic Person\n'
          'DOA: 01.02.2026\nDOD: 05.02.2026\nDiagnosis:\n1. Community acquired pneumonia\n'
          'General Examination:\nPulse 88/min\nWeight: 62 kg\nConscious, oriented, afebrile\n'
          'Advice:\nReview after 1 week\n');
      expect(r.discharge.examination.value, contains('Conscious, oriented, afebrile'));
      expect(r.discharge.examination.value, isNot(contains('Weight')));
      expect(others(r)['Weight'], '62 kg');
    });
  });

  test('logs carry no identifiers or document text', () {
    final logs = <String>[];
    final original = debugPrint;
    debugPrint = (String? m, {int? wrapWidth}) => logs.add(m ?? '');
    try {
      run('SYNTHETIC TEST DATA\nTestville Hospital\nDISCHARGE SUMMARY\nHOSP NO: 0900123456\nUHID: SYN-UHID-1\n'
          'Patient Name: Synthetic Person\nBlood Group: B+\n');
    } finally {
      debugPrint = original;
    }
    final joined = logs.join('\n');
    for (final s in ['0900123456', 'SYN-UHID-1', 'Synthetic Person', 'B+']) {
      expect(joined, isNot(contains(s)));
    }
  });
}
