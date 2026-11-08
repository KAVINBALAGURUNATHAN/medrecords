import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/debug/debug_run_store.dart';
import '../../domain/debug/field_provenance.dart';
import '../../domain/debug/hybrid_debug.dart';

/// DEVELOPER VIEW (hidden developer options only): every stage of the
/// extraction runs of one record (or the most recent runs of all records),
/// side by side. Shown only; nothing here is sent or logged. Reached from
/// the record's menu and from Settings when developer options are on.
class HybridDebuggerScreen extends StatefulWidget {
  const HybridDebuggerScreen({super.key, required this.store, this.documentId, this.initialRunId});

  final DebugRunStore store;

  /// Runs of this record; null = the most recent runs of every record.
  final int? documentId;
  final String? initialRunId;

  @override
  State<HybridDebuggerScreen> createState() => _HybridDebuggerScreenState();
}

class _HybridDebuggerScreenState extends State<HybridDebuggerScreen> {
  List<DebugRunHeader>? _headers;
  DebugRun? _run;
  String? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.documentId;
    final h = id == null ? await widget.store.recentRuns() : await widget.store.runsFor(id);
    if (!mounted) return;
    setState(() => _headers = h);
    final first = widget.initialRunId ?? h.firstOrNull?.runId;
    if (first != null) await _open(first);
  }

  Future<void> _open(String runId) async {
    final run = await widget.store.load(runId);
    if (!mounted) return;
    setState(() {
      _selected = runId;
      _run = run;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final headers = _headers;
    final run = _run;
    final tabs = [l.hdTabOverview, l.hdTabOcr, l.hdTabRules, l.hdTabVerification, l.hdTabGemini, l.hdTabFields, l.hdTabReconciliation];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.hdTitle),
          bottom: headers == null || headers.isEmpty
              ? null
              : TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [for (final t in tabs) Tab(text: t)],
                ),
        ),
        body: headers == null
            ? const Center(child: CircularProgressIndicator())
            : headers.isEmpty
            ? Padding(padding: const EdgeInsets.all(AppSpacing.screen), child: Text(l.hdNoRuns))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
                    child: DropdownButton<String>(
                      key: const ValueKey('debugRunPicker'),
                      isExpanded: true,
                      value: _selected,
                      hint: Text(l.hdRun),
                      items: [
                        for (final h in headers)
                          DropdownMenuItem(
                            value: h.runId,
                            child: Text(
                              '${h.mode == DebugRunMode.hybrid ? l.hdModeHybrid : l.hdModePhone} · '
                              '${h.documentTitle ?? h.documentId} · ${_time(h.createdAt)}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) _open(v);
                      },
                    ),
                  ),
                  Expanded(
                    child: run == null
                        ? const Center(child: CircularProgressIndicator())
                        : TabBarView(
                            children: [
                              _Overview(run: run, header: headers.where((h) => h.runId == run.runId).firstOrNull),
                              _OcrTab(run: run),
                              _RulesTab(run: run),
                              _VerificationTab(run: run),
                              _GeminiTab(run: run),
                              _FieldsTab(run: run),
                              _ReconciliationTab(run: run),
                            ],
                          ),
                  ),
                ],
              ),
      ),
    );
  }

  static String _time(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

const _mono = TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.35);

String _pretty(Object? o) => o is String ? o : const JsonEncoder.withIndent('  ').convert(o);

class _KeyValue extends StatelessWidget {
  const _KeyValue(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(flex: 3, child: SelectableText(value)),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          ...children,
        ],
      ),
    ),
  );
}

/// A stage's summary (duration, success, its input and output counts).
class _StageSummary extends StatelessWidget {
  const _StageSummary(this.stage);

