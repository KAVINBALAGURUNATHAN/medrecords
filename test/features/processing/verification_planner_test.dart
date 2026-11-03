import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/page_quality.dart';
import 'package:medrecords/features/processing/domain/page_verification.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/processing/domain/verification_planner.dart';

/// What the cloud check is asked about, per mode. Synthetic values.
void main() {
  LayoutRow row(String text, int page, double top) =>
      LayoutRow(text, page: page, lines: [OcrLine(text, left: 100, top: top, right: 900, bottom: top + 40, confidence: 0.95)]);

  final layout = [
    row('City Lab', 1, 50),
    row('Haemoglobin 13.1 g/dL 13.5 - 17.5', 1, 200),
    row('Creatinine 1.1 mg/dL 0.6 - 1.2', 1, 300),
    row('Remarks: normal', 2, 200),
  ];
  final extraction = TextExtractionResult(
    text: layout.map((r) => r.text).join('\n'),
    method: ExtractionMethod.ocr,
    pageCount: 2,
    layout: layout,
    pageSizes: const {1: OcrImageSize(1000, 1400), 2: OcrImageSize(1000, 1400)},
  );
  ExtractedRecord record(DocumentType type) => ExtractedRecord(
        type: ExtractedField.found(type),
        hospital: const ExtractedField.found('City Lab'),
        labResults: const [
          ExtractedItem(LabResult(testName: 'Haemoglobin', value: '13.1', unit: 'g/dL', referenceRange: '13.5 - 17.5', page: 1)),
          ExtractedItem(LabResult(testName: 'Creatinine', value: '1.1', unit: 'mg/dL', referenceRange: '0.6 - 1.2', page: 1)),
        ],
      );

  test('text from a PDF is exact: nothing is sent', () {
    final p = VerificationPlanner.plan(
      mode: VerificationMode.high,
      extraction: const TextExtractionResult(text: 'x', method: ExtractionMethod.pdfText, pageCount: 1),
      record: record(DocumentType.labReport),
    );
    expect(p.isEmpty, isTrue);
    expect(p.textFromPdf, isTrue);
  });

  test('economy: a clear page with no doubtful value is not sent', () {
    final p = VerificationPlanner.plan(mode: VerificationMode.economy, extraction: extraction, record: record(DocumentType.labReport));
    expect(p.isEmpty, isTrue);
  });

  test('economy: a doubtful value is sent as a region with that value only', () {
    final p = VerificationPlanner.plan(
      mode: VerificationMode.economy,
      extraction: extraction,
      record: record(DocumentType.labReport),
      reviews: {
        'lab:creatinine#0.value': const FieldReview(fieldKey: 'lab:creatinine#0.value', status: FieldReviewStatus.needsReview),
      },
    );
    expect(p.pages, hasLength(1));
    final page = p.pages.single;
    expect(page.scope, CheckScope.regions);
    expect(page.fields.map((f) => f.fieldKey), contains('lab:creatinine#0.value'));
    expect(page.fields.map((f) => f.fieldKey), isNot(contains('lab:haemoglobin#0.value')));
    expect(page.fields.firstWhere((f) => f.fieldKey == 'lab:creatinine#0.value').rowId, 'p1r2');
    expect(page.regions, isNotEmpty, reason: 'the value row box');
    expect(page.reasons, contains('doubtful_value'));
  });

  test('economy: a blurry page is sent whole', () {
    final p = VerificationPlanner.plan(
      mode: VerificationMode.economy,
      extraction: extraction,
      record: record(DocumentType.labReport),
      quality: {2: const PageQualityReport(page: 2, issues: {PageIssue.blurry})},
    );
    expect(p.pages.single.page, 2);
    expect(p.pages.single.scope, CheckScope.page);
    expect(p.pages.single.reasons, contains('blurry'));
  });

  test('balanced: every page of a lab report is checked in full with its values', () {
    final p = VerificationPlanner.plan(mode: VerificationMode.balanced, extraction: extraction, record: record(DocumentType.labReport));
    expect(p.pages.map((x) => (x.page, x.scope)), [(1, CheckScope.page), (2, CheckScope.page)]);
    final keys = p.pages.first.fields.map((f) => f.fieldKey).toList();
    expect(keys, containsAll(['lab:haemoglobin#0.value', 'lab:haemoglobin#0.unit', 'lab:creatinine#0.range', 'doc.hospital']));
    expect(p.pages.first.fields.firstWhere((f) => f.fieldKey == 'lab:haemoglobin#0.value').critical, isTrue);
    expect(p.pages.first.fields.firstWhere((f) => f.fieldKey == 'doc.hospital').critical, isFalse);
  });

  test('balanced: a clear bill is not sent', () {
    final p = VerificationPlanner.plan(mode: VerificationMode.balanced, extraction: extraction, record: record(DocumentType.invoice));
    expect(p.isEmpty, isTrue);
  });

  test('high: every page', () {
    final p = VerificationPlanner.plan(mode: VerificationMode.high, extraction: extraction, record: record(DocumentType.invoice));
    expect(p.pages, hasLength(2));
    expect(p.pages.every((x) => x.reasons.contains('mode_high')), isTrue);
  });

  test('more pages than can be sent: the rest are counted, doubtful pages first', () {
    final many = [for (var i = 1; i <= 8; i++) row('Line $i', i, 100)];
    final x = TextExtractionResult(text: 'x', method: ExtractionMethod.ocr, pageCount: 8, layout: many);
    final p = VerificationPlanner.plan(
      mode: VerificationMode.high,
      extraction: x,
      record: record(DocumentType.labReport),
      quality: {8: const PageQualityReport(page: 8, issues: {PageIssue.blurry})},
    );
    expect(p.pages, hasLength(6));
    expect(p.pagesNotChecked, 2);
    expect(p.pages.map((x) => x.page), contains(8));
  });

  test('critical fields', () {
    expect(CriticalFields.isCritical('lab:hb#0.value'), isTrue);
    expect(CriticalFields.isCritical('med:paracetamol#0.dosage'), isTrue);
    expect(CriticalFields.isCritical('doc.date'), isTrue);
    expect(CriticalFields.isCritical('doc.diagnosis'), isTrue);
    expect(CriticalFields.isCritical('doc.followUpInstructions'), isTrue);
    expect(CriticalFields.isCritical('doc.allergies'), isTrue);
    expect(CriticalFields.isCritical('doc.doctor'), isFalse);
    expect(CriticalFields.isCritical('doc.hospital'), isFalse);
  });

  test('the cache signature changes with what is asked', () {
    const a = PagePlan(page: 1, scope: CheckScope.regions, regions: [PageBox(1, 2, 3, 4)]);
    const b = PagePlan(page: 1, scope: CheckScope.regions, regions: [PageBox(1, 2, 3, 5)]);
    expect(a.signature, isNot(b.signature));
    expect(const PagePlan(page: 1, scope: CheckScope.page).signature, 'page');
  });
}
