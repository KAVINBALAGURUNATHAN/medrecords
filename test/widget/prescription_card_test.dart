import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/widgets/prescription_medicine_card.dart';

import 'medicines_screen_test.dart' show pumpScreen;
import 'ui_flow_test.dart' show doc;

/// Synthetic names and values only.
final _rxDate = DateTime(2026, 10, 6);

const _dolo = Medicine(name: 'Tab. Dolo 650', frequency: '1-0-1', duration: 'x 5 days', instructions: 'AF');

Future<void> _pumpCard(WidgetTester tester, List<Medicine> medicines, {double textScale = 1}) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final m in medicines) PrescriptionMedicineCard(medicine: m, prescribedOn: _rxDate),
        ],
      ),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('card shows name, form, when-to-take strip, food, duration and the original', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpCard(tester, const [_dolo]);
    expect(find.text('Dolo 650'), findsOneWidget);
    expect(find.text('Tablet'), findsOneWidget);
    expect(find.text('Morning'), findsOneWidget);
    expect(find.text('Afternoon'), findsOneWidget);
    expect(find.text('Night'), findsOneWidget);
    expect(find.text('Evening'), findsNothing);
    expect(find.text('1'), findsNWidgets(2));
    expect(find.text('—'), findsOneWidget);
    expect(find.text('1 tablet in the morning and 1 at night'), findsOneWidget);
    expect(find.text('After food'), findsOneWidget);
    expect(find.text('For 5 days, until 10 Oct 2026'), findsOneWidget);
    expect(find.text('On prescription: Tab. Dolo 650 1-0-1 x 5 days AF'), findsOneWidget);
    expect(find.byType(SelectableText), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Dolo 650 tablet. 1 tablet in the morning and 1 at night. After food. '
        'For 5 days, until 10 October 2026. On prescription: Tab. Dolo 650 1-0-1 x 5 days AF',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('unreadable schedule falls back to the written text; no strip', (tester) async {
    await _pumpCard(tester, const [Medicine(name: 'Zyx-123', frequency: 'as directed', duration: 'some time')]);
    expect(find.text('Zyx-123'), findsOneWidget);
    expect(find.text('As written: as directed'), findsOneWidget);
    expect(find.text('Duration as written: some time'), findsOneWidget);
    expect(find.text('Morning'), findsNothing);
    expect(find.text('On prescription: Zyx-123 as directed some time'), findsOneWidget);
  });

  testWidgets('four-slot strip and long names at 1.6x text on a narrow phone do not overflow', (tester) async {
    tester.view.physicalSize = const Size(720, 5600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await _pumpCard(tester, const [
      Medicine(
        name: 'Tab. Extraordinarilylongtestmedicinename Forte 1000 mg SR',
        dosage: '1 tab',
        frequency: '1-1-1-1',
        duration: 'for 2 weeks',
        instructions: 'After food. Do not crush or chew; swallow whole with water',
      ),
      Medicine(name: 'Syp. Testcof', dosage: '10 ml', frequency: '1-0-1'),
    ], textScale: 1.6);
    expect(tester.takeException(), isNull);
    expect(find.text('Evening'), findsOneWidget);
    expect(find.text('10 ml'), findsNWidgets(2));
  });

  group('details screen', () {
    MedicalDocument rx() => MedicalDocument(
      id: 1,
      type: DocumentType.prescription,
      title: 'Clinic prescription',
      fileRef: '1.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: _rxDate,
      documentDate: _rxDate,
      doctor: 'Dr. Example',
      diagnosis: 'Test fever',
      testsOrdered: 'Test panel',
      notes: 'Test note',
      medicines: const [_dolo, Medicine(name: 'Cap. Testprazole 40', frequency: '1-0-0', instructions: 'BF')],
    );

    double y(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

    testWidgets('prescription shows medicines first and record information last', (tester) async {
      tester.view.physicalSize = const Size(1080, 9000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final d = rx();
      await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
      expect(find.text('2 medicines · prescribed 6 Oct 2026 by Dr. Example'), findsOneWidget);
      final order = ['Medicines (2)', 'Diagnosis', 'Next doctor visit', 'Tests ordered', 'Notes', 'About this record'];
      for (var i = 1; i < order.length; i++) {
        expect(y(tester, order[i - 1]) < y(tester, order[i]), isTrue, reason: '${order[i - 1]} before ${order[i]}');
      }
      expect(find.text('Set up reminders'), findsNWidgets(2));
      expect(find.text('1 capsule in the morning'), findsOneWidget);
    });

    testWidgets('a self referral is not shown as the prescribing doctor', (tester) async {
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final d = doc(2, 'Rx', null, type: DocumentType.prescription, doctor: 'Dr. SELF', medicines: const [_dolo]);
      await pumpScreen(tester, docs: [d], home: DocumentDetailsScreen(document: d));
      expect(find.text('1 medicine'), findsOneWidget);
    });

    testWidgets('other record types show results first and record information after them', (tester) async {
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final lab = doc(
        3,
        'Test panel',
        _rxDate,
        labResults: const [LabResult(testName: 'Test marker', value: '1.0')],
        medicines: const [_dolo],
      );
      await pumpScreen(tester, docs: [lab], home: DocumentDetailsScreen(document: lab));
      expect(y(tester, 'Test results') < y(tester, 'Medicines (1)'), isTrue);
      expect(y(tester, 'Medicines (1)') < y(tester, 'About this record'), isTrue);
    });
  });
}
