import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/home/presentation/app_navigation_bar.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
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

Finder _inCard(String text, Finder inside) =>
    find.descendant(of: find.ancestor(of: find.text(text), matching: find.byType(Card)).first, matching: inside);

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

void main() {
  testWidgets('an appointment today is called out: "Appointment today", Today badge, "Today, time not set"',
      (tester) async {
    await _pump(tester, docs: sample, appointments: [_todayAppt()]);
    expect(find.text('Appointment today'), findsOneWidget);
    expect(find.text('Next appointment'), findsNothing);
    expect(find.text('Today'), findsWidgets);
    expect(find.text('2 October 2026'), findsOneWidget);
    expect(find.text('Today, time not set'), findsOneWidget);
    // The linked record and where the date came from, never "From:" alone.
    expect(find.text('Linked record: Prescription — date not specified'), findsOneWidget);
    expect(find.text('Date chosen by you'), findsOneWidget);
    expect(find.textContaining('From: '), findsNothing);
  });

  testWidgets('an appointment today with a time: "Today, 10:30 AM"', (tester) async {
    await _pump(tester, docs: sample, appointments: [_todayAppt(time: '10:30')]);
    expect(find.text('Appointment today'), findsOneWidget);
    expect(find.text('Today, 10:30 AM'), findsOneWidget);
  });

  for (final scale in const [1.0, 1.6]) {
    testWidgets('appointment today in Tamil at 360dp, ${scale}x: Tamil wording, no overflow', (tester) async {
      setCurrentLocale(AppLanguages.tamil);
      addTearDown(() => setCurrentLocale(AppLanguages.english));
      tester.view.physicalSize = const Size(1080, 18000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final repo = FakeRepository(List.of(sample));
      await tester.pumpWidget(AppScope(
        documents: repo,
        search: LocalDocumentSearch(repo),
        people: FakePersonRepository(List.of(_people)),
        medicines: FakeMedicinesRepository(),
        appointments: FakeAppointmentRepository([_todayAppt()]),
        doseLog: FakeDoseLogRepository(),
        reminderScheduler: FakeReminderScheduler(),
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: AppLanguages.tamil,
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
      expect(tester.takeException(), isNull);
      expect(find.text('இன்று டாக்டர் சந்திப்பு'), findsOneWidget);
      expect(find.text('இன்று, நேரம் அமைக்கவில்லை'), findsOneWidget);
      expect(find.text('இணைக்கப்பட்ட பதிவு: Prescription — date not specified'), findsOneWidget);
      expect(find.text('நீங்கள் தேர்ந்தெடுத்த தேதி'), findsOneWidget);
    });
  }

  testWidgets('new user: a friendly 3-step guide with buttons', (tester) async {
    await _pump(tester);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Friday, 2 October 2026'), findsOneWidget);
    expect(find.text('Welcome! Let’s get started'), findsOneWidget);
    expect(find.text('Step 1: Add a report'), findsOneWidget);
    expect(find.text('Step 2: Set medicine reminders'), findsOneWidget);
    expect(find.text('Step 3: Add an appointment'), findsOneWidget);
    for (final label in ['Add a report', 'Set medicine reminders', 'Add an appointment']) {
      final button = find.widgetWithText(FilledButton, label);
      expect(button, findsOneWidget);
      expect(tester.getSize(button).height, greaterThanOrEqualTo(56));
    }
    expect(find.text('Medicines today'), findsNothing);
  });

  testWidgets('doses grouped by person, then morning / afternoon / evening / night', (tester) async {
    await _pump(tester, docs: sample, plans: [
      _plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0), DoseTime(21, 30)], personId: 1),
      _plan(2, 'Testamine 10 mg', const [DoseTime(13, 0), DoseTime(18, 0)], personId: 1, dosage: '2 tablets'),
      _plan(3, 'Placebin 5 mg', const [DoseTime(8, 0)], personId: 2),
    ]);
    expect(find.text('Medicines today'), findsOneWidget);
    expect(find.text('Viewing: Everyone'), findsOneWidget);
    // Order on screen: Amma (Mother) -> Morning, Afternoon, Evening, Night; then Appa.
    final labels = ['Amma (Mother)', 'Morning', 'Afternoon', 'Evening', 'Night', 'Appa (Father)'];
    final ys = [for (final l in labels) tester.getTopLeft(find.text(l).first).dy];
    expect(ys, orderedEquals([...ys]..sort()));
    expect(find.text('Morning'), findsNWidgets(2));
    expect(find.text('2 tablets'), findsNWidgets(2));
    expect(find.text('Due at 9:30 PM'), findsOneWidget);
    expect(find.text('Overdue since 8:00 AM'), findsNWidgets(2), reason: 'within the 2-hour grace window');

    // Quick switch: one family member; header names her.
    await switchPerson(tester, 'Amma');
    expect(find.text('Today — Amma'), findsOneWidget);
    expect(find.textContaining('Placebin'), findsNothing);
    expect(find.text('Amma (Mother)'), findsNothing, reason: 'no person groups for one person');
    await switchPerson(tester, 'Appa');
    expect(find.text('Today — Appa'), findsOneWidget);
    expect(find.textContaining('Placebin'), findsOneWidget);
  });

  testWidgets('an unmarked dose reads Due at / Due now / Overdue since, in words', (tester) async {
    // Clock: 9:00 AM.
    await _pump(tester, docs: sample, plans: [
      _plan(1, 'Synthetol 500 mg', const [DoseTime(7, 30), DoseTime(8, 50), DoseTime(9, 30)], personId: 1),
    ]);
    expect(find.text('Overdue since 7:30 AM'), findsOneWidget);
    expect(find.text('Due now (8:50 AM)'), findsOneWidget);
    expect(find.text('Due at 9:30 AM'), findsOneWidget);
    expect(find.textContaining('Missed'), findsNothing, reason: 'still inside the 2-hour window');
  });

  testWidgets('Taken / Skip / Undo, with the state in words and an icon', (tester) async {
    final env = await _pump(tester, docs: sample, plans: [
      _plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0), DoseTime(21, 0)], personId: 1),
    ]);
    final taken = find.widgetWithText(FilledButton, 'Taken');
    expect(taken, findsNWidgets(2));
    expect(tester.getSize(taken.first).height, greaterThanOrEqualTo(56));
    expect(tester.getSize(find.widgetWithText(OutlinedButton, 'Skip').first).height, greaterThanOrEqualTo(56));
    expect(find.bySemanticsLabel(RegExp(r'^Mark .*Synthetol.* at 8:00 AM as taken$')), findsOneWidget);

    await tester.tap(taken.first);
    await tester.pumpAndSettle();
    expect(env.doses.entries.single.status, DoseStatus.taken);
    expect(env.doses.entries.single.scheduledAt, DateTime(2026, 10, 2, 8));
    expect(find.text('Taken 9:00 AM'), findsOneWidget);
    expect(_inCard('Taken 9:00 AM', find.byIcon(AppIcons.checkCircle)), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Undo'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Undo'));
    await tester.pumpAndSettle();
    expect(env.doses.entries, isEmpty);
    expect(find.text('Overdue since 8:00 AM'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Skip').last);
    await tester.pumpAndSettle();
    expect(env.doses.entries.single.status, DoseStatus.skipped);
    expect(env.doses.entries.single.scheduledAt, DateTime(2026, 10, 2, 21));
    expect(find.text('Skipped'), findsOneWidget);
    expect(_inCard('Skipped', find.byIcon(AppIcons.skipCircle)), findsOneWidget);
  });

  testWidgets('a dose not marked within 2 hours shows as Missed (words + icon)', (tester) async {
    setTestToday(DateTime(2026, 10, 2, 10, 30));
    await _pump(tester, docs: sample, plans: [_plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0)])]);
    expect(find.text('Missed'), findsOneWidget);
    expect(_inCard('Missed', find.byIcon(AppIcons.error)), findsOneWidget);
    // It can still be marked.
    expect(find.widgetWithText(FilledButton, 'Taken'), findsOneWidget);
  });

  testWidgets('adherence line for the last 7 days, in plain words', (tester) async {
    final entries = [
      for (var day = 26; day <= 30; day++)
        DoseEntry(id: day, planId: 1, scheduledAt: DateTime(2026, 9, day, 8), status: DoseStatus.taken),
      DoseEntry(id: 40, planId: 1, scheduledAt: DateTime(2026, 10, 1, 8), status: DoseStatus.skipped),
    ];
    await _pump(tester, docs: sample, plans: [_plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0)])], entries: entries);
    expect(find.text('5 of 6 doses taken in the last 7 days'), findsOneWidget);
  });

  testWidgets('next appointment with View; none: "No upcoming appointments" with Add', (tester) async {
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
    expect(find.text('Next appointment'), findsOneWidget);
    expect(find.text('In 3 days, 5 October 2026'), findsOneWidget);
    expect(find.text('10:30 AM'), findsOneWidget);
    expect(find.text('Dr Synthetic'), findsOneWidget);
    expect(find.text('For Amma'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'View'), findsOneWidget);
    expect(find.text('Dr Past'), findsNothing);

    await switchPerson(tester, 'Appa');
    expect(find.text('20 October 2026'), findsOneWidget);
    expect(find.text('Time not set'), findsOneWidget);

    await switchPerson(tester, 'Unassigned');
    expect(find.text('No upcoming appointments'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Add'), findsOneWidget);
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

    testWidgets('opens the full list as a pushed screen with back and Add', (tester) async {
      await _pump(tester, docs: sample, appointments: [_todayAppt(), past]);
      final viewAll = find.widgetWithText(TextButton, 'View all');
      expect(viewAll, findsOneWidget);
      expect(tester.getSize(viewAll).height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('View all appointments'), findsOneWidget);
      await tester.tap(viewAll);
      await tester.pumpAndSettle();
      expect(find.byType(AppointmentsScreen), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.text('New appointment'), findsOneWidget);
      expect(find.text('Dr Past'), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(TodayScreen), findsOneWidget);
    });

    testWidgets('shown with no upcoming appointment, so past ones stay reachable', (tester) async {
      await _pump(tester, docs: sample, appointments: [past]);
      expect(find.text('No upcoming appointments'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'View all'));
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
        createdAt: DateTime(2026, 9, 1),
      ),
      Reminder(
        id: 2,
        kind: ReminderKind.repeatTest,
        title: 'Repeat: Far away test',
        dueAt: DateTime(2026, 11, 30, 9),
        createdAt: DateTime(2026, 9, 1),
      ),
      Reminder(
        id: 3,
        kind: ReminderKind.custom,
        title: 'Something else',
        dueAt: DateTime(2026, 10, 4, 9),
        createdAt: DateTime(2026, 9, 1),
      ),
    ]);
    expect(find.text('Due soon'), findsOneWidget);
    expect(find.text('Repeat: Synthetic blood test'), findsOneWidget);
    expect(find.text('Repeat test · due on 10 Oct 2026'), findsOneWidget);
    expect(find.text('Repeat: Far away test'), findsNothing);
    expect(find.text('Something else'), findsNothing);
  });

  testWidgets('1.6x text on a small phone: no overflow, buttons still at least 56 high', (tester) async {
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
    expect(find.text('Medicines today'), findsOneWidget);
    for (final b in tester.widgetList<FilledButton>(find.widgetWithText(FilledButton, 'Taken'))) {
      expect(tester.getSize(find.byWidget(b)).height, greaterThanOrEqualTo(56));
    }
    await switchPerson(tester, 'Amma');
    expect(find.text('Today — Amma'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Today is the first tab; a notification tap switches back to it', (tester) async {
    final actions = DoseActionHandler(log: FakeDoseLogRepository(), pending: PendingDoseActionStore(MemorySecretStore()));
    addTearDown(actions.dispose);
    await _pump(tester, home: const HomeShell(), docs: sample, actions: actions);
    final bar = find.byType(AppNavigationBar);
    final labels = [for (final d in tester.widget<AppNavigationBar>(bar).destinations) d.label];
    expect(labels, ['Today', 'Records', 'Medicines', 'Health', 'More']);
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
        DoseEntry(id: 2, planId: 1, scheduledAt: DateTime(2026, 9, 30, 8), status: DoseStatus.skipped),
        // 1 Oct: not marked -> missed. 2 Oct 08:00: still due (not listed).
      ],
    );
    expect(find.text('Taken: 1'), findsOneWidget);
    expect(find.text('Skipped: 1'), findsOneWidget);
    expect(find.text('Missed: 1'), findsOneWidget);
    expect(find.text('1 of 3 doses taken in the last 30 days'), findsOneWidget);
    expect(find.text('Taken 8:10 AM'), findsOneWidget);
    expect(find.text('Yesterday, 1 October 2026'), findsOneWidget);
    // Newest first.
    expect(tester.getTopLeft(find.text('Yesterday, 1 October 2026')).dy,
        lessThan(tester.getTopLeft(find.text('3 days ago, 29 September 2026')).dy));
  });
}
