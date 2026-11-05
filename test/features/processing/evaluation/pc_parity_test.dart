import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/processing/domain/evaluation/benchmark_evaluator.dart';
import 'package:medrecords/features/processing/domain/evaluation/run_comparison.dart';

/// The in-app evaluator reproduces the PC benchmark scripts.
///
/// test/fixtures/evaluation holds SYNTHETIC ground truths in both
/// annotation formats (discharge = DOC-001 format, lab = DOC-002 format)
/// and a phone-only and a hybrid prediction for each. pc_metrics.json and
/// pc_rows.json are the output of the UNCHANGED benchmark/evaluate.py and
/// benchmark/evaluate_lab.py run on exactly these files (copied into a
/// scratch tree as DOC-001 / DOC-002 with `--suffix phone|hybrid`).
void main() {
  Map<String, Object?> load(String name) =>
      (jsonDecode(File('test/fixtures/evaluation/$name').readAsStringSync()) as Map).cast<String, Object?>();
  final pc = load('pc_metrics.json');
  final pcRows = load('pc_rows.json');

  void same(Metrics m, Map<String, Object?> want) {
    expect(
      [m.evaluated, m.correct, m.incorrect, m.missing, m.tp, m.fp, m.fn, m.accuracy, m.precision, m.recall, m.f1],
      [
        want['evaluated'], want['correct'], want['incorrect'], want['missing'], want['TP'], want['FP'], want['FN'], //
        want['accuracy'], want['precision'], want['recall'], want['f1'],
      ],
    );
    if (want.containsKey('extra')) expect(m.extra, want['extra']);
  }

  for (final run in ['phone', 'hybrid']) {
    test('discharge format, $run: same metrics and per-field results as evaluate.py', () {
      final e = BenchmarkEvaluator.evaluate(load('discharge_gt.json'), load('discharge_$run.json'));
      expect(e.format, GroundTruthFormat.discharge);
      final want = (pc['discharge_$run']! as Map).cast<String, Object?>();
      same(e.normalized, (want['normalized']! as Map).cast());
      same(e.strict, (want['strict']! as Map).cast());
      final rows = (pcRows['discharge_$run']! as Map).cast<String, Object?>();
      expect({for (final r in e.rows) r.field: [r.normalized.code, r.strict.code]}, rows);
    });

    test('lab format, $run: same metrics and per-field results as evaluate_lab.py', () {
      final e = BenchmarkEvaluator.evaluate(load('lab_gt.json'), load('lab_$run.json'));
      expect(e.format, GroundTruthFormat.lab);
      same(e.normalized, ((pc['lab_$run']! as Map)['normalized']! as Map).cast());
      final rows = (pcRows['lab_$run']! as Map).cast<String, Object?>();
      expect({for (final r in e.rows) r.field: r.normalized.code}, rows);
    });
  }

  test('phone vs hybrid: per-field classes and the lost / corrected counts', () {
    final gt = load('discharge_gt.json');
    final c = RunComparison(
      phone: BenchmarkEvaluator.evaluate(gt, load('discharge_phone.json')),
      hybrid: BenchmarkEvaluator.evaluate(gt, load('discharge_hybrid.json')),
    );
    ComparisonClass of(String f) => c.fields.firstWhere((x) => x.field == f).kind;
    expect(of('Document heading'), ComparisonClass.onlyPhone, reason: 'hybrid lost the title');
    expect(of('DEPT'), ComparisonClass.onlyPhone);
    expect(of('Procedure findings'), ComparisonClass.onlyHybrid);
    expect(of('NAME'), ComparisonClass.correctBoth);
    expect(of('CAG'), ComparisonClass.missingBoth);
    expect(of('ON EXAMINATION / BP'), ComparisonClass.wrongBoth);
    expect(c.fields.any((f) => f.field == 'HOSP NO'), isFalse, reason: 'excluded by design');
    expect(c.phoneCorrectLostByHybrid, 2);
    expect(c.phoneWrongCorrectedByHybrid, c.count(ComparisonClass.onlyHybrid));
    expect(c.phoneCorrectLostByHybrid - c.phoneWrongCorrectedByHybrid,
        c.phoneMetrics.correct - c.hybridMetrics.correct);
  });

  test('uncertain values are scored like any other and counted separately', () {
    final e = BenchmarkEvaluator.evaluate(load('discharge_gt.json'), load('discharge_hybrid.json'));
    final dept = e.rows.firstWhere((r) => r.field == 'DEPT');
    expect((dept.predUncertain, dept.normalized), (true, FieldOutcome.incorrect));
    expect(e.normalized.uncertain, e.rows.where((r) => r.predUncertain).length);
    expect(e.normalized.uncertainRate, e.normalized.uncertain / e.normalized.evaluated);
    final lab = BenchmarkEvaluator.evaluate(load('lab_gt.json'), load('lab_hybrid.json')).normalized;
    expect(lab.uncertain, greaterThan(0));
  });

  test('metric definitions: missing / incorrect rates and micro-averaged totals', () {
    final a = BenchmarkEvaluator.evaluate(load('lab_gt.json'), load('lab_phone.json')).normalized;
    final b = BenchmarkEvaluator.evaluate(load('discharge_gt.json'), load('discharge_phone.json')).normalized;
    expect(a.missingRate, a.missing / a.evaluated);
    expect(a.incorrectRate, a.incorrect / a.evaluated);
    final t = AggregateMetrics([a, b]);
    expect(t.evaluated, a.evaluated + b.evaluated);
    expect(t.accuracy, (a.correct + b.correct) / (a.evaluated + b.evaluated));
    expect(t.precision, (a.correct + b.correct) / (a.correct + b.correct + a.fp + b.fp));
    expect(t.recall, (a.correct + b.correct) / (a.correct + b.correct + a.fn + b.fn));
  });

  test('an unknown ground-truth file is refused', () {
    expect(() => BenchmarkEvaluator.evaluate({'x': 1}, const {}), throwsFormatException);
  });
}
