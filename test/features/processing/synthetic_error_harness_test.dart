import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/domain/page_quality.dart';
import 'package:medrecords/features/processing/domain/page_verification.dart';
import 'package:medrecords/features/processing/domain/reconciliation_service.dart';

/// SYNTHETIC ERROR-INJECTION HARNESS (not a benchmark).
///
/// Errors are injected into synthetic OCR readings of synthetic lab
/// reports; the "cloud reader" is simulated. It measures only how the
/// reconciliation RULES treat a reading, under two simulated readers:
/// - "faithful": always reads the truth;
/// - "noisy": misreads 20% of values (seeded, deterministic).
/// It says nothing about real OCR or real Gemini accuracy; those need
/// real documents and a live service.
void main() {
  const tests = [
    ('Haemoglobin', '13.1', 'g/dL', '13.5 - 17.5'),
    ('BUN', '15', 'mg/dL', '7 - 20'),
    ('Creatinine', '1.1', 'mg/dL', '0.6 - 1.2'),
    ('Sodium', '140', 'mmol/L', '135 - 145'),
    ('Potassium', '4.2', 'mmol/L', '3.5 - 5.1'),
    ('TSH', '2.45', 'uIU/mL', '0.4 - 4.0'),
  ];

  String inject(String kind, String v, Random rnd) => switch (kind) {
        'decimal' => v.contains('.') ? v.replaceFirst('.', '') : '${v.substring(0, v.length - 1)}.${v[v.length - 1]}',
        'digit' => v.replaceFirst(RegExp(r'\d'), '${(int.parse(RegExp(r'\d').firstMatch(v)![0]!) + 1 + rnd.nextInt(7)) % 10}'),
        _ => v,
      };

  test('synthetic: injected value errors vs the reconciliation rules', () {
    final rnd = Random(42);
    final results = <String, Map<String, int>>{};
    for (final reader in ['faithful', 'noisy']) {
      final c = results[reader] = {
        'injected': 0, 'flagged': 0, 'missed': 0, 'clean': 0, 'falseFlags': 0, 'criticalChangedSilently': 0, //
      };
      for (var doc = 0; doc < 200; doc++) {
        final rows = <LabResult>[];
        final truth = <String>[];
        final injected = <bool>[];
        for (final t in tests) {
          final kind = const ['none', 'none', 'decimal', 'digit'][rnd.nextInt(4)];
          final ocr = inject(kind, t.$2, rnd);
          rows.add(LabResult(testName: t.$1, value: ocr, unit: t.$3, referenceRange: t.$4, page: 1));
          truth.add(t.$2);
          injected.add(ocr != t.$2);
        }
        final record = ExtractedRecord(
          type: const ExtractedField.found(DocumentType.labReport),
          labResults: [for (final r in rows) ExtractedItem(r)],
        );
        final keys = FieldKeys.labRowKeys(rows.map((r) => r.testName));
        final targets = [
          for (final (i, r) in rows.indexed)
            FieldTarget(fieldKey: FieldKeys.lab(keys[i], 'value'), value: r.value, rowId: 'p1r$i', critical: true),
        ];
        final fields = [
          for (final (i, t) in targets.indexed)
            () {
              final misread = reader == 'noisy' && rnd.nextDouble() < 0.2;
              final seen = misread ? inject('digit', truth[i], rnd) : truth[i];
              final same = CloudCheckReconciler.sameValue(t.fieldKey, t.value, seen);
              return FieldCheck(
                fieldKey: t.fieldKey,
                status: same ? FieldCheckStatus.matches : FieldCheckStatus.differs,
                imageValue: seen,
                box: const PageBox(100, 100, 900, 130),
              );
            }(),
        ];
        final out = CloudCheckReconciler.apply(
          record,
          const {},
          plans: [PagePlan(page: 1, scope: CheckScope.page, fields: targets)],
          checks: [PageCheck(page: 1, readability: 'clear', fields: fields)],
        );
        for (final (i, t) in targets.indexed) {
          final rev = out.reviews[t.fieldKey]!;
          final flagged = rev.status.isOpen;
          if (out.record.labResults[i].value.value != rows[i].value) c['criticalChangedSilently'] = c['criticalChangedSilently']! + 1;
          if (injected[i]) {
            c['injected'] = c['injected']! + 1;
            c[flagged ? 'flagged' : 'missed'] = c[flagged ? 'flagged' : 'missed']! + 1;
          } else {
            c['clean'] = c['clean']! + 1;
            if (flagged) c['falseFlags'] = c['falseFlags']! + 1;
          }
        }
      }
    }
    // ignore: avoid_print
    print('SYNTHETIC harness (simulated readers; not real OCR/Gemini accuracy): $results');
    // Invariants, not accuracy claims:
    for (final c in results.values) {
      expect(c['criticalChangedSilently'], 0, reason: 'critical values are never changed automatically');
    }
    expect(results['faithful']!['missed'], 0, reason: 'a faithful reader flags every injected value error');
    expect(results['faithful']!['falseFlags'], 0);
    expect(results['noisy']!['missed'], greaterThanOrEqualTo(0));
  });
}
