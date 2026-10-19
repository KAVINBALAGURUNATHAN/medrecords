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
  testWidgets('every result is listed by report date, newest first, date not known last', (tester) async {
    await _pump(tester);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Health')), findsOneWidget,
        reason: 'the screen is called Health, like its tab');
    expect(find.text('Trends'), findsNothing);
    expect(find.text('Test results'), findsOneWidget, reason: 'tab label kept');
    expect(find.text('All test results'), findsOneWidget);
    for (final t in ['Hemoglobin', 'Urine Sugar', 'TSH', 'Platelets', 'Creatinine']) {
      expect(find.text(t), findsWidgets, reason: t);
    }
    expect(find.text('11.2 g/dL'), findsOneWidget);
    expect(find.text('12.5 g/dL'), findsOneWidget);
    expect(find.text('Nil'), findsOneWidget);
    expect(find.text('1.4 mg/dL'), findsOneWidget);

    // Relevant date: the report date (3 Aug), never the printed or upload date.
    expect(find.text('3 August 2026'), findsOneWidget);
    expect(find.text('1 August 2026'), findsNothing);
    expect(find.text('10 May 2026'), findsOneWidget);
    expect(find.text('Date not known'), findsOneWidget);
    expect(find.text('30 September 2026'), findsNothing, reason: 'upload date is never used');
    expect(_y(tester, '3 August 2026'), lessThan(_y(tester, '10 May 2026')));
    expect(_y(tester, '10 May 2026'), lessThan(_y(tester, 'Date not known')));
    expect(_y(tester, '11.2 g/dL'), lessThan(_y(tester, '10 May 2026')), reason: 'listed under its date');
    expect(_y(tester, '1.4 mg/dL'), greaterThan(_y(tester, 'Date not known')));

    // Results of one report are under that report's header.
    expect(find.text('Blood test August'), findsOneWidget);
    expect(_y(tester, 'Blood test August'), lessThan(_y(tester, '11.2 g/dL')));
    expect(_y(tester, 'TSH'), lessThan(_y(tester, '10 May 2026')));

    // Hospital: the filed hospital when known, else the printed name.
    expect(find.text('City Lab, Chennai'), findsOneWidget);
    expect(find.text('CITY LAB PVT'), findsNothing);
    expect(find.text('Old Clinic'), findsOneWidget);

    // Medicines and doses are not part of test results.
    expect(find.text('Amma prescription'), findsNothing);
    expect(find.textContaining('500 mg'), findsNothing);
  });

  testWidgets('a result printed twice in one report (in two panels) is listed once, with a note', (tester) async {
    // Synthetic: the same BUN value in a kidney panel ("..., SERUM") and again
    // in a BUN/creatinine ratio panel without the suffix.
    await _pump(tester, docs: [
      _doc(20, 'Kidney panel', personId: 1, documentDate: DateTime(2026, 7, 1), labs: const [
        LabResult(testName: 'UREA. , SERUM', value: '30', unit: 'mg/dL', referenceRange: '17-49', method: 'Calculated'),
        LabResult(
            testName: 'BLOOD UREA NITROGEN , SERUM', value: '14', unit: 'mg/dL', referenceRange: '8.0 - 23.0', method: 'Calculated'),
        LabResult(testName: 'BLOOD UREA NITROGEN', value: '14', unit: 'mg/dL', referenceRange: '8.0 - 23.0', method: 'Calculated'),
        LabResult(testName: 'BUN / CREATININE RATIO', value: '17.5', method: 'Calculated'),
      ]),
    ]);
    expect(find.text('Blood Urea Nitrogen'), findsOneWidget);
    expect(find.text('14 mg/dL'), findsOneWidget);
    expect(find.text('Printed twice in this report'), findsOneWidget);
    // Different tests stay: urea and the ratio are listed too, without the note.
    expect(find.text('Urea'), findsOneWidget);
    expect(find.text('30 mg/dL'), findsOneWidget);
    expect(find.text('BUN / Creatinine Ratio'), findsOneWidget);
  });

  testWidgets('the same test with a different value in one report: both listed', (tester) async {
    await _pump(tester, docs: [
      _doc(21, 'Two BUN values', personId: 1, documentDate: DateTime(2026, 7, 1), labs: const [
        LabResult(testName: 'BLOOD UREA NITROGEN , SERUM', value: '14', unit: 'mg/dL', referenceRange: '8.0 - 23.0'),
        LabResult(testName: 'BLOOD UREA NITROGEN', value: '15', unit: 'mg/dL', referenceRange: '8.0 - 23.0'),
      ]),
    ]);
    expect(find.text('Blood Urea Nitrogen'), findsNWidgets(2));
    expect(find.text('14 mg/dL'), findsOneWidget);
    expect(find.text('15 mg/dL'), findsOneWidget);
    expect(find.textContaining('Printed'), findsNothing);
  });

  testWidgets('missing unit: the value is shown as written', (tester) async {
    await _pump(tester);
    expect(find.text('2.5'), findsOneWidget);
    expect(find.text('Platelets'), findsOneWidget);
  });

  testWidgets('High / Low only from a plain numeric range on the report', (tester) async {
    await _pump(tester);
    expect(find.text('Range on report: 12 - 15 g/dL'), findsNWidgets(2));
    // 11.2 below 12 - 15: Low. 1.4 above 0.6 - 1.1: High. 12.5 within: nothing.
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    // Range printed with a unit is shown, not parsed: no flag, no doubled unit.
    expect(find.text('Range on report: 0.4 - 4.0 uIU/mL'), findsOneWidget);
    // No range at all: no flag.
    expect(find.text('Within the printed range'), findsNothing);
    expect(_y(tester, 'Low'), lessThan(_y(tester, '10 May 2026')), reason: 'Low belongs to 11.2 (August)');
    expect(_y(tester, 'High'), greaterThan(_y(tester, 'Date not known')), reason: 'High belongs to creatinine');
  });

  testWidgets('a test on two dates gets a chart; single results do not', (tester) async {
    await _pump(tester);
    expect(find.text('Changes over time'), findsOneWidget);
    expect(find.text('Hemoglobin (g/dL)'), findsOneWidget);
    expect(find.text('Show chart'), findsOneWidget, reason: 'only hemoglobin has 2+ dated numeric results');
    expect(find.byType(TrendChart), findsNothing);
    await _tap(tester, find.text('Show chart'));
    expect(find.byType(TrendChart), findsOneWidget);
    final chart = tester.widget<TrendChart>(find.byType(TrendChart));
    expect(chart.trend.unit, 'g/dL');
    expect([for (final p in chart.trend.points) p.valueText], ['12.5', '11.2']);
    expect([for (final p in chart.trend.points) p.date], [DateTime(2026, 5, 10), DateTime(2026, 8, 3)]);
    await _tap(tester, find.text('Hide chart'));
    expect(find.byType(TrendChart), findsNothing);
  });

  testWidgets('one numeric result: listed, without a chart section', (tester) async {
    await _pump(tester, docs: [
      _doc(1, 'Single test', personId: 1, documentDate: DateTime(2026, 6, 1), labs: const [
        LabResult(testName: 'Glucose', value: '98', unit: 'mg/dL', referenceRange: '70 - 100'),
      ]),
    ]);
    expect(find.text('98 mg/dL'), findsOneWidget);
    expect(find.text('Range on report: 70 - 100 mg/dL'), findsOneWidget);
    expect(find.text('Changes over time'), findsNothing);
    expect(find.byType(TrendChart), findsNothing);
    expect(find.text('No test results yet'), findsNothing);
    expect(find.text('High'), findsNothing);
    expect(find.text('Low'), findsNothing);
  });

  testWidgets('tapping a result opens its report', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('1.4 mg/dL'));
    expect(find.byType(DocumentDetailsScreen), findsOneWidget);
    expect(tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen)).document.id, 12);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Blood test May'));
    expect(tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen)).document.id, 11);
  });

  testWidgets('only the selected person\'s results are shown', (tester) async {
    await _pump(tester);
    expect(find.text('Cholesterol'), findsNothing);
    await switchPerson(tester, 'Appa');
    expect(find.text('Cholesterol'), findsOneWidget);
    expect(find.text('250 mg/dL'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Hemoglobin'), findsNothing);
    expect(find.text('Creatinine'), findsNothing);
    expect(find.text('Changes over time'), findsNothing);
  });

  testWidgets('"Everyone" never mixes people', (tester) async {
    await _pump(tester, person: PersonFilter.all);
    // The first person is shown, alone.
    expect(find.text('Hemoglobin'), findsWidgets);
    expect(find.text('Cholesterol'), findsNothing);
  });

  testWidgets('empty state only when the person has no lab results', (tester) async {
    await _pump(tester, person: const PersonFilter.person(3));
    expect(find.text('No test results yet'), findsOneWidget);
    expect(find.text('Test results show here after you add a lab report in Records.'), findsOneWidget);
    expect(find.text('Add record'), findsOneWidget);
    expect(find.text('All test results'), findsNothing);
  });

  testWidgets('Medicines taken stays a separate tab', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Medicines taken'));
    expect(find.text('No doses to show yet'), findsOneWidget);
    expect(find.text('Hemoglobin'), findsNothing);
    expect(find.text('All test results'), findsNothing);
  });

  for (final scale in const [1.0, 1.6]) {
    testWidgets('large text ${scale}x at 360dp: no overflow, chart opens', (tester) async {
      await _pump(tester, textScale: scale, size: const Size(360, 3000));
      expect(tester.takeException(), isNull);
      await _tap(tester, find.text('Show chart'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tamil at 360dp ${scale}x: results, chart and empty state lay out', (tester) async {
      await _pump(tester, textScale: scale, size: const Size(360, 3000), locale: AppLanguages.tamil);
      expect(tester.takeException(), isNull);
      expect(find.text('பரிசோதனை முடிவுகள்'), findsOneWidget);
      expect(find.text('அனைத்துப் பரிசோதனை முடிவுகள்'), findsOneWidget);
      expect(find.text('காலப்போக்கில் மாற்றங்கள்'), findsOneWidget);
      expect(find.text('தேதி தெரியவில்லை'), findsOneWidget);
      expect(find.text('அதிகம்'), findsOneWidget);
      expect(find.text('குறைவு'), findsOneWidget);
      await _tap(tester, find.text('வரைபடத்தைக் காட்டு'));
      expect(find.byType(TrendChart), findsOneWidget);
      expect(tester.takeException(), isNull);
      await switchPerson(tester, 'Paati');
      expect(find.text('இன்னும் பரிசோதனை முடிவுகள் இல்லை'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
