import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/widgets/document_card.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/trends/presentation/health_insights_widgets.dart';
import 'package:medrecords/features/trends/presentation/trend_chart.dart';
import 'package:medrecords/features/trends/presentation/trends_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/person_switcher.dart';
import '../helpers/test_clock.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

/// Health Insights as a dashboard of measurements, never a copy of the
/// Records list: zero, one and several reports. Synthetic names and values
/// only.
final _people = [
  Person(id: 1, name: 'Amma', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Appa', relation: 'Father', createdAt: DateTime(2026, 1, 2)),
];

MedicalDocument _doc(int id, String title, {int personId = 1, DateTime? date, List<LabResult> labs = const []}) =>
    MedicalDocument(
      id: id,
      type: DocumentType.labReport,
      title: title,
      documentDate: date,
      hospital: 'Synthetic Hospital $id',
      personId: personId,
      fileRef: '$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      labResults: labs,
    );

/// One synthetic report with twelve tests: one above its printed range,
/// one with no printed range, one with a range that is not a plain number.
const _twelve = [
  LabResult(testName: 'Creatinine', value: '1.4', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
  LabResult(testName: 'Urea', value: '30', unit: 'mg/dL', referenceRange: '15 - 40'),
  LabResult(testName: 'SGPT', value: '28', unit: 'U/L', referenceRange: '0 - 40'),
  LabResult(testName: 'Hemoglobin', value: '12.4', unit: 'g/dL', referenceRange: '12 - 15'),
  LabResult(testName: 'Sodium', value: '139', unit: 'mmol/L', referenceRange: '135 - 145'),
  LabResult(testName: 'Potassium', value: '4.2', unit: 'mmol/L', referenceRange: '3.5 - 5.1'),
  LabResult(testName: 'TSH', value: '2.1', unit: 'uIU/mL', referenceRange: '0.4 - 4.0'),
  LabResult(testName: 'Total Cholesterol', value: '180', unit: 'mg/dL', referenceRange: '0 - 200'),
  LabResult(testName: 'HbA1c', value: '5.6', unit: '%', referenceRange: '4.0 - 5.6'),
  LabResult(testName: 'Synthetic Marker Z', value: '99', unit: 'U/L'),
  LabResult(testName: 'Synthetic Marker Y', value: '50', unit: 'U/L', referenceRange: 'see note'),
  LabResult(testName: 'Calcium', value: '9.4', unit: 'mg/dL', referenceRange: '8.5 - 10.5'),
];

Future<void> _pump(WidgetTester tester, List<MedicalDocument> docs,
    {Size size = const Size(1080, 8000), double textScale = 1, Locale? locale}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = size.width > 500 ? 2 : 1;
  addTearDown(tester.view.reset);
  if (locale != null) {
    setCurrentLocale(locale);
    addTearDown(() => setCurrentLocale(AppLanguages.english));
  }
  final repo = FakeRepository(List.of(docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const TrendsScreen(initialPerson: PersonFilter.person(1)),
    ),
  ));
  await tester.pumpAndSettle();
}

Finder _in(String key, Finder f) => find.descendant(of: find.byKey(ValueKey(key)), matching: f);

Finder _row(Finder f) => find.descendant(of: find.byType(LatestResultRow), matching: f);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('no lab report: an empty state explains when insights appear', (tester) async {
    await _pump(tester, const []);
    expect(find.text('No test results yet'), findsOneWidget);
    expect(find.text('Health Insights appear after a lab report is added in Records and its results are reviewed.'),
        findsOneWidget);
    expect(find.text('Add record'), findsOneWidget);
    expect(find.byKey(const ValueKey('insightsOverview')), findsNothing);
  });

  testWidgets('one report: overview, latest results and outside range; no charts; not a Records card',
      (tester) async {
    await _pump(tester, [_doc(1, 'Synthetic Full Panel', date: DateTime(2026, 9, 1), labs: _twelve)]);

    // Overview: 1 report, 12 tests, its date, 1 test outside its range
    // (the marker with "see note" and the one without a range are not).
    expect(_in('ov-reports', find.text('1')), findsOneWidget);
    expect(_in('ov-tests', find.text('12')), findsOneWidget);
    expect(_in('ov-latest', find.text('1 Sep 2026')), findsOneWidget);
    expect(_in('ov-outside', find.text('1')), findsOneWidget);

    expect(find.text('Comparisons over time appear when you add another lab report for Amma.'), findsOneWidget);
    expect(find.byKey(const ValueKey('changesSection')), findsNothing);
    expect(find.byType(Sparkline), findsNothing);
    expect(find.byType(TrendChart), findsNothing);

    // Not the Records page: no document card, report title, hospital or upload.
    expect(find.byType(DocumentCard), findsNothing);
    expect(find.textContaining('Synthetic Full Panel'), findsNothing);
    expect(find.textContaining('Synthetic Hospital'), findsNothing);
    expect(find.text('Add record'), findsNothing);
    expect(find.textContaining('Uploaded'), findsNothing);

    // Outside the report's range: creatinine only, in words.
    expect(_in('outsideRangeSection', find.byType(OutsideRangeRow)), findsOneWidget);
    expect(_in('outsideRangeSection', find.text('Creatinine')), findsOneWidget);
    expect(_in('outsideRangeSection', find.text("Above the report's range")), findsOneWidget);

    // Latest results: every test once, a single result has no count.
    expect(find.byType(LatestResultRow), findsNWidgets(12));
    expect(_row(find.textContaining('result')), findsNothing);
    expect(_in('test-syntheticmarkerz||u/l', find.byKey(const ValueKey('withinRange'))), findsNothing);
    expect(_in('test-syntheticmarkerz||u/l', find.text('High')), findsNothing);
    expect(_in('test-syntheticmarkery||u/l', find.byKey(const ValueKey('withinRange'))), findsNothing);
    expect(_in('test-syntheticmarkery||u/l', find.text('High')), findsNothing);
    expect(_in('test-urea||mg/dl', find.text('Within range')), findsOneWidget);

    // A single measurement still opens its history, with a link to its report.
    await _tap(tester, find.byKey(const ValueKey('test-urea||mg/dl')));
    expect(find.byType(TestResultDetailScreen), findsOneWidget);
    expect(find.byType(TrendChart), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('result-1-1')));
    final details = tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen));
    expect(details.document.id, 1);
    expect(details.highlightLabIndex, 1);
  });

  // Report 3 is added last but collected first: order is by report date.
  List<MedicalDocument> several() => [
        _doc(1, 'Synthetic March', date: DateTime(2026, 3, 1), labs: const [
          LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
          LabResult(testName: 'TSH', value: '2.1', unit: 'uIU/mL', referenceRange: '0.4 - 4.0'),
        ]),
        _doc(2, 'Synthetic September', date: DateTime(2026, 9, 1), labs: const [
          LabResult(testName: 'Creatinine', value: '1.3', unit: 'mg/dL', referenceRange: '0.5 - 1.2'),
          LabResult(testName: 'Hemoglobin', value: '11.1', unit: 'g/dL', referenceRange: '12 - 15'),
        ]),
        _doc(3, 'Synthetic January', date: DateTime(2026, 1, 1), labs: const [
          LabResult(testName: 'Creatinine', value: '0.8', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
        ]),
        // Appa's report: never in Amma's insights.
        _doc(4, 'Synthetic Appa', personId: 2, date: DateTime(2026, 10, 1), labs: const [
          LabResult(testName: 'Creatinine', value: '4.4', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
          LabResult(testName: 'Sodium', value: '120', unit: 'mmol/L', referenceRange: '135 - 145'),
        ]),
      ];

  testWidgets('several reports: one trend for the shared test, ordered by date, linked to each source',
      (tester) async {
    await _pump(tester, several());
    expect(_in('ov-reports', find.text('3')), findsOneWidget);
    expect(_in('ov-tests', find.text('3')), findsOneWidget);
    expect(_in('ov-latest', find.text('1 Sep 2026')), findsOneWidget);
    expect(_in('ov-outside', find.text('2')), findsOneWidget, reason: 'creatinine 1.3 > 1.2 and hemoglobin 11.1 < 12');
    expect(find.byKey(const ValueKey('oneReportNote')), findsNothing);

    // Changes over time: creatinine only (TSH and hemoglobin once each).
    expect(find.byType(ChangeOverTimeTile), findsOneWidget);
    expect(find.byType(Sparkline), findsOneWidget);
    expect(tester.widget<Sparkline>(find.byType(Sparkline)).values, [0.8, 0.9, 1.3]);
    expect(find.text('Latest: 1.3 mg/dL · 1 Sep 2026'), findsOneWidget);
    expect(find.text('Previous: 0.9 mg/dL · 1 Mar 2026'), findsOneWidget);
    for (final word in ['better', 'worse', 'improv', 'Normal']) {
      expect(find.textContaining(word), findsNothing, reason: word);
    }

    // Single occurrences are rows without a chart; the shared test counts 3.
    expect(_in('test-tsh||uiu/ml', find.textContaining('result')), findsNothing);
    expect(_in('test-creatinine||mg/dl', find.text('3 results')), findsOneWidget);

    // Outside the report's range: each against its own printed range.
    expect(_in('outsideRangeSection', find.text("Above the report's range")), findsOneWidget);
    expect(_in('outsideRangeSection', find.text("Below the report's range")), findsOneWidget);
    expect(_in('outsideRangeSection', find.text('Range on report: 0.5 - 1.2 · 1 Sep 2026')), findsOneWidget);

    // Never another person's values.
    expect(find.textContaining('4.4'), findsNothing);
    expect(find.text('Sodium'), findsNothing);

    // The previous value opens its own source report, row marked.
    await _tap(tester, find.byKey(const ValueKey('change-previous-creatinine||mg/dl')));
    var details = tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen));
    expect(details.document.id, 1);
    expect(details.highlightLabIndex, 0);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey('change-latest-creatinine||mg/dl')));
    details = tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen));
    expect(details.document.id, 2);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // The heading opens the full history with the chart, oldest first.
    await _tap(tester, _in('change-creatinine||mg/dl', find.text('Creatinine')));
    final chart = tester.widget<TrendChart>(find.byType(TrendChart));
    expect([for (final p in chart.trend.points) p.documentId], [3, 1, 2]);
  });

  testWidgets("switching person shows only that person's insights; Appa has one report", (tester) async {
    await _pump(tester, several());
    await switchPerson(tester, 'Appa');
    expect(_in('ov-reports', find.text('1')), findsOneWidget);
    expect(_in('ov-outside', find.text('2')), findsOneWidget);
    expect(find.text('Comparisons over time appear when you add another lab report for Appa.'), findsOneWidget);
    expect(_row(find.text('4.4 mg/dL')), findsOneWidget);
    expect(find.textContaining('0.9 mg/dL'), findsNothing);
  });

  testWidgets('date filter and search narrow the dashboard', (tester) async {
    setTestToday(DateTime(2026, 10, 2, 9));
    await _pump(tester, several());
    await tester.enterText(find.byKey(const ValueKey('testSearch')), 'tsh');
    await tester.pumpAndSettle();
    expect(find.byType(LatestResultRow), findsOneWidget);
    expect(find.byType(ChangeOverTimeTile), findsNothing);
    expect(_in('ov-reports', find.text('3')), findsOneWidget, reason: 'the overview follows the dates, not the search');
    await tester.enterText(find.byKey(const ValueKey('testSearch')), '');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Last 6 months'));
    // Only September is in the last 6 months (from 2 Apr 2026).
    expect(_in('ov-reports', find.text('1')), findsOneWidget);
    expect(find.byType(ChangeOverTimeTile), findsNothing);
  });

  for (final locale in [null, AppLanguages.tamil]) {
    testWidgets('360dp 1.6x (${locale ?? 'en'}): the dashboard lays out', (tester) async {
      await _pump(tester, several(), size: const Size(360, 8000), textScale: 1.6, locale: locale);
      expect(tester.takeException(), isNull);
      expect(find.byType(InsightsOverview), findsOneWidget);
      expect(find.byType(ChangeOverTimeTile), findsOneWidget);
      expect(find.byType(OutsideRangeRow), findsNWidgets(2));
      expect(tester.getTopRight(find.byKey(const ValueKey('insightsOverview'))).dx, lessThanOrEqualTo(360));
    });
  }
}