  final DebugStageRecord? stage;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = stage;
    if (s == null) return Text(l.hdNotRecorded);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _KeyValue(l.hdStatus, s.ok ? '✓' : l.hdStageFailed(s.error ?? '?')),
        _KeyValue(l.hdTotalTime, l.hdMs(s.durationMs)),
        for (final e in s.inputSummary.entries) _KeyValue(e.key, '${e.value}'),
        for (final e in s.outputSummary.entries) _KeyValue(e.key, '${e.value}'),
        if (s.confidence != null)
          _KeyValue(
            s.confidenceKind == 'native' ? l.hdConfidenceNative : l.hdConfidenceApp,
            s.confidence!.toStringAsFixed(2),
          ),
      ],
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.run, this.header});

  final DebugRun run;
  final DebugRunHeader? header;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = run.summary;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _Section(l.hdSummary, [
          _KeyValue(l.hdDocument, header?.documentTitle ?? '${run.documentId ?? '-'}'),
          _KeyValue(l.hdDocumentType, run.documentType ?? '-'),
          _KeyValue(l.hdInput, run.inputKind ?? '-'),
          _KeyValue(l.hdRunId, run.runId),
          _KeyValue(l.hdRun, run.mode == DebugRunMode.hybrid ? l.hdModeHybrid : l.hdModePhone),
          if (run.model != null) _KeyValue(l.hdModel, run.model!),
          _KeyValue(l.hdStatus, run.status),
          _KeyValue(l.hdTotalTime, l.hdMs(run.totalMs)),
          _KeyValue(l.hdFields, '${s.fields}'),
          _KeyValue(l.hdUncertain, '${s.uncertain}'),
          _KeyValue(l.hdConflicting, '${s.conflicting}'),
          _KeyValue(l.hdPreserved, '${s.preserved}'),
          _KeyValue(l.hdModified, '${s.modified}'),
          _KeyValue(l.hdRemoved, '${s.removed}'),
          _KeyValue(l.hdAdded, '${s.added}'),
        ]),
        _Section(l.hdIssues, [
          for (final e in s.issues.entries)
            if (e.value > 0) _KeyValue(e.key.name, '${e.value}'),
        ]),
        _Section(l.hdStages, [
          for (final st in run.stages)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                st.ok ? AppIcons.checkCircle : AppIcons.error,
                color: st.ok ? AppColors.success : AppColors.errorStrong,
              ),
              title: Text(st.stage.name),
              subtitle: st.ok ? null : Text(l.hdStageFailed(st.error ?? '?')),
              trailing: Text(l.hdMs(st.durationMs)),
            ),
        ]),
      ],
    );
  }
}

class _OcrTab extends StatelessWidget {
  const _OcrTab({required this.run});

  final DebugRun run;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final st = run.stage(DebugStage.ocr);
    final p = st?.payloadJson;
    final m = p is Map ? p : const {};
    final rows = (m['rows'] as List?) ?? const [];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _Section(l.hdSummary, [_StageSummary(st)]),
        _Section(l.hdRawText, [SelectableText('${m['text'] ?? ''}', style: _mono)]),
        if (rows.isNotEmpty)
          _Section(l.hdLinesAndBoxes, [
            for (final r in rows)
              if (r is Map)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: SelectableText(
                    'p${r['page']} ${r['text']}\n'
                    '${[for (final x in (r['lines'] as List? ?? const []))
                      if (x is Map) '  ${x['box']} ${x['confidence'] ?? ''}'].join('\n')}',
                    style: _mono,
                  ),
                ),
          ]),
      ],
    );
  }
}

class _RulesTab extends StatelessWidget {
  const _RulesTab({required this.run});

  final DebugRun run;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final st = run.stage(DebugStage.ruleExtraction);
    final fields = [
      for (final f in run.fields)
        if (f.rule?.present ?? false) f,
    ];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _Section(l.hdSummary, [_StageSummary(st)]),
        _Section(l.hdFields, [
          for (final f in fields)
            _KeyValue(
              f.fieldKey,
              '${f.rule!.value}\n[${f.rule!.status}${f.rule!.confidence == null ? '' : ' · ${f.rule!.confidence!.toStringAsFixed(2)} native'}]'
              '${f.rule!.reason == null ? '' : '\n${f.rule!.reason}'}',
            ),
        ]),
        if (st?.payloadJson case final Map p?)
          _Section(l.hdParsed, [SelectableText(_pretty(p['classification']), style: _mono)]),
      ],
    );
  }
}

