import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/data/mlkit_ocr_engine.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/local_verifier.dart';
import 'package:medrecords/features/processing/domain/reconciliation_service.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';

/// Local verifier and reconciliation: whitelisted corrections only, every
/// other doubt left to the user, both readings kept. Synthetic values.
void main() {
  ExtractedRecord labs(List<ExtractedItem<LabResult>> rows, {DateTime? date}) => ExtractedRecord(
        type: const ExtractedField.found(DocumentType.labReport),
        date: date == null ? const ExtractedField.missing() : ExtractedField.found(date),
        labResults: rows,
      );
  ExtractedItem<LabResult> row(String name, String? value, {String? unit = 'mg/dL', String? range, String? reason}) =>
      ExtractedItem(
        LabResult(testName: name, value: value, unit: unit, referenceRange: range, page: 1),
        uncertainReason: reason,
      );
  TextExtractionResult ocr(String text) => TextExtractionResult(text: text, method: ExtractionMethod.ocr, pageCount: 1);

  const service = ReconciliationService();

  group('wrong label-value association (swapped rows)', () {
    const text = 'BUN 1.0 mg/dL 7-20\nCreatinine 15 mg/dL 0.6-1.2';

    test('two neighbouring results that fit only each other\'s printed range are swapped back', () {
      final r = service.reconcile(
        labs([row('BUN', '1.0', range: '7-20'), row('Creatinine', '15', range: '0.6-1.2')], date: DateTime(2026, 10, 1)),
        extraction: ocr(text),
      );
      expect(r.record.labResults.map((i) => (i.value.testName, i.value.value)), [('BUN', '15'), ('Creatinine', '1.0')]);
      expect(r.record.labResults.every((i) => !i.isUncertain), isTrue);
      final bun = r.reviews['lab:bun#0.value']!;
      expect((bun.status, bun.originalValue, bun.finalValue, bun.reason, bun.method, bun.page),
          (FieldReviewStatus.autoCorrected, '1.0', '15', VerifierRule.swappedRows, 'local_verifier:swapped_rows', 1));
      expect(bun.evidenceText, 'BUN 1.0 mg/dL 7-20');
      expect(bun.userAction, isNull, reason: 'automatic, never user_verified');
    });

    test('no swap when only one row is out of range, units differ, pages differ or the pair is ambiguous', () {
      ReconciledRecord run(List<ExtractedItem<LabResult>> rows) => service.reconcile(labs(rows), extraction: ocr(text));
      // One row in range.
      expect(run([row('BUN', '10', range: '7-20'), row('Creatinine', '15', range: '0.6-1.2')]).autoCorrected, isEmpty);
      // Units differ.
      expect(run([row('BUN', '1.0', range: '7-20'), row('Creatinine', '15', unit: 'umol/L', range: '0.6-1.2')]).autoCorrected,
          isEmpty);
      // Different pages.
      final other = ExtractedItem(const LabResult(testName: 'Creatinine', value: '15', unit: 'mg/dL', referenceRange: '0.6-1.2', page: 2));
      expect(run([row('BUN', '1.0', range: '7-20'), other]).autoCorrected, isEmpty);
      // Open range: never a swap.
      expect(run([row('BUN', '1.0', range: '7-20'), row('Creatinine', '15', range: '<1.2')]).autoCorrected, isEmpty);
      // A row fitting two neighbours: ambiguous.
      expect(
        run([
          row('A', '1.0', range: '7-20'),
          row('B', '15', range: '0.6-1.2'),
          row('C', '1.1', range: '7-20'),
        ]).autoCorrected,
        isEmpty,
      );
    });

    test('a row with a second reading is never swapped', () {
      final r = service.reconcile(
        labs([
          ExtractedItem(
            const LabResult(testName: 'BUN', value: '1.0', unit: 'mg/dL', referenceRange: '7-20', page: 1),
            uncertainReason: 'differs',
            alternatives: const {'value': '15'},
            alternativeSource: SuggestionSource.cloud,
          ),
          row('Creatinine', '15', range: '0.6-1.2'),
        ]),
        extraction: ocr(text),
      );
      expect(r.autoCorrected, isEmpty);
      final bun = r.reviews['lab:bun#0.value']!;
      expect((bun.status, bun.originalValue, bun.suggestedValue, bun.suggestionSource),
          (FieldReviewStatus.conflicting, '1.0', '15', SuggestionSource.cloud));
    });
  });

  group('single-token fixes', () {
    test('O for 0, l for 1 and a decimal comma, only against a numeric printed range', () {
      expect(LocalVerifier.fixGlyphs('1O.5'), '10.5');
      expect(LocalVerifier.fixGlyphs('l.2'), '1.2');
      expect(LocalVerifier.fixGlyphs('13,5'), '13.5');
      expect(LocalVerifier.fixGlyphs('13,500'), isNull, reason: 'thousands, not a decimal comma');
      expect(LocalVerifier.fixGlyphs('Positive'), isNull);
      expect(LocalVerifier.fixGlyphs('Ol'), isNull, reason: 'no digit at all');
      final r = service.reconcile(labs([row('Hb', '1O.5', unit: 'g/dL', range: '12-15')]), extraction: ocr('Hb 1O.5 g/dL 12-15'));
      expect(r.record.labResults.single.value.value, '10.5');
      expect(r.reviews['lab:hb#0.value']!.reason, VerifierRule.ocrGlyph);
      // Without a numeric range nothing is changed.
      final none = service.reconcile(labs([row('Hb', '1O.5', unit: 'g/dL')]), extraction: ocr('Hb 1O.5 g/dL'));
      expect(none.record.labResults.single.value.value, '1O.5');
    });

    test('unit text: a final L read as I', () {
      expect(LocalVerifier.fixUnit('mg/dI'), 'mg/dL');
      expect(LocalVerifier.fixUnit('mmol/I'), 'mmol/L');
      expect(LocalVerifier.fixUnit('uIU/mI'), 'uIU/mL');
      expect(LocalVerifier.fixUnit('mg/dL'), isNull);
      expect(LocalVerifier.fixUnit('IU'), isNull);
      final r = service.reconcile(labs([row('Glucose', '96', unit: 'mg/dI', range: '70-110')]),
          extraction: ocr('Glucose 96 mg/dI 70-110'));
      expect(r.record.labResults.single.value.unit, 'mg/dL');
      expect(r.reviews['lab:glucose#0.unit']!.originalValue, 'mg/dI');
    });
  });

  group('flags, never corrections', () {
    test('wrong value: a result far outside its own printed range needs the user', () {
      final r = service.reconcile(labs([row('Hb', '131', unit: 'g/dL', range: '12-15')]), extraction: ocr('Hb 131 g/dL 12-15'));
      expect(r.record.labResults.single.value.value, '131', reason: 'never changed');
      expect(r.record.labResults.single.isUncertain, isTrue);
      expect(r.reviews['lab:hb#0.value']!.status, FieldReviewStatus.needsReview);
      expect(r.reviews['lab:hb#0.value']!.reason, VerifierRule.farOutsideRange);
    });

    test('missing evidence: a result not on (or right after) its test line needs the user', () {
      final r = service.reconcile(
        labs([row('TSH', '4.2', unit: 'uIU/mL', range: '0.4-4.0')]),
        extraction: ocr('TSH uIU/mL 0.4-4.0\nNotes\nPage total 4.2'),
      );
      expect(r.reviews['lab:tsh#0.value']!.reason, VerifierRule.noRowEvidence);
      expect(r.record.labResults.single.isUncertain, isTrue);
      // A wrapped row (result on the next line) is fine.
      final ok = service.reconcile(
        labs([row('TSH', '4.2', unit: 'uIU/mL', range: '0.4-4.0')]),
        extraction: ocr('TSH\n4.2 uIU/mL 0.4-4.0'),
      );
      expect(ok.reviews, isEmpty);
    });

    test('a line the OCR engine was unsure about needs the user', () {
      final layout = MlKitOcrEngine.rowsInReadingOrder(const [
        OcrLine('Hb', left: 0, top: 0, right: 40, bottom: 10, confidence: 0.4),
        OcrLine('13.1', left: 100, top: 1, right: 140, bottom: 11, confidence: 0.9),
      ]);
      expect(layout.single.text, 'Hb 13.1');
      expect(layout.single.confidence, 0.4);
      final r = service.reconcile(
        labs([row('Hb', '13.1', unit: null)]),
        extraction: TextExtractionResult(text: 'Hb 13.1', method: ExtractionMethod.ocr, pageCount: 1, layout: layout),
      );
      expect(r.reviews['lab:hb#0.value']!.reason, VerifierRule.lowConfidence);
    });

    test('unresolved conflict: neither reading written is unreadable, both written is conflicting', () {
      final r = service.reconcile(
        ExtractedRecord(
          type: const ExtractedField.found(DocumentType.labReport),
          doctor: const ExtractedField.uncertain('Dr. A', reason: 'x', alternative: 'Dr. B', alternativeSource: SuggestionSource.cloud),
          hospital: const ExtractedField.uncertain('Clinic', reason: 'x', unreadable: true),
        ),
        extraction: ocr('Dr. A\nDr. B'),
      );
      expect(r.reviews['doc.doctor']!.status, FieldReviewStatus.conflicting);
      expect((r.reviews['doc.doctor']!.originalValue, r.reviews['doc.doctor']!.suggestedValue), ('Dr. A', 'Dr. B'));
      expect(r.record.doctor.value, 'Dr. A', reason: 'neither reading is picked; the field stays uncertain');
      expect(r.record.doctor.isUncertain, isTrue);
      expect(r.reviews['doc.hospital']!.status, FieldReviewStatus.unreadable);
      expect(r.missing, containsAll(['doc.date', 'doc.labResults']));
    });

    test('a clean, written row has no review', () {
      final r = service.reconcile(labs([row('Hb', '13.1', unit: 'g/dL', range: '12-15')], date: DateTime(2026)),
          extraction: ocr('Hb 13.1 g/dL 12-15'));
      expect(r.reviews, isEmpty);
      expect(r.missing, isEmpty);
    });
  });

  test('the field escalator is a no-op by default (cloud use on hold)', () async {
    expect(await const NoopFieldEscalator().resolve([const EscalationRequest(fieldKey: 'doc.date', issue: 'unreadable')]),
        isEmpty);
  });
}
