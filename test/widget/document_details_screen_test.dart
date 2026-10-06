import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/widgets/metadata_row.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';

import 'medicines_screen_test.dart' show pumpScreen;
import 'ui_flow_test.dart' show doc;

/// Synthetic values only.
MedicalDocument _withText(MedicalDocument d, String? text) => MedicalDocument(
      id: d.id,
      type: d.type,
      title: d.title,
      documentDate: d.documentDate,
      doctor: d.doctor,
      hospital: d.hospital,
      fileRef: d.fileRef,
      fileKind: d.fileKind,
      createdAt: d.createdAt,
      extractedText: text,
    );

void main() {
  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
  }

  String? metadataValue(WidgetTester tester, String label) =>
      tester.widgetList<MetadataRow>(find.byType(MetadataRow)).firstWhere((r) => r.label == label).value;

  testWidgets('a self referral ("Dr.SELF") is not shown as the doctor', (tester) async {
    await tall(tester);
    final d = doc(1, 'Blood test', DateTime(2026, 10, 1), doctor: 'Dr.SELF', hospital: 'Test Lab');
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    expect(find.textContaining('SELF'), findsNothing);
    expect(metadataValue(tester, 'Doctor'), isNull);
    expect(find.text('Test Lab'), findsWidgets);
  });

  testWidgets('a real doctor is still shown', (tester) async {
    await tall(tester);
    final d = doc(1, 'Blood test', DateTime(2026, 10, 1), doctor: 'Dr. Example');
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    expect(metadataValue(tester, 'Doctor'), 'Dr. Example');
  });

  testWidgets('the title is shown once, in the header, not in the app bar', (tester) async {
    await tall(tester);
    final d = doc(1, 'Thyroid panel', DateTime(2026, 10, 1));
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    expect(find.text('Thyroid panel'), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Thyroid panel')), findsNothing);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Lab report')), findsNothing);
    // The type is above the title when they differ, and in Document information.
    expect(find.text(DocumentType.labReport.label), findsNWidgets(2));
  });

  testWidgets('a title equal to the type is not repeated above itself', (tester) async {
    await tall(tester);
    final d = doc(1, DocumentType.labReport.label, DateTime(2026, 10, 1));
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    // Header title + the Type row only.
    expect(find.text(DocumentType.labReport.label), findsNWidgets(2));
  });

  testWidgets('admin details are folded under More details; Edit and Delete are labelled', (tester) async {
    await tall(tester);
    final d = MedicalDocument(
      id: 1,
      type: DocumentType.labReport,
      title: 'Blood test',
      documentDate: DateTime(2026, 10, 1),
      hospital: 'Test Lab',
      fileRef: '1.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 2),
      patientIdNumber: 'UHID-TEST-1',
    );
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    expect(find.text('About this record'), findsOneWidget);
    expect(find.text('UHID-TEST-1'), findsNothing);
    expect(find.text('2 October 2026'), findsNothing); // import date
    await tester.tap(find.text('More details'));
    await tester.pumpAndSettle();
    expect(find.text('UHID-TEST-1'), findsOneWidget);
    expect(find.text('Hospital patient ID (UHID / MR number)'), findsOneWidget);
    expect(find.text('2 October 2026'), findsOneWidget);
    // Main actions have words, not only icons.
    expect(find.widgetWithText(OutlinedButton, 'Edit'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Delete'), findsOneWidget);
    expect(find.text('View original document'), findsOneWidget);
  });

  testWidgets('opened from a list without extracted text, it loads and shows it', (tester) async {
    await tall(tester);
    final full = _withText(doc(1, 'Blood test', DateTime(2026, 10, 1)), 'SYNTHETIC OCR TEXT 123');
    final summary = _withText(full, null);
    await pumpScreen(tester, docs: [full], home: DocumentDetailsScreen(document: summary));
    await tester.tap(find.text('More details'));
    await tester.pumpAndSettle();
    expect(find.text('Text read from the document'), findsOneWidget);
    expect(find.text('SYNTHETIC OCR TEXT 123'), findsOneWidget);

    // The edit screen gets the complete record too.
    await tester.tap(find.byTooltip('Edit record'));
    await tester.pumpAndSettle();
    final edit = tester.widget<ReviewDocumentScreen>(find.byType(ReviewDocumentScreen));
    expect(edit.existing?.extractedText, 'SYNTHETIC OCR TEXT 123');
  });
}
