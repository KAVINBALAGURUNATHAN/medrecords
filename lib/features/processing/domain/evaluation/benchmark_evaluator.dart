/// DEVELOPER / EVALUATION ONLY. Scores a stored extraction (in the
/// [ExtractionJson] prediction shape) against a verbatim ground-truth
/// annotation, with exactly the rules of the PC benchmark scripts:
/// benchmark/evaluate.py (discharge summary annotation, "DOC-001 format")
/// and benchmark/evaluate_lab.py (lab report annotation, "DOC-002
/// format"). Same field list, matching, normalisation, exclusions and
/// counting (TP = correct; a wrong value = FP + FN; missing = FN; lab rows
/// not in the annotation = EXTRA = FP). test/features/processing/
/// evaluation/pc_parity_test.dart checks the numbers equal the PC
/// scripts' on synthetic inputs.
///
/// Uncertain values: scored like any other value (the value the review
/// screen shows is what is scored, as on the PC), and in addition
/// reported per row ([FieldResult.predUncertain]) so they can be counted
/// separately.
library;

enum FieldOutcome {
  correct('CORRECT'),
  incorrect('INCORRECT'),
  missing('MISSING'),
  extra('EXTRA'),
  excluded('EXCLUDED');

  const FieldOutcome(this.code);
  final String code;
}

/// Which annotation format a ground-truth file is.
enum GroundTruthFormat {
  discharge,
  lab;

  /// Null when [gt] is neither format.
  static GroundTruthFormat? detect(Map<String, Object?> gt) {
    if (gt['lab_results'] is List && gt['patient_details'] is Map) return lab;
    if (gt['sections'] is List && gt['patient_details'] is Map) return discharge;
    return null;
  }
}

class FieldResult {
  const FieldResult({
    required this.category,
    required this.field,
    this.groundTruth,
    this.prediction,
    required this.normalized,
    FieldOutcome? strict,
    this.predUncertain = false,
    this.note,
  }) : strict = strict ?? normalized;

  final String category, field;
  final String? groundTruth, prediction;

  /// Normalized result (the headline result; lab scoring has only one).
  final FieldOutcome normalized;
  final FieldOutcome strict;

  /// The scored value was marked uncertain for the user.
  final bool predUncertain;
  final String? note;
}

class Metrics {
  const Metrics({
    required this.evaluated,
    required this.correct,
    required this.incorrect,
    required this.missing,
    this.extra = 0,
    this.accuracy,
    this.precision,
    this.recall,
    this.f1,
    this.uncertain = 0,
    this.uncertainCorrect = 0,
  });

  final int evaluated, correct, incorrect, missing, extra;
  final double? accuracy, precision, recall, f1;

  /// Scored rows whose value was marked uncertain (and how many of those
  /// were correct).
  final int uncertain, uncertainCorrect;

  int get tp => correct;
  int get fp => incorrect + extra;
  int get fn => incorrect + missing;
  double? get missingRate => evaluated == 0 ? null : missing / evaluated;
  double? get incorrectRate => evaluated == 0 ? null : incorrect / evaluated;
  double? get uncertainRate => evaluated == 0 ? null : uncertain / evaluated;

  Map<String, Object?> toJson() => {
        'evaluated': evaluated,
        'correct': correct,
        'incorrect': incorrect,
        'missing': missing,
        'extra': extra,
        'accuracy': accuracy,
        'precision': precision,
        'recall': recall,
        'f1': f1,
      };
}

/// Python's round(x, 4) for the values these metrics produce.
double _r4(double x) => double.parse(x.toStringAsFixed(4));

class DocumentEvaluation {
  const DocumentEvaluation({required this.format, required this.rows, required this.classificationCorrect});

  final GroundTruthFormat format;
  final List<FieldResult> rows;
  final bool classificationCorrect;

  Metrics get normalized => metricsOf(rows, strict: false);
  Metrics get strict => metricsOf(rows, strict: true);

  Iterable<String> get categories => {for (final r in rows) r.category};

  Metrics category(String c) => metricsOf(rows.where((r) => r.category == c), strict: false);

