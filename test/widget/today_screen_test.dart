import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/home/presentation/app_navigation_bar.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/widgets/states.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/presentation/appointment_details_screen.dart';
import 'package:medrecords/features/appointments/presentation/appointment_form_screen.dart';
import 'package:medrecords/features/medicines/presentation/plan_setup_sheet.dart';
import 'package:medrecords/features/appointments/presentation/appointments_screen.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/home/presentation/home_shell.dart';
import 'package:medrecords/features/medicines/application/dose_actions.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';
import 'package:medrecords/features/medicines/presentation/dose_history_screen.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/medicines/presentation/reminder_form_screen.dart';
import 'package:medrecords/features/medicines/presentation/reminders_tab.dart';
import 'package:medrecords/features/onboarding/application/onboarding_settings.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/features/today/presentation/today_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/memory_secret_store.dart';
import '../helpers/test_clock.dart';
import '../helpers/person_switcher.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, sample;
import '../helpers/field_finders.dart';

/// Synthetic data only. "Today" is Friday 2 October 2026, 09:00.
class _Env {
  _Env(this.medicines, this.doses, this.appointments);
  final FakeMedicinesRepository medicines;
  final FakeDoseLogRepository doses;
  final FakeAppointmentRepository appointments;
}

final _people = [
  Person(id: 1, name: 'Amma', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Appa', relation: 'Father', createdAt: DateTime(2026, 1, 1)),
];

MedicationPlan _plan(int id, String name, List<DoseTime> times, {int? personId, String? dosage = '1 tablet'}) =>
    MedicationPlan(
      id: id,
      medicineName: name,
      dosage: dosage,
      personId: personId,
      startDate: DateTime(2026, 9, 1),
      times: times,
      createdAt: DateTime(2026, 9, 1),
    );

Future<_Env> _pump(
  WidgetTester tester, {
  Widget home = const TodayScreen(),
  List<MedicalDocument> docs = const [],
  List<MedicationPlan> plans = const [],
  List<DoseEntry> entries = const [],
  List<Appointment> appointments = const [],
  List<Reminder> reminders = const [],
  double textScale = 1,
  Size size = const Size(1080, 6000),
  DoseActionHandler? actions,
  OnboardingSettings? onboarding,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = size.width > 500 ? 2 : 1;
  addTearDown(tester.view.reset);
  final env = _Env(
    FakeMedicinesRepository(plans: List.of(plans), reminders: List.of(reminders)),
    FakeDoseLogRepository(List.of(entries)),
    FakeAppointmentRepository(List.of(appointments)),
  );
  final repo = FakeRepository(List.of(docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    medicines: env.medicines,
    appointments: env.appointments,
    doseLog: env.doses,
    doseActions: actions,
    reminderScheduler: FakeReminderScheduler(),
    onboarding: onboarding,
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  ));
  await tester.pumpAndSettle();
  return env;
}

Appointment _todayAppt({String? time}) => Appointment(
      id: 1,
      date: DateTime(2026, 10, 2),
      time: time,
      doctor: 'Dr. Arun Kumar',
      personId: 1,
      sourceDocumentId: 7,
      sourceDocumentLabel: 'Prescription — date not specified',
      dateOrigin: AppointmentDateOrigin.user,
      createdAt: DateTime(2026, 9, 1),
      updatedAt: DateTime(2026, 9, 1),
    );

Finder _doseRow(int planId, int hour, [int minute = 0]) => find.byKey(ValueKey('todayDose-$planId-$hour-$minute'));

/// The status pill (or any text) inside one dose row.
Finder _inRow(int planId, int hour, String text, [int minute = 0]) =>
    find.descendant(of: _doseRow(planId, hour, minute), matching: find.text(text));

/// Taps a dose row: opens its Mark as taken / Undo sheet.
Future<void> _openDose(WidgetTester tester, int planId, int hour, [int minute = 0]) async {
  final row = _doseRow(planId, hour, minute);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

final _sheet = find.byType(BottomSheet);

Future<void> _pumpLocalized(WidgetTester tester, {required bool tamil, required double scale, required Size size,
    List<MedicationPlan> plans = const [], List<Appointment> appointments = const [], List<MedicalDocument> docs = const []}) async {
  if (tamil) {
    setCurrentLocale(AppLanguages.tamil);
    addTearDown(() => setCurrentLocale(AppLanguages.english));
  }
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final repo = FakeRepository(List.of(docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    medicines: FakeMedicinesRepository(plans: List.of(plans)),
    appointments: FakeAppointmentRepository(List.of(appointments)),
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
      home: const TodayScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an appointment today: Next Appointment with a Today badge, the date, linked record', (tester) async {
    await _pump(tester, docs: sample, appointments: [_todayAppt()]);
    expect(find.text('Next Appointment'), findsOneWidget);
    expect(find.text('Visit today'), findsNothing);
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Fri, 2 Oct 2026'), findsOneWidget);
    expect(find.text('Dr. Arun Kumar'), findsOneWidget);
    // No time stored: no time line, and no "time not set" filler.
    expect(find.byIcon(AppIcons.schedule), findsNothing);
    expect(find.text('Today, time not set'), findsNothing);
    // The linked record and where the date came from, never "From:" alone.
    expect(find.text('Linked record: Prescription — date not specified'), findsOneWidget);
    expect(find.text('Date chosen by you'), findsOneWidget);
    expect(find.textContaining('From: '), findsNothing);
  });

  testWidgets('an appointment today with a time: the time with a clock icon', (tester) async {
    await _pump(tester, docs: sample, appointments: [_todayAppt(time: '10:30')]);
    expect(find.text('Next Appointment'), findsOneWidget);
    expect(find.text('10:30 AM'), findsOneWidget);
    expect(find.byIcon(AppIcons.schedule), findsOneWidget);
  });

  for (final scale in const [1.0, 1.6]) {
    testWidgets('appointment today in Tamil at 360dp, ${scale}x: Tamil wording, no overflow', (tester) async {
      await _pumpLocalized(tester, tamil: true, scale: scale, size: const Size(1080, 18000), docs: sample,
          appointments: [_todayAppt()]);
      expect(tester.takeException(), isNull);
      expect(find.text('அடுத்த வருகை'), findsOneWidget);
      expect(find.text('விவரங்களைப் பார்'), findsOneWidget);
      expect(find.text('இணைக்கப்பட்ட பதிவு: Prescription — date not specified'), findsOneWidget);
      expect(find.text('நீங்கள் தேர்ந்தெடுத்த தேதி'), findsOneWidget);
      expect(find.text('View Details'), findsNothing);
    });
  }

  group('new user', () {
    const welcome = 'Welcome! Let’s get started';
    final banner = find.byKey(const ValueKey('today-getting-started'));

    testWidgets('empty app: the dashboard with empty states and no welcome card', (tester) async {
      await _pump(tester);
      expect(find.text('Today — Amma'), findsOneWidget, reason: 'opens on the first family member');
      expect(find.text('Friday, 2 October 2026'), findsOneWidget);
      expect(banner, findsNothing);
      expect(find.text(welcome), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Add a report'), findsNothing);
      // Family, then today's medicine reminders, then the next appointment.
      expect(find.text('Family'), findsOneWidget);
      expect(find.text('Choose whose records to look through.'), findsOneWidget);
      expect(find.text('Today’s Medicine Reminders'), findsOneWidget);
      expect(find.text('No medicine reminders scheduled for today.'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Manage reminders'), findsOneWidget);
      expect(find.text('Next Appointment'), findsOneWidget);
      expect(find.text('No upcoming appointments'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Schedule a visit'), findsOneWidget);
      expect(find.textContaining('Step '), findsNothing);
      final labels = ['Family', 'Today’s Medicine Reminders', 'Next Appointment'];
      final ys = [for (final l in labels) tester.getTopLeft(find.text(l)).dy];
      expect(ys, orderedEquals([...ys]..sort()));
      // The first member is chosen; the person switcher pill is replaced by
      // the card. No Everyone; no Unassigned without unassigned records.
      expect(find.byKey(const ValueKey('activePersonPill')), findsNothing);
      expect(find.byKey(const ValueKey('familyChip-all')), findsNothing);
      expect(find.byKey(const ValueKey('familyChip-unassigned')), findsNothing);
      expect(
          tester.getSemantics(find.byKey(const ValueKey('familyChip-1'))),
          matchesSemantics(
              label: 'Amma, Mother, Selected', isButton: true, isSelected: true, hasSelectedState: true, hasTapAction: true));
    });

    testWidgets('no welcome card when only records exist', (tester) async {
      await _pump(tester, docs: sample);
      expect(banner, findsNothing);
      expect(find.text(welcome), findsNothing);
      expect(find.text('No medicine reminders scheduled for today.'), findsOneWidget);
    });

    for (final tamil in [false, true]) {
      testWidgets('empty app at 360dp, 1.6x, ${tamil ? 'Tamil' : 'English'}: sections, no card, no overflow',
          (tester) async {
        await _pumpLocalized(tester, tamil: tamil, scale: 1.6, size: const Size(1080, 9000));
        expect(tester.takeException(), isNull);
        final l = lookupAppLocalizations(tamil ? AppLanguages.tamil : AppLanguages.english);
        expect(banner, findsNothing);
        expect(find.text(l.todayWelcome), findsNothing);
        expect(find.text(l.todayNoMedicineReminders), findsOneWidget);
        expect(find.text(l.todayNoUpcomingAppointments), findsOneWidget);
        final add = find.byKey(const ValueKey('todayAddMember'));
        expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
        expect(tester.getTopRight(add).dx, lessThanOrEqualTo(360));
        for (final key in ['todayMedicinesViewAll', 'todayAppointmentsViewAll']) {
          final b = find.byKey(ValueKey(key));
          expect(tester.getSize(b).height, greaterThanOrEqualTo(48), reason: key);
          expect(tester.getTopRight(b).dx, lessThanOrEqualTo(360), reason: key);
        }
        if (tamil) expect(find.text('Add member'), findsNothing);
      });
    }
  });

  testWidgets("today's doses: yesterday excluded; Taken / Pending pills; the future appointment", (tester) async {
    await _pump(
      tester,
      plans: [
        MedicationPlan(
          id: 1,
          medicineName: 'Synthetol 500 mg',
          dosage: '1 tablet',
          instructions: 'After food',
          personId: 1,
          startDate: DateTime(2026, 9, 1),
          times: const [DoseTime(8, 0), DoseTime(21, 0)],
          createdAt: DateTime(2026, 9, 1),
        ),
      ],
      entries: [
        // Yesterday: must not show as today's.
        DoseEntry(
          id: 1,
          planId: 1,
          scheduledAt: DateTime(2026, 10, 1, 21),
          status: DoseStatus.fromDb('skipped'),
          actedAt: DateTime(2026, 10, 1, 21, 5),
        ),
        DoseEntry(
          id: 2,
          planId: 1,
          scheduledAt: DateTime(2026, 10, 2, 8),
          status: DoseStatus.taken,
          actedAt: DateTime(2026, 10, 2, 8, 10),
        ),
      ],
      appointments: [
        Appointment(
          id: 1,
          date: DateTime(2026, 9, 30),
          time: '11:00',
          doctor: 'Dr Past',
          personId: 1,
          createdAt: DateTime(2026, 9, 1),
          updatedAt: DateTime(2026, 9, 1),
        ),
        Appointment(
          id: 2,
          date: DateTime(2026, 10, 5),
          time: '10:30',
          doctor: 'Dr Synthetic',
          hospital: 'Synthetic General Hospital',
          personId: 1,
          createdAt: DateTime(2026, 9, 1),
          updatedAt: DateTime(2026, 9, 1),
        ),
      ],
    );
    expect(find.text('Welcome! Let’s get started'), findsNothing);
    // Two doses today: 8:00 taken, 9:00 PM still to come.
    expect(find.byType(TodayDoseRow), findsNWidgets(2));
    expect(_inRow(1, 8, 'Taken'), findsOneWidget);
    expect(_inRow(1, 8, '8:00 AM'), findsOneWidget);
    expect(find.descendant(of: _doseRow(1, 8), matching: find.byIcon(AppIcons.checkCircle)), findsOneWidget);
    expect(_inRow(1, 21, 'Pending'), findsOneWidget);
    expect(_inRow(1, 21, '9:00 PM'), findsOneWidget);
    expect(find.descendant(of: _doseRow(1, 21), matching: find.byIcon(AppIcons.schedule)), findsOneWidget);
    // Amount and instructions from the plan.
    expect(find.text('1 tablet • After food'), findsNWidgets(2));
    expect(find.text('Skipped'), findsNothing, reason: 'no Skipped status any more');
    expect(find.text('No medicine reminders scheduled for today.'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^Synthetol.*, 1 tablet • After food, 9:00 PM, Pending$')), findsOneWidget);
    // The next appointment is the future one, not the past one.
    expect(find.text('Next Appointment'), findsOneWidget);
    expect(find.text('Mon, 5 Oct 2026'), findsOneWidget);
    expect(find.text('10:30 AM'), findsOneWidget);
    expect(find.text('Dr Synthetic'), findsOneWidget);
    expect(find.text('Synthetic General Hospital'), findsOneWidget);
    expect(find.text('Dr Past'), findsNothing);
    expect(find.text('No upcoming appointments'), findsNothing);
  });

  testWidgets('one person at a time (no Everyone): the first member by default; a family chip switches', (tester) async {
    await _pump(tester, docs: sample, plans: [
      _plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0), DoseTime(21, 30)], personId: 1),
      _plan(2, 'Testamine 10 mg', const [DoseTime(13, 0), DoseTime(18, 0)], personId: 1, dosage: '2 tablets'),
      _plan(3, 'Placebin 5 mg', const [DoseTime(8, 0)], personId: 2),
    ]);
    expect(find.text('Today — Amma'), findsOneWidget);
    expect(find.byType(TodayDoseRow), findsNWidgets(4), reason: "Amma's doses only");
    expect(find.textContaining('Placebin'), findsNothing);
    expect(find.text('Amma (Mother)'), findsNothing, reason: 'no person groups');
    expect(find.text('2 tablets'), findsNWidgets(2));

    // Family chips: Amma, Appa, Unassigned (the sample records have no person).
    expect(find.byKey(const ValueKey('familyChip-all')), findsNothing);
    expect(find.byKey(const ValueKey('familyChip-unassigned')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('familyChip-1')), matching: find.text('Mother')),
        findsOneWidget);
    final chip = find.byKey(const ValueKey('familyChip-1'));
    expect(find.descendant(of: chip, matching: find.byIcon(AppIcons.checkCircle)), findsOneWidget);
    expect(tester.getSemantics(chip), matchesSemantics(label: 'Amma, Mother, Selected', isButton: true, isSelected: true,
        hasSelectedState: true, hasTapAction: true));
    await switchPerson(tester, 'Appa');
    expect(find.text('Today — Appa'), findsOneWidget);
    expect(find.textContaining('Placebin'), findsOneWidget);
    expect(find.textContaining('Synthetol'), findsNothing);
  });

  testWidgets('switching family member updates the reminders and the next appointment', (tester) async {
    await _pump(tester, docs: sample, plans: [
      _plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0)], personId: 1),
      _plan(2, 'Placebin 5 mg', const [DoseTime(20, 0)], personId: 2),
    ], appointments: [
      Appointment(id: 1, date: DateTime(2026, 10, 5), doctor: 'Dr Amma', personId: 1,
          createdAt: DateTime(2026, 9, 1), updatedAt: DateTime(2026, 9, 1)),
      Appointment(id: 2, date: DateTime(2026, 10, 20), doctor: 'Dr Appa', personId: 2,
          createdAt: DateTime(2026, 9, 1), updatedAt: DateTime(2026, 9, 1)),
    ]);
    await switchPerson(tester, 'Appa');
    expect(find.textContaining('Placebin'), findsOneWidget);
    expect(find.textContaining('Synthetol'), findsNothing);
    expect(find.text('Dr Appa'), findsOneWidget);
    expect(find.text('Tue, 20 Oct 2026'), findsOneWidget);
    expect(find.text('Dr Amma'), findsNothing);

    await switchPerson(tester, 'Amma');
    expect(find.textContaining('Synthetol'), findsOneWidget);
    expect(find.textContaining('Placebin'), findsNothing);
    expect(find.text('Dr Amma'), findsOneWidget);
    expect(find.text('Dr Appa'), findsNothing);
  });

  testWidgets('"Add member" opens the add-family-member dialog and chooses the new person', (tester) async {
    await _pump(tester, docs: sample);
    final add = find.byKey(const ValueKey('todayAddMember'));
    expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
    expect(find.bySemanticsLabel('Add family member'), findsOneWidget);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Add family member'), findsOneWidget);
    await tester.enterText(fieldLabelled('Name'), 'Paati');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    final chip = find.byKey(const ValueKey('familyChip-3'));
    expect(find.descendant(of: chip, matching: find.text('Paati')), findsOneWidget);
    expect(find.text('Today — Paati'), findsOneWidget);
  });

  testWidgets('the dose sheet: Due at / Due now / Overdue since, in words; rows read Pending', (tester) async {
    // Clock: 9:00 AM.
    await _pump(tester, docs: sample, plans: [
      _plan(1, 'Synthetol 500 mg', const [DoseTime(7, 30), DoseTime(8, 50), DoseTime(9, 30)], personId: 1),
    ]);
    expect(find.text('Pending'), findsNWidgets(3));
    expect(find.textContaining('Missed'), findsNothing, reason: 'still inside the 2-hour window');
    for (final (h, m, text) in [(7, 30, 'Overdue since 7:30 AM'), (8, 50, 'Due now (8:50 AM)'), (9, 30, 'Due at 9:30 AM')]) {
      await _openDose(tester, 1, h, m);
      expect(find.descendant(of: _sheet, matching: find.text(text)), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(_sheet, findsNothing);
    }
  });

  testWidgets('a due dose: Mark as taken (no Skip); taken shows a Taken chip with Undo; Undo makes it pending',
      (tester) async {
    final env = await _pump(tester, docs: sample, plans: [
      _plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0), DoseTime(21, 0)], personId: 1),
    ]);
    expect(find.widgetWithText(FilledButton, 'Mark as taken'), findsNothing, reason: 'actions are in the sheet');
    await _openDose(tester, 1, 8);
    final taken = find.descendant(of: _sheet, matching: find.widgetWithText(FilledButton, 'Mark as taken'));
    expect(taken, findsOneWidget);
    expect(tester.getSize(taken).height, greaterThanOrEqualTo(56));
    expect(find.text('Skip'), findsNothing);
    expect(find.textContaining('kip'), findsNothing, reason: 'no Skip anywhere in the dose sheet');
    expect(find.bySemanticsLabel(RegExp(r'^Mark .*Synthetol.* at 8:00 AM as taken$')), findsOneWidget);

    await tester.tap(taken);
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing, reason: 'the sheet closes once saved');
    expect(env.doses.entries.single.status, DoseStatus.taken);
    expect(env.doses.entries.single.scheduledAt, DateTime(2026, 10, 2, 8));
    expect(_inRow(1, 8, 'Taken'), findsOneWidget);

    // Taken: a status chip (not a button) and Undo on the day.
    await _openDose(tester, 1, 8);
    final chip = find.descendant(of: _sheet, matching: find.byKey(const ValueKey('doseStatusChip-taken')));
    expect(chip, findsOneWidget);
    expect(find.descendant(of: chip, matching: find.byType(InkWell)), findsNothing);
    expect(find.descendant(of: _sheet, matching: find.widgetWithText(FilledButton, 'Mark as taken')), findsNothing);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Undo'));
    await tester.pumpAndSettle();
    expect(env.doses.entries, isEmpty);
    expect(_inRow(1, 8, 'Pending'), findsOneWidget);
  });

  testWidgets('not marked within 2 hours: a Missed chip, and nothing to tap (no late Taken, no Skip)', (tester) async {
    setTestToday(DateTime(2026, 10, 2, 10, 30));
    final env = await _pump(tester, docs: sample, plans: [_plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0)], personId: 1)]);
    expect(_inRow(1, 8, 'Missed'), findsOneWidget);
    expect(find.descendant(of: _doseRow(1, 8), matching: find.byIcon(AppIcons.schedule)), findsOneWidget);
    // A status, not a button: tapping the row opens nothing.
    await _openDose(tester, 1, 8);
    expect(_sheet, findsNothing);
    expect(find.widgetWithText(FilledButton, 'Mark as taken'), findsNothing);
    expect(env.doses.entries, isEmpty, reason: 'missed is derived, never written');
    expect(
      tester.getSemantics(_doseRow(1, 8)),
      isSemantics(isButton: false),
      reason: 'screen readers do not announce it as a button',
    );
  });

  testWidgets('adherence line for the last 7 days, in plain words', (tester) async {
    final entries = [
      for (var day = 26; day <= 30; day++)
        DoseEntry(id: day, planId: 1, scheduledAt: DateTime(2026, 9, day, 8), status: DoseStatus.taken),
      // Saved as 'skipped' by an older version: counted as not taken.
      DoseEntry(id: 40, planId: 1, scheduledAt: DateTime(2026, 10, 1, 8), status: DoseStatus.fromDb('skipped')),
    ];
    await _pump(tester, docs: sample, plans: [_plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0)], personId: 1)], entries: entries);
    expect(find.text('5 of 6 doses taken in the last 7 days'), findsOneWidget);
  });

  testWidgets('next appointment with View Details; none: "No upcoming appointments" with Schedule a visit',
      (tester) async {
    await _pump(tester, docs: sample, appointments: [
      Appointment(
        id: 1,
        date: DateTime(2026, 10, 5),
        time: '10:30',
        doctor: 'Dr Synthetic',
        personId: 1,
        createdAt: DateTime(2026, 9, 1),
        updatedAt: DateTime(2026, 9, 1),
      ),
      Appointment(
        id: 2,
        date: DateTime(2026, 9, 1),
        doctor: 'Dr Past',
        createdAt: DateTime(2026, 8, 1),
        updatedAt: DateTime(2026, 8, 1),
      ),
      Appointment(
        id: 3,
        date: DateTime(2026, 10, 20),
        doctor: 'Dr Later',
        personId: 2,
        createdAt: DateTime(2026, 9, 1),
        updatedAt: DateTime(2026, 9, 1),
      ),
    ]);
    expect(find.text('Next Appointment'), findsOneWidget);
    expect(find.text('Mon, 5 Oct 2026'), findsOneWidget);
    expect(find.text('10:30 AM'), findsOneWidget);
    expect(find.text('Dr Synthetic'), findsOneWidget);
    expect(find.text('For Amma'), findsNothing, reason: 'one person is shown: no "For" label');
    final details = find.widgetWithText(FilledButton, 'View Details');
    expect(details, findsOneWidget);
    expect(tester.getSize(details).height, greaterThanOrEqualTo(48));
    expect(find.text('Dr Past'), findsNothing);

    await switchPerson(tester, 'Appa');
    expect(find.text('Tue, 20 Oct 2026'), findsOneWidget);
    expect(find.byIcon(AppIcons.schedule), findsNothing, reason: 'no time stored: no time line');
    expect(find.text('Dr Synthetic'), findsNothing, reason: 'Amma\'s appointment is hidden for Appa');

    await switchPerson(tester, 'Unassigned');
    expect(find.text('No upcoming appointments'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Schedule a visit'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'View Details'), findsNothing);
  });

  testWidgets('"View Details" opens the appointment details screen', (tester) async {
    await _pump(tester, docs: sample, appointments: [_todayAppt(time: '10:30')]);
    await tester.tap(find.widgetWithText(FilledButton, 'View Details'));
    await tester.pumpAndSettle();
    final screen = find.byType(AppointmentDetailsScreen);
    expect(screen, findsOneWidget);
    expect(tester.widget<AppointmentDetailsScreen>(screen).appointmentId, 1);
  });

  group('compact empty sections', () {
    testWidgets('no doses: one line + one "Manage reminders" action (48dp) that opens setup for the person',
        (tester) async {
      await _pump(tester, docs: sample, home: const TodayScreen(initialPerson: PersonFilter.person(2)));
      expect(find.text('Today’s Medicine Reminders'), findsOneWidget);
      expect(find.text('No medicine reminders scheduled for today.'), findsOneWidget);
      final manage = find.widgetWithText(TextButton, 'Manage reminders');
      expect(manage, findsOneWidget);
      expect(tester.getSize(manage).height, greaterThanOrEqualTo(48));
      // The old large card and big button are gone.
      expect(find.byType(EmptyNote), findsNothing);
      expect(find.text('Set medicine reminders'), findsNothing);
      expect(find.byType(TodayDoseRow), findsNothing);

      await tester.tap(manage);
      await tester.pumpAndSettle();
      final sheet = tester.widget<PlanSetupSheet>(find.byType(PlanSetupSheet));
      expect(sheet.initial.personId, 2);
    });

    testWidgets('no upcoming appointment: one "Schedule a visit" action, prefilled with the person', (tester) async {
      await _pump(tester, docs: sample, home: const TodayScreen(initialPerson: PersonFilter.person(1)));
      expect(find.text('No upcoming appointments'), findsOneWidget);
      final add = find.widgetWithText(TextButton, 'Schedule a visit');
      expect(add, findsOneWidget);
      expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
      expect(find.byKey(const ValueKey('todayAppointmentsViewAll')), findsOneWidget);
      expect(find.byType(EmptyNote), findsNothing);

      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(tester.widget<AppointmentFormScreen>(find.byType(AppointmentFormScreen)).personId, 1);
    });

    testWidgets('with doses and an appointment: no empty-state actions, each dose row once', (tester) async {
      await _pump(tester, docs: sample, plans: [
        _plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0), DoseTime(21, 0)], personId: 1),
      ], appointments: [
        _todayAppt(time: '10:30'),
      ]);
      expect(find.text('No medicine reminders scheduled for today.'), findsNothing);
      expect(find.text('Manage reminders'), findsNothing);
      expect(find.text('No upcoming appointments'), findsNothing);
      expect(find.text('Schedule a visit'), findsNothing);
      expect(find.byType(TodayDoseRow), findsNWidgets(2));
      expect(find.text('8:00 AM'), findsOneWidget);
      expect(find.text('9:00 PM'), findsOneWidget);
      expect(find.byKey(const ValueKey('todayMedicinesViewAll')), findsOneWidget);
      expect(find.byKey(const ValueKey('todayAppointmentsViewAll')), findsOneWidget);
    });

    testWidgets('order: family, medicine reminders, the appointment, due soon, this week', (tester) async {
      await _pump(tester, docs: sample, plans: [
        _plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0)], personId: 1),
      ], appointments: [
        _todayAppt(),
      ], reminders: [
        Reminder(
          id: 1,
          kind: ReminderKind.repeatTest,
          title: 'Repeat: Synthetic blood test',
          dueAt: DateTime(2026, 10, 10, 9),
          personId: 1,
          createdAt: DateTime(2026, 9, 1),
        ),
      ]);
      final labels = ['Family', 'Today’s Medicine Reminders', 'Next Appointment', 'Due soon', 'This week'];
      final ys = [for (final l in labels) tester.getTopLeft(find.text(l)).dy];
      expect(ys, orderedEquals([...ys]..sort()));
    });
  });

  group('"View all" medicine reminders', () {
    testWidgets('on its own: opens Reminders on the Medicines tab', (tester) async {
      await _pump(tester, docs: sample, plans: [_plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0)], personId: 1)]);
      final viewAll = find.byKey(const ValueKey('todayMedicinesViewAll'));
      expect(tester.getSize(viewAll).height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('View all medicine reminders'), findsOneWidget);
      await tester.tap(viewAll);
      await tester.pumpAndSettle();
      expect(find.byType(MedicinesScreen), findsOneWidget);
      expect(DefaultTabController.of(tester.element(find.byType(TabBar))).index, 0);
    });

    testWidgets('in the app: switches to the Reminders tab, Medicines sub-tab', (tester) async {
      await _pump(tester, home: const HomeShell(), docs: sample);
      final bar = find.byType(AppNavigationBar);
      // Leave Reminders on its General sub-tab first.
      await tester.tap(find.descendant(of: bar, matching: find.text('Reminders')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('General'));
      await tester.pumpAndSettle();
      expect(DefaultTabController.of(tester.element(find.byType(TabBar))).index, 1);
      await tester.tap(find.descendant(of: bar, matching: find.text('Today')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('todayMedicinesViewAll')));
      await tester.pumpAndSettle();
      expect(tester.widget<AppNavigationBar>(bar).selectedIndex, 2);
      expect(find.byType(BackButton), findsNothing, reason: 'the tab, not a pushed screen');
      expect(DefaultTabController.of(tester.element(find.byType(TabBar))).index, 0);
    });
  });

  group('"View all" next to the appointment heading', () {
    final past = Appointment(
      id: 2,
      date: DateTime(2026, 9, 1),
      doctor: 'Dr Past',
      personId: 1,
      createdAt: DateTime(2026, 8, 1),
      updatedAt: DateTime(2026, 8, 1),
    );
    final viewAll = find.byKey(const ValueKey('todayAppointmentsViewAll'));

    testWidgets('opens the Visit Schedule as a pushed screen with back and Add', (tester) async {
      await _pump(tester, docs: sample, appointments: [_todayAppt(), past]);
      expect(viewAll, findsOneWidget);
      expect(tester.getSize(viewAll).height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('View the Visit Schedule'), findsOneWidget);
      await tester.tap(viewAll);
      await tester.pumpAndSettle();
      expect(find.byType(AppointmentsScreen), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.text('Schedule a visit'), findsOneWidget);
      expect(find.text('Dr Past'), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(TodayScreen), findsOneWidget);
    });

    testWidgets('shown with no upcoming appointment, so past ones stay reachable', (tester) async {
      await _pump(tester, docs: sample, appointments: [past]);
      expect(find.text('No upcoming appointments'), findsOneWidget);
      await tester.tap(viewAll);
      await tester.pumpAndSettle();
      expect(find.byType(AppointmentsScreen), findsOneWidget);
      expect(find.text('Dr Past'), findsWidgets);
    });
  });

  testWidgets('due soon: repeat tests within 14 days', (tester) async {
    await _pump(tester, docs: sample, reminders: [
      Reminder(
        id: 1,
        kind: ReminderKind.repeatTest,
        title: 'Repeat: Synthetic blood test',
        dueAt: DateTime(2026, 10, 10, 9),
        personId: 1,
        createdAt: DateTime(2026, 9, 1),
      ),
      Reminder(
        id: 2,
        kind: ReminderKind.repeatTest,
        title: 'Repeat: Far away test',
        dueAt: DateTime(2026, 11, 30, 9),
        personId: 1,
        createdAt: DateTime(2026, 9, 1),
      ),
      Reminder(
        id: 3,
        kind: ReminderKind.custom,
        title: 'Something else',
        dueAt: DateTime(2026, 10, 4, 9),
        personId: 1,
        createdAt: DateTime(2026, 9, 1),
      ),
    ]);
    expect(find.text('Due soon'), findsOneWidget);
    expect(find.text('Repeat: Synthetic blood test'), findsOneWidget);
    expect(find.text('Repeat test · due on 10 Oct 2026'), findsOneWidget);
    expect(find.text('Repeat: Far away test'), findsNothing);
    expect(find.text('Something else'), findsNothing);
  });

  testWidgets('due soon: hidden when nothing is due, and filtered to the selected person', (tester) async {
    await _pump(tester, docs: sample, reminders: [
      Reminder(
        id: 1,
        kind: ReminderKind.repeatTest,
        title: 'Repeat: Amma blood test',
        personId: 1,
        dueAt: DateTime(2026, 10, 10, 9),
        createdAt: DateTime(2026, 9, 1),
      ),
      Reminder(
        id: 2,
        kind: ReminderKind.repeatTest,
        title: 'Repeat: Done test',
        personId: 2,
        done: true,
        dueAt: DateTime(2026, 10, 8, 9),
        createdAt: DateTime(2026, 9, 1),
      ),
    ]);
    expect(find.text('Due soon'), findsOneWidget);
    expect(find.text('Repeat: Amma blood test'), findsOneWidget);
    expect(find.text('Repeat: Done test'), findsNothing);
    expect(find.textContaining('No repeat tests due'), findsNothing);

    await switchPerson(tester, 'Appa');
    expect(find.text('Due soon'), findsNothing, reason: 'nothing due for Appa: the section is hidden');
    expect(find.text('Repeat: Amma blood test'), findsNothing);
  });

  for (final tamil in [false, true]) {
    testWidgets('empty sections at 360dp, 1.6x, ${tamil ? 'Tamil' : 'English'}: compact lines, no overflow',
        (tester) async {
      await _pumpLocalized(tester, tamil: tamil, scale: 1.6, size: const Size(1080, 9000), docs: sample);
      expect(tester.takeException(), isNull);
      final l = lookupAppLocalizations(tamil ? AppLanguages.tamil : AppLanguages.english);
      expect(find.text(l.todayNoMedicineReminders), findsOneWidget);
      expect(find.text(l.todayNoUpcomingAppointments), findsOneWidget);
      for (final action in [l.todayManageReminders, l.todayAddAppointmentAction]) {
        final b = find.widgetWithText(TextButton, action);
        expect(b, findsOneWidget, reason: action);
        expect(tester.getSize(b).height, greaterThanOrEqualTo(48));
        expect(tester.getTopRight(b).dx, lessThanOrEqualTo(360));
      }
      expect(find.text(l.todayDueSoon), findsNothing);
      if (tamil) {
        expect(find.text('நினைவூட்டல்களை அமை'), findsOneWidget);
        expect(find.text('இன்றைய மருந்து நினைவூட்டல்கள்'), findsOneWidget);
        expect(find.text('Manage reminders'), findsNothing);
      }
    });

    for (final wide in [false, true]) {
      testWidgets(
          'doses, family and an appointment, ${wide ? 'wide' : '360dp'}, 1.6x, ${tamil ? 'Tamil' : 'English'}: '
          'no overflow, 48dp targets', (tester) async {
        await _pumpLocalized(
          tester,
          tamil: tamil,
          scale: 1.6,
          size: wide ? const Size(2400, 9000) : const Size(1080, 9000),
          docs: sample,
          plans: [
            _plan(1, 'Synthetol 500 mg with a rather long medicine name', const [DoseTime(8, 0), DoseTime(20, 0)],
                personId: 1, dosage: '1 tablet after food'),
            _plan(2, 'Placebin 5 mg', const [DoseTime(6, 0)], personId: 1),
          ],
          appointments: [
            Appointment(
              id: 1,
              date: DateTime(2026, 10, 3),
              time: '10:30',
              doctor: 'Dr Synthetic Longname-Example',
              hospital: 'Synthetic General Hospital and Research Centre',
              personId: 1,
              createdAt: DateTime(2026, 9, 1),
              updatedAt: DateTime(2026, 9, 1),
            ),
          ],
        );
        expect(tester.takeException(), isNull);
        final l = lookupAppLocalizations(tamil ? AppLanguages.tamil : AppLanguages.english);
        final width = wide ? 800.0 : 360.0;
        // Pending, Missed (6:00) pills; the family row scrolls sideways.
        expect(find.text(l.todayDosePending), findsNWidgets(2));
        expect(find.text(l.medDoseStatusMissed), findsOneWidget);
        expect(find.text(l.todayViewDetails), findsOneWidget);
        for (final row in tester.widgetList(find.byType(TodayDoseRow))) {
          final r = tester.getRect(find.byWidget(row));
          expect(r.height, greaterThanOrEqualTo(48));
          expect(r.right, lessThanOrEqualTo(width));
        }
        for (final key in ['todayAddMember', 'todayMedicinesViewAll', 'todayAppointmentsViewAll', 'familyChip-1']) {
          final f = find.byKey(ValueKey(key));
          expect(tester.getSize(f).height, greaterThanOrEqualTo(48), reason: key);
          expect(tester.getTopRight(f).dx, lessThanOrEqualTo(width), reason: key);
        }
        final details = find.widgetWithText(FilledButton, l.todayViewDetails);
        expect(tester.getSize(details).height, greaterThanOrEqualTo(48));
        expect(tester.getTopRight(details).dx, lessThanOrEqualTo(width));
        await switchPerson(tester, 'Amma');
        expect(tester.takeException(), isNull);
        await _openDose(tester, 1, 8);
        expect(tester.takeException(), isNull);
        expect(find.descendant(of: _sheet, matching: find.widgetWithText(FilledButton, l.todayMarkTakenButton)),
            findsOneWidget);
      });
    }
  }

  testWidgets('1.6x text on a small phone: no overflow, sheet buttons still at least 56 high', (tester) async {
    await _pump(
      tester,
      docs: sample,
      textScale: 1.6,
      size: const Size(360, 2400),
      plans: [
        _plan(1, 'Synthetol 500 mg with a rather long medicine name', const [DoseTime(8, 0), DoseTime(20, 0)],
            personId: 1, dosage: '1 tablet after food'),
      ],
      appointments: [
        Appointment(
          id: 1,
          date: DateTime(2026, 10, 3),
          doctor: 'Dr Synthetic Longname-Example',
          hospital: 'Synthetic General Hospital',
          personId: 1,
          createdAt: DateTime(2026, 9, 1),
          updatedAt: DateTime(2026, 9, 1),
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Today’s Medicine Reminders'), findsOneWidget);
    await _openDose(tester, 1, 20);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.widgetWithText(FilledButton, 'Mark as taken')).height, greaterThanOrEqualTo(56));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await switchPerson(tester, 'Amma');
    expect(find.text('Today — Amma'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in const [360.0, 411.0]) {
    testWidgets('${width.toInt()}dp: four tabs spread evenly (no Health) and each one opens', (tester) async {
      await _pump(tester, home: const HomeShell(), docs: sample, size: Size(width, 900));
      final bar = find.byType(AppNavigationBar);
      final tabs = find.descendant(of: bar, matching: find.byType(InkResponse));
      expect(tabs, findsNWidgets(4));
      final widths = [for (var i = 0; i < 4; i++) tester.getSize(tabs.at(i)).width];
      for (final w in widths) {
        expect(w, moreOrLessEquals(widths.first, epsilon: 0.5), reason: 'equal widths: $widths');
      }
      final barRect = tester.getRect(bar);
      expect(tester.getRect(tabs.first).left - barRect.left,
          moreOrLessEquals(barRect.right - tester.getRect(tabs.last).right, epsilon: 0.5),
          reason: 'centred: same margin on both sides');
      for (var i = 0; i < 4; i++) {
        await tester.tap(tabs.at(i));
        await tester.pumpAndSettle();
        expect(tester.widget<AppNavigationBar>(bar).selectedIndex, i);
        expect(tester.takeException(), isNull, reason: 'tab $i');
      }
    });
  }

  testWidgets('Today is the first tab; a notification tap switches back to it', (tester) async {
    final actions = DoseActionHandler(log: FakeDoseLogRepository(), pending: PendingDoseActionStore(MemorySecretStore()));
    addTearDown(actions.dispose);
    await _pump(tester, home: const HomeShell(), docs: sample, actions: actions);
    final bar = find.byType(AppNavigationBar);
    final labels = [for (final d in tester.widget<AppNavigationBar>(bar).destinations) d.label];
    expect(labels, ['Today', 'Records', 'Reminders', 'More']);
    expect(labels, isNot(contains('Health')));
    expect(find.byType(TodayScreen), findsOneWidget);

    await tester.tap(find.descendant(of: bar, matching: find.text('Records')));
    await tester.pumpAndSettle();
    expect(find.byType(TimelineScreen), findsOneWidget);

    await actions.handle(payload: 'dose:1:08:00');
    await tester.pumpAndSettle();
    expect(tester.widget<AppNavigationBar>(bar).selectedIndex, 0);
  });

  testWidgets('dose history: last 30 days with counts and entries', (tester) async {
    final plan = MedicationPlan(
      id: 1,
      medicineName: 'Synthetol 500 mg',
      startDate: DateTime(2026, 9, 1),
      times: const [DoseTime(8, 0)],
      createdAt: DateTime(2026, 9, 29, 7),
    );
    await _pump(
      tester,
      home: DoseHistoryScreen(plan: plan),
      plans: [plan],
      entries: [
        DoseEntry(id: 1, planId: 1, scheduledAt: DateTime(2026, 9, 29, 8), status: DoseStatus.taken,
            actedAt: DateTime(2026, 9, 29, 8, 10)),
        // Saved as 'skipped' by an older version: read as missed.
        DoseEntry(id: 2, planId: 1, scheduledAt: DateTime(2026, 9, 30, 8), status: DoseStatus.fromDb('skipped')),
        // 1 Oct: not marked -> missed. 2 Oct 08:00: still due (not listed).
      ],
    );
    expect(find.text('Taken: 1'), findsOneWidget);
    expect(find.textContaining('Skipped'), findsNothing);
    expect(find.text('Missed: 2'), findsOneWidget);
    expect(find.text('1 of 3 doses taken in the last 30 days'), findsOneWidget);
    expect(find.text('Taken 8:10 AM'), findsOneWidget);
    expect(find.text('Yesterday, 1 October 2026'), findsOneWidget);
    // Newest first.
    expect(tester.getTopLeft(find.text('Yesterday, 1 October 2026')).dy,
        lessThan(tester.getTopLeft(find.text('3 days ago, 29 September 2026')).dy));
  });

  group('"Reminders today": general reminders due today or earlier', () {
    Reminder rem(int id, String title,
            {required DateTime dueAt,
            ReminderKind kind = ReminderKind.custom,
            int? personId = 1,
            bool hasTime = true,
            bool done = false,
            DateTime? snoozedUntil}) =>
        Reminder(
          id: id,
          kind: kind,
          title: title,
          dueAt: dueAt,
          personId: personId,
          hasTime: hasTime,
          done: done,
          snoozedUntil: snoozedUntil,
          createdAt: DateTime(2026, 9, 1),
        );

    final mixed = [
      rem(1, 'Call the clinic', dueAt: DateTime(2026, 10, 2, 8)),
      rem(2, 'Book a visit', kind: ReminderKind.followUp, dueAt: DateTime(2026, 10, 2), hasTime: false),
      rem(3, 'Collect the scan', kind: ReminderKind.document, dueAt: DateTime(2026, 9, 30, 10)),
      rem(4, 'Later today', dueAt: DateTime(2026, 10, 2, 18), snoozedUntil: DateTime(2026, 10, 2, 19)),
      rem(5, 'Appa errand', personId: 2, dueAt: DateTime(2026, 10, 2, 11)),
      rem(6, 'Tomorrow thing', dueAt: DateTime(2026, 10, 3, 9)),
      rem(7, 'Already done', dueAt: DateTime(2026, 10, 2, 7), done: true),
    ];

    testWidgets('due today and overdue, active person only; timed by time, then untimed', (tester) async {
      await _pump(tester, docs: sample, reminders: mixed);
      await switchPerson(tester, 'Amma');
      expect(find.text('Reminders today'), findsOneWidget);
      final shown = ['Collect the scan', 'Call the clinic', 'Later today', 'Book a visit'];
      final ys = [for (final t in shown) tester.getTopLeft(find.text(t)).dy];
      expect(ys, orderedEquals([...ys]..sort()));
      expect(find.text('Appa errand'), findsNothing);
      expect(find.text('Tomorrow thing'), findsNothing);
      expect(find.text('Already done'), findsNothing);
      expect(find.text('Appointment · Any time'), findsOneWidget);
      expect(find.text('Other · 8:00 AM'), findsOneWidget);
      expect(find.text('Document · 30 Sep 2026 · 10:00 AM'), findsOneWidget);
      expect(find.text('Snoozed until 2 October 2026, 7:00 PM'), findsOneWidget);
      // The 08:00 one today and the one from 30 September.
      expect(find.text('Overdue'), findsNWidgets(2));
      // No medicine doses in this section.
      expect(find.text('Taken'), findsNothing);

      await switchPerson(tester, 'Appa');
      expect(find.text('Appa errand'), findsOneWidget);
      expect(find.text('Call the clinic'), findsNothing);
    });

    testWidgets('hidden when nothing is due today', (tester) async {
      await _pump(tester, docs: sample, reminders: [mixed[5], mixed[6]]);
      expect(find.text('Reminders today'), findsNothing);
      expect(find.byKey(const ValueKey('todayRemindersViewAll')), findsNothing);
    });

    testWidgets('ticking the box marks it done and removes it; the section goes when empty', (tester) async {
      final env = await _pump(tester, docs: sample, reminders: [mixed[0]]);
      final box = find.descendant(of: find.byKey(const ValueKey('todayReminder-1')), matching: find.byType(Checkbox));
      expect(tester.getSize(box).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(box).height, greaterThanOrEqualTo(48));
      await tester.tap(box);
      await tester.pumpAndSettle();
      expect(env.medicines.reminders.single.done, isTrue);
      expect(find.text('Call the clinic'), findsNothing);
      expect(find.text('Reminders today'), findsNothing);
    });

    testWidgets('tapping a reminder opens the edit form', (tester) async {
      await _pump(tester, docs: sample, reminders: [mixed[0]]);
      await tester.tap(find.text('Call the clinic'));
      await tester.pumpAndSettle();
      expect(find.byType(ReminderFormScreen), findsOneWidget);
    });

    testWidgets('a lab test due today or overdue shows only under "Due soon", never twice', (tester) async {
      await _pump(tester, docs: sample, reminders: [
        rem(1, 'Repeat: blood test today', kind: ReminderKind.repeatTest, dueAt: DateTime(2026, 10, 2, 8)),
        rem(2, 'Repeat: overdue test', kind: ReminderKind.repeatTest, dueAt: DateTime(2026, 9, 28), hasTime: false),
      ]);
      expect(find.text('Due soon'), findsOneWidget);
      expect(find.text('Repeat: blood test today'), findsOneWidget);
      expect(find.text('Repeat: overdue test'), findsOneWidget);
      expect(find.text('Reminders today'), findsNothing);
    });

    testWidgets('"View all" opens Reminders on the General tab', (tester) async {
      await _pump(tester, docs: sample, reminders: [mixed[0]]);
      final viewAll = find.byKey(const ValueKey('todayRemindersViewAll'));
      expect(tester.getSize(viewAll).height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('View all reminders'), findsOneWidget);
      await tester.tap(viewAll);
      await tester.pumpAndSettle();
      expect(find.byType(MedicinesScreen), findsOneWidget);
      expect(DefaultTabController.of(tester.element(find.byType(TabBar))).index, 1);
      expect(find.byType(RemindersTab), findsOneWidget);
    });

    for (final tamil in [false, true]) {
      testWidgets('360dp, 1.6x, ${tamil ? 'Tamil' : 'English'}: no overflow, 48dp targets', (tester) async {
        if (tamil) {
          setCurrentLocale(AppLanguages.tamil);
          addTearDown(() => setCurrentLocale(AppLanguages.english));
        }
        tester.view.physicalSize = const Size(1080, 9000);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final repo = FakeRepository(List.of(sample));
        await tester.pumpWidget(AppScope(
          documents: repo,
          search: LocalDocumentSearch(repo),
          people: FakePersonRepository(List.of(_people)),
          medicines: FakeMedicinesRepository(reminders: [
            rem(1, 'Call the clinic about the synthetic scan results and the next visit',
                dueAt: DateTime(2026, 10, 2, 8), snoozedUntil: DateTime(2026, 10, 2, 10)),
            rem(2, 'Book a visit', kind: ReminderKind.followUp, dueAt: DateTime(2026, 9, 30), hasTime: false),
          ]),
          appointments: FakeAppointmentRepository(),
          doseLog: FakeDoseLogRepository(),
          reminderScheduler: FakeReminderScheduler(),
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: tamil ? AppLanguages.tamil : AppLanguages.english,
            supportedLocales: AppLanguages.supported,
            localizationsDelegates: appLocalizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: const TodayScreen(),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final l = lookupAppLocalizations(tamil ? AppLanguages.tamil : AppLanguages.english);
        expect(find.text(l.todayRemindersToday), findsOneWidget);
        expect(find.text(l.todayReminderOverdue), findsNWidgets(2));
        final viewAll = find.byKey(const ValueKey('todayRemindersViewAll'));
        expect(tester.getSize(viewAll).height, greaterThanOrEqualTo(48));
        expect(tester.getTopRight(viewAll).dx, lessThanOrEqualTo(360));
        for (final box in tester.widgetList(find.byType(Checkbox))) {
          final size = tester.getSize(find.byWidget(box));
          expect(size.width, greaterThanOrEqualTo(48));
          expect(size.height, greaterThanOrEqualTo(48));
        }
        if (tamil) {
          expect(find.text('இன்றைய நினைவூட்டல்கள்'), findsOneWidget);
          expect(find.textContaining('எந்த நேரத்திலும்'), findsOneWidget);
        }
      });
    }
  });
}
