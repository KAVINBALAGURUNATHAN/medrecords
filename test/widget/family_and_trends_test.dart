import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/trends/presentation/trend_chart.dart';

import '../helpers/person_switcher.dart';
import 'ui_flow_test.dart' show FakePersonRepository, doc, pumpApp;
import '../helpers/field_finders.dart';

/// Synthetic names and values only.
final _people = [
  Person(id: 1, name: 'Test Parent', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Test Self', relation: 'Me', createdAt: DateTime(2026, 1, 2)),
];

final _docs = [
  doc(1, 'Parent kidney panel', DateTime(2026, 9, 10), personId: 1, hospital: 'Lab A', labResults: const [
    LabResult(testName: 'Creatinine, Serum', value: '0.66', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
    LabResult(testName: 'Urea', value: '30', unit: 'mg/dL'),
  ]),
  doc(2, 'Parent older panel', DateTime(2026, 3, 5), personId: 1, hospital: 'Lab B', labResults: const [
    LabResult(testName: 'CREATININE', value: '0.80', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
    LabResult(testName: 'Sodium', value: '140', unit: 'mmol/L'),
  ]),
  doc(3, 'Self prescription', DateTime(2026, 8, 1), personId: 2, type: DocumentType.prescription,
      doctor: 'Dr. Example', medicines: const [Medicine(name: 'Test tablet 1'), Medicine(name: 'Test tablet 2')]),
  doc(4, 'Old unassigned note', DateTime(2025, 12, 1), type: DocumentType.other, hospital: 'Clinic C'),
];

void tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

/// "Add family member" in the person switcher sheet.
Future<void> _openAddPerson(WidgetTester tester) async {
  await tester.tap(activePersonPill);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Add family member'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('family switcher filters the timeline', (tester) async {
    tall(tester);
    await pumpApp(tester, _docs, people: FakePersonRepository(List.of(_people)));

    // No Everyone: opens on the first family member.
    expect(find.text('Viewing: Test Parent'), findsOneWidget);
    expect(find.text('Viewing: Everyone'), findsNothing);
    expect(find.text('Parent kidney panel'), findsOneWidget);
    expect(find.text('Parent older panel'), findsOneWidget);
    expect(find.text('Self prescription'), findsNothing);
    expect(find.text('Old unassigned note'), findsNothing);

    await switchPerson(tester, 'Test Self');
    expect(find.text('Self prescription'), findsOneWidget);
    expect(find.text('Parent kidney panel'), findsNothing);

    await switchPerson(tester, 'Unassigned');
    expect(find.text('Old unassigned note'), findsOneWidget);
    expect(find.text('Parent kidney panel'), findsNothing);
  });

  testWidgets('type chips filter the timeline', (tester) async {
    tall(tester);
    await pumpApp(tester, [
      ..._docs,
      doc(5, 'Parent prescription', DateTime(2026, 7, 1), personId: 1, type: DocumentType.prescription),
    ], people: FakePersonRepository(List.of(_people)));
    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Prescription'));
    await tester.pumpAndSettle();
    expect(find.text('Parent prescription'), findsOneWidget);
    expect(find.text('Self prescription'), findsNothing, reason: "another person's record");
    expect(find.text('Parent kidney panel'), findsNothing);
    expect(find.text('1 record'), findsOneWidget);
  });

  testWidgets('a person with no records gets an empty state; adding a person selects them',
      (tester) async {
    final people = FakePersonRepository(List.of(_people));
    await pumpApp(tester, _docs, people: people);
    await _openAddPerson(tester);
    await tester.enterText(fieldLabelled('Name'), 'Test Child');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(people.people.map((p) => p.name), contains('Test Child'));
    expect(find.text('No records for Test Child yet'), findsOneWidget);
    expect(find.text('Add record'), findsOneWidget);
  });

  testWidgets('grandparents can be picked as a relation', (tester) async {
    final people = FakePersonRepository(List.of(_people));
    await pumpApp(tester, _docs, people: people);
    await _openAddPerson(tester);
    expect(find.text('Grandfather'), findsOneWidget);
    await tester.enterText(fieldLabelled('Name'), 'Test Elder');
    await tester.tap(find.text('Grandmother'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final added = people.people.firstWhere((p) => p.name == 'Test Elder');
    expect(added.relation, 'Grandmother');
  });

  testWidgets('cards show saved document details and the person, never lab values', (tester) async {
    tall(tester);
    await pumpApp(tester, _docs, people: FakePersonRepository(List.of(_people)));
    // Lab values are in Health Insights and the record's details.
    expect(find.text('Creatinine'), findsNothing);
    expect(find.text('0.66 mg/dL'), findsNothing);
    // Person tag on assigned cards.
    expect(find.text('Test Parent'), findsNWidgets(2)); // 2 cards
    expect(find.text('Not specified'), findsNothing);
    await switchPerson(tester, 'Test Self');
    expect(find.text('2 medicines: Test tablet, Test tablet'), findsOneWidget);
    expect(find.textContaining('Dr. Example'), findsOneWidget);
  });

  testWidgets('details: High/Low only for numeric values with parseable ranges', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await pumpApp(tester, [
      doc(1, 'Panel', DateTime(2026, 9, 10), labResults: const [
        LabResult(testName: 'Alpha', value: '9.5', unit: 'g/dL', referenceRange: '12 - 16'),
        LabResult(testName: 'Beta', value: '250', unit: 'mg/dL', referenceRange: '<200'),
        LabResult(testName: 'Gamma', value: '7.0', referenceRange: 'Adult: 5-6, Child: 4-5'),
        LabResult(testName: 'Delta', value: 'Positive', referenceRange: '0 - 1'),
        LabResult(testName: 'Epsilon', value: '99', unit: 'mg/dL'),
        LabResult(testName: 'Alpha', value: '9.5', unit: 'g/dL', referenceRange: '12 - 16'),
      ]),
    ]);
    await tester.tap(find.text('Panel'));
    await tester.pumpAndSettle();

    // The exact repeat of Alpha (a row saved before repeats were merged)
    // is shown once, without a note; both rows stay stored.
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('High'), findsOneWidget); // Beta only
    expect(find.text('Printed twice in this report'), findsNothing);
    expect(find.text('Range on report: Adult: 5-6, Child: 4-5'), findsOneWidget);
  });

  testWidgets('details: the person can be set for a record', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final repo = await pumpApp(tester, _docs, people: FakePersonRepository(List.of(_people)));
    await switchPerson(tester, 'Unassigned');
    await tester.tap(find.text('Old unassigned note'));
    await tester.pumpAndSettle();
    // Unassigned: a small chip asks who the record is for.
    expect(find.text('Who is this for?'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Family member: Unassigned')), findsOneWidget);

    await tester.tap(find.text('Who is this for?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test Self (Me)'));
    await tester.pumpAndSettle();

    expect(repo.assignments, [(4, 2)]);
    expect(find.text('For: Test Self (Me)'), findsOneWidget);
  });

  testWidgets('details: editing keeps the family member, or saves the new one', (tester) async {
    tall(tester);
    final repo = await pumpApp(tester, _docs, people: FakePersonRepository(List.of(_people)));
    await tester.tap(find.text('Parent kidney panel'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit record'));
    await tester.pumpAndSettle();
    expect(find.text('Test Parent (Mother)'), findsOneWidget, reason: 'pre-selected');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(repo.updates.last.personId, 1);

    await tester.tap(find.byTooltip('Edit record'));
    await tester.pumpAndSettle();
    await tester.tap(fieldLabelled('Family member', type: InputDecorator));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test Self (Me)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(repo.updates.last.personId, 2);
    expect(repo.assignments, isEmpty, reason: 'saved by the edit itself, not re-assigned afterwards');
    expect(find.text('For: Test Self (Me)'), findsOneWidget);
  });

  testWidgets('test results list every result; a test on 2+ dates gets a chart', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await pumpApp(tester, _docs, people: FakePersonRepository(List.of(_people)));
    await switchPerson(tester, 'Test Parent');
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Health'));
    await tester.pumpAndSettle();

    // The menu item and the screen are both called Health.
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Health')), findsOneWidget);
    expect(find.text('Trends'), findsNothing);

    // One compact entry per test, also tests with only one result.
    expect(find.text('All test results'), findsNothing);
    expect(find.text('Urea'), findsOneWidget);
    expect(find.text('Sodium'), findsOneWidget);
    expect(find.text('30 mg/dL'), findsOneWidget);
    expect(find.text('140 mmol/L'), findsOneWidget);
    expect(find.text('Creatinine'), findsNWidgets(2), reason: 'latest results and changes over time');
    expect(find.text('0.66 mg/dL'), findsOneWidget, reason: 'latest');
    expect(find.text('2 results'), findsOneWidget);
    expect(find.text('High'), findsNothing);
    expect(find.byType(TrendChart), findsNothing, reason: 'only a small line on the dashboard');

    // Creatinine's details: chart (2 dates) and every value.
    await tester.tap(find.text('Creatinine').last);
    await tester.pumpAndSettle();
    expect(find.byType(TrendChart), findsOneWidget);
    expect(find.text('0.66 mg/dL'), findsNWidgets(2), reason: 'latest result and its row');
    expect(find.text('0.80 mg/dL'), findsOneWidget);
    expect(find.text('Range on report: 0.6 - 1.1'), findsNWidgets(2));
    expect(find.textContaining('reference range on the latest report (0.6 - 1.1)'), findsOneWidget);
    expect(find.text('Discuss results with your doctor.'), findsOneWidget);
  });

  testWidgets('test results empty state for a person without lab results', (tester) async {
    await pumpApp(tester, _docs, people: FakePersonRepository(List.of(_people)));
    await switchPerson(tester, 'Test Self');
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Health'));
    await tester.pumpAndSettle();
    expect(find.text('No test results yet'), findsOneWidget);
    expect(find.text('Add record'), findsOneWidget);
    expect(find.byType(TrendChart), findsNothing);
  });

  testWidgets('large text: timeline, details and trends do not overflow', (tester) async {
    await pumpApp(tester, _docs, people: FakePersonRepository(List.of(_people)), textScale: 1.6);
    expect(tester.takeException(), isNull);
    await switchPerson(tester, 'Test Parent');
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Health'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parent kidney panel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('search can be narrowed to a person', (tester) async {
    tall(tester);
    await pumpApp(tester, _docs, people: FakePersonRepository(List.of(_people)));
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'panel');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('2 records found'), findsOneWidget);

    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Test Self'));
    await tester.pumpAndSettle();
    expect(find.text('No matching records'), findsOneWidget);
  });
}
