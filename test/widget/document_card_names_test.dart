import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/widgets/document_card.dart';
import 'package:medrecords/features/trends/domain/lab_values.dart';

// Synthetic data only.
void main() {
  test('printed test names become readable; codes kept', () {
    expect(displayTestName('UREA. , SERUM'), 'Urea');
    expect(displayTestName('BLOOD UREA NITROGEN , SERUM'), 'BUN (Blood Urea Nitrogen)');
    expect(displayTestName('.eGFR - ESTIMATED GLOMERULAR FILTRATION RATE , SERUM'), 'eGFR (Estimated Glomerular Filtration Rate)');
    expect(displayTestName('BUN / CREATININE RATIO'), 'BUN / Creatinine Ratio');
    expect(displayTestName('A/G RATIO'), 'A/G Ratio (Albumin/Globulin Ratio)');
    expect(displayTestName('PROTEIN, TOTAL'), 'Protein, Total');
    expect(displayTestName('HbA1c'), 'HbA1c (Glycated Haemoglobin)');
    expect(displayTestName('Haemoglobin'), 'Haemoglobin');
  });

  test('a lab report card has no test values (they are in Health Insights)', () {
    final doc = MedicalDocument(
      id: 1,
      type: DocumentType.labReport,
      title: 'Lab Report',
      fileRef: 'x',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026),
      labResults: const [
        LabResult(testName: 'UREA. , SERUM', value: '18.60', unit: 'mg/dL', referenceRange: '17-49'),
        LabResult(testName: 'CREATININE', value: '0.66', unit: 'mg/dL', referenceRange: '0.5-1'),
        LabResult(testName: 'CREATININE , SERUM', value: '0.66', unit: 'mg/dL', referenceRange: '0.5-1'),
        LabResult(testName: 'SODIUM', value: '150', unit: 'mmol/L', referenceRange: '136-145'),
        LabResult(testName: 'POTASSIUM', value: '4.7', unit: 'mmol/L', referenceRange: '3.5-5.1'),
      ],
    );
    expect(documentSummaryLines(doc), isEmpty);
    final content = DocumentCardContent.of(doc);
    expect(content.summary, isEmpty);
    expect(content.semanticLabel, isNot(contains('18.60')));
    expect(content.semanticLabel, isNot(contains('Urea')));
  });
}