class _VerificationTab extends StatelessWidget {
  const _VerificationTab({required this.run});

  final DebugRun run;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final st = run.stage(DebugStage.localVerification);
    final p = st?.payloadJson;
    final findings = p is Map ? (p['findings'] as List? ?? const []) : const [];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _Section(l.hdSummary, [_StageSummary(st)]),
        _Section(l.hdFindings, [
          if (findings.isEmpty) Text(l.hdNoFindings),
          for (final f in findings)
            if (f is Map)
              _KeyValue(
                '${f['field']}',
                '${f['status']} · ${f['rule']}'
                    '${f['original'] == null ? '' : '\n${f['original']} → ${f['corrected'] ?? '-'}'}',
              ),
        ]),
      ],
    );
  }
}

class _GeminiTab extends StatelessWidget {
  const _GeminiTab({required this.run});

  final DebugRun run;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final call = run.stage(DebugStage.geminiInvocation);
    final reply = run.stage(DebugStage.geminiResponse);
    final rec = run.stage(DebugStage.reconciliation)?.payloadJson;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _Section(l.hdSentToGemini, [
          _StageSummary(call),
          Text(l.hdTokenUsage),
          if (call?.payloadJson case final Map p? when p.containsKey('phone_values_sent')) ...[
            _KeyValue(l.hdPhoneValuesSent, '${p['phone_values_sent']}'),
            SelectableText(_pretty(p['pages']), style: _mono),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l.hdRequest),
              children: [SelectableText('${p['system_prompt']}\n\n${p['schema']}', style: _mono)],
            ),
          ],
        ]),
        _Section(l.hdRawResponse, [
          if (reply == null) Text(l.hdNotRecorded) else SelectableText(_pretty(reply.payloadJson), style: _mono),
        ]),
        if (rec is Map && rec['cleaned'] != null) ...[
          _Section(l.hdCleanedReply, [SelectableText(_pretty(rec['cleaned']), style: _mono)]),
          _Section(l.hdCleanupLog, [SelectableText(_pretty(rec['cleanup_log']), style: _mono)]),
        ],
        if (rec is Map) _Section(l.hdParsed, [SelectableText(_pretty(rec['gemini_as_read']), style: _mono)]),
        if (rec is Map && rec['completeness_audit'] is Map)
          _Section(l.hdCompleteness, [
            _KeyValue(
              l.hdFields,
              '${rec['completeness_audit']['lines_captured']} / ${rec['completeness_audit']['lines_total']}',
            ),
            Text(l.hdLinesNotCaptured, style: const TextStyle(color: AppColors.textSecondary)),
            SelectableText(_pretty(rec['completeness_audit']['lines_not_captured']), style: _mono),
          ]),
      ],
    );
  }
}

/// Independent reading: every field on its own, with both readings, the
/// decision and the reason.
class _FieldsTab extends StatefulWidget {
  const _FieldsTab({required this.run});

  final DebugRun run;

  @override
  State<_FieldsTab> createState() => _FieldsTabState();
}

