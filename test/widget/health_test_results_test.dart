import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/domain/hospital.dart';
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
    );

final _docs = [
  // Report date (3 Aug) differs from the printed date (1 Aug): 3 Aug is used.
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
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = size.width > 500 ? 2 : 1;
  addTearDown(tester.view.reset);
  if (locale != null) {
    setCurrentLocale(locale);
    addTearDown(() => setCurrentLocale(AppLanguages.english));
  }
  final repo = FakeRepository(List.of(docs ?? _docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    hospitals: _FakeHospitals(_hospitals),
    medicines: FakeMedicinesRepository(plans: []),
    appointments: FakeAppointmentRepository([]),
    doseLog: FakeDoseLogRepository([]),
    reminderScheduler: FakeReminderScheduler(),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: TrendsScreen(initialPerson: person),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

double _y(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

void main() {
  testWidgets('one compact entry per test: latest value and date, previous, direction', (tester) async {
    await _pump(tester);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Health')), findsOneWidget,
        reason: 'the screen is called Health, like its tab');
    expect(find.text('Test results'), findsOneWidget, reason: 'tab label kept');
    // No per-report cards any more: Records shows whole reports.
    expect(find.text('All test results'), findsNothing);
    expect(find.text('Blood test August'), findsNothing);
    expect(find.text('Blood test May'), findsNothing);

    // Hemoglobin once, with its latest (report date 3 Aug, never the
    // printed 1 Aug or the upload date) and previous value.
    expect(find.text('Hemoglobin'), findsOneWidget);
    expect(find.text('11.2 g/dL'), findsOneWidget);
    expect(find.text('3 August 2026'), findsWidgets);
    expect(find.text('1 August 2026'), findsNothing);
    expect(find.text('Previous: 12.5 g/dL, 10 May 2026'), findsOneWidget);
    expect(find.text('Lower than previous'), findsOneWidget);
    expect(find.text('2 results · See details'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget, reason: '11.2 below the printed 12 - 15');

    // Single-result and non-numeric tests are listed with the value as written.
    for (final t in ['Urine Sugar', 'TSH', 'Platelets']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Nil'), findsOneWidget);
    expect(find.text('2.5'), findsOneWidget);
    expect(find.text('Higher than previous'), findsNothing);
    expect(find.text('Same as previous'), findsNothing);

    // Undated creatinine: not a test card, only in the "without a date" line.
    expect(find.text('1 result without a date'), findsOneWidget);
    expect(find.text('Creatinine'), findsNothing);
    expect(find.text('30 September 2026'), findsNothing, reason: 'upload date is never used');
    await _tap(tester, find.text('1 result without a date'));
    expect(find.text('Creatinine'), findsOneWidget);
    expect(find.text('1.4 mg/dL'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);

    // Medicines and doses are not part of test results.
    expect(find.text('Amma prescription'), findsNothing);
    expect(find.textContaining('500 mg'), findsNothing);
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
    expect(find.text('Blood Urea Nitrogen'), findsOneWidget);
    expect(find.text('1 result · See details'), findsOneWidget, reason: 'BUN printed twice counts once');
    expect(find.text('Creatinine'), findsOneWidget);
    expect(find.text('2 results · See details'), findsOneWidget, reason: 'printed 3 times + 1 older report');
    expect(find.text('Same as previous'), findsOneWidget);
    expect(find.textContaining('Printed'), findsNothing, reason: 'the note stays in Records');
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
    expect(find.text('mg/dL'), findsOneWidget, reason: 'says which one');
    expect(find.text('mmol/L'), findsOneWidget);
    expect(find.textContaining('Previous'), findsNothing);
    await _tap(tester, find.text('5.1 mmol/L'));
    expect(find.byType(TrendChart), findsNothing);
    expect(find.text('A chart needs results written as numbers on 2 or more dates.'), findsOneWidget);
  });

  testWidgets('test details: chart with 2+ dated numeric results, every value opens its report', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Hemoglobin'));
    expect(find.byType(TestResultDetailScreen), findsOneWidget);
    final chart = tester.widget<TrendChart>(find.byType(TrendChart));
    expect(chart.trend.unit, 'g/dL');
    expect([for (final p in chart.trend.points) p.valueText], ['12.5', '11.2']);
    expect([for (final p in chart.trend.points) p.date], [DateTime(2026, 5, 10), DateTime(2026, 8, 3)]);
    expect(find.text('All results'), findsOneWidget);
    expect(_y(tester, '3 August 2026'), lessThan(_y(tester, '10 May 2026')), reason: 'newest first');
    expect(find.text('Blood test August'), findsOneWidget);
    await _tap(tester, find.text('12.5 g/dL'));
    expect(find.byType(DocumentDetailsScreen), findsOneWidget);
    expect(tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen)).document.id, 11);
  });

  testWidgets('a single result has no chart; an undated result opens its report', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('TSH'));
    expect(find.byType(TrendChart), findsNothing);
    expect(find.text('Range on report: 0.4 - 4.0 uIU/mL'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('1 result without a date'));
    await _tap(tester, find.text('1.4 mg/dL'));
    expect(tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen)).document.id, 12);
  });

  testWidgets('search by test name and date filters', (tester) async {
    setTestToday(DateTime(2026, 10, 2, 9));
    await _pump(tester);
    await tester.enterText(find.byKey(const ValueKey('testSearch')), 'hemo');
    await tester.pumpAndSettle();
    expect(find.text('Hemoglobin'), findsOneWidget);
    expect(find.text('TSH'), findsNothing);
    expect(find.text('1 result without a date'), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('testSearch')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching test results'), findsOneWidget);
    expect(find.text('No test results yet'), findsNothing);
    await _tap(tester, find.text('Clear search and dates'));
    expect(find.text('TSH'), findsOneWidget);

    // Last 6 months (from 2 Apr 2026): both hemoglobin dates are in; undated is out.
    await _tap(tester, find.text('Last 6 months'));
    expect(find.text('Hemoglobin'), findsOneWidget);
    expect(find.text('1 result without a date'), findsNothing);
    await _tap(tester, find.text('All time'));
    expect(find.text('1 result without a date'), findsOneWidget);
  });

  testWidgets("only the selected person's results are shown", (tester) async {
    await _pump(tester);
    expect(find.text('Cholesterol'), findsNothing);
    await switchPerson(tester, 'Appa');
    expect(find.text('Cholesterol'), findsOneWidget);
    expect(find.text('250 mg/dL'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Hemoglobin'), findsNothing);
    expect(find.text('1 result without a date'), findsNothing);
  });

  testWidgets('"Everyone" never mixes people', (tester) async {
    await _pump(tester, person: PersonFilter.all);
    expect(find.text('Hemoglobin'), findsOneWidget);
    expect(find.text('Cholesterol'), findsNothing);
  });

  testWidgets('empty state only when the person has no lab results', (tester) async {
    await _pump(tester, person: const PersonFilter.person(3));
    expect(find.text('No test results yet'), findsOneWidget);
    expect(find.text('Test results show here after you add a lab report in Records.'), findsOneWidget);
    expect(find.text('Add record'), findsOneWidget);
    expect(find.byKey(const ValueKey('testSearch')), findsNothing);
  });

  testWidgets('Medicines taken stays a separate tab', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Medicines taken'));
    expect(find.text('No doses to show yet'), findsOneWidget);
    expect(find.text('Hemoglobin'), findsNothing);
  });

  for (final scale in const [1.0, 1.6]) {
    testWidgets('large text ${scale}x at 360dp: no overflow, details open', (tester) async {
      await _pump(tester, textScale: scale, size: const Size(360, 3000));
      expect(tester.takeException(), isNull);
      await _tap(tester, find.text('1 result without a date'));
      expect(tester.takeException(), isNull);
      await _tap(tester, find.text('Hemoglobin'));
      expect(find.byType(TrendChart), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tamil at 360dp ${scale}x: summary, details and empty state lay out', (tester) async {
      await _pump(tester, textScale: scale, size: const Size(360, 3000), locale: AppLanguages.tamil);
      expect(tester.takeException(), isNull);
      expect(find.text('பரிசோதனை முடிவுகள்'), findsOneWidget);
      expect(find.text('தேதி இல்லாத 1 முடிவு'), findsOneWidget);
      expect(find.text('முந்தையதை விடக் குறைவு'), findsOneWidget);
      expect(find.text('குறைவு'), findsOneWidget);
      expect(find.text('கடந்த 6 மாதங்கள்'), findsOneWidget);
      await _tap(tester, find.text('Hemoglobin'));
      expect(find.byType(TrendChart), findsOneWidget);
      expect(find.text('அனைத்து முடிவுகள்'), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.state<NavigatorState>(find.byType(Navigator).last).pop();
      await tester.pumpAndSettle();
      await switchPerson(tester, 'Paati');
      expect(find.text('இன்னும் பரிசோதனை முடிவுகள் இல்லை'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
