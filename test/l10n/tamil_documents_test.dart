import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/medicine_readable.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/processing/domain/record_checks.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_medicines.dart';
import '../widget/ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

// Synthetic test data only.

final _lab = doc(
  1,
  DocumentType.labReport.label,
  DateTime(2026, 9, 15),
  hospital: 'Sampletown Test Lab',
  doctor: 'Dr. Test Name',
  labResults: const [
    LabResult(testName: 'Haemoglobin', value: '10.1', unit: 'g/dL', referenceRange: '12.0 - 15.0'),
    LabResult(testName: 'Total Leucocyte Count (TLC)', value: '7800', unit: 'cells/cumm', referenceRange: '4000 - 11000'),
    LabResult(testName: 'Fasting Blood Sugar', value: '132', unit: 'mg/dL', referenceRange: '70 - 100', method: 'GOD-POD'),
  ],
);

final _prescription = doc(
  2,
  DocumentType.prescription.label,
  DateTime(2026, 9, 20),
  type: DocumentType.prescription,
  doctor: 'Dr. Test Name',
  medicines: const [
    Medicine(name: 'Tab. Testamol 650', dosage: '1 tablet', frequency: '1-0-1', duration: '5 days', instructions: 'after food'),
    Medicine(name: 'Syp. Samplecof', dosage: '5 ml', frequency: 'TDS', duration: '1 week'),
    Medicine(name: 'Exampla eye drops', frequency: 'BD'),
  ],
);

Future<void> _pumpTamil(WidgetTester tester, MedicalDocument d, double scale) async {
  tester.view.physicalSize = const Size(360, 780) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  setCurrentLocale(AppLanguages.tamil);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  final repo = FakeRepository([d]);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(),
    medicines: FakeMedicinesRepository(),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: AppLanguages.tamil,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: DocumentDetailsScreen(document: d),
    ),
  ));
  await tester.pumpAndSettle();
}

/// Scrolls through the whole screen so every part is laid out once.
Future<void> _scrollAll(WidgetTester tester) async {
  final scrollable = find.byType(Scrollable).first;
  for (var i = 0; i < 30; i++) {
    await tester.drag(scrollable, const Offset(0, -400));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initAppDateFormatting);

  for (final scale in [1.0, 1.6]) {
    testWidgets('lab report details in Tamil at 360 dp, text ${scale}x: no overflow', (tester) async {
      await _pumpTamil(tester, _lab, scale);
      expect(tester.takeException(), isNull);
      // Type in Tamil (the stored English default title is shown translated).
      expect(find.textContaining('லேப் ரிப்போர்ட்'), findsWidgets);
      expect(find.text('அசல் ஆவணத்தைப் பார்'), findsOneWidget);
      // Document data is never translated.
      expect(find.textContaining('Haemoglobin'), findsWidgets);
      expect(find.text('Sampletown Test Lab'), findsWidgets);
      await _scrollAll(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('மேலும் விவரங்கள்'), findsOneWidget);
    });

    testWidgets('prescription details in Tamil at 360 dp, text ${scale}x: no overflow', (tester) async {
      await _pumpTamil(tester, _prescription, scale);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('மருந்துகள் (3)'), findsOneWidget);
      // Medicine names and abbreviations are kept as written.
      expect(find.textContaining('Testamol 650'), findsWidgets);
      expect(find.textContaining('1-0-1'), findsWidgets);
      await _scrollAll(tester);
      expect(tester.takeException(), isNull);
    });
  }

  group('medicine sentences', () {
    tearDown(() => setCurrentLocale(AppLanguages.english));

    test('English is unchanged', () {
      final r = readableMedicine(
        const Medicine(name: 'Tab. Testamol 650', dosage: '1 tablet', frequency: '1-0-1', duration: '5 days', instructions: 'after food'),
      );
      expect(r.plainSchedule, '1 tablet in the morning and 1 at night');
      expect(r.food, 'After food');
      expect(r.duration, 'For 5 days');
    });

    test('Tamil: schedule, food, duration, route and slot names', () {
      setCurrentLocale(AppLanguages.tamil);
      final r = readableMedicine(
        const Medicine(name: 'Tab. Testamol 650', dosage: '1 tablet', frequency: '1-0-1', duration: '5 days', instructions: 'after food'),
        prescribedOn: DateTime(2026, 9, 20),
      );
      expect(r.plainSchedule, 'காலையில் 1 மாத்திரை, இரவில் 1');
      expect(r.food, 'சாப்பாட்டுக்குப் பின்');
      expect(r.duration, '5 நாட்களுக்கு');
      expect(r.form?.label, 'மாத்திரை');
      expect([for (final d in r.doses) d.slot.label], ['காலை', 'மதியம்', 'இரவு']);
      // The medicine name and the printed text stay as written.
      expect(r.displayName, contains('Testamol 650'));
      expect(r.semanticsLabel, contains('மருந்துச் சீட்டில்: Tab. Testamol 650 1 tablet 1-0-1 5 days after food'));

      final syrup = readableMedicine(const Medicine(name: 'Syp. Samplecof', dosage: '5 ml', frequency: 'TDS'));
      expect(syrup.plainSchedule, '5 ml, தினமும் 3 முறை');
      final drops = readableMedicine(const Medicine(name: 'Exampla eye drops', frequency: 'SOS'));
      expect(drops.plainSchedule, 'தேவைப்படும்போது மட்டும் (SOS)');
      expect(drops.route, 'கண்ணில் விடுங்கள்');
      expect(medicinesSummaryLine([const Medicine(name: 'Tab. Testamol 650'), const Medicine(name: 'Syp. Samplecof')]),
          '2 மருந்துகள்: Testamol, Samplecof');
    });

    test('Tamil review reasons; English reasons unchanged', () {
      expect(RecordChecks.futureDateReason, 'This date is after today. Check the document date.');
      setCurrentLocale(AppLanguages.tamil);
      expect(RecordChecks.futureDateReason, startsWith('இந்தத் தேதி'));
    });
  });
  group('other details found', () {
    final withOthers = MedicalDocument(
      id: 9,
      type: DocumentType.dischargeSummary,
      title: 'DISCHARGE SUMMARY',
      fileRef: 'synthetic.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 9, 1),
      otherDetails: const [
        OtherDetail(label: 'Blood Group', value: 'B+'),
        OtherDetail(label: 'Allergies', value: 'No known drug allergies, mild dust allergy since childhood'),
      ],
    );
    for (final scale in [1.0, 1.6]) {
      testWidgets('Tamil details at 360dp, ${scale}x: shown as written, no overflow', (tester) async {
        await _pumpTamil(tester, withOthers, scale);
        await _scrollAll(tester);
        expect(tester.takeException(), isNull);
        await tester.dragUntilVisible(
            find.text('கண்டறிந்த பிற விவரங்கள்'), find.byType(Scrollable).first, const Offset(0, 200));
        expect(find.text('கண்டறிந்த பிற விவரங்கள்'), findsOneWidget);
        expect(find.text('B+'), findsOneWidget);
        expect(find.text('Blood Group'), findsOneWidget);
      });
    }
    testWidgets('a record without other details shows no such section', (tester) async {
      await _pumpTamil(tester, _lab, 1.6);
      await _scrollAll(tester);
      expect(find.text('கண்டறிந்த பிற விவரங்கள்'), findsNothing);
    });
  });
}
