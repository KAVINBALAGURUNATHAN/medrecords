import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/rule_based_medical_extractor.dart';

// Next-visit date and time read by the rules. SYNTHETIC text only.

ExtractedRecord run(String text, {DocumentType? as}) {
  final c = const DocumentClassifier().classify(text);
  final cls = as == null ? c : Classification(as, confident: true, scores: const {});
  return const RuleBasedMedicalExtractor().extractRecord(text, cls);
}

String fixture(String name) => File('test/fixtures/synthetic_text/$name.txt').readAsStringSync();

void main() {
  group('parseTimeOfDay', () {
    String? t(String s, {bool labelled = false}) => RuleBasedMedicalExtractor.parseTimeOfDay(s, labelled: labelled)?.time;

    test('reads common written forms', () {
      expect(t('Time: 10:30 AM'), '10:30');
      expect(t('at 4 pm'), '16:00');
      expect(t('16:30 hrs'), '16:30');
      expect(t('11.15 a.m.'), '11:15');
      expect(t('12 noon 12:00 PM'), '12:00');
      expect(t('12:15 am'), '00:15');
      expect(t('Slot: 09:00-09:15'), '09:00');
      expect(t('12/10/2026 10:30'), '10:30', reason: 'the date is skipped');
      expect(t('05-Nov-2026 Time 09:30'), '09:30');
      expect(t('12/10/26 at 11 AM'), '11:00');
      expect(t('10.30', labelled: true), '10:30');
    });

    test('ignores numbers that are not times', () {
      expect(t('Token No: 17'), isNull);
      expect(t('Arrive 15 minutes early'), isNull);
      expect(t('Please come 2 hours before'), isNull);
      expect(t('Booking ID: APT-TEST-0042'), isNull);
      expect(t('Room 4, OPD Block B'), isNull);
      expect(t('Review after 2 weeks'), isNull);
      expect(t('Tab Paracetamol 0.50 g'), isNull, reason: '"0.50" without AM/PM is not a time');
      expect(t('12/10/2026'), isNull);
      expect(t('25:10'), isNull);
      expect(t('13 pm'), isNull);
    });

    test('an early hour without AM/PM is flagged', () {
      expect(RuleBasedMedicalExtractor.parseTimeOfDay('4:30')!.noMeridiem, isTrue);
      expect(RuleBasedMedicalExtractor.parseTimeOfDay('09:30')!.noMeridiem, isFalse);
      expect(RuleBasedMedicalExtractor.parseTimeOfDay('4:30 PM')!.noMeridiem, isFalse);
    });
  });

  group('appointment slips', () {
    test('fixture: date is the next visit and the labelled time is read', () {
      final r = run(fixture('2026-10-10_appointment_confirmation'));
      expect(r.date.value, DateTime(2026, 10, 10), reason: 'document date unchanged');
      expect(r.followUpDate.value, DateTime(2026, 10, 10));
      expect(r.followUpTime.value, '10:30');
      expect(r.followUpTime.isFound, isTrue);
    });

    test('OPD Appointment 05-Nov-2026 Time 09:30', () {
      final r = run('''
Sampletown General Hospital
OPD APPOINTMENT SLIP
Patient: Test Patient
Doctor: Dr. Test Kumar (Cardiology)
OPD Appointment 05-Nov-2026 Time 09:30
Token No: 21''', as: DocumentType.appointment);
      expect(r.followUpDate.value, DateTime(2026, 11, 5));
      expect(r.followUpTime.value, '09:30');
    });

    test('Appointment: 12/10/2026 10:30 (time on the date line)', () {
      final r = run('''
Sampletown Clinic
Appointment confirmed
Patient: Test Patient
Appointment: 15/10/2026 10:30''', as: DocumentType.appointment);
      expect(r.followUpDate.value, DateTime(2026, 10, 15));
      expect(r.followUpTime.value, '10:30');
    });

    test('Reporting time and Slot labels', () {
      final a = run('''
Sampletown Hospital
Appointment date: 20/10/2026
Reporting time: 8:45 AM
Slot: 09:00-09:15''', as: DocumentType.appointment);
      expect(a.followUpDate.value, DateTime(2026, 10, 20));
      expect(a.followUpTime.value, '08:45');
      final b = run('''
Sampletown Hospital
Appointment date: 20/10/2026
Slot: 09:00-09:15''', as: DocumentType.appointment);
      expect(b.followUpTime.value, '09:00');
    });

    test('bilingual slip with a Tamil time prefix', () {
      final r = run('''
ஸ்ரீ முருகன் மருத்துவமனை
SRI MURUGAN HOSPITAL, Madurai
சந்திப்பு சீட்டு / APPOINTMENT SLIP
நோயாளி / Patient : Test
தேதி / Date : 22-10-2026
நேரம் / Time : காலை 10:30 AM
Token No: 17''', as: DocumentType.appointment);
      expect(r.followUpDate.value, DateTime(2026, 10, 22));
      expect(r.followUpTime.value, '10:30');
    });

    test('a time without AM/PM at an early hour is uncertain', () {
      final r = run('''
Sampletown Clinic
Appointment date: 20/10/2026
Time: 4:30''', as: DocumentType.appointment);
      expect(r.followUpTime.value, '04:30');
      expect(r.followUpTime.isUncertain, isTrue);
    });

    test('no time written: time missing', () {
      final r = run('''
Sampletown Clinic
Appointment date: 20/10/2026
Token No: 17''', as: DocumentType.appointment);
      expect(r.followUpDate.value, DateTime(2026, 10, 20));
      expect(r.followUpTime.isMissing, isTrue);
    });
  });

  group('follow-up on prescriptions and visit notes', () {
    test('Review on 12/10/26 at 11 AM', () {
      final r = run('''
Sampletown Clinic
Dr. Test Kumar MBBS
Date: 28/09/2026
Rx
1. Tab Paracetamol 500 mg 1-0-1 x 5 days
Review on 13/10/26 at 11 AM''', as: DocumentType.prescription);
      expect(r.followUpDate.value, DateTime(2026, 10, 13));
      expect(r.followUpTime.value, '11:00');
    });

    test('Next visit: after 2 weeks gives instructions, no date or time', () {
      final r = run('''
Sampletown Clinic
Dr. Test Kumar MBBS
Date: 28/09/2026 10:15 AM
Rx
1. Tab Paracetamol 500 mg 1-0-1 x 5 days
Next visit: after 2 weeks''', as: DocumentType.prescription);
      expect(r.followUpDate.isMissing, isTrue);
      expect(r.followUpTime.isMissing, isTrue, reason: 'the prescription time is not a visit time');
      expect(r.followUpInstructions.value, contains('2 weeks'));
    });

    test('the consultation time on a prescription is never the visit time', () {
      final r = run('''
Sampletown Clinic
Dr. Test Kumar MBBS
Date: 28/09/2026
Time: 10:15 AM
Rx
1. Tab Paracetamol 500 mg 1-0-1 x 5 days
Next visit: 13/10/2026''', as: DocumentType.prescription);
      expect(r.followUpDate.value, DateTime(2026, 10, 13));
      expect(r.followUpTime.isMissing, isTrue);
    });

    test('a labelled visit time is read on a prescription', () {
      final r = run('''
Sampletown Clinic
Dr. Test Kumar MBBS
Date: 28/09/2026
Rx
1. Tab Paracetamol 500 mg 1-0-1 x 5 days
Next visit: 13/10/2026
Appointment time: 5:30 PM''', as: DocumentType.prescription);
      expect(r.followUpTime.value, '17:30');
    });
  });

  group('lab reports never get a visit time', () {
    test('sample collection and report printed times are ignored', () {
      final r = run('''
Sampletown Diagnostics
Patient: Test Patient   Age: 40 Y   Sex: M
Collected on: 12/10/2026 08:15 AM
Reported on: 12/10/2026 04:30 PM
Printed on: 12/10/2026 16:45 hrs
Time: 10:30
Test Result Unit Reference
Haemoglobin 13.5 g/dL 13.0-17.0
Fasting Blood Sugar 98 mg/dL 70-100''', as: DocumentType.labReport);
      expect(r.followUpTime.isMissing, isTrue);
      expect(r.followUpDate.isMissing, isTrue);
    });

    test('a lab report with a next visit date still ignores collection times', () {
      final r = run('''
Sampletown Diagnostics
Patient: Test Patient
Collected on: 12/10/2026 08:15 AM
Reported on: 12/10/2026 04:30 PM
Haemoglobin 13.5 g/dL 13.0-17.0
Next review: 12/01/2027''', as: DocumentType.labReport);
      expect(r.followUpDate.value, isNotNull);
      expect(r.followUpTime.isMissing, isTrue);
    });

    for (final name in ['2025-11-12_lab_report_hba1c', '2026-09-15_lab_report_cbc_lipid', '2026-03-14_lab_report_multipage_chain']) {
      test('fixture $name', () => expect(run(fixture(name)).followUpTime.isMissing, isTrue));
    }
  });
}
