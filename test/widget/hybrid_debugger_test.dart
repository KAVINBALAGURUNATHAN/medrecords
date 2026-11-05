import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/processing/domain/debug/debug_run_store.dart';
import 'package:medrecords/features/processing/domain/debug/field_provenance.dart';
import 'package:medrecords/features/processing/domain/debug/hybrid_debug.dart';
import 'package:medrecords/features/processing/domain/extracted_record.dart';
import 'package:medrecords/features/processing/presentation/debug/evaluation_dashboard_screen.dart';
import 'package:medrecords/features/processing/presentation/debug/hybrid_debugger_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

// Synthetic test data only. Developer screens at 360 dp wide, 1.6x text,
// in English and Tamil.

class _Store implements DebugRunStore {
  _Store(this.runs);

  final List<DebugRun> runs;

  DebugRunHeader _h(DebugRun r) => DebugRunHeader(
        id: runs.indexOf(r) + 1,
        runId: r.runId,
        documentId: r.documentId ?? 1,
        mode: r.mode,
        createdAt: r.createdAt,
        status: r.status,
        documentTitle: 'Synthetic record',
        documentType: r.documentType,
        inputKind: r.inputKind,
        totalMs: r.totalMs,
      );

  @override
  Future<List<DebugRunHeader>> recentRuns({int limit = 100}) async => [for (final r in runs.reversed) _h(r)];

  @override
  Future<List<DebugRunHeader>> runsFor(int documentId) => recentRuns();

  @override
  Future<DebugRun?> load(String runId) async => runs.where((r) => r.runId == runId).firstOrNull;

  @override
  Future<int> prune(Duration maxAge) async => 0;

  @override
  Future<int> saveRuns(int documentId, List<DebugRun> runs) async => 0;
}

Map<String, Object?> _fixture(String name) =>
    (jsonDecode(File('test/fixtures/evaluation/$name').readAsStringSync()) as Map).cast<String, Object?>();

DebugRun _run(String id, DebugRunMode mode, String predictionFile) {
  const type = ExtractedField<DocumentType>.found(DocumentType.dischargeSummary);
  final fields = const ReconciliationAuditor().audit(
    rules: const ExtractedRecord(type: type, department: ExtractedField.found('MEDICINE'), title: ExtractedField.found('DISCHARGE SUMMARY')),
    gemini: const ExtractedRecord(type: type, department: ExtractedField.found('DEPARTMENT OF MEDICINE')),
    finalRecord: const ExtractedRecord(type: type, department: ExtractedField.uncertain('DEPARTMENT OF MEDICINE', reason: 'differs')),
  );
  final at = DateTime(2026, 10, 1, 9);
  return DebugRun(
    runId: id,
    documentId: 1,
    createdAt: at,
    mode: mode,
    documentType: 'dischargeSummary',
    inputKind: 'photo',
    model: mode == DebugRunMode.hybrid ? 'synthetic-model' : null,
    totalMs: 1200,
    stages: [
      DebugStageRecord(stage: DebugStage.ocr, startedAt: at, durationMs: 300, ok: true, payload: '{"text":"SYNTHETIC OCR TEXT","rows":[]}', confidence: 0.8, confidenceKind: 'app'),
      DebugStageRecord(stage: DebugStage.geminiInvocation, startedAt: at, durationMs: 900, ok: false, error: 'LlmException: unavailable'),
    ],
    fields: fields,
    finalJson: jsonEncode(_fixture(predictionFile)),
  );
}

Future<void> _pump(WidgetTester tester, Widget home, Locale locale) async {
  tester.view.physicalSize = const Size(360 * 3, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    supportedLocales: AppLanguages.supported,
    localizationsDelegates: appLocalizationsDelegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
      child: child!,
    ),
    home: home,
  ));
  await tester.pumpAndSettle();
}

Future<void> _show(WidgetTester tester, Finder f, double delta) async {
  await tester.scrollUntilVisible(f, delta, scrollable: find.byType(Scrollable).hitTestable().first);
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
}

void main() {
  final store = _Store([
    _run('phone-1', DebugRunMode.phone, 'discharge_phone.json'),
    _run('hybrid-1', DebugRunMode.hybrid, 'discharge_hybrid.json'),
  ]);

  for (final locale in const [Locale('en'), Locale('ta')]) {
    testWidgets('debugger: overview, OCR and the reconciliation table (${locale.languageCode})', (tester) async {
      await _pump(tester, HybridDebuggerScreen(store: store, documentId: 1), locale);
      expect(tester.takeException(), isNull);
      expect(find.text('hybrid-1'), findsOneWidget, reason: 'newest run opened first');
      await tester.ensureVisible(find.byType(Tab).at(1));
      await tester.tap(find.byType(Tab).at(1));
      await tester.pumpAndSettle();
      expect(find.text('SYNTHETIC OCR TEXT'), findsOneWidget);
      await tester.ensureVisible(find.byType(Tab).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Tab).last);
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('prov:doc.department'));
      expect(row, findsOneWidget);
      await tester.tap(find.descendant(of: row, matching: find.byType(ExpansionTile)));
      await tester.pumpAndSettle();
      expect(find.textContaining('geminiRemovedRule'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('evaluation dashboard: load a ground truth, totals and the field table (${locale.languageCode})',
        (tester) async {
      await _pump(
        tester,
        EvaluationDashboardScreen(store: store, pickGroundTruth: () async => jsonEncode(_fixture('discharge_gt.json'))),
        locale,
      );
      final l = lookupAppLocalizations(locale);
      await _show(tester, find.text(l.evLoadGroundTruth), 200);
      await tester.tap(find.text(l.evLoadGroundTruth));
      await tester.pumpAndSettle();
      await _show(tester, find.text(l.evDocumentsScored(1)), -200);
      expect(find.text(l.evDocumentsScored(1)), findsOneWidget);
      expect(find.textContaining('74.1%'), findsWidgets, reason: 'synthetic PC-parity numbers');
      await _show(tester, find.byKey(const ValueKey('evFilter:lab')), -200);
      await tester.tap(find.byKey(const ValueKey('evFilter:lab')));
      await tester.pumpAndSettle();
      expect(find.text(l.evDocumentsScored(1)), findsNothing, reason: 'the record is a discharge summary');
      await tester.tap(find.byKey(const ValueKey('evFilter:photo')));
      await tester.pumpAndSettle();
      await _show(tester, find.byKey(const ValueKey('evDoc:1')), 200);
      await tester.tap(find.byKey(const ValueKey('evDoc:1')));
      await tester.pumpAndSettle();
      await _show(tester, find.byKey(const ValueKey('evField:DEPT')), 200);
      expect(find.byKey(const ValueKey('evField:DEPT')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a file that is not an annotation is refused', (tester) async {
    await _pump(tester, EvaluationDashboardScreen(store: store, pickGroundTruth: () async => '{"x": 1}'), const Locale('en'));
    await _show(tester, find.text('Load ground truth'), 200);
    await tester.tap(find.text('Load ground truth'));
    await tester.pumpAndSettle();
    expect(find.text('This file is not a benchmark annotation.'), findsOneWidget);
  });
}
