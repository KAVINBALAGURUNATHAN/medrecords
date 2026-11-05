import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/debug/debug_run_store.dart';
import '../../domain/debug/hybrid_debug.dart';
import '../../domain/evaluation/benchmark_evaluator.dart';
import '../../domain/evaluation/run_comparison.dart';

/// Picks a ground-truth JSON file; returns its text or null.
typedef GroundTruthPicker = Future<String?> Function();

Future<String?> _pickWithFilePicker() async {
  final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['json']);
  final path = files.firstOrNull?.path;
  return path == null ? null : File(path).readAsString();
}

enum EvaluationFilter { all, discharge, lab, photo, pdf }

/// One record with its latest phone-only and hybrid runs and, once a
/// ground truth is loaded, both scored.
class _DocEntry {
  _DocEntry(this.documentId, this.title);

  final int documentId;
  final String? title;
  DebugRunHeader? phoneHeader, hybridHeader;
  DebugRun? phone, hybrid;
  RunComparison? comparison;

  String? get documentType => hybridHeader?.documentType ?? phoneHeader?.documentType;
  String? get inputKind => hybridHeader?.inputKind ?? phoneHeader?.inputKind;
}

/// DEVELOPER VIEW: phone-only vs hybrid accuracy on the person's own
/// stored runs, scored against ground-truth files the developer loads
/// (the PC benchmark's annotation format). Only stored, real runs are
/// shown; ground truths are kept for this screen only.
class EvaluationDashboardScreen extends StatefulWidget {
  const EvaluationDashboardScreen({super.key, required this.store, this.pickGroundTruth});

  final DebugRunStore store;
  final GroundTruthPicker? pickGroundTruth;

  @override
  State<EvaluationDashboardScreen> createState() => _EvaluationDashboardScreenState();
}

