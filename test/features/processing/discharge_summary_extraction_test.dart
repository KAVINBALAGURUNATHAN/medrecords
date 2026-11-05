import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/hospital_identifiers.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/medical_label_registry.dart';

/// Discharge summaries: two SYNTHETIC layouts (fictional patients, doctors
/// and hospitals) read by label and section words only.
String fixture(String name) => File('test/fixtures/synthetic_text/$name.txt').readAsStringSync();

ExtractedRecord run(String text, {ExtractionContext context = const ExtractionContext()}) {
  final c = const DocumentClassifier().classify(text);
  return const RuleBasedMedicalExtractor().extractRecord(text, c, context: context);
}

List<DischargeItem> items(ExtractedRecord r, DischargeItemKind kind) => [for (final i in r.discharge.of(kind)) i.value];

/// A small discharge summary with [body] under a heading.
String summary(String body) => 'SYNTHETIC TEST DATA\nTestville Hospital\nDISCHARGE SUMMARY\n'
    'Patient Name: Synthetic Person\n$body\n';

void main() {
  final cardio = fixture('2024-06-24_discharge_summary_cardiology');
  final surgery = fixture('2026-03-17_discharge_card_surgery');

  group('classification', () {
    test('both layouts and the older fixture are discharge summaries', () {
      for (final t in [cardio, surgery, fixture('2026-06-20_discharge_summary')]) {
        final c = const DocumentClassifier().classify(t);
        expect(c.type, DocumentType.dischargeSummary);
        expect(c.confident, isTrue);
      }
    });

    test('title variants', () {
      for (final title in ['DISCHARGE SUMMARY', 'Discharge Summary', 'Discharge Card', 'SUMMARY OF DISCHARGE']) {
        final c = const DocumentClassifier()
            .classify('Testville Hospital\n$title\nPatient Name: Synthetic\nDOA: 01.02.2026\nDOD: 05.02.2026');
        expect(c.type, DocumentType.dischargeSummary, reason: title);
      }
    });

    test('prescriptions and lab reports are not taken for discharge summaries', () {
      expect(const DocumentClassifier().classify(fixture('2026-09-15_prescription_dr_arjun_menon')).type,
          DocumentType.prescription);
      expect(const DocumentClassifier().classify(fixture('2026-09-15_lab_report_cbc_lipid')).type,
          DocumentType.labReport);
    });

    test('canonical id discharge_summary; the stored name is unchanged', () {
      expect(DocumentType.dischargeSummary.canonicalId, 'discharge_summary');
      expect(DocumentType.dischargeSummary.name, 'dischargeSummary');
      expect(DocumentType.fromId('discharge_summary'), DocumentType.dischargeSummary);
      expect(DocumentType.fromId('dischargeSummary'), DocumentType.dischargeSummary);
      expect(DocumentType.fromName('dischargeSummary'), DocumentType.dischargeSummary);
      expect(DocumentType.labReport.canonicalId, 'lab_report');
      expect(DocumentType.fromId('nope'), isNull);
    });
  });

  group('layout A (colon labels, numbered lists, cardiology)', () {
    final r = run(cardio);
    final d = r.discharge;

    test('patient, hospital, department, ward', () {
      expect(r.type.value, DocumentType.dischargeSummary);
      expect(r.patientName.value, 'Synthetic Kumar');
      expect(r.patientAge.value, '58');
      expect(r.patientSex.value, 'M');
      expect(r.hospital.value, 'Testvale Heart Institute');
      expect(r.department.value, 'Cardiology');
      expect(d.ward.value, 'CCU');
    });

    test('consultant from its label, never the letterhead doctors', () {
      expect(r.doctor.value, 'Dr. Synthia Rao');
      expect(r.doctor.isFound, isTrue);
      expect(r.doctorRole, 'Consultant');
    });

    test('admission and discharge dates kept apart; DOD is the document date', () {
      expect(d.admissionDate.value, DateTime(2024, 6, 20));
      expect(d.admissionDate.isFound, isTrue);
      expect(d.dischargeDate.value, DateTime(2024, 6, 24));
      expect(r.date.value, DateTime(2024, 6, 24));
      expect(r.dateKind, DocumentDateKind.discharge);
    });

    test('diagnoses as a list (numbered and ";"), stage final', () {
      final dx = items(r, DischargeItemKind.diagnosis);
      expect(dx.map((i) => i.text),
          ['Coronary artery disease', 'LBBB', 'Type 2 diabetes mellitus', 'Hypertension']);
      expect(dx.every((i) => i.stage == DiagnosisStage.finalDiagnosis), isTrue);
      expect(d.of(DischargeItemKind.diagnosis).every((i) => !i.isUncertain), isTrue, reason: 'LBBB is unambiguous');
    });

    test('brief history and H/O history are separate from the diagnosis', () {
      expect(d.briefHistory.value, 'Chest pain for 15 days');
      expect(d.pastHistory.value, "Parkinson's disease");
      expect(items(r, DischargeItemKind.diagnosis).map((i) => i.text), isNot(contains(contains('Parkinson'))));
      expect(d.presentingComplaints.value, 'Chest pain on exertion, breathlessness');
    });

    test('examination, vitals, course and condition', () {
      expect(d.examination.value, 'CVS: S1 S2 heard, no murmur');
      expect(d.vitals.value, 'BP 130/80 mmHg, PR 82/min');
      expect(d.hospitalCourse.value, startsWith('Managed medically'));
      expect(d.dischargeCondition.value, 'Stable');
    });

    test('CAG: one procedure, its date separate from its findings', () {
      final p = items(r, DischargeItemKind.procedure);
      expect(p, hasLength(1));
      expect(p.single.text, 'CAG');
      expect(p.single.date, DateTime(2024, 6, 21));
      expect(p.single.detail, 'Minimal CAD; slow flow in LAD and RCA');
    });

    test('ECG and ECHO findings; text investigations; numeric rows stay lab results', () {
      expect(items(r, DischargeItemKind.echo).single.detail, 'EF 60%, no RWMA');
      expect(items(r, DischargeItemKind.ecg).single.detail, 'Sinus rhythm, LBBB');
      final inv = items(r, DischargeItemKind.investigation);
      expect(inv.map((i) => (i.text, i.detail)), [('Chest X-ray', 'No active lesion')]);
      expect(r.labResults.map((l) => l.value.testName), contains('Haemoglobin'));
    });

    test('discharge medicines with dose, frequency, route and duration as printed', () {
      final meds = [for (final m in r.medicines) m.value];
      expect(meds.map((m) => m.name), [contains('Aspirin'), contains('Atorvastatin')]);
      expect(meds.first.route, 'PO');
      expect(meds.last.route, isNull, reason: 'no route printed');
    });

    test('follow-up instructions as a list', () {
      expect(items(r, DischargeItemKind.followUpInstruction).map((i) => i.text),
          ['Low salt diet', 'Review after 1 week in Cardiology OPD']);
    });

    test('hospital identifiers are not read', () {
      expect(r.notes.value ?? '', isNot(contains('SYN-0042')));
      expect(r.title.value ?? '', isNot(contains('SYN-0042')));
    });
  });

  group('layout B (headings in capitals, no colons, "under Dr.")', () {
    final r = run(surgery);
    final d = r.discharge;

    test('type, patient, consultant from "Admitted under"', () {
      expect(r.type.value, DocumentType.dischargeSummary);
      expect(r.patientName.value, 'Synthetic Lakshmi');
      expect(r.hospital.value, isNot('Synthetic Lakshmi'));
      expect(r.doctor.value, 'Dr. Synth Kumaran');
      expect(r.doctorSourceLabel, 'Under');
    });

    test('dates in other formats (with time, month names)', () {
      expect(d.admissionDate.value, DateTime(2026, 3, 13));
      expect(d.dischargeDate.value, DateTime(2026, 3, 17));
      expect(r.followUpDate.value, DateTime(2026, 3, 24));
    });

    test('provisional and final diagnoses keep their kind', () {
      final dx = items(r, DischargeItemKind.diagnosis);
      expect(dx.map((i) => (i.text, i.stage)), [
        ('Acute calculous cholecystitis', DiagnosisStage.finalDiagnosis),
        ('Anaemia', DiagnosisStage.finalDiagnosis),
        ('Acute cholecystitis', DiagnosisStage.provisional),
      ]);
    });

    test('procedure with its date and findings', () {
      final p = items(r, DischargeItemKind.procedure).single;
      expect(p.text, 'Laparoscopic cholecystectomy');
      expect(p.date, DateTime(2026, 3, 14));
      expect(p.detail, 'Gall bladder with multiple calculi');
    });

    test('sections and follow-up list', () {
      expect(d.presentingComplaints.value, 'Pain in right upper abdomen for 5 days\nwith vomiting');
      expect(d.pastHistory.value, 'No significant past history');
      expect(d.examination.value, 'Afebrile, pallor present');
      expect(d.dischargeCondition.value, 'Stable');
      expect(items(r, DischargeItemKind.investigation).single.text, 'USG Abdomen');
      expect(items(r, DischargeItemKind.followUpInstruction).map((i) => i.text),
          ['Review on 24/03/2026 in Surgery OPD', 'Suture removal on day 10']);
    });
  });

  group('labels and edge cases', () {
    test('regression labels: DOA / Date of Admission / DOD / Discharged On', () {
      expect(run(summary('DOA: 20.06.2024')).discharge.admissionDate.value, DateTime(2024, 6, 20));
      expect(run(summary('Date of Admission: 20/06/2024')).discharge.admissionDate.value, DateTime(2024, 6, 20));
      expect(run(summary('DOD: 20.06.2024')).discharge.dischargeDate.value, DateTime(2024, 6, 20));
      expect(run(summary('Discharged On: 20-06-2024')).discharge.dischargeDate.value, DateTime(2024, 6, 20));
      expect(run(summary('D.O.A. : 20 . 06 . 2024')).discharge.admissionDate.value, DateTime(2024, 6, 20),
          reason: 'odd spacing and dots');
    });

    test('Diagnosis: LBBB; ambiguous and unknown abbreviations are kept and flagged', () {
      final ok = run(summary('Diagnosis: LBBB')).discharge.of(DischargeItemKind.diagnosis).single;
      expect((ok.value.text, ok.isUncertain), ('LBBB', false));
      final ar = run(summary('Diagnosis: AR')).discharge.of(DischargeItemKind.diagnosis).single;
      expect((ar.value.text, ar.isUncertain), ('AR', true));
      final xyz = run(summary('Diagnosis: QXZ')).discharge.of(DischargeItemKind.diagnosis).single;
      expect((xyz.value.text, xyz.isUncertain), ('QXZ', true));
      expect(MedicalLabelRegistry.expansion('MR'), isNull);
      expect(MedicalLabelRegistry.expansion('MR', echoContext: true), 'Mitral regurgitation');
      expect(MedicalLabelRegistry.expansion('LV', echoContext: true), isNull);
    });

    test('missing labels stay missing (nothing guessed)', () {
      final r = run(summary('Final Diagnosis: Viral fever'));
      final d = r.discharge;
      for (final f in [d.admissionDate, d.dischargeDate, d.ward, d.briefHistory, d.pastHistory, d.vitals]) {
        expect(f.isMissing, isTrue);
      }
      expect(r.discharge.of(DischargeItemKind.procedure), isEmpty);
    });

    test('conflicting discharge dates and a day/month that could be swapped are uncertain', () {
      final c = run(summary('DOD: 24.06.2024\nDate of Discharge: 25.06.2024')).discharge.dischargeDate;
      expect(c.isUncertain, isTrue);
      final s = run(summary('DOD: 04.06.2024')).discharge.dischargeDate;
      expect((s.value, s.isUncertain), (DateTime(2024, 6, 4), true));
    });

    test('unclear OCR characters make a value uncertain', () {
      final r = run(summary('Brief History: Chest pa?n for 1? days'),
          context: const ExtractionContext(fromOcr: true, ocrQuality: 0.9));
      expect(r.discharge.briefHistory.isUncertain, isTrue);
    });

    test('OCR line breaks: a wrapped diagnosis line joins its item', () {
      final dx = run(summary('Final Diagnosis:\n1. Acute coronary syndrome with\nmild LV dysfunction\n2. Dyslipidaemia'))
          .discharge
          .of(DischargeItemKind.diagnosis);
      expect(dx.map((i) => i.value.text), ['Acute coronary syndrome with mild LV dysfunction', 'Dyslipidaemia']);
    });

    test('the hospital name is never the patient name', () {
      final r = run('Testville Hospital\nDISCHARGE SUMMARY\nDOA: 01.02.2026\nDOD: 05.02.2026\nDiagnosis: Fever');
      expect(r.patientName.isMissing, isTrue);
    });

    test('letterhead doctors are not the consultant; several named on its label -> uncertain', () {
      final none = run('Testville Hospital\nDr. A Synth MD | Dr. B Fict MS | Dr. C Plac MD\nDISCHARGE SUMMARY\n'
          'Patient Name: Synthetic Person\nDOA: 01.02.2026\nDOD: 05.02.2026\nDiagnosis: Fever');
      expect(none.type.value, DocumentType.dischargeSummary);
      expect(none.doctor.isMissing, isTrue);
      final two = run(summary('Consultant: Dr. A Synth / Dr. B Fict\nDOD: 05.02.2026'));
      expect(two.doctor.isUncertain, isTrue);
    });

    test('Referred by stays a referring doctor', () {
      final r = run(summary('Referred by: Dr. Ref Synth\nDOD: 15.02.2026'));
      expect(r.doctor.value, 'Dr. Ref Synth');
      expect(r.doctorRole, 'Referring doctor');
    });

    test('DOS is a procedure date only in a surgical context', () {
      final s = run(summary('Procedure Done: Appendicectomy\nDOS: 15.02.2026\nPost-op period uneventful'));
      expect(s.discharge.of(DischargeItemKind.procedure).single.value.date, DateTime(2026, 2, 15));
      final n = run(summary('Procedure Done: Endoscopy\nDOS: 15.02.2026'));
      expect(n.discharge.of(DischargeItemKind.procedure).single.value.date, isNull);
    });
  });

  group('hospital identifiers', () {
    test('labelled values are redacted, other text kept', () {
      const text = 'UHID: SYN-0042-77 IP No: IP/24/1234\nMRD No : 556677\nPatient ID SYN-000123\n'
          'Hb 13.2 g/dL\nOP No. 12345 Reg. No. FIC-2215\nVisit ID: V-77';
      final out = redactHospitalIdentifiers(text);
      for (final id in ['SYN-0042-77', 'IP/24/1234', '556677', 'SYN-000123', '12345', 'FIC-2215', 'V-77']) {
        expect(out, isNot(contains(id)));
      }
      expect(out, contains('Hb 13.2 g/dL'));
      expect(out, contains('UHID: [removed]'));
      expect(redactHospitalIdentifiers('Ward 3 bed 12, no IP mentioned'), 'Ward 3 bed 12, no IP mentioned');
    });

    test('an identifier with dots inside is removed whole; a sentence dot stays', () {
      expect(redactHospitalIdentifiers('UHID/MR No : SYN1.0042001234\nVisit ID : SYNV47'),
          'UHID/MR No : [removed]\nVisit ID : [removed]');
      expect(redactHospitalIdentifiers('Reg. No. A.12.345 Hb 13.2 g/dL'), 'Reg. No. [removed] Hb 13.2 g/dL');
      expect(redactHospitalIdentifiers('Seen under UHID 12345. Review later.'), 'Seen under UHID [removed]. Review later.');
      expect(stripHospitalIdentifiers('UHID/MR No : SYN1.0042001234'), isNot(contains('0042001234')));
    });

    test('a tail left by the old rule after the placeholder is removed; repeat changes nothing', () {
      const old = 'UHID/MR No : [removed].0042001234\nHb 13.2 g/dL';
      final once = redactHospitalIdentifiers(old);
      expect(once, 'UHID/MR No : [removed]\nHb 13.2 g/dL');
      expect(redactHospitalIdentifiers(once), once);
    });
  });
}
