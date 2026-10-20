import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_medicines.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

// Synthetic values only.
Future<void> _pumpDetails(WidgetTester tester, MedicalDocument d, {Locale? locale}) async {
  tester.view.physicalSize = const Size(360, 6000);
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
    testWidgets('details lab table at 360dp 1.6x (${locale ?? 'en'}): long names wrap; saved repeats shown once',
        (tester) async {
      final d = doc(1, 'Kidney panel', DateTime(2026, 8, 1), labResults: const [
        LabResult(
            testName: 'eGFR - ESTIMATED GLOMERULAR', value: '94.96', unit: 'mL/min/1.73m²', referenceRange: '>60',
            method: 'CKD-EPI Formula 2021'),
        LabResult(testName: 'CREATININE', value: '0.66', unit: 'mg/dL', referenceRange: '0.5-1'),
        LabResult(
            testName: 'eGFR', value: '94.96', unit: 'mL/min/1.73m²', referenceRange: '>60', method: 'CKD-EPI Formula'),
        LabResult(testName: 'CREATININE , SERUM', value: '0.66', unit: 'mg/dL', referenceRange: '0.5-1'),
      ]);
      await _pumpDetails(tester, d, locale: locale);
      expect(tester.takeException(), isNull);
      const name = 'eGFR (Estimated Glomerular Filtration Rate)';
      final found = find.text(name);
      expect(found, findsOneWidget, reason: 'the saved repeat is shown once');
      final text = tester.widget<Text>(found);
      expect(text.maxLines, isNull);
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      expect(tester.getSize(found).height, greaterThan(40), reason: 'wrapped over several lines');
      expect(find.textContaining('Printed'), findsNothing);
      expect(d.labResults, hasLength(4), reason: 'stored rows are not removed');
    });
  }
}