class _EvaluationDashboardScreenState extends State<EvaluationDashboardScreen> {
  List<_DocEntry>? _docs;
  var _filter = EvaluationFilter.all;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final headers = await widget.store.recentRuns(limit: 500);
    final by = <int, _DocEntry>{};
    for (final h in headers) {
      final e = by.putIfAbsent(h.documentId, () => _DocEntry(h.documentId, h.documentTitle));
      if (h.status == 'failed') continue;
      if (h.mode == DebugRunMode.phone) {
        e.phoneHeader ??= h;
      } else {
        e.hybridHeader ??= h;
      }
    }
    if (mounted) setState(() => _docs = by.values.toList());
  }

  Future<void> _loadGroundTruth(_DocEntry e) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final text = await (widget.pickGroundTruth ?? _pickWithFilePicker)();
    if (text == null) return;
    try {
      final gt = (jsonDecode(text) as Map).cast<String, Object?>();
      if (GroundTruthFormat.detect(gt) == null) throw const FormatException();
      e.phone ??= await widget.store.load(e.phoneHeader!.runId);
      e.hybrid ??= await widget.store.load(e.hybridHeader!.runId);
      final pp = e.phone?.finalPrediction, hp = e.hybrid?.finalPrediction;
      if (pp == null || hp == null) throw const FormatException();
      final c = RunComparison(phone: BenchmarkEvaluator.evaluate(gt, pp), hybrid: BenchmarkEvaluator.evaluate(gt, hp));
      if (mounted) setState(() => e.comparison = c);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.evGroundTruthInvalid)));
    }
  }

  bool _matches(_DocEntry e) => switch (_filter) {
        EvaluationFilter.all => true,
        EvaluationFilter.discharge => e.documentType == 'dischargeSummary',
        EvaluationFilter.lab => e.documentType == 'labReport',
        EvaluationFilter.photo => e.inputKind == 'photo' || e.inputKind == 'photos',
        EvaluationFilter.pdf => e.inputKind == 'pdfText',
      };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final docs = _docs;
    final shown = [for (final d in docs ?? const <_DocEntry>[]) if (_matches(d)) d];
    final scored = [for (final d in shown) if (d.comparison != null) d.comparison!];
    String filterLabel(EvaluationFilter f) => switch (f) {
          EvaluationFilter.all => l.evFilterAll,
          EvaluationFilter.discharge => l.evFilterDischarge,
          EvaluationFilter.lab => l.evFilterLab,
          EvaluationFilter.photo => l.evFilterPhoto,
          EvaluationFilter.pdf => l.evFilterPdf,
        };
    return Scaffold(
      appBar: AppBar(title: Text(l.evTitle)),
      body: docs == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(l.evIntro),
                const SizedBox(height: AppSpacing.xs),
                Text(l.evUncertainNote, style: const TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final f in EvaluationFilter.values)
                      ChoiceChip(
                        key: ValueKey('evFilter:${f.name}'),
                        label: Text(filterLabel(f)),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (docs.isEmpty) Text(l.evNoDocuments),
                if (scored.isNotEmpty) _Totals(comparisons: scored, docs: [for (final d in shown) if (d.comparison != null) d]),
                for (final d in shown)
                  Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          key: ValueKey('evDoc:${d.documentId}'),
                          title: Text(d.title ?? '#${d.documentId}'),
                          subtitle: Text([
                            d.documentType ?? '-',
                            d.inputKind ?? '-',
                            if (d.comparison case final c?)
                              '${l.evAccuracy}: ${_pct(c.phoneMetrics.accuracy)} → ${_pct(c.hybridMetrics.accuracy)}'
                            else if (d.phoneHeader == null || d.hybridHeader == null)
                              l.evNeedsBothRuns
                            else
                              l.evNoGroundTruth,
                          ].join(' · ')),
                          onTap: d.comparison == null
                              ? null
                              : () => Navigator.of(context).push(MaterialPageRoute<void>(
                                    builder: (_) =>
                                        DocumentComparisonScreen(title: d.title ?? '#${d.documentId}', comparison: d.comparison!),
                                  )),
                        ),
                        if (d.phoneHeader != null && d.hybridHeader != null)
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(onPressed: () => _loadGroundTruth(d), child: Text(l.evLoadGroundTruth)),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

String _pct(double? v) => v == null ? '—' : '${(v * 100).toStringAsFixed(1)}%';

/// Metric bars: phone only vs hybrid (micro-averaged over [comparisons]).
class _Totals extends StatelessWidget {
  const _Totals({required this.comparisons, required this.docs});

  final List<RunComparison> comparisons;
  final List<_DocEntry> docs;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = AggregateMetrics([for (final c in comparisons) c.phoneMetrics]);
    final h = AggregateMetrics([for (final c in comparisons) c.hybridMetrics]);
    int sum(int Function(RunComparison c) f) => comparisons.fold(0, (n, c) => n + f(c));
    final phoneMs = docs.fold<int>(0, (n, d) => n + (d.phoneHeader?.totalMs ?? 0));
    final hybridMs = docs.fold<int>(0, (n, d) => n + (d.hybridHeader?.totalMs ?? 0));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.evDocumentsScored(comparisons.length), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Text.rich(TextSpan(children: [
              const WidgetSpan(alignment: PlaceholderAlignment.middle, child: _Swatch(AppColors.navy)),
              TextSpan(text: ' ${l.evPhoneOnly}   '),
              const WidgetSpan(alignment: PlaceholderAlignment.middle, child: _Swatch(AppColors.primary)),
              TextSpan(text: ' ${l.evHybrid}'),
            ])),
            for (final (label, a, b) in [
              (l.evAccuracy, p.accuracy, h.accuracy),
              (l.evPrecision, p.precision, h.precision),
              (l.evRecall, p.recall, h.recall),
              (l.evF1, p.f1, h.f1),
              (l.evMissingRate, p.missingRate, h.missingRate),
              (l.evIncorrectRate, p.incorrectRate, h.incorrectRate),
              (l.evUncertainRate, p.uncertainRate, h.uncertainRate),
            ])
              _BarPair(label: label, phone: a, hybrid: b),
            const SizedBox(height: AppSpacing.sm),
            Text(l.evUncertainCounts(p.uncertain, h.uncertain)),
            Text('${l.evLost}: ${sum((c) => c.phoneCorrectLostByHybrid)}'),
            Text('${l.evCorrected}: ${sum((c) => c.phoneWrongCorrectedByHybrid)}'),
            Text('${l.evProcessingTime}: ${l.hdMs(phoneMs)} → ${l.hdMs(hybridMs)}'),
            const SizedBox(height: AppSpacing.sm),
            Text(l.evErrorDistribution, style: Theme.of(context).textTheme.titleSmall),
            _Distribution(counts: {for (final k in ComparisonClass.values) k: sum((c) => c.count(k))}),
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Container(width: 12, height: 12, color: color);
}

class _BarPair extends StatelessWidget {
  const _BarPair({required this.label, this.phone, this.hybrid});

  final String label;
  final double? phone, hybrid;

  @override
  Widget build(BuildContext context) {
    Widget bar(double? v, Color c) => Row(children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(value: v ?? 0, minHeight: 8, color: c, backgroundColor: AppColors.hairline),
            ),
          ),
          SizedBox(width: 56, child: Text(_pct(v), textAlign: TextAlign.end, style: const TextStyle(fontSize: 12))),
        ]);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Text(label, style: const TextStyle(fontSize: 12)), bar(phone, AppColors.navy), bar(hybrid, AppColors.primary)],
      ),
    );
  }
}

