import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/page_quality.dart';
import 'package:medrecords/features/processing/domain/page_verification.dart';
import 'package:medrecords/features/processing/domain/reconciliation_service.dart';

/// Cases A-E of the cloud check with a FAKE verifier reply (no network).
/// Synthetic documents and values only. These tests check the decision
/// rules; they say nothing about how often the real model is right.
void main() {
  const box = PageBox(100, 200, 600, 230);

  ExtractedRecord lab(List<LabResult> rows, {ExtractedField<String> doctor = const ExtractedField.missing()}) => ExtractedRecord(
        type: const ExtractedField.found(DocumentType.labReport),
        doctor: doctor,
        labResults: [for (final r in rows) ExtractedItem(r)],
      );
  const ocrRows = {
    1: [
      OcrRowRef(id: 'p1r0', index: 0, text: 'Dr. Rarnesh Kumar'),
      OcrRowRef(id: 'p1r1', index: 1, text: 'BUN 1.1 mg/dL 7 - 20'),
      OcrRowRef(id: 'p1r2', index: 2, text: 'Creatinine 18 mg/dL 0.6 - 1.2'),
      OcrRowRef(id: 'p1r3', index: 3, text: 'Haemoglobin 131 g/dL 13.5 - 17.5'),
      OcrRowRef(id: 'p1r4', index: 4, text: 'Culture: growth seen'),
    ],
  };
  FieldTarget t(String key, String? value, String row, {bool critical = true}) =>
      FieldTarget(fieldKey: key, value: value, rowId: row, critical: critical);
  PagePlan plan(List<FieldTarget> fields) => PagePlan(page: 1, scope: CheckScope.page, fields: fields);
  CloudCheckResult run(
    ExtractedRecord r,
    List<FieldTarget> fields,
    PageCheck page, {
    Map<String, FieldReview> reviews = const {},
    bool beforeReview = true,
  }) =>
      CloudCheckReconciler.apply(r, reviews, plans: [plan(fields)], checks: [page], ocrRows: ocrRows, beforeReview: beforeReview);

  group('A: agreement', () {
    test('clear OCR, same value, image supports: kept and checked by cloud AI', () {
      final r = lab([const LabResult(testName: 'Haemoglobin', value: '13.1', unit: 'g/dL', page: 1)]);
      final out = run(
        r,
        [t('lab:haemoglobin#0.value', '13.1', 'p1r3')],
        const PageCheck(page: 1, readability: 'clear', fields: [
          FieldCheck(fieldKey: 'lab:haemoglobin#0.value', status: FieldCheckStatus.matches, imageValue: '13.10', box: box),
        ]),
      );
      final rev = out.reviews['lab:haemoglobin#0.value']!;
      expect((rev.status, rev.finalValue, rev.method), (FieldReviewStatus.geminiVerified, '13.1', 'cloud_check'));
      expect(rev.region, '{"page":1,"box":[100,200,600,230]}');
      expect(out.record.labResults.single.isUncertain, isFalse);
      expect(out.open, isEmpty);
    });

    test('low-confidence value the image confirms on a clear page: doubt settled', () {
      final r = ExtractedRecord(
        type: const ExtractedField.found(DocumentType.labReport),
        labResults: const [
          ExtractedItem(LabResult(testName: 'BUN', value: '15', unit: 'mg/dL', page: 1), uncertainReason: 'hard to read'),
        ],
      );
      final out = run(
        r,
        [t('lab:bun#0.value', '15', 'p1r1')],
        const PageCheck(page: 1, readability: 'clear', fields: [
          FieldCheck(fieldKey: 'lab:bun#0.value', status: FieldCheckStatus.matches, imageValue: '15', box: box),
        ]),
        reviews: {'lab:bun#0.value': const FieldReview(fieldKey: 'lab:bun#0.value', status: FieldReviewStatus.needsReview, originalValue: '15')},
      );
      expect(out.reviews['lab:bun#0.value']!.status, FieldReviewStatus.geminiVerified);
      expect(out.record.labResults.single.isUncertain, isFalse);
    });

    test('critical doubtful value on a partly readable page stays with the person (stricter, E)', () {
      final r = ExtractedRecord(
        type: const ExtractedField.found(DocumentType.labReport),
        labResults: const [ExtractedItem(LabResult(testName: 'BUN', value: '15', page: 1), uncertainReason: 'x')],
      );
      final out = run(
        r,
        [t('lab:bun#0.value', '15', 'p1r1')],
        const PageCheck(page: 1, readability: 'partly', fields: [
          FieldCheck(fieldKey: 'lab:bun#0.value', status: FieldCheckStatus.matches, imageValue: '15', box: box),
        ]),
        reviews: {'lab:bun#0.value': const FieldReview(fieldKey: 'lab:bun#0.value', status: FieldReviewStatus.needsReview)},
      );
      expect(out.reviews['lab:bun#0.value']!.status, FieldReviewStatus.needsReview);
      expect(out.record.labResults.single.isUncertain, isTrue);
    });
  });

  group('B: clearly supported correction', () {
    test('non-critical misread (doctor name) is corrected before review, original kept', () {
      final r = lab(const [], doctor: const ExtractedField.found('Rarnesh Kumar'));
      final out = run(
        r,
        [t('doc.doctor', 'Rarnesh Kumar', 'p1r0', critical: false)],
        const PageCheck(page: 1, readability: 'clear', fields: [
          FieldCheck(fieldKey: 'doc.doctor', status: FieldCheckStatus.differs, imageValue: 'Ramesh Kumar', box: box),
        ], rows: [
          RowCheck(id: 'p1r0', status: RowStatus.differs, imageText: 'Dr. Ramesh Kumar'),
        ]),
      );
      expect(out.record.doctor.value, 'Ramesh Kumar');
      final rev = out.reviews['doc.doctor']!;
      expect((rev.status, rev.originalValue, rev.finalValue, rev.suggestionSource, rev.userAction),
          (FieldReviewStatus.autoCorrected, 'Rarnesh Kumar', 'Ramesh Kumar', SuggestionSource.cloud, null));
    });

    test('after saving, the same difference is only a suggestion (saved values never change)', () {
      final r = lab(const [], doctor: const ExtractedField.found('Rarnesh Kumar'));
      final out = run(
        r,
        [t('doc.doctor', 'Rarnesh Kumar', 'p1r0', critical: false)],
        const PageCheck(page: 1, readability: 'clear', fields: [
          FieldCheck(fieldKey: 'doc.doctor', status: FieldCheckStatus.differs, imageValue: 'Ramesh Kumar', box: box),
        ]),
        beforeReview: false,
      );
      expect(out.record.doctor.value, 'Rarnesh Kumar');
      expect((out.reviews['doc.doctor']!.status, out.reviews['doc.doctor']!.suggestedValue),
          (FieldReviewStatus.needsReview, 'Ramesh Kumar'));
    });

    test('no box: not clearly supported, the person decides (D)', () {
      final r = lab(const [], doctor: const ExtractedField.found('Rarnesh Kumar'));
      final out = run(
        r,
        [t('doc.doctor', 'Rarnesh Kumar', 'p1r0', critical: false)],
        const PageCheck(page: 1, readability: 'clear', fields: [
          FieldCheck(fieldKey: 'doc.doctor', status: FieldCheckStatus.differs, imageValue: 'Ramesh Kumar'),
        ]),
      );
      expect(out.reviews['doc.doctor']!.status, FieldReviewStatus.conflicting);
      expect(out.record.doctor.value, 'Rarnesh Kumar');
      expect(out.record.doctor.alternative, 'Ramesh Kumar');
    });
  });

  group('E: critical values are only suggestions', () {
    test('decimal error (131 vs 13.1): suggestion, value unchanged', () {
      final r = lab([const LabResult(testName: 'Haemoglobin', value: '131', unit: 'g/dL', page: 1)]);
      final out = run(
        r,
        [t('lab:haemoglobin#0.value', '131', 'p1r3')],
        const PageCheck(page: 1, readability: 'clear', fields: [
          FieldCheck(fieldKey: 'lab:haemoglobin#0.value', status: FieldCheckStatus.differs, imageValue: '13.1', box: box),
        ]),
      );
      final item = out.record.labResults.single;
      expect(item.value.value, '131');
      expect(item.alternatives['value'], '13.1');
      expect(item.alternativeSource, SuggestionSource.cloud);
      expect(item.isUncertain, isTrue);
      final rev = out.reviews['lab:haemoglobin#0.value']!;
      expect((rev.status, rev.originalValue, rev.suggestedValue), (FieldReviewStatus.needsReview, '131', '13.1'));
    });

    test('swapped BUN / Creatinine: both rows become suggestions, nothing swapped silently', () {
      final r = lab(const [
        LabResult(testName: 'BUN', value: '1.1', unit: 'mg/dL', page: 1),
        LabResult(testName: 'Creatinine', value: '18', unit: 'mg/dL', page: 1),
      ]);
      final out = run(
        r,
        [t('lab:bun#0.value', '1.1', 'p1r1'), t('lab:creatinine#0.value', '18', 'p1r2')],
        const PageCheck(page: 1, readability: 'clear', fields: [
          FieldCheck(fieldKey: 'lab:bun#0.value', status: FieldCheckStatus.differs, imageValue: '18', box: box),
          FieldCheck(fieldKey: 'lab:creatinine#0.value', status: FieldCheckStatus.differs, imageValue: '1.1', box: box),
        ]),
      );
      expect(out.record.labResults.map((i) => (i.value.value, i.alternatives['value'])), [('1.1', '18'), ('18', '1.1')]);
      expect(out.open, hasLength(2));
    });

    test('wrong dosage of a medicine: suggestion for that part only', () {
      const r = ExtractedRecord(
        type: ExtractedField.found(DocumentType.prescription),
        medicines: [ExtractedItem(Medicine(name: 'Tab Metformin', dosage: '5 mg', frequency: 'BD', page: 1))],
      );
      final out = run(
        r,
        [t('med:tab metformin#0.dosage', '5 mg', 'p1r1')],
        const PageCheck(page: 1, readability: 'clear', fields: [
          FieldCheck(fieldKey: 'med:tab metformin#0.dosage', status: FieldCheckStatus.differs, imageValue: '500 mg', box: box),
        ]),
      );
      final m = out.record.medicines.single;
      expect(m.value.dosage, '5 mg');
      expect(m.alternatives, {'dosage': '500 mg'});
      expect(m.isUncertain, isTrue);
    });

    test('wrong label-value association: the row reads otherwise (C)', () {
      final r = lab([const LabResult(testName: 'BUN', value: '18', unit: 'mg/dL', page: 1)]);
      final out = run(
        r,
        [t('lab:bun#0.value', '18', 'p1r1')],
        const PageCheck(
          page: 1,
          readability: 'clear',
          fields: [FieldCheck(fieldKey: 'lab:bun#0.value', status: FieldCheckStatus.matches, imageValue: '18', box: box)],
          rows: [RowCheck(id: 'p1r1', status: RowStatus.differs, imageText: 'BUN 11 mg/dL 7 - 20')],
        ),
      );
      expect(out.reviews['lab:bun#0.value']!.reason, 'cloud_ambiguous:association');
      expect(out.record.labResults.single.isUncertain, isTrue);
    });
  });

  group('C / D / unreadable', () {
    test('both agree but the image is ambiguous (decimal): needs the person', () {
      final r = lab([const LabResult(testName: 'Haemoglobin', value: '13.1', page: 1)]);
      final out = run(
        r,
        [t('lab:haemoglobin#0.value', '13.1', 'p1r3')],
        const PageCheck(page: 1, readability: 'clear', fields: [
          FieldCheck(fieldKey: 'lab:haemoglobin#0.value', status: FieldCheckStatus.matches, imageValue: '13.1', box: box),
        ], ambiguities: [
          Ambiguity(kind: 'decimal', note: 'faint point', fieldKey: 'lab:haemoglobin#0.value'),
        ]),
      );
      expect(out.reviews['lab:haemoglobin#0.value']!.reason, 'cloud_ambiguous:decimal');
      expect(out.reviews['lab:haemoglobin#0.value']!.status, FieldReviewStatus.needsReview);
    });

    test('blurry page, value unreadable: unresolved, never guessed', () {
      final r = lab([const LabResult(testName: 'BUN', value: '15', page: 1)]);
      final out = run(
        r,
        [t('lab:bun#0.value', '15', 'p1r1')],
        const PageCheck(page: 1, readability: 'unreadable', fields: [
          FieldCheck(fieldKey: 'lab:bun#0.value', status: FieldCheckStatus.unreadable),
        ]),
      );
      final rev = out.reviews['lab:bun#0.value']!;
      expect((rev.status, rev.reason, rev.suggestedValue), (FieldReviewStatus.needsReview, 'cloud_unreadable', null));
      expect(out.record.labResults.single.value.value, '15');
    });

    test('a value the person already decided is never touched', () {
      final r = lab([const LabResult(testName: 'BUN', value: '15', page: 1)]);
      const decided = FieldReview(
        fieldKey: 'lab:bun#0.value',
        status: FieldReviewStatus.userVerified,
        userAction: FieldReviewAction.confirmed,
      );
      final out = run(
        r,
        [t('lab:bun#0.value', '15', 'p1r1')],
        const PageCheck(page: 1, fields: [FieldCheck(fieldKey: 'lab:bun#0.value', status: FieldCheckStatus.differs, imageValue: '16')]),
        reviews: {'lab:bun#0.value': decided},
      );
      expect(out.reviews['lab:bun#0.value'], same(decided));
    });
  });

  group('page findings', () {
    test('omitted words / sentences / table rows and cells become findings, never values', () {
      final r = lab(const []);
      final out = run(
        r,
        const [],
        const PageCheck(page: 1, missing: [
          MissingText(text: 'Fasting', kind: 'word', afterRow: 'p1r1'),
          MissingText(text: 'Sample haemolysed; repeat advised.', kind: 'line'),
          MissingText(text: 'Urea 30 mg/dL 15 - 40', kind: 'table_row'),
          MissingText(text: '0.9', kind: 'table_cell'),
          MissingText(text: 'BUN 1.1 mg/dL', kind: 'line'), // already read: dropped
        ]),
      );
      final found = out.reviews.values.where((v) => FieldKeys.isPageFinding(v.fieldKey)).toList();
      expect(found.map((f) => (f.suggestedValue, f.reason)), [
        ('Fasting', 'cloud_missing_text:word'),
        ('Sample haemolysed; repeat advised.', 'cloud_missing_text:line'),
        ('Urea 30 mg/dL 15 - 40', 'cloud_missing_text:table_row'),
        ('0.9', 'cloud_missing_text:table_cell'),
      ]);
      expect(found.every((f) => f.status == FieldReviewStatus.needsReview && f.originalValue == null), isTrue);
      expect(out.record.labResults, isEmpty, reason: 'nothing is added to the record automatically');
    });

    test('a missing negation is flagged as such', () {
      final out = run(
        lab(const []),
        const [],
        const PageCheck(page: 1, rows: [RowCheck(id: 'p1r4', status: RowStatus.differs, imageText: 'Culture: no growth seen')]),
      );
      final f = out.reviews[FieldKeys.pageRow(1, 'p1r4')]!;
      expect((f.reason, f.originalValue, f.suggestedValue),
          ('cloud_missing_negation', 'Culture: growth seen', 'Culture: no growth seen'));
    });
  });

  group('value comparison', () {
    test('numbers as numbers, dates as dates, never 1.1 = 11', () {
      expect(CloudCheckReconciler.sameValue('lab:x#0.value', '13.1', '13.10'), isTrue);
      expect(CloudCheckReconciler.sameValue('lab:x#0.value', '1.1', '11'), isFalse);
      expect(CloudCheckReconciler.sameValue('lab:x#0.value', '<5', '5'), isFalse);
      expect(CloudCheckReconciler.sameValue('doc.date', '2026-03-12', '12/03/2026'), isTrue);
      expect(CloudCheckReconciler.sameValue('doc.date', '2026-03-12', '12 Mar 2026'), isTrue);
      expect(CloudCheckReconciler.sameValue('doc.date', '2026-03-12', '03/12/2026'), isFalse);
      expect(CloudCheckReconciler.sameValue('doc.doctor', 'Dr. A', 'dr. a'), isTrue);
    });

    test('negation detection', () {
      expect(CloudCheckReconciler.hasAddedNegation('Growth seen', 'No growth seen'), isTrue);
      expect(CloudCheckReconciler.hasAddedNegation('No growth seen', 'No growth seen'), isFalse);
    });
  });
}
