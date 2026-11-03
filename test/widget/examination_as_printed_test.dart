import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';
import 'package:medrecords/features/processing/domain/document_classifier.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

// SYNTHETIC data only: a replica of a cardiology discharge summary whose
// "ON EXAMINATION" block prints O/E, S/E, HR, BP, CVS and RS lines.

String _fixture(String name) => File('test/fixtures/synthetic_text/$name.txt').readAsStringSync();

/// The record as the reader saves it from [text].
MedicalDocument _read(String text, {int id = 51}) {
  final r = const RuleBasedMedicalExtractor().extractRecord(text, const DocumentClassifier().classify(text));
  final d = r.discharge;
  return MedicalDocument(
    id: id,
    type: DocumentType.dischargeSummary,
    title: 'Synthetic discharge summary',
    documentDate: DateTime(2024, 6, 20),
    patientName: 'Synthia Testammal',
    fileRef: '$id.pdf',
    fileKind: DocumentFileKind.pdf,
    createdAt: DateTime(2024, 6, 21),
    discharge: DischargeSummaryDetails(
      dischargeDate: DateTime(2024, 6, 20),
      examination: d.examination.value,
      vitals: d.vitals.value,
      items: [for (final i in d.items) i.value],
    ),
  );
}

Future<void> _loadFonts() async {
  final jakarta = FontLoader('PlusJakartaSans');
  for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    jakarta.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$f.ttf'));
  }
  final tamil = FontLoader('NotoSansTamil')
    ..addFont(rootBundle.load('assets/fonts/NotoSansTamil-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/NotoSansTamil-Bold.ttf'));
  await Future.wait([jakarta.load(), tamil.load()]);
}

Future<void> _pump(WidgetTester tester, Widget home, List<MedicalDocument> docs,
    {bool tamil = false, double scale = 1, double width = 360}) async {
  setCurrentLocale(tamil ? AppLanguages.tamil : AppLanguages.english);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  tester.view.physicalSize = Size(width, 8000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeRepository(docs);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(const []),
    medicines: FakeMedicinesRepository(),
    appointments: FakeAppointmentRepository(),
    doseLog: FakeDoseLogRepository(),
    reminderScheduler: FakeReminderScheduler(),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: tamil ? AppLanguages.tamil : AppLanguages.english,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    ),
  ));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Finder _editable(String value) =>
    find.byWidgetPredicate((w) => w is EditableText && w.controller.text == value, description: 'field "$value"');

Finder _editableContaining(String part) => find.byWidgetPredicate(
    (w) => w is EditableText && w.controller.text.contains(part),
    description: 'field containing "$part"');

const _printedLines = ['O/E: Patient is conscious, oriented and afebrile.', 'S/E: HR- 63bpm', '130/90 mmHg', 'CVS- S1 S2+', 'RS- B/L AE +'];

void main() {
  setUpAll(() async {
    await initAppDateFormatting();
    await _loadFonts();
  });

  final doc = _read(_fixture('2024-06-20_discharge_cardiology_table_a_cells_one_line'));
  final exam = doc.discharge!.examination!;

  test('the saved examination is the printed block, in printed order, with its own labels', () {
    final at = [for (final l in _printedLines) exam.indexOf(l)];
    expect(at, everyElement(greaterThanOrEqualTo(0)), reason: exam);
    expect(at, orderedEquals([...at]..sort()), reason: exam);
    expect(doc.discharge!.vitals, isNull);
  });

  void noRelabelling() {
    for (final t in ['Heart (CVS)', 'Lungs (RS)', 'Vital signs', 'Examination findings']) {
      expect(find.text(t), findsNothing, reason: t);
    }
    expect(find.textContaining('Pulse'), findsNothing);
    expect(_editableContaining('Pulse'), findsNothing);
  }

  testWidgets('details: ON EXAMINATION shows the lines as printed; ECG stays under investigations', (tester) async {
    await _pump(tester, DocumentDetailsScreen(document: doc), [doc], width: 1080);
    expect(find.text('On examination'), findsOneWidget);
    final block = find.text(exam);
    expect(block, findsOneWidget, reason: 'one text, as written');
    noRelabelling();
    double y(Finder f) => tester.getTopLeft(f.first).dy;
    final ecg = find.textContaining('NSR @ 63bpm');
    expect(ecg, findsOneWidget);
    expect(y(find.text('On examination')) < y(block), isTrue);
    expect(y(block) < y(find.text('Investigations')), isTrue);
    expect(y(find.text('Investigations')) < y(ecg), isTrue);
  });

  testWidgets('review: one On examination field as printed; no Vital signs field unless added', (tester) async {
    await _pump(tester, ReviewDocumentScreen.edit(existing: doc), [doc]);
    expect(find.text('On examination'), findsWidgets);
    expect(_editable(exam), findsOneWidget);
    expect(_editableContaining('NSR @ 63bpm'), findsOneWidget);
    noRelabelling();
    final add = find.text('Add vital signs');
    expect(add, findsOneWidget);
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pump();
    expect(find.text('Vital signs'), findsWidgets, reason: 'the user can still add vital signs');
  });

  group('a printed Vitals heading still gives a Vitals section', () {
    const text = 'SYNTHETIC TEST DATA\nTestville Hospital\nDISCHARGE SUMMARY\n'
        'On Examination: Afebrile, HR 70 bpm\nVitals: BP 110/70 mmHg\n';
    final printed = _read(text, id: 52);

    testWidgets('details and review', (tester) async {
      expect((printed.discharge!.examination, printed.discharge!.vitals), ('Afebrile, HR 70 bpm', 'BP 110/70 mmHg'));
      await _pump(tester, DocumentDetailsScreen(document: printed), [printed], width: 1080);
      expect(find.text('Vital signs'), findsOneWidget);
      expect(find.text('BP 110/70 mmHg'), findsOneWidget);
      expect(find.text('Afebrile, HR 70 bpm'), findsOneWidget, reason: 'HR stays HR, in the examination');
      expect(find.textContaining('Pulse'), findsNothing);

      await _pump(tester, ReviewDocumentScreen.edit(existing: printed), [printed]);
      expect(_editable('BP 110/70 mmHg'), findsOneWidget);
      expect(find.text('Add vital signs'), findsNothing);
    });
  });

  for (final screen in ['details', 'review']) {
    testWidgets('Tamil 360dp 1.6x, $screen: the examination wraps, nothing overflows', (tester) async {
      await _pump(
        tester,
        screen == 'details' ? DocumentDetailsScreen(document: doc) : ReviewDocumentScreen.edit(existing: doc),
        [doc],
        tamil: true,
        scale: 1.6,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('பரிசோதனையில் கண்டவை'), findsWidgets);
      final shown = screen == 'details' ? find.textContaining('S/E: HR- 63bpm') : _editable(exam);
      expect(shown, findsOneWidget);
      expect(tester.getSize(shown).width, lessThanOrEqualTo(360));
      expect(find.text('இதயம் (CVS)'), findsNothing);
      expect(find.text('நுரையீரல் (RS)'), findsNothing);
    });
  }
}
