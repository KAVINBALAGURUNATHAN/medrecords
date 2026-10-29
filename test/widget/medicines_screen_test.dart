import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/core/utils/date_format.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';

import '../helpers/person_switcher.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/time_picker.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

/// Synthetic names and values only.
final _today = appNow();
final _rxDate = DateTime(_today.year, _today.month, _today.day - 10);

final _people = [
  Person(id: 1, name: 'Test Parent', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Test Self', createdAt: DateTime(2026, 1, 2)),
];

MedicalDocument _prescription({DateTime? date}) => doc(
      1,
      'Parent prescription',
      date ?? _rxDate,
      type: DocumentType.prescription,
      doctor: 'Dr. Example',
      personId: 1,
      medicines: const [
        Medicine(name: 'Test tablet 500 mg', dosage: '1 tablet', frequency: '1-0-1', duration: 'x 5 days'),
        Medicine(name: 'Pain gel', frequency: 'SOS'),
      ],
    );

MedicationPlan _plan({int id = 1, int? personId = 2, bool active = true}) => MedicationPlan(
      id: id,
      personId: personId,
      medicineName: 'Self capsule 10 mg',
      dosage: '1 capsule',
      startDate: DateTime(_today.year, _today.month, _today.day - 2),
      times: const [DoseTime(9, 0)],
      active: active,
      createdAt: DateTime(2026, 10, 1),
    );

/// The "Set up reminders" button for one medicine.
Finder setUpFor(String name) =>
    find.descendant(of: find.bySemanticsLabel('Set up reminders for $name'), matching: find.text('Set up reminders'));

void tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Future<(FakeMedicinesRepository, FakeReminderScheduler)> pumpScreen(
  WidgetTester tester, {
  List<MedicalDocument>? docs,
  List<MedicationPlan>? plans,
  List<Reminder>? reminders,
  Widget? home,
  double textScale = 1,
}) async {
  final repo = FakeRepository(docs ?? [_prescription()]);
  final medicines = FakeMedicinesRepository(plans: plans, reminders: reminders);
  final scheduler = FakeReminderScheduler();
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    medicines: medicines,
    reminderScheduler: scheduler,
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home ?? const MedicinesScreen(),
    ),
  ));
  await tester.pumpAndSettle();
  return (medicines, scheduler);
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows current medicines and recently prescribed per person', (tester) async {
    tall(tester);
    await pumpScreen(tester, plans: [_plan()]);

    // Opens on the first family member (Test Parent): her prescriptions only.
    expect(find.text('Self capsule 10 mg'), findsNothing);
    expect(find.text('Recently prescribed'), findsOneWidget);
    expect(find.text('Test tablet 500 mg'), findsOneWidget);
    expect(find.text('Pain gel'), findsOneWidget);
    expect(find.textContaining('As prescribed by Dr. Example on'), findsWidgets);

    await switchPerson(tester, 'Test Self');
    expect(find.text('Current medicines'), findsOneWidget);
    expect(find.text('Self capsule 10 mg'), findsOneWidget);
    expect(find.text('Test tablet 500 mg'), findsNothing);

    await switchPerson(tester, 'Test Parent');
    expect(find.text('Self capsule 10 mg'), findsNothing);
    expect(find.text('Test tablet 500 mg'), findsOneWidget);
  });

  testWidgets('setup sheet is pre-filled from the prescription and saves a plan', (tester) async {
    tall(tester);
    final (medicines, scheduler) = await pumpScreen(tester);

    await tapVisible(tester, setUpFor('Test tablet 500 mg'));
    expect(find.textContaining('Suggested from the prescription — check with the prescription/doctor.'), findsOneWidget);
    expect(find.textContaining('Written: “1-0-1 · x 5 days”'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Test tablet 500 mg'), findsOneWidget);
    // 1-0-1: Morning and Night are marked, but their times are not assumed.
    expect(find.text('The prescription says morning and night. Tap each one to choose the exact time.'), findsOneWidget);
    expect(find.text('Choose a time'), findsNWidgets(2));
    expect(find.bySemanticsLabel('Change Morning time, 8:00 AM'), findsNothing);
    expect(find.text('Reminder times (suggested)'), findsOneWidget);
    expect(find.text('Last day (suggested)'), findsOneWidget);
    Finder save() => find.widgetWithText(FilledButton, 'Save');
    expect(tester.widget<FilledButton>(save()).onPressed, isNull, reason: 'times still to choose');

    // Choose both times.
    await tapVisible(tester, find.text('Morning').last);
    expect(find.text('Choose the time for Morning'), findsOneWidget);
    await acceptTimePicker(tester);
    await tapVisible(tester, find.text('Night').last);
    await pickTimeInPicker(tester, 22, 0);
    expect(find.text('Reminders at 8:00 AM and 10:00 PM (morning and night, 1-0-1)'), findsOneWidget);
    expect(tester.widget<FilledButton>(save()).onPressed, isNotNull);

    // Turn off the night time, then save.
    await tapVisible(tester, find.text('Night').last);
    expect(find.text('Reminders at 8:00 AM (morning, 1-0-0)'), findsOneWidget);
    await tapVisible(tester, find.text('Save'));

    final plan = medicines.plans.single;
    expect(plan.medicineName, 'Test tablet 500 mg');
    expect(plan.documentId, 1);
    expect(plan.personId, 1);
    expect(plan.times, const [DoseTime(8, 0)]);
    expect(plan.startDate, _rxDate);
    expect(plan.endDate, DateTime(_rxDate.year, _rxDate.month, _rxDate.day + 4));
    expect(scheduler.permissionRequests, 1);
    expect(find.text('Reminders saved.'), findsOneWidget);
    // Now a current medicine, no longer offered under recently prescribed.
    expect(setUpFor('Test tablet 500 mg'), findsNothing);
  });

  testWidgets('SOS medicine is pre-filled as needed with no times', (tester) async {
    tall(tester);
    final (medicines, scheduler) = await pumpScreen(tester);
    await tapVisible(tester, setUpFor('Pain gel'));
    final toggle = tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Only when needed (SOS)'));
    expect(toggle.value, isTrue);
    expect(find.text('When do you take it?'), findsNothing);
    await tapVisible(tester, find.text('Save'));
    expect(medicines.plans.single.asNeeded, isTrue);
    expect(scheduler.permissionRequests, 0, reason: 'nothing to notify');
    expect(find.text('As needed — no reminders'), findsOneWidget);
  });

  testWidgets('plan actions: pause, resume, course finished, delete', (tester) async {
    tall(tester);
    final (medicines, _) = await pumpScreen(tester, plans: [_plan()]);
    await switchPerson(tester, 'Test Self');

    await tapVisible(tester, find.byTooltip('Options for Self capsule 10 mg'));
    await tapVisible(tester, find.text('Pause reminders'));
    expect(medicines.plans.single.active, isFalse);
    expect(find.text('Paused — no reminders'), findsOneWidget);

    await tapVisible(tester, find.byTooltip('Options for Self capsule 10 mg'));
    await tapVisible(tester, find.text('Resume reminders'));
    expect(medicines.plans.single.active, isTrue);

    await tapVisible(tester, find.byTooltip('Options for Self capsule 10 mg'));
    await tapVisible(tester, find.text('Course finished'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Course finished'));
    expect(medicines.plans.single.statusOn(appNow()), PlanStatus.finished);
    expect(find.text('Finished'), findsOneWidget);

    await tapVisible(tester, find.byTooltip('Options for Self capsule 10 mg'));
    await tapVisible(tester, find.text('Delete'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Delete'));
    expect(medicines.plans, isEmpty);
  });

  testWidgets('reminders list: upcoming and done, mark done, delete', (tester) async {
    tall(tester);
    final soon = DateTime(_today.year, _today.month, _today.day + 3, 9);
    final (medicines, _) = await pumpScreen(tester, reminders: [
      Reminder(id: 1, kind: ReminderKind.followUp, title: 'Follow-up visit with Dr. Example', dueAt: soon, personId: 1, createdAt: _today),
      Reminder(id: 2, kind: ReminderKind.repeatTest, title: 'Repeat: Kidney panel', dueAt: soon.add(const Duration(days: 30)), personId: 1, createdAt: _today),
    ]);
    await tapVisible(tester, find.text('General'));
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Follow-up visit with Dr. Example'), findsOneWidget);
    expect(find.text('Repeat: Kidney panel'), findsOneWidget);
    expect(find.text('Done'), findsNothing);

    await tapVisible(tester, find.byType(Checkbox).first);
    expect(medicines.reminders.firstWhere((r) => r.id == 1).done, isTrue);
    expect(find.text('Done'), findsOneWidget);

    await tapVisible(tester, find.byKey(const ValueKey('deleteReminder-2')));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Delete'));
    expect(medicines.reminders.map((r) => r.id), [1]);
  });

  testWidgets('custom reminder in the past is refused, future one saved', (tester) async {
    tall(tester);
    final (medicines, _) = await pumpScreen(tester);
    await tapVisible(tester, find.text('General'));
    await tapVisible(tester, find.text('Add a reminder'));
    await tapVisible(tester, find.text('Save reminder'));
    expect(find.text('Enter what the reminder is for.'), findsOneWidget);
    expect(find.text('Choose a due date.'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('reminderTitle')), 'Collect test reports');
    // Yesterday (today is 2 October in tests): refused.
    await tapVisible(tester, find.byKey(const ValueKey('reminderDate')));
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Save reminder'));
    expect(find.text('Choose today or a later date.'), findsOneWidget);
    expect(medicines.reminders, isEmpty);
    await tapVisible(tester, find.byKey(const ValueKey('reminderDate')));
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Save reminder'));
    final r = medicines.reminders.single;
    expect(r.title, 'Collect test reports');
    expect(r.kind, ReminderKind.custom);
    expect(r.dueAt, DateTime(_today.year, _today.month, 5));
    expect(r.hasTime, isFalse, reason: 'no time is made up');
  });

  testWidgets('large text (1.6x) does not overflow', (tester) async {
    tall(tester);
    await pumpScreen(tester, plans: [_plan(), _plan(id: 2, active: false)], textScale: 1.6);
    expect(tester.takeException(), isNull);
    await tapVisible(tester, setUpFor('Test tablet 500 mg'));
    expect(tester.takeException(), isNull);
  });

  group('record details', () {
    testWidgets('prescription offers "Set up reminders" per medicine', (tester) async {
      tall(tester);
      // Dated today, so the suggested 5-day course is still running.
      final rx = _prescription(date: DateTime(_today.year, _today.month, _today.day));
      final (medicines, _) = await pumpScreen(tester, docs: [rx], home: DocumentDetailsScreen(document: rx));
      expect(setUpFor('Test tablet 500 mg'), findsOneWidget);
      await tapVisible(tester, setUpFor('Test tablet 500 mg'));
      // The prescription's morning and night each need a chosen time.
      await tapVisible(tester, find.text('Morning').last);
      await pickTimeInPicker(tester, 8, 30);
      await tapVisible(tester, find.text('Night').last);
      await pickTimeInPicker(tester, 21, 0);
      await tapVisible(tester, find.text('Save'));
      expect(medicines.plans.single.medicineName, 'Test tablet 500 mg');
      expect(medicines.plans.single.times, const [DoseTime(8, 30), DoseTime(21, 0)]);
      expect(find.textContaining('Reminders: 8:30 AM, 9:00 PM'), findsOneWidget);
    });

    testWidgets('follow-up instructions show a suggested date, no visit reminder', (tester) async {
      tall(tester);
      final docDate = DateTime(_today.year, _today.month, _today.day - 1);
      final visit = MedicalDocument(
        id: 5,
        type: DocumentType.doctorVisit,
        title: 'Clinic visit',
        fileRef: '5.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: docDate,
        documentDate: docDate,
        doctor: 'Dr. Example',
        followUpInstructions: 'Review after 2 weeks',
      );
      final (medicines, _) = await pumpScreen(tester, docs: [visit], home: DocumentDetailsScreen(document: visit));
      final suggested = DateTime(docDate.year, docDate.month, docDate.day + 14);
      // Document information only: a suggested date, never a visit reminder.
      expect(find.text('Review after 2 weeks'), findsOneWidget);
      expect(find.text('Suggested: ${formatLongDate(suggested)}'), findsOneWidget);
      expect(find.text('Remind me'), findsNothing);
      expect(medicines.reminders, isEmpty);
    });

    testWidgets('lab report offers repeat-test reminder with month quick picks', (tester) async {
      tall(tester);
      final lab = doc(6, 'Kidney panel', _today, labResults: const [LabResult(testName: 'Creatinine', value: '0.7')]);
      final (medicines, _) = await pumpScreen(tester, docs: [lab], home: DocumentDetailsScreen(document: lab));
      await tapVisible(tester, find.text('Remind me to repeat this report'));
      expect(find.widgetWithText(ChoiceChip, 'In 1 month'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'In 6 months'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(ChoiceChip, 'In 6 months'));
      await tapVisible(tester, find.text('Save reminder'));
      final r = medicines.reminders.single;
      expect(r.kind, ReminderKind.repeatTest);
      expect(r.title, 'Repeat: Kidney panel');
      expect(r.dueAt.hour, 9);
      expect(r.dueAt.isAfter(DateTime(_today.year, _today.month + 5, _today.day)), isTrue);
    });
  });
}
