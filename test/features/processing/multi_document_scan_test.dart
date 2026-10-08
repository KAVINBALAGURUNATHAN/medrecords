// Scans holding several documents, printed hospital lines and printed
// prescription forms. Synthetic data only: every name, number and address
// is invented.
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/multi_document_hint.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';

import '../../fixtures/multi_document_scan.dart';

ExtractedRecord _extract(String text, {List<int> pageStartLines = const []}) =>
    const RuleBasedMedicalExtractor().extractRecord(
      text,
      const DocumentClassifier().classify(text),
      context: ExtractionContext(fromOcr: true, ocrQuality: textQuality(text), pageStartLines: pageStartLines),
    );

void main() {
  final joined = joinPages(multiDocPages);

  group('scan of three separate documents', () {
    late ExtractedRecord r;
    setUp(() => r = _extract(joined.text, pageStartLines: joined.pageStartLines));

    test('type: prescription, UNCERTAIN because several documents are present', () {
      expect(r.type.value, DocumentType.prescription);
      expect(r.type.isUncertain, isTrue);
      expect(r.type.reason, 'This file seems to contain more than one document (prescription, consultation record)');
    });

    test('hospital: the page-1 printed name, UNCERTAIN because several hospitals are named', () {
      expect(r.hospital.value, 'SUNRISE SPECIALITY HOSPITALS PVT.LTD.');
      expect(r.hospital.isUncertain, isTrue);
      expect(r.hospital.reason, RuleBasedMedicalExtractor.severalHospitalsReason);
      expect(joined.text, contains(r.hospital.value), reason: 'grounded: exactly as printed');
    });

    test('doctor: UNCERTAIN, several doctors; a speciality is never a name', () {
      expect(r.doctor.isUncertain, isTrue);
      expect(r.doctor.reason, contains('Several doctors'));
      expect(r.doctor.value, isNot('ENT Surgeon'));
    });

    test('nothing invented: no date, patient or medicines', () {
      expect(r.date.isMissing, isTrue);
      expect(r.patientName.isMissing, isTrue);
      expect(r.medicines, isEmpty);
    });

    test('multi-document hint', () {
      expect(looksLikeSeveralDocuments(joined.text, joined.pageStartLines), isTrue);
    });
  });

  group('classifier', () {
    Classification c(String text) => const DocumentClassifier().classify(text);

    test('a heading merged with the logo line still counts', () {
      final r = c('Testville\nPRESCRIPTION Testville Super Speciality Hospital\nDate\nDrug Dosage\nR\nDr. A. Testdoc');
      expect(r.type, DocumentType.prescription);
      expect(r.confident, isTrue);
    });

    test('a printed prescription form with no medicines read is a prescription', () {
      final r = c('Testville Clinic\nName\nMorning Noon Evening Night\nDrug Dosage\nR\n'
          '1. Please file all reports & Prescription\nSignature with Seal');
      expect(r.type, DocumentType.prescription);
      expect(r.confident, isTrue);
    });

    test('prescription and consultation record on separate pages: several documents', () {
      final r = c(joinPages(['PRESCRIPTION\nDrug Dosage\nR', 'CONSULTATION RECORD\nName\nB.P.:']).text);
      expect(r.severalDocuments, isTrue);
      expect(r.confident, isFalse);
      expect(r.type, DocumentType.prescription);
      expect(r.documentHeadings, ['prescription', 'consultation record']);
    });

    test('a heading word inside a sentence is not a heading', () {
      final r = c('Testville Clinic\nPrescription given for five days was continued as advised by the doctor today.\n'
          'CONSULTATION RECORD');
      expect(r.severalDocuments, isFalse);
    });

    test('one document with one heading is unaffected', () {
      expect(c('Laboratory Report\nHaemoglobin 13.1 g/dL 12.0 - 15.0\nReference range').severalDocuments, isFalse);
    });
  });

  group('printed hospital lines', () {
    String? name(String line) => RuleBasedMedicalExtractor.hospitalNameOnLine(line);

    test('accepted, as printed', () {
      expect(name('SUNRISE SPECIALITY HOSPITALS PVT.LTD.'), 'SUNRISE SPECIALITY HOSPITALS PVT.LTD.');
      expect(name('Lakeview Super Specıalty Hospital'), 'Lakeview Super Specıalty Hospital');
      expect(name('Lakeview Super Spfcality Hostal'), 'Lakeview Super Spfcality Hostal');
      expect(name('PRESCRIPTION Lakeview Super Speciality Hospital'), 'Lakeview Super Speciality Hospital');
      expect(name('* Testville Nursing Home *'), 'Testville Nursing Home');
      expect(name('Testville Diagnostics'), 'Testville Diagnostics');
    });

    test('rejected: instructions, labels, addresses, contact lines, half logos', () {
      for (final line in [
        '1. Please file all reports & Prescription',
        'Please file all reports & Prescription at Testville Hospital',
        'Name of referring Doctor and his Remarks:',
        'Name of referring Hospital',
        'HOSPITAL NO. RESP..',
        'No.1/23, Old Test Road, Testnagar, Chennai - 600 000. 24/7',
        'Testville Hospital, 12 Test Road',
        'admin@testvillehospital.example',
        'www.testvillehospital.example',
        'Testville Hospital Ph 9000 000 000',
        'SPECIALITY HOSPITALS',
        '150099 SPECIALITY HOSPITALS',
        'Consult the doctor in case of any doubt at the hospital',
      ]) {
        expect(name(line), isNull, reason: line);
      }
    });

    test('the same hospital misread on several pages is one hospital', () {
      final text = joinPages([
        'Lakeview Super Speciality Hospital\nCONSULTATION RECORD',
        'Lakeview Super Spfcality Hostal\nNotes',
      ]);
      final r = _extract(text.text, pageStartLines: text.pageStartLines);
      expect(r.hospital.value, 'Lakeview Super Speciality Hospital');
      expect(r.hospital.reason, isNot(RuleBasedMedicalExtractor.severalHospitalsReason));
      expect(looksLikeSeveralDocuments(text.text, text.pageStartLines), isFalse);
    });

    test('a single-page document is never flagged as several documents', () {
      expect(looksLikeSeveralDocuments(multiDocPage1, const [1]), isFalse);
    });
  });
}
