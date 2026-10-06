import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/widgets/metadata_row.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';

import '../helpers/fake_medicines.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

/// Synthetic values only.
void main() {
  final documentDate = DateTime(2026, 9, 15);
  final reportDate = DateTime(2026, 9, 16);

  MedicalDocument record() => MedicalDocument(
        id: 1,
        type: DocumentType.prescription,
        title: 'Prescription',
        fileRef: '1.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: DateTime(2026, 10, 2),
        documentDate: documentDate,
        reportDate: reportDate,
        doctor: 'Dr. Example',
      );

  Future<(FakeRepository, FakeMedicinesRepository)> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final repo = FakeRepository([record()]);
    final medicines = FakeMedicinesRepository();
    await tester.pumpWidget(AppScope(
      documents: repo,
      search: LocalDocumentSearch(repo),
      people: FakePersonRepository(),
      medicines: medicines,
      reminderScheduler: FakeReminderScheduler(),
      child: MaterialApp(theme: AppTheme.light(), home: DocumentDetailsScreen(document: record())),
    ));
    await tester.pumpAndSettle();
    return (repo, medicines);
  }

  Future<void> tapAdd(WidgetTester tester) async {
    final button = find.text('Add next visit date');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  /// Picks a day in the picker's current month, then Save.
  Future<DateTime> pickDay(WidgetTester tester, int day) async {
    final now = DateTime.now();
    await tester.tap(find.text('$day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    return DateTime(now.year, now.month, day);
  }

  testWidgets('opens a date picker, not the full edit screen', (tester) async {
    await pump(tester);
    await tapAdd(tester);
    expect(find.byType(DatePickerDialog), findsOneWidget);
    expect(find.text('Next visit date'), findsOneWidget);
    expect(find.byType(ReviewDocumentScreen), findsNothing);
  });

  testWidgets('saves only the follow-up date and shows it', (tester) async {
    final (repo, medicines) = await pump(tester);
    await tapAdd(tester);
    final chosen = await pickDay(tester, 20);

    expect(find.byType(ReviewDocumentScreen), findsNothing);
    expect(repo.followUpSets, [(1, chosen)]);
    expect(repo.updates, isEmpty, reason: 'no full-record update');
    final saved = repo.docs.single;
    expect(saved.followUpDate, chosen);
    expect(saved.documentDate, documentDate);
    expect(saved.reportDate, reportDate);
    expect(saved.doctor, 'Dr. Example');

    final row = tester.widgetList<MetadataRow>(find.byType(MetadataRow)).firstWhere((r) => r.label == 'Next visit');
    expect(row.value, contains('20'));
    expect(find.text('Add next visit date'), findsNothing);

    // Nothing is scheduled on the user's behalf.
    expect(medicines.reminders, isEmpty);
    expect(medicines.plans, isEmpty);
  });

  testWidgets('cancelling the picker changes nothing', (tester) async {
    final (repo, medicines) = await pump(tester);
    await tapAdd(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.followUpSets, isEmpty);
    expect(repo.docs.single.followUpDate, isNull);
    expect(find.text('Add next visit date'), findsOneWidget);
    expect(medicines.reminders, isEmpty);
  });
}
