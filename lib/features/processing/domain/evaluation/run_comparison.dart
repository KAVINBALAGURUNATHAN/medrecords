import 'benchmark_evaluator.dart';

/// How one field fared in the phone-only run vs the hybrid run.
enum ComparisonClass {
  correctBoth,
  onlyPhone,
  onlyHybrid,
  wrongBoth,
  missingBoth;
}

class FieldComparison {
  const FieldComparison({required this.category, required this.field, this.phone, this.hybrid, required this.kind});

  final String category, field;
  final FieldResult? phone, hybrid;
  final ComparisonClass kind;
}

/// DEVELOPER / EVALUATION ONLY: phone-only vs hybrid on one document,
/// both scored against the same ground truth with [BenchmarkEvaluator]
/// (normalized results, as in the PC reports). Rows excluded by the
/// scoring rules (identifiers removed by design) are left out.
class RunComparison {
  RunComparison({required this.phone, required this.hybrid}) : fields = _compare(phone, hybrid);

  final DocumentEvaluation phone;
  final DocumentEvaluation hybrid;
  final List<FieldComparison> fields;

  Metrics get phoneMetrics => phone.normalized;
  Metrics get hybridMetrics => hybrid.normalized;

  int count(ComparisonClass c) => fields.where((f) => f.kind == c).length;

  /// Correct on the phone, not correct after the cloud reading.
  int get phoneCorrectLostByHybrid => count(ComparisonClass.onlyPhone);

  /// Not correct on the phone, correct after the cloud reading.
  int get phoneWrongCorrectedByHybrid => count(ComparisonClass.onlyHybrid);

  static List<FieldComparison> _compare(DocumentEvaluation a, DocumentEvaluation b) {
    final byB = {for (final r in b.rows) r.field: r};
    final keys = <String>[
      for (final r in a.rows) r.field,
      for (final r in b.rows)
        if (!a.rows.any((x) => x.field == r.field)) r.field,
    ];
    final byA = {for (final r in a.rows) r.field: r};
    final out = <FieldComparison>[];
    for (final k in keys) {
      final pa = byA[k], pb = byB[k];
      final oa = pa?.normalized, ob = pb?.normalized;
      if (oa == FieldOutcome.excluded || ob == FieldOutcome.excluded) continue;
      final ca = oa == FieldOutcome.correct, cb = ob == FieldOutcome.correct;
      final missA = oa == null || oa == FieldOutcome.missing, missB = ob == null || ob == FieldOutcome.missing;
      final kind = ca && cb
          ? ComparisonClass.correctBoth
          : ca
              ? ComparisonClass.onlyPhone
              : cb
                  ? ComparisonClass.onlyHybrid
                  : missA && missB
                      ? ComparisonClass.missingBoth
                      : ComparisonClass.wrongBoth;
      out.add(FieldComparison(category: (pa ?? pb)!.category, field: k, phone: pa, hybrid: pb, kind: kind));
    }
    return out;
  }
}

/// Totals over several documents (micro-averaged: counts are summed, then
/// the same formulas are applied).
class AggregateMetrics {
  AggregateMetrics(List<Metrics> ms)
      : evaluated = ms.fold(0, (n, m) => n + m.evaluated),
        correct = ms.fold(0, (n, m) => n + m.correct),
        incorrect = ms.fold(0, (n, m) => n + m.incorrect),
        missing = ms.fold(0, (n, m) => n + m.missing),
        extra = ms.fold(0, (n, m) => n + m.extra),
        uncertain = ms.fold(0, (n, m) => n + m.uncertain),
        documents = ms.length;

  final int evaluated, correct, incorrect, missing, extra, uncertain, documents;

  double? get accuracy => evaluated == 0 ? null : correct / evaluated;
  double? get precision => correct + incorrect + extra == 0 ? null : correct / (correct + incorrect + extra);
  double? get recall => correct + incorrect + missing == 0 ? null : correct / (correct + incorrect + missing);
  double? get f1 {
    final p = precision, r = recall;
    if (p == null || r == null) return null;
    return p + r == 0 ? 0 : 2 * p * r / (p + r);
  }

  double? get missingRate => evaluated == 0 ? null : missing / evaluated;
  double? get incorrectRate => evaluated == 0 ? null : incorrect / evaluated;
  double? get uncertainRate => evaluated == 0 ? null : uncertain / evaluated;
}