String _className(BuildContext context, ComparisonClass k) {
  final l = context.l10n;
  return switch (k) {
    ComparisonClass.correctBoth => l.evCorrectBoth,
    ComparisonClass.onlyPhone => l.evOnlyPhone,
    ComparisonClass.onlyHybrid => l.evOnlyHybrid,
    ComparisonClass.wrongBoth => l.evWrongBoth,
    ComparisonClass.missingBoth => l.evMissingBoth,
  };
}

Color _classColor(ComparisonClass k) => switch (k) {
      ComparisonClass.correctBoth => AppColors.successSoft,
      ComparisonClass.onlyPhone => AppColors.coralSoft,
      ComparisonClass.onlyHybrid => AppColors.lightBlue,
      ComparisonClass.wrongBoth => AppColors.amberSoft,
      ComparisonClass.missingBoth => AppColors.hairline,
    };

class _Distribution extends StatelessWidget {
  const _Distribution({required this.counts});

  final Map<ComparisonClass, int> counts;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          for (final e in counts.entries)
            Chip(backgroundColor: _classColor(e.key), label: Text('${_className(context, e.key)}: ${e.value}')),
        ],
      );
}

/// Field by field: what the phone-only and hybrid runs read and how each
/// scored against the ground truth.
class DocumentComparisonScreen extends StatelessWidget {
  const DocumentComparisonScreen({super.key, required this.title, required this.comparison});

  final String title;
  final RunComparison comparison;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = comparison;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          for (final (label, a, b) in [
            (l.evAccuracy, c.phoneMetrics.accuracy, c.hybridMetrics.accuracy),
            (l.evPrecision, c.phoneMetrics.precision, c.hybridMetrics.precision),
            (l.evRecall, c.phoneMetrics.recall, c.hybridMetrics.recall),
            (l.evF1, c.phoneMetrics.f1, c.hybridMetrics.f1),
          ])
            _BarPair(label: label, phone: a, hybrid: b),
          Text(l.evUncertainCounts(c.phoneMetrics.uncertain, c.hybridMetrics.uncertain)),
          const SizedBox(height: AppSpacing.sm),
          _Distribution(counts: {for (final k in ComparisonClass.values) k: c.count(k)}),
          const SizedBox(height: AppSpacing.sm),
          for (final f in c.fields)
            Card(
              key: ValueKey('evField:${f.field}'),
              color: _classColor(f.kind),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('${f.field} · ${_className(context, f.kind)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    SelectableText('GT: ${f.phone?.groundTruth ?? f.hybrid?.groundTruth ?? '—'}', // l10n-ignore: developer abbreviation
                        style: const TextStyle(fontSize: 12)),
                    SelectableText(
                      '${l.evPhoneOnly}: ${f.phone?.prediction ?? '—'} [${f.phone?.normalized.code ?? '—'}${f.phone?.predUncertain ?? false ? ', ?' : ''}]', // l10n-ignore: developer data line
                      style: const TextStyle(fontSize: 12),
                    ),
                    SelectableText(
                      '${l.evHybrid}: ${f.hybrid?.prediction ?? '—'} [${f.hybrid?.normalized.code ?? '—'}${f.hybrid?.predUncertain ?? false ? ', ?' : ''}]', // l10n-ignore: developer data line
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
