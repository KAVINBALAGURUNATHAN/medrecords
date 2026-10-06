import 'dart:math';

import 'package:drift/drift.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';

/// Inserts [count] synthetic documents (no real data) straight into [db],
/// each with [labsPerDoc] lab rows, some medicines and extracted text.
/// Deterministic for a given [seed]. Used by the search parity test and
/// the list benchmark.
Future<void> insertSyntheticRecords(
  AppDatabase db, {
  int count = 500,
  int labsPerDoc = 20,
  int seed = 7,
}) async {
  final rnd = Random(seed);
  T pick<T>(List<T> xs) => xs[rnd.nextInt(xs.length)];

  const types = DocumentType.values;
  const doctors = ['Dr. Test Kumar', 'Dr. Synthetic Rao', 'Dr.SELF', 'Dr. Meena Test', null];
  const hospitals = ['Test General Hospital', 'Synthetic Diagnostics', 'சோதனை மருத்துவமனை', null];
  const tests = [
    'Haemoglobin', 'Creatinine', 'HbA1c', 'Fasting Glucose', 'TSH', 'Platelet Count', 'ESR', //
    'Total Cholesterol', 'LDL Cholesterol', 'HDL Cholesterol', 'Triglycerides', 'Urea', 'Sodium',
    'Potassium', 'SGPT', 'SGOT', 'Vitamin D', 'Vitamin B12', 'Serum Calcium', 'Uric Acid', 'WBC Count',
  ];
  const medicines = ['Paracetamol 500', 'Metformin 500', 'Amlodipine 5', 'Atorvastatin 10', 'Pantoprazole 40'];
  const textBits = [
    'Sample collected at the synthetic lab. Reference ranges as printed.',
    'இரத்த பரிசோதனை அறிக்கை. மருத்துவர் ஆலோசனை.',
    'Ferritin pending. Repeat after 3 months.',
    'CAFÉ AU LAIT spots noted. ÉCHOGRAPHIE normal.',
    'Impression: no acute abnormality. Ω resistance unit test.',
    'हीमोग्लोबिन जाँच रिपोर्ट।',
    'Patient advised low salt diet; review with reports.',
  ];

  await db.batch((b) {
    for (var i = 1; i <= count; i++) {
      final type = types[i % types.length];
      final dated = i % 17 != 0;
      final text = StringBuffer('SYNTHETIC REPORT $i\n');
      for (var k = 0; k < 30; k++) {
        text.writeln('${pick(tests).toUpperCase()} ${rnd.nextInt(200)} ${pick(textBits)}');
      }
      b.insert(
        db.documents,
        DocumentsCompanion.insert(
          id: Value(i),
          documentType: type.name,
          title: '${type.label} $i',
          documentDate: Value(dated ? DateTime(2020 + i % 6, 1 + i % 12, 1 + i % 28) : null),
          doctor: Value(pick(doctors)),
          hospital: Value(pick(hospitals)),
          filePath: 'synthetic_${i.toString().padLeft(6, '0')}.pdf',
          fileKind: 'pdf',
          createdAt: Value(DateTime(2026, 1, 1).add(Duration(minutes: i))),
          patientName: Value(i.isEven ? 'Synthetic Asha' : 'Synthetic Ravi'),
          diagnosis: Value(i % 5 == 0 ? 'Type 2 diabetes (synthetic)' : null),
          notes: Value(i % 9 == 0 ? 'குறிப்பு $i' : null),
          extractedText: Value(i % 11 == 0 ? null : text.toString()),
        ),
      );
      for (var k = 0; k < labsPerDoc; k++) {
        b.insert(
          db.labResults,
          LabResultsCompanion.insert(
            documentId: i,
            position: k,
            testName: tests[(i + k) % tests.length],
            value: Value('${rnd.nextInt(300) / 10}'),
            unit: const Value('mg/dL'),
            referenceRange: const Value('1 - 10'),
          ),
        );
      }
      if (type == DocumentType.prescription || i % 4 == 0) {
        for (var k = 0; k < 3; k++) {
          b.insert(
            db.medicines,
            MedicinesCompanion.insert(documentId: i, position: k, name: medicines[(i + k) % medicines.length]),
          );
        }
      }
    }
  });
}

/// Queries used by the parity test and the benchmark: test names, medicine
/// names, doctors, hospitals, Tamil and Hindi text, words found only in the
/// extracted text, non-ASCII capitals, multi-word and no-match queries.
const syntheticQueries = [
  'haemoglobin', 'HbA1c', 'metformin', 'Paracetamol 500', 'kumar', 'Dr.SELF', 'synthetic diagnostics', //
  'மருத்துவமனை', 'இரத்த', 'குறிப்பு', 'हीमोग्लोबिन', 'ferritin', 'café', 'échographie', 'ω',
  'report 12', 'diabetes', 'lab report', 'nothing-matches-this', 'vitamin d',
];
