import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/page_grouping.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';

// Synthetic page texts only. Never real patient documents.
const _labPage1 = '''
SYNTHETIC DIAGNOSTICS
LABORATORY REPORT
Patient Name: Synthetic Asha
Date: 12/03/2026
Haemoglobin 13.2 g/dL 12.0 - 15.0
Page 1 of 2''';

const _labPage2 = '''
Platelet count 2.5 lakh/cumm 1.5 - 4.0
Total WBC count 7200 /cumm 4000 - 11000
Page 2 of 2''';

const _continuation = '''
Serum creatinine 0.9 mg/dL 0.6 - 1.1
Blood urea 24 mg/dL 15 - 40
End of report''';

const _rxOtherPatient = '''
PRESCRIPTION
Patient Name: Synthetic Ravi Kumar
Date: 02/01/2026
Tab. Synthetic 5 mg 1-0-1''';

const _labOnOtherDay = '''
LABORATORY REPORT
Patient Name: Synthetic Asha
Date: 20/05/2026
Haemoglobin 12.1 g/dL 12.0 - 15.0''';

void main() {
  test('one image: nothing to ask', () {
    final g = analyzePageGrouping([_labPage1]);
    expect(g.mustAsk, isFalse);
    expect(g.duplicates, isEmpty);
  });

  test('pages of one report (Page 1 of 2, Page 2 of 2) are one document', () {
    expect(analyzePageGrouping([_labPage1, _labPage2]).mustAsk, isFalse);
  });

  test('no printed page numbers: a continuation page without its own header is one document', () {
    final g = analyzePageGrouping([_labPage1.replaceAll('Page 1 of 2', ''), _continuation]);
    expect(g.mustAsk, isFalse);
  });

  test('unrelated reports picked together: the user is asked', () {
    final g = analyzePageGrouping([_labPage1, _rxOtherPatient]);
    expect(g.mustAsk, isTrue);
  });

  test('different patients across pages are never grouped silently', () {
    final g = analyzePageGrouping([_labPage1.replaceAll('Page 1 of 2', ''), _rxOtherPatient.replaceAll('PRESCRIPTION', '')]);
    expect(g.reasons, contains(PageGroupingReason.differentPatients));
  });

  test('same patient and lab but two complete reports on different days: asked, not grouped', () {
    final g = analyzePageGrouping([_labPage1.replaceAll('Page 1 of 2', ''), _labOnOtherDay]);
    expect(g.mustAsk, isTrue);
    expect(g.reasons, contains(PageGroupingReason.differentDates));
  });

  test('page numbers that do not run in order are a reason to ask', () {
    final g = analyzePageGrouping([_labPage1, _labPage2.replaceAll('Page 2 of 2', 'Page 1 of 3')]);
    expect(g.reasons, contains(PageGroupingReason.pageNumbers));
  });

  test('duplicate pages: the same file or near-identical text is flagged', () {
    expect(analyzePageGrouping([_labPage1, _labPage2, _labPage2]).duplicates, [(3, 2)]);
    expect(analyzePageGrouping(['a', 'b'], pageHashes: ['x', 'x']).duplicates, [(2, 1)]);
  });

  test('printedPageNumber reads "Page x of n" and "Page x/n"', () {
    expect(printedPageNumber('foo Page 2 of 3'), (2, 3));
    expect(printedPageNumber('PAGE 1/2'), (1, 2));
    expect(printedPageNumber('Page 4 of 3'), isNull);
    expect(printedPageNumber('no numbers'), isNull);
  });

  test('fields spread across pages are read from the joined text, each value keeping its page', () {
    final joined = DocumentProcessingService.joinExtractions(const [
      TextExtractionResult(text: _labPage1, method: ExtractionMethod.ocr, pageCount: 1),
      TextExtractionResult(text: _labPage2, method: ExtractionMethod.ocr, pageCount: 1),
    ]);
    expect(joined.pageCount, 2);
    expect(joined.pageStartLines, hasLength(2));
    final record = const RuleBasedMedicalExtractor().extractRecord(
      joined.text,
      const DocumentClassifier().classify(joined.text),
      context: ExtractionContext(fromOcr: true, pageStartLines: joined.pageStartLines),
    );
    expect(record.patientName.value, contains('Synthetic Asha'));
    final labs = {for (final l in record.labResults) l.value.testName.toLowerCase(): l.value.page};
    expect(labs.entries.where((e) => e.key.contains('haemoglobin')).single.value, 1);
    expect(labs.entries.where((e) => e.key.contains('platelet')).single.value, 2);
  });
}
