import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_medicines.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

// Synthetic values only.

const _table = ReferenceSection(
  title: 'Comment: This table shows prognosis of chronic kidney disease (CKD) by eGFR:',
  body: 'GFR Category Description GFR Range (mL/min/1.73 m²)\n'
      'G1 & G2 Normal ≥ 60\n'
      'G3a Mildly to moderately decreased 45–59\n'
      'G3b Moderately to severely decreased 30-44\n'
      'G4 Severely decreased 15-29\n'
      'G5 Kidney failure < 15',
  page: 3,
  firstLine: 64,
);

MedicalDocument _doc({List<ReferenceSection> refs = const [_table]}) => MedicalDocument(
      id: 1,
      type: DocumentType.labReport,
      title: 'Kidney panel',
      documentDate: DateTime(2026, 3, 14),
      fileRef: '1.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 3, 14),
      labResults: const [
        LabResult(testName: 'eGFR', value: '88.10', unit: 'mL/min/1.73m²', referenceRange: '>60'),
        LabResult(testName: 'CREATININE', value: '0.72', unit: 'mg/dL', referenceRange: '0.5-1'),
      ],
      referenceSections: refs,
    );

Future<void> _pump(WidgetTester tester, MedicalDocument d, {Locale? locale}) async {
  tester.view.physicalSize = const Size(360, 5000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (locale != null) {
    setCurrentLocale(locale);
    addTearDown(() => setCurrentLocale(AppLanguages.english));
  }
  final repo = FakeRepository([d]);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository([]),
    medicines: FakeMedicinesRepository(plans: []),
    reminderScheduler: FakeReminderScheduler(),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
        child: child!,
      ),
      home: DocumentDetailsScreen(document: d),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  for (final locale in [null, AppLanguages.tamil]) {
    testWidgets('details at 360dp 1.6x (${locale ?? 'en'}): reference information is a closed tile after Test results',
        (tester) async {
      await _pump(tester, _doc(), locale: locale);
      final l = lookupAppLocalizations(locale ?? AppLanguages.english);
      final title = find.text(l.detReferenceInfo(1));
      expect(title, findsOneWidget);
      expect(find.text(l.detReferenceInfoHint), findsOneWidget);
      // Closed: the table rows are not shown.
      expect(find.textContaining('Kidney failure'), findsNothing);
      // Below Test results, and not inside that section.
      final results = find.text(l.detTestResults);
      expect(tester.getTopLeft(results).dy, lessThan(tester.getTopLeft(title).dy));
      expect(
        find.ancestor(of: title, matching: find.byWidgetPredicate((w) => w.runtimeType.toString() == '_Section')),
        findsNothing,
      );
      await tester.ensureVisible(title);
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(find.textContaining('Kidney failure'), findsOneWidget);
      expect(find.text('< 15'), findsOneWidget, reason: 'shown as a table: description and range apart');
      expect(find.text(l.trendsPage(3)), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Tap targets stay at least 48dp tall.
      expect(tester.getSize(find.byKey(const ValueKey('reference-info'))).height, greaterThanOrEqualTo(48));
    });
  }

  for (final locale in [null, AppLanguages.tamil]) {
    testWidgets('the GFR table reads as Category · Description · Range at 360dp 1.6x (${locale ?? 'en'})',
        (tester) async {
      await _pump(tester, _doc(), locale: locale);
      final l = lookupAppLocalizations(locale ?? AppLanguages.english);
      await tester.ensureVisible(find.text(l.detReferenceInfo(1)));
      await tester.tap(find.text(l.detReferenceInfo(1)));
      await tester.pumpAndSettle();
      final table = find.byKey(const ValueKey('reference-table'));
      expect(table, findsOneWidget);
      Finder inTable(String t) => find.descendant(of: table, matching: find.text(t));
      expect(inTable(l.detRefColCategory), findsOneWidget);
      expect(inTable(l.detRefColDescription), findsOneWidget);
      expect(inTable(l.detRefColRangeUnit('mL/min/1.73 m²')), findsOneWidget);
      // One row per category, values kept apart and as written.
      for (final (code, description, range) in [
        ('G1 & G2', 'Normal', '≥ 60'),
        ('G3a', 'Mildly to moderately decreased', '45–59'),
        ('G3b', 'Moderately to severely decreased', '30-44'),
        ('G4', 'Severely decreased', '15-29'),
        ('G5', 'Kidney failure', '< 15'),
      ]) {
        expect(inTable(code), findsOneWidget);
        expect(inTable(description), findsOneWidget);
        expect(inTable(range), findsOneWidget);
        expect(tester.getTopLeft(inTable(code)).dy, tester.getTopLeft(inTable(range)).dy, reason: code);
      }
      expect(tester.getRect(table).right, lessThanOrEqualTo(360));
      expect(find.text(l.rvReasonReferenceTableUnclear), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a symbol read by a guess is shown as written, with a note to check', (tester) async {
    await _pump(
      tester,
      _doc(refs: [
        ReferenceSection(body: _table.body.replaceFirst('≥ 60', '2 60'), page: 3),
      ]),
    );
    await tester.tap(find.text('Reference information on this report (1)'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('reference-table')), findsOneWidget);
    expect(find.text('2 60'), findsOneWidget);
    expect(find.text(lookupAppLocalizations(AppLanguages.english).rvReasonReferenceTableUnclear), findsOneWidget);
  });

  testWidgets('no reference information: no tile', (tester) async {
    await _pump(tester, _doc(refs: const []));
    expect(find.textContaining('Reference information'), findsNothing);
  });

  testWidgets('lines that are not a table are shown as written', (tester) async {
    await _pump(tester, _doc(refs: const [ReferenceSection(body: 'G1 >=90\nPlease correlate clinically')]));
    await tester.tap(find.text('Reference information on this report (1)'));
    await tester.pumpAndSettle();
    expect(find.text('G1 >=90'), findsOneWidget);
    expect(find.text('Please correlate clinically'), findsOneWidget);
  });
}
