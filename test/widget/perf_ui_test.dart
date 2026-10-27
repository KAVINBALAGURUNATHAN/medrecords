import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/widgets/states.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/widgets/document_card.dart';
import 'package:medrecords/features/trends/domain/lab_values.dart';

// Synthetic data only.
MedicalDocument _lab({String title = 'Lab Report', String? hospital, String? doctor}) => MedicalDocument(
      id: 7,
      type: DocumentType.labReport,
      title: title,
      hospital: hospital,
      doctor: doctor,
      documentDate: DateTime(2026, 3, 4),
      fileRef: 'x',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026),
      labResults: const [
        LabResult(testName: 'UREA. , SERUM', value: '18.60', unit: 'mg/dL', referenceRange: '17-49'),
        LabResult(testName: 'CREATININE', value: '0.66', unit: 'mg/dL', referenceRange: '0.5-1'),
        LabResult(testName: 'SODIUM', value: '150', unit: 'mmol/L', referenceRange: '136-145'),
        LabResult(testName: 'POTASSIUM', value: '4.7', unit: 'mmol/L', referenceRange: '3.5-5.1'),
      ],
    );

MedicalDocument _prescription() => MedicalDocument(
      id: 8,
      type: DocumentType.prescription,
      title: 'Prescription',
      doctor: 'Dr.SELF',
      fileRef: 'y',
      fileKind: DocumentFileKind.image,
      createdAt: DateTime(2026),
      medicines: const [Medicine(name: 'Paracetamol'), Medicine(name: 'Cetirizine')],
    );

void main() {
  group('DocumentCardContent (memoised card data)', () {
    test('computed once per document object', () {
      final doc = _lab();
      expect(identical(DocumentCardContent.of(doc), DocumentCardContent.of(doc)), isTrue);
      // A new object (e.g. after an edit) gets its own content.
      expect(identical(DocumentCardContent.of(doc), DocumentCardContent.of(_lab())), isFalse);
    });

    test('same output as computing the card rows and summary directly', () {
      for (final doc in [_lab(hospital: 'Apollo Hospital', doctor: 'Dr. Arun'), _prescription()]) {
        final content = DocumentCardContent.of(doc);
        final lab = cardLabRows(doc);
        expect(content.lab.rows, lab.rows);
        expect(content.lab.more, lab.more);
        expect(content.summary, doc.labResults.isEmpty ? documentSummaryLines(doc) : isEmpty);
      }
    });

    test('generic title leads with the hospital; self-referral is not a doctor', () {
      final lab = DocumentCardContent.of(_lab(hospital: 'Apollo Hospital', doctor: 'Dr. Arun'));
      expect(lab.title, 'Apollo Hospital');
      expect(lab.details, 'Dr. Arun');
      expect(lab.semanticLabel, contains('Urea: 18.60 mg/dL'));

      final rx = DocumentCardContent.of(_prescription());
      expect(rx.details, isEmpty);
      expect(rx.date, 'Date not known');
      expect(rx.eventDate, isNull);
      expect(rx.uploaded, 'Uploaded on 1 Jan 2026', reason: 'the upload date is secondary, never the event date');
      expect(rx.summary, documentSummaryLines(_prescription()));
      expect(rx.summary.single, startsWith('2 medicines'));
    });

    testWidgets('card shows the memoised content and the family member', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: DocumentCard(document: _lab(hospital: 'Apollo Hospital'), personName: 'Amma', onTap: () {}),
        ),
      ));
      expect(find.text('Apollo Hospital'), findsOneWidget);
      expect(find.text('Urea'), findsOneWidget);
      expect(find.text('+1 more test'), findsOneWidget);
      expect(find.text('Amma'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Family member: Amma')), findsOneWidget);
    });

    testWidgets('an unassigned record in a family list is tagged "Patient not confirmed"', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ListView(children: [
            DocumentCard(document: _lab(hospital: 'Apollo Hospital'), showUnconfirmed: true, onTap: () {}),
            DocumentCard(document: _lab(hospital: 'Apollo Hospital'), onTap: () {}),
          ]),
        ),
      ));
      expect(find.text('Patient not confirmed'), findsOneWidget, reason: 'only where the list knows the family');
      expect(find.bySemanticsLabel(RegExp('Patient not confirmed')), findsOneWidget);
    });
  });

  testWidgets('at 1.6x text the card shows the full date on its own line, no overflow', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: Scaffold(
          body: ListView(children: [DocumentCard(document: _lab(hospital: 'Apollo Hospital'), onTap: () {})]),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    final date = tester.widget<Text>(find.text('4 March 2026 · Date on document'));
    expect(date.maxLines, 2);
    expect(find.text('Uploaded on 1 Jan 2026'), findsOneWidget);
  });

  test('test-name helpers give the same results with precompiled patterns', () {
    expect(normalizeTestName('Creatinine, Serum'), 'creatinine');
    expect(normalizeTestName('  HbA1c (Whole Blood)'), 'hba1c');
    expect(normalizeTestName('Serum'), 'serum');
    expect(displayTestName('UREA. , SERUM'), 'Urea');
    expect(displayTestName('.eGFR - ESTIMATED GLOMERULAR FILTRATION RATE , SERUM'), 'eGFR (Estimated Glomerular Filtration Rate)');
  });

  testWidgets('loading skeleton: placeholder cards, no spinner, announced', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const Scaffold(body: CardListSkeleton())));
    expect(find.byType(Card), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.bySemanticsLabel('Loading your records'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('empty state: icon, title, message and one action', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: EmptyState(
          icon: AppIcons.showChart,
          title: 'No trends yet',
          message: 'One line.',
          action: FilledButton(onPressed: () {}, child: const Text('Add record')),
        ),
      ),
    ));
    expect(find.byIcon(AppIcons.showChart), findsOneWidget);
    expect(find.text('No trends yet'), findsOneWidget);
    expect(find.text('Add record'), findsOneWidget);
  });

  test('theme: one calm page transition, flat cards, readable small text', () {
    final theme = AppTheme.light();
    expect(identical(theme, AppTheme.light()), isTrue, reason: 'built once');
    expect(theme.pageTransitionsTheme.builders[TargetPlatform.android], isA<FadeThroughPageTransitionsBuilder>());
    expect(theme.cardTheme.elevation, 0);
    expect(theme.textTheme.bodySmall?.fontSize, greaterThanOrEqualTo(14));
  });
}
