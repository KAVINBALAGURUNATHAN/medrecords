import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/emergency/domain/emergency_details.dart';
import 'package:medrecords/features/emergency/presentation/emergency_card_screen.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';

import '../helpers/fake_emergency.dart';
import '../helpers/fake_medicines.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

/// Synthetic names, numbers and values only.
final _parent = Person(id: 2, name: 'Test Parent', relation: 'Mother', createdAt: DateTime(2026, 1, 1));
final _self = Person(id: 1, name: 'Test Self', relation: 'Me', createdAt: DateTime(2026, 1, 2));

const _full = EmergencyDetails(
  bloodGroup: BloodGroup.oPos,
  allergies: 'Penicillin',
  conditions: 'Type 2 diabetes',
  implantsDevices: 'Synthetic stent',
  contact1: EmergencyContact(name: 'Contact One', phone: '+91 98765-43210', relation: 'Son'),
  contact2: EmergencyContact(name: 'Contact Two', phone: '011 2345'),
  doctorName: 'Dr Synthetic',
  doctorPhone: '022 9999',
  notes: 'Synthetic note',
);

EmergencyDetails _stamped(EmergencyDetails d) => EmergencyDetails(
      bloodGroup: d.bloodGroup,
      allergies: d.allergies,
      conditions: d.conditions,
      implantsDevices: d.implantsDevices,
      contact1: d.contact1,
      contact2: d.contact2,
      doctorName: d.doctorName,
      doctorPhone: d.doctorPhone,
      notes: d.notes,
      updatedAt: DateTime(2026, 10, 1),
    );

MedicalDocument _ageDoc(int id, DateTime date, int personId, {String? age, String? sex}) => MedicalDocument(
      id: id,
      type: DocumentType.labReport,
      title: 'Report $id',
      fileRef: '$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: date,
      documentDate: date,
      patientAge: age,
      patientSex: sex,
      personId: personId,
    );

class _Harness {
  _Harness({Map<int, EmergencyDetails>? cards}) : emergency = FakeEmergencyRepository(cards);

  final FakeEmergencyRepository emergency;
  final dialer = FakeDialer();
  final sharer = FakeTextSharer();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<_Harness> _pump(
  WidgetTester tester, {
  List<Person>? people,
  Map<int, EmergencyDetails>? cards,
  List<MedicalDocument> docs = const [],
  List<MedicationPlan> plans = const [],
  double textScale = 1,
  Widget? home,
}) async {
  final h = _Harness(cards: cards);
  final repo = FakeRepository(List.of(docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(people ?? [_parent, _self])),
    emergency: h.emergency,
    medicines: FakeMedicinesRepository(plans: List.of(plans)),
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home ??
          EmergencyCardScreen(dialer: h.dialer, sharer: h.sharer, clock: () => DateTime(2026, 10, 5)),
    ),
  ));
  await _settle(tester);
  return h;
}

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 6000);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await _settle(tester);
}