  /// The PC scripts' metric() for each format.
  Metrics metricsOf(Iterable<FieldResult> rs, {required bool strict}) {
    final xs = [
      for (final r in rs)
        if ((strict ? r.strict : r.normalized) != FieldOutcome.excluded) r,
    ];
    FieldOutcome o(FieldResult r) => strict ? r.strict : r.normalized;
    final tp = xs.where((r) => o(r) == FieldOutcome.correct).length;
    final inc = xs.where((r) => o(r) == FieldOutcome.incorrect).length;
    final miss = xs.where((r) => o(r) == FieldOutcome.missing).length;
    final extra = xs.where((r) => o(r) == FieldOutcome.extra).length;
    final unc = xs.where((r) => r.predUncertain);
    if (format == GroundTruthFormat.discharge) {
      final fp = inc, fn = inc + miss;
      final p = tp + fp == 0 ? null : tp / (tp + fp);
      final rc = tp + fn == 0 ? null : tp / (tp + fn);
      final f1 = p != null && rc != null && p != 0 && rc != 0 ? 2 * p * rc / (p + rc) : (p != null && rc != null ? 0.0 : null);
      return Metrics(
        evaluated: xs.length,
        correct: tp,
        incorrect: inc,
        missing: miss,
        accuracy: xs.isEmpty ? null : _r4(tp / xs.length),
        precision: p == null ? null : _r4(p),
        recall: rc == null ? null : _r4(rc),
        f1: f1 == null ? null : _r4(f1),
        uncertain: unc.length,
        uncertainCorrect: unc.where((r) => o(r) == FieldOutcome.correct).length,
      );
    }
    final fp = inc + extra, fn = inc + miss;
    final evaluated = tp + inc + miss;
    final p = tp + fp == 0 ? null : tp / (tp + fp);
    final rc = tp + fn == 0 ? null : tp / (tp + fn);
    final f1 = p != null && rc != null && p != 0 && rc != 0 ? 2 * p * rc / (p + rc) : null;
    return Metrics(
      evaluated: evaluated,
      correct: tp,
      incorrect: inc,
      missing: miss,
      extra: extra,
      accuracy: evaluated == 0 ? null : _r4(tp / evaluated),
      precision: p == null ? null : _r4(p),
      recall: rc == null ? null : _r4(rc),
      f1: f1 == null ? null : _r4(f1),
      uncertain: unc.length,
      uncertainCorrect: unc.where((r) => o(r) == FieldOutcome.correct).length,
    );
  }
}

/// Scores one prediction against one ground truth of either format.
abstract final class BenchmarkEvaluator {
  /// Annotation tokens that differ from the source document, left out of
  /// scoring on both sides (the PC script's DISPUTED list). A ground truth
  /// may give its own list as "disputed_tokens".
  static const defaultDisputed = ['Grade 1 Diastolic', 'Grade 1 AR'];

  static DocumentEvaluation evaluate(Map<String, Object?> gt, Map<String, Object?> pred) =>
      switch (GroundTruthFormat.detect(gt)) {
        GroundTruthFormat.discharge => discharge(gt, pred),
        GroundTruthFormat.lab => lab(gt, pred),
        null => throw const FormatException('Unknown ground truth format'),
      };

  static Map<String, Object?> _m(Object? o) => o is Map ? o.cast<String, Object?>() : const {};
  static List<Object?> _l(Object? o) => o is List ? o : const [];
  static String? _s(Object? o) => o?.toString();
  static String? _val(Object? f) => _s(_m(f)['value']);
  static bool _unc(Object? f) => _m(f)['status'] == 'uncertain';

  // ------------------------------------------------------- evaluate.py

  static String? strictText(String? s) => s?.trim();

