import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/domain/hospital.dart';
import 'package:medrecords/features/trends/presentation/health_insights_widgets.dart';
import 'package:medrecords/features/trends/presentation/trend_chart.dart';
import 'package:medrecords/features/trends/presentation/trends_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/person_switcher.dart';
import '../helpers/test_clock.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

/// Synthetic names and values only.
final _people = [
  Person(id: 1, name: 'Amma', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Appa', relation: 'Father', createdAt: DateTime(2026, 1, 2)),
  Person(id: 3, name: 'Paati', relation: 'Grandmother', createdAt: DateTime(2026, 1, 3)),
];

MedicalDocument _doc(
  int id,
  String title, {
  int? personId,
  DateTime? documentDate,
  DateTime? reportDate,
  DocumentType type = DocumentType.labReport,
  String? hospital,
  int? hospitalId,
  List<LabResult> labs = const [],
  List<Medicine> medicines = const [],
  DateTime? createdAt,
  String? text,
  String? hash,
}) =>
    MedicalDocument(
      id: id,
      type: type,
      title: title,
      documentDate: documentDate,
      reportDate: reportDate,
      hospital: hospital,
      hospitalId: hospitalId,
      personId: personId,
      fileRef: '$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: createdAt ?? DateTime(2026, 9, 30),
      labResults: labs,
      medicines: medicines,
      extractedText: text,
      contentHash: hash,
    );

const _kidneyScreenText = 'SYNTHETIC DIAGNOSTICS\nKIDNEY FUNCTION SCREEN\nTest Result Unit Reference\n'
    'Creatinine 0.9 mg/dL 0.6 - 1.1\nProtein, Total 6.71 g/dL 6.4 - 8.3\nAlbumin 4.00 g/dL 3.5 - 5.2';

/// Like the app's repository: summaries have no extracted text; the full
/// record is loaded by [findOwned] (recorded in [loaded]).
class _SummaryRepository extends FakeRepository {
  _SummaryRepository(super.docs);

  final loaded = <int>{};

  @override
  Stream<List<MedicalDocument>> watchSummaries({PersonFilter person = PersonFilter.all}) =>
      super.watchSummaries(person: person).map((docs) => [
            for (final d in docs)
              MedicalDocument(
                id: d.id,
                personId: d.personId,
                type: d.type,
                title: d.title,
                documentDate: d.documentDate,
                fileRef: d.fileRef,
                fileKind: d.fileKind,
                createdAt: d.createdAt,
                labResults: d.labResults,
              ),
          ]);

  @override
  Future<MedicalDocument?> findOwned(int id, PersonFilter owner) {
    loaded.add(id);
    return super.findOwned(id, owner);
  }
}

final _docs = [
  // Collected 1 Aug, reported 3 Aug: the collection date (1 Aug) is used.
  _doc(10, 'Blood test August', personId: 1, documentDate: DateTime(2026, 8, 1), reportDate: DateTime(2026, 8, 3),
      hospital: 'CITY LAB PVT', hospitalId: 7, labs: const [
    LabResult(testName: 'Hemoglobin', value: '11.2', unit: 'g/dL', referenceRange: '12 - 15'),
    LabResult(testName: 'Urine Sugar', value: 'Nil'),
    LabResult(testName: 'TSH', value: '3.1', unit: 'uIU/mL', referenceRange: '0.4 - 4.0 uIU/mL'),
  ]),
  _doc(11, 'Blood test May', personId: 1, documentDate: DateTime(2026, 5, 10), hospital: 'Old Clinic', labs: const [
    LabResult(testName: 'Hemoglobin', value: '12.5', unit: 'g/dL', referenceRange: '12 - 15'),
    LabResult(testName: 'Platelets', value: '2.5'),
  ]),
  // No date on the report: added on 30 Sep, which must never be shown as its date.
  _doc(12, 'Kidney test', personId: 1, createdAt: DateTime(2026, 9, 30), labs: const [
    LabResult(testName: 'Creatinine', value: '1.4', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
  ]),
  _doc(13, 'Appa lipid profile', personId: 2, documentDate: DateTime(2026, 9, 1), labs: const [
    LabResult(testName: 'Cholesterol', value: '250', unit: 'mg/dL', referenceRange: '< 200'),
  ]),
  _doc(14, 'Amma prescription', personId: 1, documentDate: DateTime(2026, 9, 2), type: DocumentType.prescription,
      medicines: const [Medicine(name: 'Test tablet', dosage: '500 mg')]),
];

class _FakeHospitals implements HospitalRepository {
  _FakeHospitals(this.hospitals);

  final List<Hospital> hospitals;

  @override
  Stream<List<Hospital>> watchAll() => Stream.value(hospitals);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

final _hospitals = [
  Hospital(
    id: 7,
    name: 'City Lab',
    location: 'Chennai',
    matchKey: 'citylab',
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  ),
];

Future<void> _pump(
  WidgetTester tester, {
  List<MedicalDocument>? docs,
  PersonFilter person = const PersonFilter.person(1),
  double textScale = 1,
  Size size = const Size(1080, 6000),
  Locale? locale,
  bool reduceMotion = false,
  FakeRepository? repository,
  List<MedicationPlan> plans = const [],
  List<DoseEntry> doses = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = size.width > 500 ? 2 : 1;
  addTearDown(tester.view.reset);
  if (locale != null) {
    setCurrentLocale(locale);
    addTearDown(() => setCurrentLocale(AppLanguages.english));
  }
  final repo = repository ?? FakeRepository(List.of(docs ?? _docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    hospitals: _FakeHospitals(_hospitals),
    medicines: FakeMedicinesRepository(plans: List.of(plans)),
    appointments: FakeAppointmentRepository([]),
    doseLog: FakeDoseLogRepository(List.of(doses)),
    reminderScheduler: FakeReminderScheduler(),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: reduceMotion),
        child: child!,
      ),
      home: TrendsScreen(initialPerson: person),
    ),
  ));
  await tester.pumpAndSettle();
}

/// The first load fails; later ones work.
class _FlakyRepository extends FakeRepository {
  _FlakyRepository(super.docs);
  var failures = 1;

  @override
  Stream<List<MedicalDocument>> watchSummaries({PersonFilter person = PersonFilter.all}) {
    if (failures > 0) {
      failures--;
      return Stream.error(StateError('synthetic load failure'));
    }
    return super.watchSummaries(person: person);
  }
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

double _y(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

/// [f] inside a "Latest results" row (the same test can also be listed
/// under Outside the report's range and Changes over time).
Finder _row(Finder f) => find.descendant(of: find.byType(LatestResultRow), matching: f);

void main() {
  testWidgets('Latest results: one compact row per test: name, latest value and date, count', (tester) async {
    await _pump(tester);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Health')), findsOneWidget,
        reason: 'the screen is called Health (opened from records; no longer a tab)');
    expect(find.text('Health Insights'), findsOneWidget, reason: 'tab renamed');
    // No per-report cards any more: Records shows whole reports.
    expect(find.text('All test results'), findsNothing);
    expect(find.text('Blood test August'), findsNothing);
    expect(find.text('Blood test May'), findsNothing);

    // Hemoglobin once, with its latest (collection date 1 Aug, never the
    // later report date 3 Aug or the upload date). No previous value or
    // direction on the card, and no second listing of the same test.
    expect(_row(find.text('Hemoglobin')), findsOneWidget);
    expect(_row(find.text('11.2 g/dL')), findsOneWidget);
    expect(_row(find.text('1 Aug 2026')), findsNWidgets(3), reason: 'hemoglobin, TSH and urine sugar of 1 Aug');
    expect(find.textContaining('3 Aug'), findsNothing);
    expect(_row(find.textContaining('Previous')), findsNothing);
    expect(find.textContaining('than previous'), findsNothing);
    expect(_row(find.text('2 results')), findsOneWidget);
    expect(find.textContaining('View history'), findsNothing);
    expect(find.text('Low'), findsOneWidget, reason: '11.2 below the printed 12 - 15');

    // Single-result and non-numeric tests are listed with the value as written.
    for (final t in ['Urine Sugar', 'TSH (Thyroid Stimulating Hormone)', 'Platelets']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Nil'), findsOneWidget);
    expect(find.text('2.5'), findsOneWidget);

    // Undated creatinine: its own card in Kidney, labelled "Date not known".
    expect(find.text('Kidney function'), findsOneWidget);
    expect(_row(find.text('Creatinine')), findsOneWidget);
    expect(_row(find.text('1.4 mg/dL')), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Date not known'), findsOneWidget);
    expect(find.text('30 September 2026'), findsNothing, reason: 'upload date is never used');

    // Medicines and doses are not part of test results.
    expect(find.text('Amma prescription'), findsNothing);
    expect(find.textContaining('500 mg'), findsNothing);
  });

  testWidgets('groups by body area: fixed order, name and count, most recent first', (tester) async {
    await _pump(tester);
    for (final h in ['Kidney function', 'Blood count', 'Thyroid', 'Other tests']) {
      expect(find.text(h), findsOneWidget, reason: h);
    }
    for (final h in ['Liver function', 'Electrolytes', 'Lipid profile', 'Blood sugar', 'Urine', 'Vitamins & minerals']) {
      expect(find.text(h), findsNothing, reason: 'empty or not a group: $h');
    }
    expect(find.text('2 tests'), findsOneWidget);
    expect(find.text('1 test'), findsNWidgets(3));
    expect(_y(tester, 'Kidney function'), lessThan(_y(tester, 'Blood count')));
    expect(_y(tester, 'Blood count'), lessThan(_y(tester, 'Thyroid')));
    expect(_y(tester, 'Thyroid'), lessThan(_y(tester, 'Other tests')));
    // Hemoglobin (1 Aug) before Platelets (10 May), though both in Blood count.
    final hb = tester.getTopLeft(find.byKey(const ValueKey('test-hemoglobin||g/dl'))).dy;
    final plt = tester.getTopLeft(find.byKey(const ValueKey('test-platelets||'))).dy;
    expect(hb, lessThan(plt));
    expect(_y(tester, 'Blood count'), lessThan(hb));
    expect(plt, lessThan(_y(tester, 'Thyroid')));
  });

  testWidgets('High / Low only from the printed range on the card; no range is never Normal', (tester) async {
    await _pump(tester);
    // TSH's range has a unit in it: no flag. Nothing says "Normal".
    final tsh = find.byKey(const ValueKey('test-tsh||uiu/ml'));
    expect(find.descendant(of: tsh, matching: find.text('High')), findsNothing);
    expect(find.descendant(of: tsh, matching: find.text('Low')), findsNothing);
    expect(find.textContaining('Normal'), findsNothing);
    await _tap(tester, find.text('Hemoglobin'));
    expect(find.byType(TestResultDetailScreen), findsOneWidget);
    expect(tester.widget<TestResultDetailScreen>(find.byType(TestResultDetailScreen)).testKey, 'hemoglobin||g/dl');
  });

  testWidgets('groups collapse and expand; the choice is kept', (tester) async {
    await _pump(tester);
    const card = ValueKey('test-platelets||');
    expect(find.byKey(card), findsOneWidget, reason: '12 tests or fewer: all open');
    await _tap(tester, find.text('Blood count'));
    expect(find.byKey(card), findsNothing);
    expect(find.text('2 tests'), findsOneWidget, reason: 'header stays');
    expect(_row(find.text('Hemoglobin')), findsNothing);
    await _tap(tester, find.text('Last 6 months'));
    expect(find.byKey(card), findsNothing, reason: 'still closed after a filter change');
    await _tap(tester, find.text('Blood count'));
    expect(find.byKey(card), findsOneWidget);
  });

  testWidgets('reduced motion: groups open and close at once', (tester) async {
    await _pump(tester, reduceMotion: true);
    await tester.tap(find.text('Blood count'));
    await tester.pump();
    expect(find.byKey(const ValueKey('test-platelets||')), findsNothing);
    await tester.tap(find.text('Blood count'));
    await tester.pump();
    expect(find.byKey(const ValueKey('test-platelets||')), findsOneWidget);
  });

  testWidgets('many tests: groups start closed except those with a test outside its range; search opens matches',
      (tester) async {
    await _pump(tester, docs: [
      _doc(1, 'Big panel', personId: 1, documentDate: DateTime(2026, 7, 1), labs: [
        for (var i = 1; i <= 12; i++) LabResult(testName: 'Marker $i', value: '$i'),
        const LabResult(testName: 'Creatinine', value: '1.4', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
        const LabResult(testName: 'TSH', value: '2', unit: 'uIU/mL', referenceRange: '0.4 - 4.0'),
      ]),
    ]);
    expect(find.text('12 tests'), findsOneWidget);
    expect(find.byKey(const ValueKey('test-marker1||')), findsNothing, reason: 'Other: closed');
    expect(find.byKey(const ValueKey('test-tsh||uiu/ml')), findsNothing, reason: 'Thyroid: all within range, closed');
    expect(find.byKey(const ValueKey('test-creatinine||mg/dl')), findsOneWidget, reason: 'Kidney has a High result');

    await tester.enterText(find.byKey(const ValueKey('testSearch')), 'marker 1');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('test-marker1||')), findsOneWidget, reason: 'opened by the search');
    expect(find.byKey(const ValueKey('test-marker10||')), findsOneWidget);
    expect(find.text('Kidney function'), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('testSearch')), 'thyroid');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('test-tsh||uiu/ml')), findsOneWidget, reason: 'group name matched');
    expect(find.text('Other tests'), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('testSearch')), '');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('test-marker1||')), findsNothing, reason: 'closed again without a search');
  });

  testWidgets('search by group name finds its tests', (tester) async {
    await _pump(tester);
    await tester.enterText(find.byKey(const ValueKey('testSearch')), 'blood');
    await tester.pumpAndSettle();
    expect(_row(find.text('Hemoglobin')), findsOneWidget);
    expect(find.text('Platelets'), findsOneWidget);
    expect(find.text('TSH (Thyroid Stimulating Hormone)'), findsNothing);
    expect(find.text('Urine Sugar'), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('testSearch')), 'urine');
    await tester.pumpAndSettle();
    expect(find.text('Urine Sugar'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('testSearch')), 'kidney');
    await tester.pumpAndSettle();
    expect(_row(find.text('Creatinine')), findsOneWidget, reason: 'an undated result is found by its body area too');
  });

  testWidgets('a result printed several times in one report counts once, without a note here', (tester) async {
    await _pump(tester, docs: [
      _doc(20, 'Kidney panel', personId: 1, documentDate: DateTime(2026, 7, 1), labs: const [
        LabResult(
            testName: 'BLOOD UREA NITROGEN , SERUM', value: '14', unit: 'mg/dL', referenceRange: '8.0 - 23.0', method: 'Calculated'),
        LabResult(testName: 'BLOOD UREA NITROGEN', value: '14', unit: 'mg/dL', referenceRange: '8.0 - 23.0', method: 'Calculated'),
        LabResult(testName: 'CREATININE', value: '0.8', unit: 'mg/dL', referenceRange: '0.5-1'),
        LabResult(testName: 'CREATININE , SERUM', value: '0.8', unit: 'mg/dL', referenceRange: '0.5-1'),
        LabResult(testName: 'CREATININE', value: '0.8', unit: 'mg/dL', referenceRange: '0.5-1'),
      ]),
      _doc(21, 'Older kidney panel', personId: 1, documentDate: DateTime(2026, 1, 1), labs: const [
        LabResult(testName: 'CREATININE', value: '0.8', unit: 'mg/dL', referenceRange: '0.5-1'),
      ]),
    ]);
    expect(find.text('BUN (Blood Urea Nitrogen)'), findsOneWidget);
    expect(find.textContaining('1 result'), findsNothing, reason: 'BUN printed twice counts once: a single result has no count');
    expect(_row(find.text('Creatinine')), findsOneWidget);
    expect(_row(find.text('2 results')), findsOneWidget, reason: 'printed 3 times + 1 older report');
    expect(find.textContaining('Printed'), findsNothing, reason: 'no repeat note');
  });

  testWidgets('different units are separate tests, never mixed in one chart', (tester) async {
    await _pump(tester, docs: [
      _doc(1, 'A', personId: 1, documentDate: DateTime(2026, 1, 1), labs: const [
        LabResult(testName: 'Glucose', value: '90', unit: 'mg/dL'),
      ]),
      _doc(2, 'B', personId: 1, documentDate: DateTime(2026, 3, 1), labs: const [
        LabResult(testName: 'Glucose', value: '5.1', unit: 'mmol/L'),
      ]),
    ]);
    expect(find.text('Glucose'), findsNWidgets(2));
    expect(find.text('Unit: mg/dL'), findsOneWidget, reason: 'says which one');
    expect(find.text('Unit: mmol/L'), findsOneWidget);
    await _tap(tester, find.text('5.1 mmol/L'));
    expect(find.byType(TrendChart), findsNothing);
    expect(find.text('A chart needs results written as numbers on 2 or more dates.'), findsOneWidget);
    // The other unit is linked, clearly apart, never mixed into this history.
    expect(find.text('Also recorded in another unit'), findsOneWidget);
    final other = find.byKey(const ValueKey('otherUnit-glucose||mg/dl'));
    expect(other, findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('result-2-0')), matching: find.text('5.1 mmol/L')), findsOneWidget);
    expect(find.byKey(const ValueKey('result-1-0')), findsNothing);
    await _tap(tester, other);
    expect(find.byKey(const ValueKey('result-1-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('result-2-0')), findsNothing);
  });

  testWidgets('same unit with two spellings is one series; no range printed is said, never Normal', (tester) async {
    await _pump(tester, docs: [
      _doc(1, 'A', personId: 1, documentDate: DateTime(2026, 1, 1), hospital: 'Synthetic Lab One', labs: const [
        LabResult(testName: 'Glucose', value: '90', unit: 'mg/dL'),
      ]),
      _doc(2, 'B', personId: 1, documentDate: DateTime(2026, 3, 1), hospital: 'Synthetic Lab Two', labs: const [
        LabResult(testName: 'Glucose', value: '96', unit: 'mg/dl', referenceRange: '70 - 100'),
      ]),
    ]);
    expect(_row(find.text('Glucose')), findsOneWidget);
    await _tap(tester, find.text('Glucose'));
    expect(find.byType(TrendChart), findsOneWidget);
    expect(find.text('No reference range printed on this report'), findsOneWidget);
    expect(find.text('Range on report: 70 - 100'), findsOneWidget);
    expect(find.text('Hospital: Synthetic Lab One'), findsOneWidget);
    expect(find.text('Hospital: Synthetic Lab Two'), findsOneWidget);
    expect(find.textContaining('Normal'), findsNothing);
    expect(find.text('Also recorded in another unit'), findsNothing);
  });

  testWidgets('test details: chart with 2+ dated numeric results, every value opens its report', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Hemoglobin'));
    expect(find.byType(TestResultDetailScreen), findsOneWidget);
    final chart = tester.widget<TrendChart>(find.byType(TrendChart));
    expect(chart.trend.unit, 'g/dL');
    expect([for (final p in chart.trend.points) p.valueText], ['12.5', '11.2']);
    expect([for (final p in chart.trend.points) p.date], [DateTime(2026, 5, 10), DateTime(2026, 8, 1)]);
    expect(find.text('All results'), findsOneWidget);
    expect(_y(tester, '1 August 2026'), lessThan(_y(tester, '10 May 2026')), reason: 'newest first');
    expect(find.text('From report: Blood test August'), findsOneWidget);
    expect(find.text('Hospital: CITY LAB PVT'), findsOneWidget);
    expect(find.text('Hospital: Old Clinic'), findsOneWidget);
    expect(find.text('Range on report: 12 - 15'), findsNWidgets(2), reason: 'each value with its own printed range');
    expect(find.byKey(const ValueKey('latestResult')), findsOneWidget);
    expect(find.textContaining('than previous'), findsNothing);
    await _tap(tester, find.text('12.5 g/dL'));
    expect(find.byType(DocumentDetailsScreen), findsOneWidget, reason: 'a row opens its source report');
    expect(tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen)).document.id, 11);
    expect(tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen)).highlightLabIndex, 0);
  });

  testWidgets('a single result has no chart; an undated result opens its report', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('TSH (Thyroid Stimulating Hormone)'));
    expect(find.byType(TrendChart), findsNothing);
    expect(find.text('Range on report: 0.4 - 4.0 uIU/mL'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Creatinine'));
    expect(find.text('Date not known'), findsWidgets);
    expect(find.byType(TrendChart), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('result-12-0')));
    expect(tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen)).document.id, 12);
  });

  testWidgets('undated reports are listed, labelled and never on the chart', (tester) async {
    await _pump(tester, docs: [
      _doc(1, 'A', personId: 1, documentDate: DateTime(2026, 1, 1), labs: const [
        LabResult(testName: 'Creatinine', value: '0.8', unit: 'mg/dL'),
      ]),
      _doc(2, 'B', personId: 1, documentDate: DateTime(2026, 4, 1), labs: const [
        LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL'),
      ]),
      _doc(3, 'C', personId: 1, labs: const [LabResult(testName: 'Creatinine', value: '1.0', unit: 'mg/dL')]),
    ]);
    expect(_row(find.text('3 results')), findsOneWidget);
    expect(find.text('0.9 mg/dL'), findsOneWidget, reason: 'latest is the newest dated result');
    await _tap(tester, find.text('Creatinine'));
    final chart = tester.widget<TrendChart>(find.byType(TrendChart));
    expect([for (final p in chart.trend.points) p.valueText], ['0.8', '0.9']);
    expect(find.text('No date on these reports, so they are not in any chart.'), findsOneWidget);
    expect(_y(tester, '1 January 2026'), lessThan(_y(tester, 'Date not known')), reason: 'undated last');
  });

  testWidgets('a multi-page report: the row says its page and opens the report at it', (tester) async {
    await _pump(tester, docs: [
      _doc(1, 'Two-page panel', personId: 1, documentDate: DateTime(2026, 1, 1), labs: const [
        LabResult(testName: 'Hemoglobin', value: '12.0', unit: 'g/dL', page: 1),
        LabResult(testName: 'Creatinine', value: '0.8', unit: 'mg/dL', page: 2),
      ]),
    ]);
    await _tap(tester, find.text('Creatinine'));
    expect(find.text('From report: Two-page panel · Page 2'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('result-1-1')));
    final details = tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen));
    expect(details.document.id, 1);
    expect(details.highlightLabIndex, 1);
    expect(details.page, 2);
  });

  testWidgets('search by test name and date filters', (tester) async {
    setTestToday(DateTime(2026, 10, 2, 9));
    await _pump(tester);
    await tester.enterText(find.byKey(const ValueKey('testSearch')), 'hemo');
    await tester.pumpAndSettle();
    expect(_row(find.text('Hemoglobin')), findsOneWidget);
    expect(find.text('TSH (Thyroid Stimulating Hormone)'), findsNothing);
    expect(find.text('Creatinine'), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('testSearch')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching test results'), findsOneWidget);
    expect(find.text('No test results yet'), findsNothing);
    await _tap(tester, find.text('Clear search and dates'));
    expect(find.text('TSH (Thyroid Stimulating Hormone)'), findsOneWidget);

    // Last 6 months (from 2 Apr 2026): both hemoglobin dates are in; undated is out.
    await _tap(tester, find.text('Last 6 months'));
    expect(_row(find.text('Hemoglobin')), findsOneWidget);
    expect(_row(find.text('2 results')), findsOneWidget);
    expect(find.text('Creatinine'), findsNothing);
    await _tap(tester, find.text('All time'));
    expect(_row(find.text('Creatinine')), findsOneWidget);
  });

  testWidgets("only the selected person's results are shown", (tester) async {
    await _pump(tester);
    expect(find.text('Cholesterol'), findsNothing);
    await switchPerson(tester, 'Appa');
    expect(_row(find.text('Cholesterol')), findsOneWidget);
    expect(_row(find.text('250 mg/dL')), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Lipid profile'), findsOneWidget);
    expect(find.text('Blood count'), findsNothing);
    expect(find.text('Hemoglobin'), findsNothing);
    expect(find.text('Creatinine'), findsNothing);
  });

  testWidgets('"Everyone" never mixes people', (tester) async {
    await _pump(tester, person: PersonFilter.all);
    expect(_row(find.text('Hemoglobin')), findsOneWidget);
    expect(find.text('Cholesterol'), findsNothing);
  });

  testWidgets('a load error offers Try again, which loads again', (tester) async {
    await _pump(tester, repository: _FlakyRepository(List.of(_docs)));
    expect(find.text('Try Again'), findsOneWidget);
    await _tap(tester, find.text('Try Again'));
    expect(find.text('Try Again'), findsNothing);
    expect(find.text('Hemoglobin'), findsWidgets);
  });

  testWidgets('empty state only when the person has no lab results', (tester) async {
    await _pump(tester, person: const PersonFilter.person(3));
    expect(find.text('No test results yet'), findsOneWidget);
    expect(find.text('Health Insights appear after a lab report is added in Records and its results are reviewed.'), findsOneWidget);
    expect(find.text('Add record'), findsOneWidget);
    expect(find.byKey(const ValueKey('testSearch')), findsNothing);
  });

  testWidgets('Medicines taken stays a separate tab', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Medicines taken'));
    expect(find.text('No doses to show yet'), findsOneWidget);
    expect(find.text('Hemoglobin'), findsNothing);
  });

  testWidgets('Medicines taken: a reminder whose first dose is not due yet says so and links to Reminders', (tester) async {
    setTestToday(DateTime(2026, 10, 2, 9));
    final plans = [
      MedicationPlan(
        id: 1,
        personId: 1,
        medicineName: 'Test tablet',
        startDate: DateTime(2026, 10, 2),
        times: const [DoseTime(21, 0)],
        createdAt: DateTime(2026, 10, 2),
      ),
    ];
    await _pump(tester, plans: plans);
    await _tap(tester, find.text('Medicines taken'));
    expect(find.text('No doses to show yet'), findsNothing);
    expect(find.text('No doses due yet'), findsOneWidget);
    expect(find.textContaining('Your medicines appear here after their first dose is due'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('trendsSeeReminders')));
    expect(find.byType(MedicinesScreen), findsOneWidget);
  });

  testWidgets('Medicines taken: instructions as saved and a link to the source record; never "currently taking"',
      (tester) async {
    setTestToday(DateTime(2026, 10, 2, 9));
    final plans = [
      MedicationPlan(
        id: 1,
        personId: 1,
        documentId: 14,
        medicineName: 'Test tablet',
        dosage: '500 mg',
        instructions: 'after food, twice daily',
        startDate: DateTime(2026, 9, 1),
        times: const [DoseTime(8, 0)],
        createdAt: DateTime(2026, 9, 1),
      ),
    ];
    final doses = [
      DoseEntry(id: 1, planId: 1, scheduledAt: DateTime(2026, 9, 30, 8), status: DoseStatus.taken),
    ];
    await _pump(tester, plans: plans, doses: doses);
    await _tap(tester, find.text('Medicines taken'));
    expect(find.text('Test tablet'), findsOneWidget);
    expect(find.text('500 mg'), findsOneWidget);
    expect(find.text('Instructions as saved: after food, twice daily'), findsOneWidget);
    expect(find.textContaining('urrently'), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('medicineSource-1')));
    expect(tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen)).document.id, 14);
  });

  for (final scale in const [1.0, 1.6]) {
    testWidgets('large text ${scale}x at 360dp: no overflow, details open', (tester) async {
      await _pump(tester, textScale: scale, size: const Size(360, 5000));
      expect(tester.takeException(), isNull);
      await _tap(tester, find.text('Hemoglobin'));
      expect(find.byType(TrendChart), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tamil at 360dp ${scale}x: summary, details and empty state lay out', (tester) async {
      await _pump(tester, textScale: scale, size: const Size(360, 5000), locale: AppLanguages.tamil);
      expect(tester.takeException(), isNull);
      expect(find.text('உடல்நல நுண்ணறிவு'), findsOneWidget);
      expect(_row(find.text('2 முடிவுகள்')), findsOneWidget);
      expect(find.text('சமீபத்திய முடிவுகள்'), findsOneWidget);
      expect(find.text('காலப்போக்கில் மாற்றங்கள்'), findsOneWidget);
      expect(find.text('ரிப்போர்ட்டின் வரம்புக்கு வெளியே'), findsOneWidget);
      expect(find.text('குறைவு'), findsOneWidget);
      expect(find.text('இரத்த அணுக்கள்'), findsOneWidget);
      expect(find.text('2 பரிசோதனைகள்'), findsOneWidget);
      expect(find.text('கடந்த 6 மாதங்கள்'), findsOneWidget);
      final list = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(find.text('மற்ற பரிசோதனைகள்'), 300, scrollable: list);
      expect(find.text('மற்ற பரிசோதனைகள்'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('கடந்த 6 மாதங்கள்'), -300, scrollable: list);
      await _tap(tester, find.text('Hemoglobin'));
      expect(find.byType(TrendChart), findsOneWidget);
      expect(find.text('அனைத்து முடிவுகள்'), findsOneWidget);
      expect(find.text('சமீபத்திய முடிவு'), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.state<NavigatorState>(find.byType(Navigator).last).pop();
      await tester.pumpAndSettle();
      await switchPerson(tester, 'Paati');
      expect(find.text('இன்னும் பரிசோதனை முடிவுகள் இல்லை'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  final egfrDocs = [
    _doc(30, 'Kidney May', personId: 1, documentDate: DateTime(2026, 5, 1), labs: const [
      LabResult(testName: 'eGFR', value: '90', unit: 'mL/min/1.73m²', referenceRange: '>60'),
    ]),
    _doc(31, 'Kidney August', personId: 1, documentDate: DateTime(2026, 8, 1), labs: const [
      LabResult(
          testName: 'eGFR - ESTIMATED GLOMERULAR', value: '88', unit: 'mL/min/1.73m²', referenceRange: '>60',
          method: 'CKD-EPI Formula 2021'),
      // A repeat saved before repeats were merged at extraction.
      LabResult(
          testName: 'eGFR - Estimated Glomerular Filtration Rate', value: '88', unit: 'mL/min/1.73m²',
          referenceRange: '>60', method: 'CKD-EPI Formula'),
    ]),
    _doc(32, 'Appa kidney', personId: 2, documentDate: DateTime(2026, 8, 1), labs: const [
      LabResult(testName: 'eGFR', value: '50', unit: 'mL/min/1.73m²', referenceRange: '>60'),
    ]),
  ];

  for (final locale in [null, AppLanguages.tamil]) {
    testWidgets('eGFR name variants are one Kidney test; long name wraps at 360dp 1.6x (${locale ?? 'en'})',
        (tester) async {
      await _pump(tester, docs: egfrDocs, textScale: 1.6, size: const Size(360, 5000), locale: locale);
      expect(tester.takeException(), isNull);
      const name = 'eGFR (Estimated Glomerular Filtration Rate)';
      final card = _row(find.text(name));
      expect(card, findsOneWidget, reason: 'one test, not one per printed name');
      final text = tester.widget<Text>(card);
      expect(text.maxLines, isNull);
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      expect(tester.getSize(card).height, greaterThan(40), reason: 'wrapped over several lines');
      await _tap(tester, card);
      expect(tester.takeException(), isNull);
      // The full name heads the page, wrapped; Amma's two reports only.
      final heading = tester.widget<Text>(find.text(name).first);
      expect(heading.maxLines, isNull);
      expect(find.byType(TrendChart), findsOneWidget);
      expect(find.textContaining('50'), findsNothing, reason: "Appa's result is not Amma's");
    });
  }
  // A kidney screen whose title is the type label: only its printed heading
  // names the panel. Summaries leave the extracted text out (as in the app).
  final panelDocs = [
    _doc(40, 'Lab report', personId: 1, documentDate: DateTime(2026, 9, 1), text: _kidneyScreenText, labs: const [
      LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
      LabResult(testName: 'Protein, Total', value: '6.71', unit: 'g/dL', referenceRange: '6.4 - 8.3'),
      LabResult(testName: 'Albumin', value: '4.00', unit: 'g/dL', referenceRange: '3.5 - 5.2'),
      LabResult(testName: 'Globulin', value: '2.71', unit: 'g/dL', referenceRange: '2.0 - 3.5'),
      LabResult(testName: 'A/G Ratio', value: '1.48', referenceRange: '1.0 - 2.1'),
    ]),
    // Stored earlier with no panel named anywhere: listed, under Other tests.
    _doc(41, 'Lab report', personId: 1, documentDate: DateTime(2025, 3, 1), labs: const [
      LabResult(testName: 'Globulin', value: '2.5', unit: 'mg/dL'),
    ]),
    // Appa's liver report: never shown for Amma.
    _doc(42, 'LIVER FUNCTION TEST', personId: 2, documentDate: DateTime(2026, 9, 3), labs: const [
      LabResult(testName: 'Albumin', value: '3.1', unit: 'g/dL', referenceRange: '3.5 - 5.2'),
    ]),
  ];

  testWidgets('KIDNEY FUNCTION SCREEN: protein, albumin, globulin, A/G under Kidney, not Liver', (tester) async {
    setTestToday(DateTime(2026, 10, 2, 9));
    final repo = _SummaryRepository(List.of(panelDocs));
    await _pump(tester, repository: repo);
    expect(find.text('Liver function'), findsNothing);
    expect(find.text('Kidney function'), findsOneWidget);
    expect(find.text('5 tests'), findsOneWidget);
    expect(find.text('Other tests'), findsOneWidget, reason: 'the earlier globulin in mg/dL names no panel');
    expect(_y(tester, 'Kidney function'), lessThan(_y(tester, 'Other tests')));
    final kidneyBottom = _y(tester, 'Other tests');
    double cardY(String key) => tester.getTopLeft(find.byKey(ValueKey('test-$key'))).dy;
    for (final k in ['creatinine||mg/dl', 'proteintotal||g/dl', 'albumin||g/dl', 'globulin||g/dl', 'agratio||']) {
      expect(cardY(k), greaterThan(_y(tester, 'Kidney function')), reason: k);
      expect(cardY(k), lessThan(kidneyBottom), reason: k);
    }
    expect(cardY('globulin||mg/dl'), greaterThan(kidneyBottom));
    expect(find.text('3.1 g/dL'), findsNothing, reason: "Appa's result is not Amma's");
    expect(repo.loaded, {40, 41}, reason: "only Amma's reports with shared tests are loaded in full");

    // Search by the new group name; the date filter still applies.
    await tester.enterText(find.byKey(const ValueKey('testSearch')), 'other tests');
    await tester.pumpAndSettle();
    expect(find.text('Globulin'), findsOneWidget);
    expect(find.text('Kidney function'), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('testSearch')), '');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Last 6 months'));
    expect(find.text('Other tests'), findsNothing, reason: 'March 2025 is outside the last 6 months');
    expect(find.text('Kidney function'), findsOneWidget);

    // Appa: his liver report's albumin is Liver.
    await _tap(tester, find.text('All time'));
    await switchPerson(tester, 'Appa');
    expect(find.text('Liver function'), findsOneWidget);
    expect(find.text('Kidney function'), findsNothing);
    expect(find.text('Creatinine'), findsNothing);
  });

  for (final locale in [null, AppLanguages.tamil]) {
    testWidgets('Other tests header at 360dp 1.6x (${locale ?? 'en'})', (tester) async {
      await _pump(tester, docs: [panelDocs[1]], textScale: 1.6, size: const Size(360, 5000), locale: locale);
      expect(tester.takeException(), isNull);
      final header = find.text(locale == null ? 'Other tests' : 'மற்ற பரிசோதனைகள்');
      expect(header, findsOneWidget);
      expect(tester.getTopRight(header).dx, lessThanOrEqualTo(360));
      await _tap(tester, find.byKey(const ValueKey('group-other')));
      await _tap(tester, find.byKey(const ValueKey('group-other')));
      expect(find.text('Globulin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  group('the same report saved twice', () {
    // Synthetic kidney screen, saved twice from the same file (same hash).
    const rows = [
      LabResult(testName: 'CREATININE', value: '0.72', unit: 'mg/dL', referenceRange: '0.5-1'),
      LabResult(testName: 'ALBUMIN', value: '4.10', unit: 'g/dL', referenceRange: '3.97-4.94'),
      LabResult(testName: 'A/G RATIO', value: '2.40', referenceRange: '0.9-2.0'),
    ];
    List<MedicalDocument> copies() => [
          _doc(50, 'Kidney screen', personId: 1, documentDate: DateTime(2026, 3, 14), labs: rows,
              text: _kidneyScreenText, hash: 'synthetic-hash'),
          _doc(51, 'Kidney screen', personId: 1, documentDate: DateTime(2026, 3, 14), labs: rows,
              text: _kidneyScreenText, hash: 'synthetic-hash'),
          _doc(52, 'Older report', personId: 1, documentDate: DateTime(2025, 9, 1), labs: const [
            LabResult(testName: 'Albumin/Globulin Ratio', value: '1.54', referenceRange: '0.9-2.0'),
          ]),
        ];

    testWidgets('one card per test in one group; details list each result once; nothing is written',
        (tester) async {
      setTestToday(DateTime(2026, 10, 2, 9));
      final repo = FakeRepository(copies());
      await _pump(tester, repository: repo);
      expect(find.text('Kidney function'), findsOneWidget);
      expect(find.text('Other tests'), findsNothing, reason: 'both A/G spellings are one Kidney test');
      expect(find.byKey(const ValueKey('test-agratio||')), findsOneWidget);
      expect(_row(find.text('A/G Ratio (Albumin/Globulin Ratio)')), findsOneWidget);
      expect(_row(find.text('2 results')), findsOneWidget, reason: 'A/G: this report once + the older one');
      expect(find.textContaining('1 result'), findsNothing, reason: 'creatinine and albumin counted once: no count');

      await _tap(tester, find.byKey(const ValueKey('test-agratio||')));
      expect(find.byType(TestResultDetailScreen), findsOneWidget);
      expect(find.text('2.40'), findsNWidgets(2), reason: 'latest + one row: the copy adds no row');
      expect(find.text('1.54'), findsOneWidget);
      final chart = tester.widget<TrendChart>(find.byType(TrendChart));
      expect([for (final p in chart.trend.points) p.valueText], ['1.54', '2.40']);
      expect(repo.docs, hasLength(3), reason: 'both copies are kept');
      expect(repo.updates, isEmpty, reason: 'opening details never writes');
      expect(repo.deleted, isEmpty);
    });
  });

  group('one result, not the whole report', () {
    // One synthetic kidney screen with many different tests, and an older
    // urea result from another date.
    List<MedicalDocument> manyTests() => [
          _doc(60, 'KIDNEY FUNCTION SCREEN', personId: 1, documentDate: DateTime(2026, 9, 1), hospital: 'Synthetic Lab',
              text: _kidneyScreenText, labs: const [
            LabResult(testName: 'Urea', value: '48', unit: 'mg/dL', referenceRange: '15 - 40', method: 'Urease', page: 1),
            LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL', referenceRange: '0.6 - 1.1', page: 1),
            LabResult(testName: 'Albumin', value: '4.00', unit: 'g/dL', referenceRange: '3.5 - 5.2', page: 1),
            LabResult(testName: 'Hemoglobin', value: '12.1', unit: 'g/dL', referenceRange: '12 - 15', page: 2),
            LabResult(testName: 'TSH', value: '2.2', unit: 'uIU/mL', referenceRange: '0.4 - 4.0', page: 2),
            LabResult(testName: 'Synthetic Marker Q', value: '7', unit: 'U/L', page: 2),
          ]),
          _doc(61, '', personId: 1, documentDate: DateTime(2026, 3, 1), labs: const [
            LabResult(testName: 'Urea', value: '30', unit: 'mg/dL', referenceRange: '15 - 40'),
          ]),
        ];

    Finder inRow(String key, Finder f) => find.descendant(of: find.byKey(ValueKey(key)), matching: f);

    testWidgets('separate cards in their groups; a row shows that result and opens its report', (tester) async {
      setTestToday(DateTime(2026, 10, 2, 9));
      final repo = FakeRepository(manyTests());
      await _pump(tester, repository: repo);
      for (final k in ['urea||mg/dl', 'creatinine||mg/dl', 'albumin||g/dl', 'hemoglobin||g/dl', 'tsh||uiu/ml']) {
        expect(find.byKey(ValueKey('test-$k')), findsOneWidget, reason: k);
      }
      expect(find.text('Kidney function'), findsOneWidget);
      expect(find.text('Blood count'), findsOneWidget);
      expect(find.text('Thyroid'), findsOneWidget);
      expect(find.text('Other tests'), findsOneWidget);
      expect(find.byKey(const ValueKey('group-other')), findsOneWidget, reason: 'Synthetic Marker Q only');
      // Range status on a card only from its own report's printed range.
      Finder onCard(String k, Finder f) => find.descendant(of: find.byKey(ValueKey('test-$k')), matching: f);
      expect(onCard('creatinine||mg/dl', find.byKey(const ValueKey('withinRange'))), findsOneWidget);
      expect(onCard('urea||mg/dl', find.byKey(const ValueKey('withinRange'))), findsNothing, reason: 'High');
      expect(onCard('urea||mg/dl', find.text('High')), findsOneWidget);
      expect(onCard('syntheticmarkerq||u/l', find.byKey(const ValueKey('withinRange'))), findsNothing,
          reason: 'no range printed: no status');
      expect(find.descendant(of: find.byKey(const ValueKey('group-other')), matching: find.text('1 test')), findsOneWidget,
          reason: 'albumin is on a printed kidney screen');

      await _tap(tester, find.byKey(const ValueKey('test-urea||mg/dl')));
      expect(find.byType(TrendChart), findsOneWidget, reason: 'charts unchanged');
      const row = 'result-60-0';
      expect(inRow(row, find.text('48 mg/dL')), findsOneWidget);
      expect(inRow(row, find.text('High')), findsOneWidget, reason: 'from the valid printed range');
      expect(inRow(row, find.text('Range on report: 15 - 40')), findsOneWidget);
      expect(inRow(row, find.text('1 September 2026')), findsOneWidget);
      expect(inRow(row, find.text('Method: Urease')), findsOneWidget);
      expect(inRow(row, find.text('Hospital: Synthetic Lab')), findsOneWidget);
      expect(inRow(row, find.text('From report: KIDNEY FUNCTION SCREEN · Page 1')), findsOneWidget,
          reason: 'the printed title, never a group name');
      expect(find.text('Group: Kidney function (based on the test name)'), findsOneWidget);
      expect(find.text('Groups are added by the app. They are not printed on the report.'), findsOneWidget);
      for (final other in ['Creatinine', 'Albumin', 'Hemoglobin', '0.9 mg/dL', '12.1 g/dL']) {
        expect(find.text(other), findsNothing, reason: 'only this test: $other');
      }
      // The older report has no title: its type name is shown.
      expect(inRow('result-61-0', find.text('From report: Lab Report')), findsOneWidget);

      await _tap(tester, find.byKey(const ValueKey(row)));
      final details = tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen));
      expect(details.document.id, 60);
      expect(details.highlightLabIndex, 0);
      expect(details.page, 1);
      expect(find.byKey(const ValueKey('labRowHighlight')), findsOneWidget, reason: 'the urea row is marked');
      expect(repo.updates, isEmpty, reason: 'opening a result never writes');
      expect(repo.deleted, isEmpty);
      expect(repo.docs.first.labResults, hasLength(6));
    });

    testWidgets('a shared test placed by the printed panel, and an unknown test, say so', (tester) async {
      setTestToday(DateTime(2026, 10, 2, 9));
      await _pump(tester, repository: _SummaryRepository(manyTests()));
      await _tap(tester, find.byKey(const ValueKey('test-albumin||g/dl')));
      expect(find.text("Group: Kidney function (based on the report's panel heading)"), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Synthetic Marker Q'));
      expect(find.textContaining('Group:'), findsNothing, reason: 'no group is claimed for an unknown test');
      expect(find.textContaining('Range on report'), findsNothing);
      expect(find.text('No reference range printed on this report'), findsOneWidget);
    });

    testWidgets('a shared test with no printed panel: Other tests, no group claimed', (tester) async {
      await _pump(tester, docs: [panelDocs[1]]);
      expect(find.text('Other tests'), findsOneWidget);
      await _tap(tester, find.text('Globulin'));
      expect(find.textContaining('Group:'), findsNothing);
      expect(find.text('From report: Lab Report'), findsOneWidget, reason: 'the default title in the app language');
    });

    for (final locale in [null, AppLanguages.tamil]) {
      testWidgets('history at 360dp 1.6x (${locale ?? 'en'})', (tester) async {
        setTestToday(DateTime(2026, 10, 2, 9));
        await _pump(tester, docs: manyTests(), textScale: 1.6, size: const Size(360, 5000), locale: locale);
        await _tap(tester, find.byKey(const ValueKey('test-urea||mg/dl')));
        expect(tester.takeException(), isNull);
        final row = find.byKey(const ValueKey('result-60-0'));
        expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
        expect(tester.getTopRight(row).dx, lessThanOrEqualTo(360));
        if (locale != null) expect(find.textContaining('குழு: சிறுநீரகச் செயல்பாடு'), findsOneWidget);
        await _tap(tester, row);
        expect(find.byType(DocumentDetailsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
