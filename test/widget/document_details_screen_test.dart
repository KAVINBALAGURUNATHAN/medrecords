import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/widgets/metadata_row.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/trends/domain/test_summary.dart';
import 'package:medrecords/features/trends/presentation/trend_chart.dart';
import 'package:medrecords/features/trends/presentation/trends_screen.dart';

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

  Future<void> openMoreDetails(WidgetTester tester) async {
    await tester.tap(find.text('More details'));
    await tester.pumpAndSettle();
  }

  String? metadataValue(WidgetTester tester, String label) => tester
      .widgetList<MetadataRow>(find.byType(MetadataRow))
      .where((r) => r.label == label)
      .firstOrNull
      ?.value;

  testWidgets('a self referral ("Dr.SELF") is not shown as the doctor', (tester) async {
    await tall(tester);
    final d = doc(1, 'Blood test', DateTime(2026, 10, 1), doctor: 'Dr.SELF', hospital: 'Test Lab');
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    await openMoreDetails(tester);
    expect(find.textContaining('SELF'), findsNothing);
    // No doctor row at all: empty rows are left out on the details screen.
    expect(metadataValue(tester, 'Doctor'), isNull);
    expect(find.text('Test Lab'), findsWidgets);
  });

  testWidgets('a real doctor is still shown', (tester) async {
    await tall(tester);
    final d = doc(1, 'Blood test', DateTime(2026, 10, 1), doctor: 'Dr. Example');
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    expect(find.text('Dr. Example'), findsOneWidget, reason: 'in the summary at the top');
    await openMoreDetails(tester);
    expect(metadataValue(tester, 'Doctor'), 'Dr. Example');
  });

  testWidgets('the title is shown once, in the header, not in the app bar', (tester) async {
    await tall(tester);
    final d = doc(1, 'Thyroid panel', DateTime(2026, 10, 1));
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    expect(find.text('Thyroid panel'), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Thyroid panel')), findsNothing);
    // Type and date share one line above the title.
    expect(find.text('${DocumentType.labReport.label} · Yesterday · 1 October 2026', findRichText: true), findsOneWidget);
  });

  testWidgets('a title equal to the type is not repeated above itself', (tester) async {
    await tall(tester);
    final d = doc(1, DocumentType.labReport.label, DateTime(2026, 10, 1));
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    expect(find.text(DocumentType.labReport.label), findsOneWidget);
    expect(find.text('Yesterday · 1 October 2026', findRichText: true), findsOneWidget);
  });

  testWidgets('everything but the main content is folded under More details; each action once', (tester) async {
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
    );
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    expect(find.byType(MetadataRow), findsNothing);
    expect(find.text('2 October 2026'), findsNothing); // import date
    await openMoreDetails(tester);
    // Hospital identifiers are never stored or shown (v19).
    expect(find.textContaining('UHID'), findsNothing);
    expect(find.text('2 October 2026'), findsOneWidget);
    // Edit is a labelled button in the app bar; Delete sits in the ⋮ menu.
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Edit')), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete record'), findsNothing);
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    expect(find.text('Delete record'), findsOneWidget);
    await tester.tapAt(const Offset(5, 500));
    await tester.pumpAndSettle();
    expect(find.text('View original document'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget, reason: 'one main action');
  });

  testWidgets('the family member is a small chip; tapping it opens the picker', (tester) async {
    await tall(tester);
    final d = doc(1, 'Blood test', DateTime(2026, 10, 1));
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    expect(find.text('Who is this for?'), findsOneWidget);
    await tester.tap(find.text('Who is this for?'));
    await tester.pumpAndSettle();
    expect(find.text('Whose record is this?'), findsOneWidget);
  });

  testWidgets('lab rows: name, result and range up front; method and printed name on tap', (tester) async {
    await tall(tester);
    final d = doc(1, 'Blood test', DateTime(2026, 10, 1), labResults: const [
      LabResult(testName: 'HB', value: '10.1', unit: 'g/dL', referenceRange: '12 - 16', method: 'Synthetic method'),
    ]);
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    expect(find.text('10.1 g/dL'), findsOneWidget);
    expect(find.text('Range on report: 12 - 16 g/dL'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
    expect(find.textContaining('Synthetic method'), findsNothing);
    await tester.tap(find.text('10.1 g/dL'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Method: Synthetic method'), findsOneWidget);

    // Each test links to its history in Health; nothing is charted here.
    expect(find.byType(TrendChart), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('testHistory-0')));
    await tester.tap(find.byKey(const ValueKey('testHistory-0')));
    await tester.pumpAndSettle();
    final history = tester.widget<TestResultDetailScreen>(find.byType(TestResultDetailScreen));
    expect(history.testKey, testKeyOf(d.labResults.single));
    expect(history.person, PersonFilter.forDocument(d));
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

  group('the date line says what kind of date it is', () {
    MedicalDocument kinded(DocumentDateKind? kind, {int id = 1}) => MedicalDocument(
          id: id,
          type: DocumentType.labReport,
          title: 'Blood test',
          documentDate: DateTime(2025, 11, 27),
          documentDateKind: kind,
          fileRef: '1.pdf',
          fileKind: DocumentFileKind.pdf,
          createdAt: DateTime(2026, 10, 2),
        );

    testWidgets('collection: "<date> · Collection date"; upload date stays separate', (tester) async {
      await tall(tester);
      final d = kinded(DocumentDateKind.collection);
      await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
      expect(find.textContaining('27 November 2025 · Collection date', findRichText: true), findsOneWidget);
      await openMoreDetails(tester);
      expect(metadataValue(tester, 'Date'), '27 November 2025 · Collection date');
      expect(metadataValue(tester, 'Uploaded on'), '2 October 2026');
    });

    testWidgets('a plain "Date:" is "Date on document"; study and discharge have their own label', (tester) async {
      await tall(tester);
      for (final (kind, label) in [
        (DocumentDateKind.issue, 'Date on document'),
        (DocumentDateKind.study, 'Study date'),
        (DocumentDateKind.discharge, 'Discharge date'),
        (DocumentDateKind.consultation, 'Consultation date'),
      ]) {
        final d = kinded(kind, id: 10 + kind.index);
        await tester.pumpWidget(const SizedBox());
        await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
        expect(find.textContaining('27 November 2025 · $label', findRichText: true), findsOneWidget, reason: label);
      }
    });

    testWidgets('unknown kind: the date alone', (tester) async {
      await tall(tester);
      final d = kinded(null);
      await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
      await openMoreDetails(tester);
      expect(metadataValue(tester, 'Date'), '27 November 2025');
      expect(find.textContaining('Date on document', findRichText: true), findsNothing);
    });
  });

  testWidgets('discharge summary: clinical summary in reading order, empty parts hidden', (tester) async {
    await tall(tester);
    final d = MedicalDocument(
      id: 41,
      type: DocumentType.dischargeSummary,
      title: 'Synthetic discharge summary',
      documentDate: DateTime(2026, 6, 24),
      hospital: 'Testvale Heart Institute',
      doctor: 'Dr. Synthia Rao',
      patientName: 'Synthetic Kumar',
      diagnosis: 'LBBB',
      fileRef: '41.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 6, 25),
      medicines: const [Medicine(name: 'Tab Synthetic 75 mg', frequency: 'OD')],
      labResults: const [LabResult(testName: 'Haemoglobin', value: '13.2', unit: 'g/dL')],
      discharge: DischargeSummaryDetails(
        admissionDate: DateTime(2026, 6, 20),
        dischargeDate: DateTime(2026, 6, 24),
        briefHistory: 'Chest pain for 15 days',
        pastHistory: "Parkinson's disease",
        examination: 'CVS S1 S2 heard, RS clear',
        vitals: 'BP 130/80 mmHg',
        items: [
          const DischargeItem(kind: DischargeItemKind.diagnosis, text: 'LBBB', stage: DiagnosisStage.finalDiagnosis),
          DischargeItem(kind: DischargeItemKind.procedure, text: 'CAG', detail: 'Minimal CAD', date: DateTime(2026, 6, 21)),
          const DischargeItem(kind: DischargeItemKind.echo, text: 'ECHO', detail: 'EF 60%, no RWMA'),
        ],
      ),
    );
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    final order = [
      'Clinical summary', 'Admission date', 'Discharge date', 'Brief history', 'Past medical history', 'Diagnoses',
      'Procedures', 'Examination findings', 'Vital signs', 'Investigations', 'Test results',
    ];
    double y(String t) {
      expect(find.text(t), findsWidgets, reason: t);
      return tester.getTopLeft(find.text(t).first).dy;
    }
    for (var i = 1; i < order.length; i++) {
      expect(y(order[i - 1]) < y(order[i]), isTrue, reason: '${order[i - 1]} before ${order[i]}');
    }
    expect(find.text('Minimal CAD'), findsOneWidget);
    expect(find.text('Final · 21 June 2026'), findsNothing);
    expect(find.text('Final'), findsOneWidget);
    expect(find.text('Presenting complaints'), findsNothing, reason: 'empty parts are hidden');
    expect(find.text('Other investigations'), findsNothing);
    expect(find.text('Diagnosis'), findsNothing, reason: 'the list replaces the single diagnosis');
    final med = find.textContaining('Synthetic', findRichText: true).last;
    expect(y('Test results') < tester.getTopLeft(med).dy, isTrue, reason: 'medicines at discharge after investigations');
  });

  testWidgets('results left unresolved are shown apart, and the review history is read-only and folded', (tester) async {
    await tall(tester);
    final d = MedicalDocument(
      id: 1,
      type: DocumentType.labReport,
      title: 'Synthetic KFT',
      documentDate: DateTime(2026, 10, 1),
      fileRef: 'a.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      labResults: const [LabResult(testName: 'Creatinine', value: '1.0', unit: 'mg/dL')],
      unresolvedLabResults: const [LabResult(testName: 'Sodium', value: '138', unit: 'mmol/L')],
      fieldReviews: [
        FieldReview(
          fieldKey: 'lab:creatinine#0.value',
          status: FieldReviewStatus.autoCorrected,
          originalValue: '15',
          finalValue: '1.0',
          method: 'local_verifier:swapped_rows',
          createdAt: DateTime(2026, 10, 1),
        ),
        const FieldReview(
          fieldKey: 'lab:sodium#0.value',
          status: FieldReviewStatus.needsReview,
          originalValue: '138',
          userAction: FieldReviewAction.leftUnresolved,
        ),
      ],
    );
    await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
    expect(find.byKey(const ValueKey('unresolvedResults')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('unresolvedResults')), matching: find.text('Sodium')), findsOneWidget);
    expect(find.text('Results to check'), findsOneWidget);
    expect(find.byKey(const ValueKey('testHistory-0')), findsOneWidget, reason: 'the approved creatinine only');
    expect(
        find.descendant(of: find.byKey(const ValueKey('unresolvedResults')), matching: find.text('View history')),
        findsNothing,
        reason: 'unresolved values are not in Test results');
    expect(find.text('Review history'), findsOneWidget);
    expect(find.text('local_verifier:swapped_rows'), findsNothing, reason: 'technical detail folded away');
    await tester.ensureVisible(find.text('Review history'));
    await tester.tap(find.text('Review history'));
    await tester.pumpAndSettle();
    expect(find.text('Corrected automatically'), findsOneWidget);
    expect(find.text('CREATININE: result'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