void main() {
  testWidgets('"Me" is shown first; empty fields are hidden', (tester) async {
    _tall(tester);
    await _pump(tester, cards: {1: _stamped(const EmergencyDetails(allergies: 'Penicillin'))});

    expect(find.text('Emergency'), findsOneWidget);
    expect(find.text('Test Self'), findsOneWidget);
    expect(find.text('Me'), findsOneWidget);
    expect(find.text('Penicillin'), findsOneWidget);
    for (final hidden in [
      'Blood group', 'Conditions', 'Implants / devices', 'Emergency contact', 'Doctor', 'Notes', //
      'Age', 'Sex', 'Current medicines', 'Recently prescribed', 'Call',
    ]) {
      expect(find.text(hidden), findsNothing, reason: hidden);
    }
    expect(find.text('Last updated 1 October 2026'), findsOneWidget);
  });

  testWidgets('allergies are prominent and announced as "Allergy: …"', (tester) async {
    _tall(tester);
    final handle = tester.ensureSemantics();
    await _pump(tester, cards: {1: _stamped(_full)});

    expect(find.bySemanticsLabel('Allergy: Penicillin'), findsOneWidget);
    expect(find.text('Allergies'), findsOneWidget);
    final allergy = tester.widget<Text>(find.text('Penicillin'));
    final condition = tester.widget<Text>(find.text('Type 2 diabetes'));
    expect(allergy.style!.fontSize!, greaterThan(condition.style!.fontSize!));
    expect(allergy.style!.fontWeight, FontWeight.w700);
    // Above conditions, medicines and contacts.
    expect(tester.getTopLeft(find.text('Penicillin')).dy, lessThan(tester.getTopLeft(find.text('Type 2 diabetes')).dy));
    expect(find.bySemanticsLabel('Blood group: O+'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('age and sex from the latest document, with its date', (tester) async {
    _tall(tester);
    await _pump(tester, docs: [
      _ageDoc(1, DateTime(2026, 3, 1), 1, age: '41 years', sex: 'Male'),
      _ageDoc(2, DateTime(2026, 9, 3), 1, age: '42 years'),
    ]);
    expect(find.text('42 years'), findsOneWidget);
    expect(find.text('As written on 3 Sep 2026'), findsOneWidget);
    expect(find.text('Male'), findsOneWidget);
    expect(find.text('As written on 1 Mar 2026'), findsOneWidget);
    expect(find.text('41 years'), findsNothing);
  });

  testWidgets('current medicines from active plans plus recently prescribed with date', (tester) async {
    _tall(tester);
    await _pump(
      tester,
      docs: [
        doc(1, 'Rx', DateTime(2026, 9, 15), type: DocumentType.prescription, personId: 1,
            medicines: const [Medicine(name: 'Synthetic Rx tablet', dosage: '1 tablet')]),
        doc(2, 'Old Rx', DateTime(2025, 12, 1), type: DocumentType.prescription, personId: 1,
            medicines: const [Medicine(name: 'Too old tablet')]),
      ],
      plans: [
        MedicationPlan(
          id: 1, personId: 1, medicineName: 'Synthetic plan tablet', dosage: '2 tablets', //
          startDate: DateTime(2026, 9, 1), times: const [DoseTime(8, 0)], createdAt: DateTime(2026, 9, 1),
        ),
        MedicationPlan(
          id: 2, personId: 1, medicineName: 'Paused tablet', active: false, //
          startDate: DateTime(2026, 9, 1), createdAt: DateTime(2026, 9, 1),
        ),
      ],
    );
    expect(find.text('Current medicines'), findsOneWidget);
    expect(find.text('From medicine plans set up in MedRecords'), findsOneWidget);
    expect(find.text('Synthetic plan tablet — 2 tablets'), findsOneWidget);
    expect(find.text('Recently prescribed'), findsOneWidget);
    expect(find.text('Synthetic Rx tablet — 1 tablet (as prescribed on 15 Sep 2026)'), findsOneWidget);
    expect(find.textContaining('Paused tablet'), findsNothing);
    expect(find.textContaining('Too old tablet'), findsNothing);
  });

  testWidgets('Call opens the dialer with a tel: link of the number', (tester) async {
    _tall(tester);
    final h = await _pump(tester, cards: {1: _stamped(_full)});
    expect(find.text('+91 98765-43210'), findsOneWidget);
    final call = find.widgetWithText(FilledButton, 'Call');
    expect(call, findsNWidgets(3));
    for (var i = 0; i < 3; i++) {
      expect(tester.getSize(call.at(i)).height, greaterThanOrEqualTo(48));
    }
    await _tap(tester, call.first);
    await _tap(tester, call.at(2));
    expect(h.dialer.dialed, [Uri.parse('tel:+919876543210'), Uri.parse('tel:0229999')]);
  });

  testWidgets('Share card shows a preview first, then shares that text', (tester) async {
    _tall(tester);
    final h = await _pump(tester, cards: {1: _stamped(_full)});
    await _tap(tester, find.text('Share card'));
    expect(h.sharer.shared, isEmpty);
    final preview = tester.widget<SelectableText>(find.byKey(const ValueKey('emergency-preview-text')));
    expect(preview.data, contains('EMERGENCY INFORMATION\nTest Self'));
    expect(preview.data, contains('ALLERGIES: Penicillin'));
    expect(preview.data, contains('Blood group: O+'));
    expect(preview.data, contains('- Contact One (Son): +91 98765-43210'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Share'));
    expect(h.sharer.shared, [preview.data]);
  });

  testWidgets('Copy to phone\'s emergency info explains the steps and copies the text', (tester) async {
    _tall(tester);
    final h = await _pump(tester, cards: {1: _stamped(_full)});
    await _tap(tester, find.text('Copy to phone\'s emergency info'));
    expect(find.textContaining('cannot change your phone'), findsOneWidget);
    expect(find.textContaining('Safety & emergency'), findsOneWidget);
    await _tap(tester, find.widgetWithText(FilledButton, 'Copy'));
    expect(h.sharer.copied.single, contains('ALLERGIES: Penicillin'));
    expect(h.sharer.copied.single, contains('Conditions: Type 2 diabetes'));
    expect(find.textContaining('Copied.'), findsOneWidget);
  });

  testWidgets('edit screen saves entered values and clears emptied ones', (tester) async {
    _tall(tester);
    final h = await _pump(tester, people: [_self]);
    expect(find.text('No emergency information entered yet.'), findsOneWidget);

    await _tap(tester, find.text('Fill in emergency card'));
    await _tap(tester, find.widgetWithText(ChoiceChip, 'AB-'));
    await tester.enterText(find.widgetWithText(TextField, 'Allergies'), '  Synthetic dust  ');
    await tester.enterText(find.widgetWithText(TextField, 'Notes'), 'Synthetic note');
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));

    expect(h.emergency.cards[1]!.bloodGroup, BloodGroup.abNeg);
    expect(h.emergency.cards[1]!.allergies, 'Synthetic dust');
    expect(find.text('Synthetic dust'), findsOneWidget);
    expect(find.text('AB-'), findsOneWidget);

    await _tap(tester, find.text('Edit card'));
    await tester.enterText(find.widgetWithText(TextField, 'Notes'), '');
    await _tap(tester, find.widgetWithText(ChoiceChip, 'Not set'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(h.emergency.cards[1]!.notes, isNull);
    expect(h.emergency.cards[1]!.bloodGroup, isNull);
    expect(find.text('Synthetic note'), findsNothing);

    await _tap(tester, find.text('Edit card'));
    await _tap(tester, find.text('Clear all'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Clear'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(h.emergency.cards, isEmpty);
    expect(find.text('Fill in emergency card'), findsOneWidget);
  });

  testWidgets('1.6x text: card, edit screen and preview lay out without overflow', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await _pump(tester, textScale: 1.6, cards: {1: _stamped(_full)}, docs: [
      _ageDoc(1, DateTime(2026, 9, 3), 1, age: '42 years', sex: 'Female'),
    ]);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await _tap(tester, find.text('Share card'));
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await _settle(tester);
    await _tap(tester, find.byTooltip('Edit emergency card'));
    expect(find.text('Allergies'), findsWidgets);
    await tester.drag(find.byType(ListView).first, const Offset(0, -3000));
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('timeline: overflow "Emergency card" and red chip when a card exists', (tester) async {
    _tall(tester);
    await _pump(
      tester,
      docs: [doc(1, 'Synthetic report', DateTime(2026, 9, 1), personId: 2)],
      cards: {2: _stamped(_full)},
      home: const TimelineScreen(),
    );
    // Everyone selected and a card exists: chip shown.
    expect(find.widgetWithText(ActionChip, 'Emergency'), findsOneWidget);
    await _tap(tester, find.widgetWithText(ChoiceChip, 'Test Self'));
    expect(find.widgetWithText(ActionChip, 'Emergency'), findsNothing);
    await _tap(tester, find.widgetWithText(ChoiceChip, 'Test Parent'));
    await _tap(tester, find.widgetWithText(ActionChip, 'Emergency'));
    expect(find.text('Emergency card'), findsOneWidget);
    expect(find.text('Penicillin'), findsOneWidget);

    await tester.pageBack();
    await _settle(tester);
    await _tap(tester, find.byTooltip('More options'));
    await _tap(tester, find.text('Emergency card'));
    expect(find.text('Allergies'), findsOneWidget);
  });
}