class _FieldsTabState extends State<_FieldsTab> {
  String? _filter;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final rec = widget.run.stage(DebugStage.reconciliation)?.payloadJson;
    final fields = [
      for (final f in (rec is Map ? rec['fields'] as List? : null) ?? const [])
        if (f is Map) f,
    ];
    if (fields.isEmpty) return Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: Text(l.hdNotRecorded));
    final names = <String?, String>{
      null: l.hdFilterAll,
      'agreement': l.hdAgreement,
      'phoneOnly': l.hdPhoneOnly,
      'geminiOnly': l.hdGeminiOnly,
      'conflict': l.hdConflict,
      'notExtracted': l.hdNotExtracted,
    };
    int count(String? a) => a == null ? fields.length : fields.where((f) => f['agreement'] == a).length;
    String show(Object? v) => v == null || '$v'.trim().isEmpty ? '—' : '$v';
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final e in names.entries)
              ChoiceChip(
                key: ValueKey('fieldFilter:${e.key}'),
                label: Text('${e.value} (${count(e.key)})'),
                selected: _filter == e.key,
                onSelected: (_) => setState(() => _filter = e.key),
              ),
          ],
        ),
        for (final f in fields)
          if (_filter == null || f['agreement'] == _filter)
            ExpansionTile(
              key: ValueKey('reconciled:${f['field']}'),
              tilePadding: EdgeInsets.zero,
              title: Text('${f['label']}'),
              subtitle: Text('${names[f['agreement']] ?? f['agreement']} · ${f['action']}'), // l10n-ignore: developer trace
              children: [
                _KeyValue(l.hdPhoneValue, show(f['phone'])),
                _KeyValue(l.hdGeminiOriginal, show(f['gemini_original'])),
                _KeyValue(l.hdGeminiCleaned, show(f['gemini_cleaned'])),
                _KeyValue(l.hdEvidence, show(f['evidence'])),
                if (f['section'] != null) _KeyValue(l.hdSectionName, '${f['section']}'),
                _KeyValue(l.hdAction, show(f['action'])),
                _KeyValue(l.hdReason, show(f['reason'])),
              ],
            ),
      ],
    );
  }
}

class _ReconciliationTab extends StatelessWidget {
  const _ReconciliationTab({required this.run});

  final DebugRun run;

  static Color _color(FieldProvenance f) {
    if (f.isConflict) return AppColors.amberSoft;
    return switch (f.change) {
      ProvenanceChange.preserved => AppColors.card,
      ProvenanceChange.modified => AppColors.lightBlue,
      ProvenanceChange.removed => AppColors.coralSoft,
      ProvenanceChange.added => AppColors.successSoft,
      ProvenanceChange.missing => AppColors.hairline,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String change(ProvenanceChange c) => switch (c) {
      ProvenanceChange.preserved => l.hdPreserved,
      ProvenanceChange.modified => l.hdModified,
      ProvenanceChange.removed => l.hdRemoved,
      ProvenanceChange.added => l.hdAdded,
      ProvenanceChange.missing => l.hdMissing,
    };
    final fields = [
      for (final f in run.fields)
        if ((f.rule?.present ?? false) ||
            (f.gemini?.present ?? false) ||
            (f.finalValue?.present ?? false) ||
            f.issues.isNotEmpty)
          f,
    ];
    String v(FlatValue? x) => x == null || !x.present ? '—' : x.value!;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _Section(l.hdSummary, [_StageSummary(run.stage(DebugStage.reconciliation))]),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              for (final h in [l.hdColField, l.hdColRule, l.hdColGemini, l.hdColFinal, l.hdColDecision])
                Expanded(
                  child: Text(h, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                ),
            ],
          ),
        ),
        for (final f in fields)
          Padding(
            key: ValueKey('prov:${f.fieldKey}'),
            padding: const EdgeInsets.only(bottom: 2),
            child: Material(
              color: _color(f),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                title: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final t in [
                      f.fieldKey,
                      v(f.rule),
                      v(f.gemini),
                      '${v(f.finalValue)}${f.finalValue?.status == 'uncertain' ? ' (?)' : ''}',
                      '${change(f.change)} · ${f.selectedSource.name}',
                    ])
                      Expanded(
                        child: Text(
                          t,
                          style: const TextStyle(fontSize: 11),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (f.issues.isNotEmpty) _KeyValue(l.hdIssues, f.issues.map((i) => i.name).join(', ')),
                        if (f.decision != null) _KeyValue(l.hdColDecision, f.decision!),
                        if (f.reason != null) _KeyValue(l.hdSummary, f.reason!),
                        Text(l.hdHistory, style: const TextStyle(color: AppColors.textSecondary)),
                        for (final h in f.history) SelectableText(h, style: _mono),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