  static String? normText(String? s) {
    if (s == null) return null;
    final lines = [for (final l in s.split('\n')) l.replaceFirst(RegExp(r'^\s*\d+\.\s+'), '')];
    return lines.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _dotDate(String s) {
    final p = s.split('.');
    return '${p[2]}-${p[1]}-${p[0]}';
  }

  static DocumentEvaluation discharge(Map<String, Object?> gt, Map<String, Object?> pred) {
    final disputed = [for (final t in _l(gt['disputed_tokens'] ?? defaultDisputed)) '$t'];
    final pd = _m(pred['discharge']);
    final items = [for (final i in _l(pd['items'])) _m(i)];
    Map<String, Object?>? item(String kind) => items.where((x) => x['kind'] == kind).firstOrNull;
    final diag = [for (final x in items) if (x['kind'] == 'diagnosis') x];
    final examField = pd['examination'];
    final examLines = (_val(examField) ?? '').split('\n');
    final proc = item('procedure'), ecg = item('ecg'), echo = item('echo');
    final age = _val(pred['patient_age']), sex = _val(pred['patient_sex']);
    final sections = [for (final s in _l(gt['sections'])) _m(s)];
    List<String> texts(Object? t) => t is List ? [for (final x in t) '$x'] : [if (t != null) '$t'];
    final gtDiag = texts(sections.isNotEmpty ? sections[0]['text'] : null);
    final gtProc = sections.length > 1 ? _s(sections[1]['text']) : null;
    final gtHistory = sections.length > 2 ? _s(sections[2]['text']) : null;
    final gtExam = texts(sections.length > 3 ? sections[3]['text'] : null);
    final gtInv = [for (final s in _l(sections.length > 4 ? sections[4]['subsections'] : null)) _m(s)];
    final p = _m(gt['patient_details']);
    final header = _m(gt['header']);

    final f = <(String, String, String?, String?, String, bool)>[]; // cat, field, gt, pred, kind, uncertain
    void add(String cat, String field, Object? g, String? pr, String kind, [bool unc = false]) =>
        f.add((cat, field, _s(g), pr, kind, unc));

    add('Patient information', 'NAME', p['NAME'], _val(pred['patient_name']), 'text', _unc(pred['patient_name']));
    add('Patient information', 'AGE/SEX', p['AGE/SEX'],
        (age?.isNotEmpty ?? false) && (sex?.isNotEmpty ?? false) ? '$age/$sex' : null, 'text',
        _unc(pred['patient_age']) || _unc(pred['patient_sex']));
    add('Patient information', 'HOSP NO', p['HOSP NO'], null, 'excluded');
    add('Doctor information', 'CONSULTANT', p['CONSULTANT'], _val(pred['doctor']), 'text', _unc(pred['doctor']));
    add('Hospital information', 'Hospital name', header['hospital_name'], _val(pred['hospital']), 'text', _unc(pred['hospital']));
    add('Hospital information', 'Department heading', header['department_heading'], _other(pred, 'page heading'), 'text');
    add('Hospital information', 'Document heading', header['document_heading'], _val(pred['title']), 'text', _unc(pred['title']));
    add('Hospital information', 'DEPT', p['DEPT'], _val(pred['department']), 'text', _unc(pred['department']));
    add('Hospital information', 'WARD', p['WARD'], _val(pd['ward']), 'text', _unc(pd['ward']));
    add('Dates', 'DOA', p['DOA'], _val(pd['admission_date']), 'date', _unc(pd['admission_date']));
    add('Dates', 'CAG', p['CAG'], _printedDate(_other(pred, 'cag') ?? _other(pred, 'cag date')), 'date');
    add('Dates', 'DOD', p['DOD'], _val(pd['discharge_date']), 'date', _unc(pd['discharge_date']));
    if (gtDiag.length >= 4) {
      final d1 = '${gtDiag[0]}\n${gtDiag[1]}';
      for (final (i, g) in [d1, gtDiag[2], gtDiag[3]].indexed) {
        final key = normText(g)!;
        final k = key.length > 12 ? key.substring(0, 12) : key;
        final hit = diag.where((d) => normText(_s(d['text']))!.startsWith(k)).firstOrNull;
        add('Diagnosis', 'Diagnosis ${i + 1}', g, _s(hit?['text']), 'text', hit?['uncertain_reason'] != null);
      }
    }
    final m = gtProc == null ? null : RegExp(r'^(.+?) was done on (\S+) which revealed (.+)$').firstMatch(gtProc);
    if (m != null) {
      final pu = proc?['uncertain_reason'] != null;
      add('Procedure', 'Procedure name', m[1], _s(proc?['text']), 'text', pu);
      add('Procedure', 'Procedure date', m[2], _s(proc?['date']), 'date', pu);
      add('Procedure', 'Procedure findings', m[3], _s(proc?['detail']), 'text', pu);
    }
    add('Brief history', 'Brief history', gtHistory, _val(pd['brief_history']), 'text', _unc(pd['brief_history']));
    String? examLine(String prefix) => examLines.where((l) => l.trim().startsWith(prefix)).firstOrNull;
    for (final (i, prefix) in ['O/E', 'S/E', 'BP', 'CVS', 'RS'].indexed) {
      if (i < gtExam.length) {
        add('Examination findings', 'ON EXAMINATION / $prefix', gtExam[i], examLine(prefix), 'text', _unc(examField));
      }
    }
    String? headingDate(Map<String, Object?> s) => RegExp(r'(\d{2}\.\d{2}\.\d{4})').firstMatch(_s(s['heading']) ?? '')?[1];
    for (final (i, name, it) in [(0, 'ECG', ecg), (1, 'ECHO', echo)]) {
      if (i >= gtInv.length) continue;
      final u = it?['uncertain_reason'] != null;
      if (headingDate(gtInv[i]) case final d?) add(name, '$name date', d, _s(it?['date']), 'date', u);
      add(name, '$name findings', gtInv[i]['text'], _s(it?['detail']), 'text', u);
    }

    final rows = <FieldResult>[];
    for (final (cat, field, g, pr, kind, unc) in f) {
      if (kind == 'excluded') {
        rows.add(FieldResult(
          category: cat,
          field: field,
          groundTruth: g,
          prediction: pr,
          normalized: FieldOutcome.excluded,
          note: 'Hospital numbers are removed by the app by design; excluded.',
        ));
        continue;
      }
      bool okS, okN;
      final dis = [for (final t in disputed) if (g != null && g.contains(t)) t];
      if (kind == 'date') {
        okS = okN = pr != null && g != null && _dotDate(g) == pr;
      } else {
        var gs = g, ps = pr;
        for (final t in dis) {
          final roman = t.replaceAll('Grade 1', 'Grade I');
          gs = gs!.replaceAll(t, '<disputed>');
          ps = ps?.replaceAll(roman, '<disputed>').replaceAll(t, '<disputed>');
        }
        okS = pr != null && strictText(gs) == strictText(ps);
        okN = pr != null && normText(gs) == normText(ps);
      }
      FieldOutcome res(bool ok) => ok ? FieldOutcome.correct : (pr == null ? FieldOutcome.missing : FieldOutcome.incorrect);
      rows.add(FieldResult(
        category: cat,
        field: field,
        groundTruth: g,
        prediction: pr,
        normalized: res(okN),
        strict: res(okS),
        predUncertain: pr != null && unc,
        note: dis.isEmpty ? null : 'Disputed annotation tokens left out: ${dis.join(', ')}',
      ));
    }
    return DocumentEvaluation(
      format: GroundTruthFormat.discharge,
      rows: rows,
      classificationCorrect: _m(pred['classification'])['type'] == 'dischargeSummary',
    );
  }

  // --------------------------------------------------- evaluate_lab.py

  static String? labNorm(String? s) => s?.replaceAll(RegExp(r'\s+'), ' ').trim();

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  static String _labDate(String s) {
    final p = s.split('/');
    final m = _months.indexOf(p[1]) + 1;
    return '${p[2].substring(0, 4)}-${m.toString().padLeft(2, '0')}-${int.parse(p[0]).toString().padLeft(2, '0')}';
  }

  static DocumentEvaluation lab(Map<String, Object?> gt, Map<String, Object?> pred) {
    final rows = <FieldResult>[];
    final other = {for (final o in _l(pred['other_details'])) _s(_m(o)['label']): _s(_m(o)['value'])};
    final p = _m(gt['patient_details']);
    final header = _m(gt['header']);
    final age = _val(pred['patient_age']), sex = _val(pred['patient_sex']);

    void add(String cat, String field, Object? gObj, String? pr,
        {String kind = 'text', List<String>? accepted, bool unc = false, String? note}) {
      final g = _s(gObj);
      if (kind == 'excluded') {
        rows.add(FieldResult(category: cat, field: field, groundTruth: g, prediction: pr, normalized: FieldOutcome.excluded, note: note));
        return;
      }
      if (g == null && pr == null) return;
      final ok = kind == 'date'
          ? pr != null && g != null && pr == _labDate(g)
          : pr != null && (accepted ?? [?g]).any((a) => labNorm(pr) == labNorm(a));
      var res = ok ? FieldOutcome.correct : (pr == null ? FieldOutcome.missing : FieldOutcome.incorrect);
      if (g == null && pr != null) res = FieldOutcome.extra;
      rows.add(FieldResult(category: cat, field: field, groundTruth: g, prediction: pr, normalized: res, predUncertain: pr != null && unc, note: note));
    }

    add('Patient information', 'Patient Name', p['Patient Name'], _val(pred['patient_name']), unc: _unc(pred['patient_name']));
    add('Patient information', 'Age/Gender', p['Age/Gender'],
        (age?.isNotEmpty ?? false) && (sex?.isNotEmpty ?? false) ? '$age /$sex' : null,
        unc: _unc(pred['patient_age']) || _unc(pred['patient_sex']));
    add('Patient information', 'UHID/MR No', p['UHID/MR No'], null, kind: 'excluded', note: 'Identifier, removed by design.');
    add('Patient information', 'Visit ID', p['Visit ID'], null, kind: 'excluded', note: 'Identifier, removed by design.');
    add('Doctor information', 'Ref Doctor', p['Ref Doctor'], _val(pred['doctor']), unc: _unc(pred['doctor']));
    add('Laboratory information', 'Lab name', header['lab_name'], _val(pred['hospital']), unc: _unc(pred['hospital']));
    add('Laboratory information', 'Center location', p['Center location'], _val(pred['facility_location']),
        unc: _unc(pred['facility_location']));
    add('Laboratory information', 'Department', header['department'], _val(pred['department']), unc: _unc(pred['department']));
    add('Laboratory information', 'Panel heading', header['panel_heading'], _val(pred['title']), unc: _unc(pred['title']));
    add('Dates', 'Collected (date)', p['Collected'], _val(pred['document_date']), kind: 'date', unc: _unc(pred['document_date']));
    add('Dates', 'Reported (date)', p['Reported'], _val(pred['report_date']), kind: 'date', unc: _unc(pred['report_date']));
    add('Dates', 'Received', p['Received'], other['Received']);
    add('Report details', 'Status', p['Status'], other['Status']);
    add('Report details', 'Client Name', p['Client Name'], other['Client Name']);

    final predRows = [for (final r in _l(pred['lab_results'])) _m(r)];
    final used = <int>{};
    for (final t in [for (final x in _l(gt['lab_results'])) _m(x)]) {
      final names = [for (final n in _l(t['names'])) '$n'];
      final methods = [for (final n in _l(t['methods'])) '$n'];
      Map<String, Object?>? match;
      for (final (i, r) in predRows.indexed) {
        if (!used.contains(i) && names.any((n) => labNorm(_s(r['test_name'])) == labNorm(n))) {
          match = r;
          used.add(i);
          break;
        }
      }
      final k = _s(t['key']);
      final u = match?['uncertain_reason'] != null;
      add('Lab test names', '$k: name', names.firstOrNull, _s(match?['test_name']), accepted: names, unc: u);
      add('Lab values', '$k: value', t['value'], _s(match?['value']), unc: u);
      add('Lab units', '$k: unit', t['unit'], _s(match?['unit']), unc: u);
      add('Reference ranges', '$k: range', t['range'], _s(match?['reference_range']), unc: u);
      add('Methods', '$k: method', methods.firstOrNull, _s(match?['method']), accepted: methods, unc: u);
    }
    for (final (i, r) in predRows.indexed) {
      if (used.contains(i)) continue;
      rows.add(FieldResult(
        category: 'Lab test names',
        field: 'unexpected row: ${r['test_name']}',
        prediction: _s(r['test_name']),
        normalized: FieldOutcome.extra,
        predUncertain: r['uncertain_reason'] != null,
      ));
    }
    return DocumentEvaluation(
      format: GroundTruthFormat.lab,
      rows: rows,
      classificationCorrect: _m(pred['classification'])['type'] == 'labReport',
    );
  }
}

/// A detail by its printed label (the department heading and CAG date are
/// discovered, not named fields).
String? _other(Object? pred, String label) {
  final list = pred is Map ? pred['other_details'] : null;
  for (final o in list is List ? list : const <Object?>[]) {
    if (o is Map && '${o['label']}'.replaceAll(RegExp(r'[\s:]+'), ' ').trim().toLowerCase() == label) return o['value'] as String?;
  }
  return null;
}

/// A date as printed (20.06.2024) as YYYY-MM-DD; other text unchanged.
String? _printedDate(String? v) {
  if (v == null) return null;
  final m = RegExp(r'^\s*(\d{2})[./-](\d{2})[./-](\d{4})\s*$').firstMatch(v);
  return m == null ? v.trim() : '${m[3]}-${m[2]}-${m[1]}';
}
