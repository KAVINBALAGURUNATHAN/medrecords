import 'dart:convert';
import 'dart:typed_data';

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
import 'package:medrecords/features/summary/data/summary_sharer.dart';
import 'package:medrecords/features/summary/presentation/doctor_summary_screen.dart';

import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/summary/domain/doctor_summary.dart';
import 'package:medrecords/features/summary/data/doctor_summary_pdf.dart';

import '../helpers/fake_medicines.dart';
import '../helpers/person_switcher.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc, pumpApp;

/// Synthetic names and values only.
final _people = [
  Person(id: 1, name: 'Test Parent', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Test Self', relation: 'Me', createdAt: DateTime(2026, 1, 2)),
];

final _docs = [
  doc(1, 'Parent kidney panel', DateTime(2026, 9, 10), personId: 1, hospital: 'Lab A', labResults: const [
    LabResult(testName: 'Creatinine, Serum', value: '1.4', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
  ]),
  doc(2, 'Parent older panel', DateTime(2026, 3, 5), personId: 1, hospital: 'Lab B', labResults: const [
    LabResult(testName: 'CREATININE', value: '0.80', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
  ]),
  doc(3, 'Parent prescription', DateTime(2026, 9, 20), personId: 1, type: DocumentType.prescription,
      doctor: 'Dr. Example', medicines: const [Medicine(name: 'Test tablet 10 mg', frequency: 'Once a day')]),
  doc(4, 'Self note', DateTime(2026, 8, 1), personId: 2, type: DocumentType.other),
];

class FakeSharer implements SummarySharer {
  FakeSharer({this.canShare = true});

  @override
  final bool canShare;
  final shared = <(Uint8List, String)>[];

  @override
  Future<void> share(Uint8List pdf, {required String fileName, Rect? origin}) async {
    shared.add((pdf, fileName));
  }
}

Future<void> pumpSummary(
  WidgetTester tester, {
  required PersonFilter subject,
  required SummarySharer sharer,
  List<MedicalDocument>? docs,
  double textScale = 1,
  FakeMedicinesRepository? medicines,
  FakeDoseLogRepository? doseLog,
}) async {
  final repo = FakeRepository(List.of(docs ?? _docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    medicines: medicines,
    doseLog: doseLog,
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: DoctorSummaryScreen(
        subject: subject,
        sharer: sharer,
        clock: () => DateTime(2026, 10, 5),
      ),
    ),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('preview mirrors the PDF sections and shares a PDF', (tester) async {
    final sharer = FakeSharer();
    await pumpSummary(tester, subject: const PersonFilter.person(1), sharer: sharer);

    expect(find.text('Health summary — Test Parent (Mother)'), findsOneWidget);
    expect(find.text('Generated on 5 October 2026'), findsOneWidget);
    expect(find.textContaining('The PDF will include'), findsOneWidget);
    for (final section in [
      'Patient',
      'Recent test results',
      'Medicines prescribed recently',
      'Diagnoses written in documents',
      'Documents included',
    ]) {
      await tester.scrollUntilVisible(find.text(section), 200);
      expect(find.text(section), findsOneWidget);
    }
    expect(find.text('Self note'), findsNothing, reason: 'other people are never mixed in');

    await tester.scrollUntilVisible(find.text('1.4 mg/dL'), -200);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Previous: 0.80 (5 Mar 2026)'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Test tablet 10 mg'), 200);
    expect(find.text('As prescribed on 20 Sep 2026 by Dr. Example'), findsOneWidget);

    await tester.tap(find.text('Share PDF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(sharer.shared, hasLength(1));
    expect(ascii.decode(sharer.shared.single.$1.sublist(0, 4)), '%PDF');
    expect(sharer.shared.single.$2, 'Health-summary-2026-10-05.pdf');
    expect(find.text('Share PDF'), findsOneWidget, reason: 'button is ready again');
  });

  testWidgets('a preview row opens its source report', (tester) async {
    await pumpSummary(tester, subject: const PersonFilter.person(1), sharer: FakeSharer());
    final row = find.text('Parent prescription');
    await tester.scrollUntilVisible(row, 300, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(row);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(DocumentDetailsScreen), findsOneWidget);
    expect(tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen)).document.id, 3);
  });

  testWidgets('without sharing on the platform, only the preview is shown', (tester) async {
    await pumpSummary(tester, subject: const PersonFilter.person(1), sharer: FakeSharer(canShare: false));
    expect(find.text('Share PDF'), findsNothing);
    expect(find.textContaining('Sharing is not available on this device'), findsOneWidget);
    expect(find.text('Health summary — Test Parent (Mother)'), findsOneWidget);
  });

  testWidgets('empty state when the person has no records', (tester) async {
    await pumpSummary(tester, subject: PersonFilter.unassigned, sharer: FakeSharer());
    expect(find.text('No records for Unassigned records'), findsOneWidget);
    expect(find.text('Share PDF'), findsNothing);
  });

  testWidgets('readable at 1.6x text without overflow', (tester) async {
    await pumpSummary(tester,
        subject: const PersonFilter.person(1), sharer: FakeSharer(), textScale: 1.6);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Documents included'), 300);
    expect(tester.takeException(), isNull);
  });

  group('from the timeline', () {
    Future<void> openShare(WidgetTester tester) async {
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share with doctor'));
      await tester.pumpAndSettle();
    }

    testWidgets('the selected person is preselected and opens the preview', (tester) async {
      await pumpApp(tester, _docs, people: FakePersonRepository(List.of(_people)));
      await switchPerson(tester, 'Test Parent');
      await openShare(tester);

      expect(find.text('Who is this summary for?'), findsOneWidget);
      final selected = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Test Parent (Mother)'));
      expect(selected.selected, isTrue);
      expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Test Self (Me)')).selected, isFalse);

      await tester.tap(find.text('Test Parent (Mother)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Health summary — Test Parent (Mother)'), findsOneWidget);
    });

    testWidgets('with no person chosen yet, the first member is preselected; choosing another person works',
        (tester) async {
      await pumpApp(tester, _docs, people: FakePersonRepository(List.of(_people)));
      await openShare(tester);
      expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Test Parent (Mother)')).selected, isTrue);
      for (final label in ['Test Self (Me)', 'Unassigned records']) {
        expect(tester.widget<ListTile>(find.widgetWithText(ListTile, label)).selected, isFalse);
      }
      await tester.tap(find.text('Test Self (Me)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Health summary — Test Self (Me)'), findsOneWidget);
      expect(find.text('Parent kidney panel'), findsNothing);
    });
  });

  testWidgets('doses marked in the last 30 days: one factual line, per person', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final plans = [
      MedicationPlan(
        id: 1,
        personId: 1,
        medicineName: 'Test tablet 10 mg',
        startDate: DateTime(2026, 9, 1),
        times: const [DoseTime(8, 0)],
        createdAt: DateTime(2026, 10, 1, 7),
      ),
      MedicationPlan(
        id: 2,
        personId: 2,
        medicineName: 'Other person tablet',
        startDate: DateTime(2026, 9, 1),
        times: const [DoseTime(8, 0)],
        createdAt: DateTime(2026, 9, 1),
      ),
    ];
    // Clock: 5 Oct 00:00. Plan 1 from 1 Oct: 1, 2, 3, 4 Oct at 8:00.
    final entries = [
      for (var day = 1; day <= 3; day++)
        DoseEntry(id: day, planId: 1, scheduledAt: DateTime(2026, 10, day, 8), status: DoseStatus.taken),
    ];
    await pumpSummary(
      tester,
      subject: const PersonFilter.person(1),
      sharer: FakeSharer(),
      medicines: FakeMedicinesRepository(plans: plans),
      doseLog: FakeDoseLogRepository(entries),
    );
    await tester.pumpAndSettle();
    expect(find.text('Doses taken in the last 30 days: 3 of 4'), findsOneWidget);

    final s = DoctorSummary.build(
      documents: _docs,
      subject: const PersonFilter.person(1),
      person: _people.first,
      now: DateTime(2026, 10, 5),
      doses: const DoseCounts(taken: 3, missed: 1),
    );
    expect(s.doses?.total, 4);
    final pdf = await buildDoctorSummaryPdf(s);
    expect(pdf, isNotEmpty);
    // Nothing to count: no line.
    expect(
      DoctorSummary.build(
        documents: _docs,
        subject: const PersonFilter.person(1),
        now: DateTime(2026, 10, 5),
        doses: const DoseCounts(),
      ).doses,
      isNull,
    );
  });

  testWidgets('without medicine reminders there is no dose line', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await pumpSummary(tester, subject: const PersonFilter.person(1), sharer: FakeSharer());
    await tester.pumpAndSettle();
    expect(find.textContaining('Doses taken in the last'), findsNothing);
  });
}
