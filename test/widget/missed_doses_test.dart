import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/medicines/application/reminder_settings.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/medicines/presentation/dose_history_screen.dart';
import 'package:medrecords/features/medicines/presentation/missed_doses_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/settings/presentation/settings_screen.dart';
import 'package:medrecords/features/summary/domain/doctor_summary.dart';
import 'package:medrecords/features/summary/domain/summary_text.dart';
import 'package:medrecords/features/today/presentation/today_screen.dart';
import 'package:medrecords/features/trends/presentation/trends_screen.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/memory_secret_store.dart';
import '../helpers/test_clock.dart';
import '../helpers/person_switcher.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, sample;

/// Synthetic data only. "Today" is Friday 2 October 2026, 09:00.
final _people = [
  Person(id: 1, name: 'Amma', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Appa', relation: 'Father', createdAt: DateTime(2026, 1, 1)),
];

MedicationPlan _plan(int id, String name, List<DoseTime> times, {int? personId, DateTime? createdAt}) =>
    MedicationPlan(
      id: id,
      medicineName: name,
      dosage: '1 tablet',
      personId: personId,
      startDate: DateTime(2026, 9, 1),
      times: times,
      createdAt: createdAt ?? DateTime(2026, 9, 1),
    );

/// Amma: 08:00 and 20:00. Appa: 08:00, nothing marked.
final _amma = _plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0), DoseTime(20, 0)], personId: 1);
final _appa = _plan(2, 'Placebin 5 mg', const [DoseTime(8, 0)], personId: 2);

DoseEntry _e(int id, DateTime at, DoseStatus s) => DoseEntry(id: id, planId: 1, scheduledAt: at, status: s, actedAt: at);

/// Last 7 days of Amma: 9 taken, 4 missed (27 Sep 20:00, 28 Sep both, and
/// 29 Sep 20:00, saved as 'skipped' by an older version, which reads as
/// missed); today 20:00 still to come.
final _ammaEntries = [
  _e(1, DateTime(2026, 9, 26, 8), DoseStatus.taken),
  _e(2, DateTime(2026, 9, 26, 20), DoseStatus.taken),
  _e(3, DateTime(2026, 9, 27, 8), DoseStatus.taken),
  _e(4, DateTime(2026, 9, 29, 8), DoseStatus.taken),
  _e(5, DateTime(2026, 9, 29, 20), DoseStatus.fromDb('skipped')),
  _e(6, DateTime(2026, 9, 30, 8), DoseStatus.taken),
  _e(7, DateTime(2026, 9, 30, 20), DoseStatus.taken),
  _e(8, DateTime(2026, 10, 1, 8), DoseStatus.taken),
  _e(9, DateTime(2026, 10, 1, 20), DoseStatus.taken),
  _e(10, DateTime(2026, 10, 2, 8), DoseStatus.taken),
];

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  List<MedicationPlan> plans = const [],
  List<DoseEntry> entries = const [],
  double textScale = 1,
  Size size = const Size(1080, 6000),
  ReminderSettings? settings,
  bool disableAnimations = false,
  bool settle = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = size.width > 500 ? 2 : 1;
  addTearDown(tester.view.reset);
  final repo = FakeRepository(List.of(sample));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    medicines: FakeMedicinesRepository(plans: List.of(plans)),
    appointments: FakeAppointmentRepository([]),
    doseLog: FakeDoseLogRepository(List.of(entries)),
    reminderScheduler: FakeReminderScheduler(),
    reminderSettings: settings,
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: disableAnimations),
        child: child!,
      ),
      home: home,
    ),
  ));
  if (settle) await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

void main() {
  group('Today: "This week" strip', () {
    testWidgets('one person: 7 days with a status in words, the missed sentence, tap opens Missed doses',
        (tester) async {
      await _pump(tester, const TodayScreen(initialPerson: PersonFilter.person(1)), plans: [_amma, _appa], entries: _ammaEntries);
      expect(find.text('This week'), findsOneWidget);
      // Below today's medicine reminders: what needs attention today comes first.
      expect(tester.getTopLeft(find.text('This week')).dy,
          greaterThan(tester.getTopLeft(find.text('Today’s Medicine Reminders')).dy));
      expect(find.bySemanticsLabel('Saturday, 26 September 2026: All taken: 2 taken'), findsOneWidget);
      expect(find.bySemanticsLabel('Sunday, 27 September 2026: Some missed: 1 taken, 1 missed'), findsOneWidget);
      expect(find.bySemanticsLabel('Monday, 28 September 2026: All missed: 2 missed'), findsOneWidget);
      expect(find.bySemanticsLabel('Tuesday, 29 September 2026: Some missed: 1 taken, 1 missed'), findsOneWidget);
      expect(find.bySemanticsLabel('Today, Friday, 2 October 2026: In progress: 1 taken, 1 still due'), findsOneWidget);
      // Shape as well as colour.
      expect(find.byIcon(AppIcons.cancel), findsOneWidget);
      expect(find.byIcon(AppIcons.moreHoriz), findsOneWidget);
      expect(find.text('4 doses missed this week'), findsOneWidget);

      await _tap(tester, find.text('4 doses missed this week'));
      expect(find.byType(MissedDosesScreen), findsOneWidget);
      expect(find.bySemanticsLabel('Last 7 days: 9 taken, 4 missed.'), findsOneWidget, reason: 'only Amma');
    });

    testWidgets('one strip for the person shown (no Everyone grouping)', (tester) async {
      await _pump(tester, const TodayScreen(), plans: [_amma, _appa], entries: _ammaEntries);
      expect(find.text('4 doses missed this week'), findsOneWidget, reason: 'opens on Amma, the first member');
      expect(find.text('6 doses missed this week'), findsNothing);
      await switchPerson(tester, 'Appa');
      expect(find.text('6 doses missed this week'), findsOneWidget);
      expect(find.text('4 doses missed this week'), findsNothing);
      await _tap(tester, find.text('6 doses missed this week'));
      expect(find.byType(MissedDosesScreen), findsOneWidget);
      expect(find.bySemanticsLabel('Last 7 days: 0 taken, 6 missed.'), findsOneWidget);
    });

    testWidgets('no plans: no strip', (tester) async {
      await _pump(tester, const TodayScreen(), entries: _ammaEntries);
      expect(find.text('This week'), findsNothing);
    });

    testWidgets('nothing missed: "No doses missed this week"', (tester) async {
      final fresh = _plan(3, 'Testamine 10 mg', const [DoseTime(8, 0)], personId: 1, createdAt: DateTime(2026, 10, 2, 7));
      await _pump(tester, const TodayScreen(), plans: [fresh]);
      expect(find.text('No doses missed this week'), findsOneWidget);
    });

    testWidgets('1.6x text on a small phone: no overflow', (tester) async {
      await _pump(tester, const TodayScreen(),
          plans: [_amma, _appa], entries: _ammaEntries, textScale: 1.6, size: const Size(360, 3000));
      expect(tester.takeException(), isNull);
      expect(find.text('4 doses missed this week'), findsOneWidget);
    });
  });

  group('Dose history screen', () {
    Finder inCard(String key, String text) => find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(text));
    String percent(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('adherencePercent'))).data!;

    testWidgets('one range for every section: totals, adherence, missed by day, by medicine; 7 / 30 days', (tester) async {
      await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)),
          plans: [_amma, _appa], entries: _ammaEntries);
      expect(find.text('Dose history'), findsOneWidget, reason: 'title');
      expect(find.text('Taken and missed, last 7 days'), findsOneWidget);
      // Old 'skipped' (29 Sep 20:00) counts as missed; today's 20:00 isn't due yet.
      expect(find.bySemanticsLabel('Last 7 days: 9 taken, 4 missed.'), findsOneWidget);
      expect(percent(tester), '69%');
      expect(inCard('missedCountPill', '4 doses'), findsOneWidget);
      // Grouped by date, newest first; "2 missed" on a day with more than one.
      final d29 = find.byKey(const ValueKey('missedDay-2026-9-29'));
      final d28 = find.byKey(const ValueKey('missedDay-2026-9-28'));
      final d27 = find.byKey(const ValueKey('missedDay-2026-9-27'));
      expect(tester.widget<Text>(d28).data, 'Monday, 28 September');
      expect(tester.getTopLeft(d29).dy, lessThan(tester.getTopLeft(d28).dy));
      expect(tester.getTopLeft(d28).dy, lessThan(tester.getTopLeft(d27).dy));
      expect(find.text('2 missed'), findsOneWidget);
      expect(find.byKey(const ValueKey('missedDay-2026-9-30')), findsNothing, reason: 'nothing missed that day');
      expect(find.byType(MissedStatusChip), findsNWidgets(4));
      // By medicine: Amma's only (Appa's medicine is someone else's).
      expect(inCard('doseByMedicine-1', '9 Taken · 4 Missed'), findsOneWidget);
      expect(find.byKey(const ValueKey('doseByMedicine-2')), findsNothing);
      expect(find.text('Skipped'), findsNothing);
      expect(find.byWidgetPredicate((w) => w.runtimeType.toString().contains('Chart')), findsNothing, reason: 'no chart');

      await _tap(tester, find.text('30 days'));
      expect(find.text('Taken and missed, last 30 days'), findsOneWidget);
      expect(find.bySemanticsLabel('Last 30 days: 9 taken, 50 missed.'), findsOneWidget);
      expect(inCard('missedCountPill', '50 doses'), findsOneWidget);
      expect(percent(tester), '15%', reason: '9 of 59');
      // The by-medicine section is below the longer 30-day list.
      await tester.scrollUntilVisible(find.byKey(const ValueKey('doseByMedicine-1')), 400,
          scrollable: find.descendant(of: find.byKey(const ValueKey('doseHistoryList')), matching: find.byType(Scrollable)));
      expect(find.text('Last 30 days'), findsOneWidget, reason: 'by-medicine range');
      expect(inCard('doseByMedicine-1', '9 Taken · 50 Missed'), findsOneWidget);
    });

    testWidgets('switching person never mixes records', (tester) async {
      await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)),
          plans: [_amma, _appa], entries: _ammaEntries);
      await switchPerson(tester, 'Appa');
      // Appa: 26 Sep to 1 Oct missed; today's 08:00 is still within 2 hours.
      expect(find.bySemanticsLabel('Last 7 days: 0 taken, 6 missed.'), findsOneWidget);
      expect(percent(tester), '0%');
      expect(find.textContaining('Synthetol'), findsNothing);
      expect(find.byKey(const ValueKey('doseByMedicine-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('doseByMedicine-1')), findsNothing);
    });

    testWidgets('several medicines and several reminders a day', (tester) async {
      final second = _plan(4, 'Calcitab 250 mg', const [DoseTime(13, 0)], personId: 1, createdAt: DateTime(2026, 9, 30));
      await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)),
          plans: [_amma, second], entries: _ammaEntries);
      // 30 Sep and 1 Oct: Calcitab not marked; Amma's own two doses those days were taken.
      expect(find.byKey(const ValueKey('missedDay-2026-10-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('missedDay-2026-9-30')), findsOneWidget);
      expect(find.bySemanticsLabel('Last 7 days: 9 taken, 6 missed.'), findsOneWidget);
      expect(find.byKey(const ValueKey('doseByMedicine-1')), findsOneWidget);
      expect(inCard('doseByMedicine-4', '0 Taken · 2 Missed'), findsOneWidget);
    });

    testWidgets('nothing missed: friendly empty state and 100%', (tester) async {
      final fresh = _plan(3, 'Testamine 10 mg', const [DoseTime(8, 0)], personId: 1, createdAt: DateTime(2026, 10, 2, 7));
      await _pump(tester, const MissedDosesScreen(), plans: [fresh], entries: [
        DoseEntry(id: 1, planId: 3, scheduledAt: DateTime(2026, 10, 2, 8), status: DoseStatus.taken),
      ]);
      expect(find.byKey(const ValueKey('noMissedDoses')), findsOneWidget);
      expect(find.text('No missed doses in the last 7 days.'), findsOneWidget);
      expect(find.byKey(const ValueKey('missedCountPill')), findsNothing);
      expect(percent(tester), '100%');
    });

    testWidgets('nothing due yet: "–", no crash; a dose within its 2 hours is not missed', (tester) async {
      // Created today; its 08:00 dose is still within the 2-hour window at 09:00.
      final fresh = _plan(3, 'Testamine 10 mg', const [DoseTime(8, 0)], createdAt: DateTime(2026, 10, 2, 7));
      await _pump(tester, const MissedDosesScreen(), plans: [fresh]);
      expect(tester.takeException(), isNull);
      expect(percent(tester), '–');
      expect(find.bySemanticsLabel('Last 7 days: 0 taken, 0 missed.'), findsOneWidget);
      expect(find.byKey(const ValueKey('noMissedDoses')), findsOneWidget);
      expect(find.byType(MissedStatusChip), findsNothing);
    });

    testWidgets('the missed rule: a caption under adherence and the info tooltip; no large note', (tester) async {
      await _pump(tester, const MissedDosesScreen(), plans: [_amma], entries: _ammaEntries);
      final rule = find.text('A dose is marked missed if it isn’t confirmed within 2 hours of its scheduled time.'.replaceAll('’', "'"));
      expect(rule, findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('adherenceInfo')));
      expect(rule, findsNWidgets(2), reason: 'caption + tooltip');
      expect(find.textContaining('Skip'), findsNothing);
    });

    testWidgets('status chips are labels, not buttons', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)), plans: [_amma], entries: _ammaEntries);
      final chip = find.byType(MissedStatusChip).first;
      expect(find.ancestor(of: chip, matching: find.byType(InkWell)), findsNothing);
      expect(find.descendant(of: chip, matching: find.byType(InkWell)), findsNothing);
      expect(tester.getSemantics(chip), isSemantics(isButton: false, hasTapAction: false));
      semantics.dispose();
    });

    testWidgets('a medicine row opens its own dose history', (tester) async {
      await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)), plans: [_amma], entries: _ammaEntries);
      await _tap(tester, find.byKey(const ValueKey('doseByMedicine-1')));
      expect(tester.widget<DoseHistoryScreen>(find.byType(DoseHistoryScreen)).plan.id, 1);
    });

    testWidgets('a day with many missed doses shows 4 and "Show N more"; Yesterday in the header', (tester) async {
      final many = _plan(
        5,
        'Multidose 1 mg',
        [for (var h = 10; h < 18; h++) DoseTime(h, 0)],
        personId: 2,
        createdAt: DateTime(2026, 10, 1),
      );
      await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(2)), plans: [many]);
      expect(find.text('Yesterday · Thursday, 1 October'), findsOneWidget);
      final rows = find.byType(MissedStatusChip);
      expect(rows, findsNWidgets(4));
      expect(find.text('Show 4 more'), findsOneWidget);
      await _tap(tester, find.text('Show 4 more'));
      expect(rows, findsNWidgets(8));
      await _tap(tester, find.text('Show fewer'));
      expect(rows, findsNWidgets(4));
    });

    for (final scale in const [1.0, 1.6]) {
      testWidgets('360dp at ${scale}x text, 7 and 30 days: no overflow', (tester) async {
        await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)),
            plans: [_amma, _appa], entries: _ammaEntries, textScale: scale, size: const Size(360, 3000));
        expect(tester.takeException(), isNull);
        await _tap(tester, find.text('30 days'));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Medicines tab', () {
    testWidgets('dose tracking card: "4 missed in the last 7 days" for the person; opens Missed doses',
        (tester) async {
      await _pump(tester, const MedicinesScreen(), plans: [_amma, _appa], entries: _ammaEntries);
      expect(find.text('4 missed in the last 7 days'), findsOneWidget);
      expect(find.text('6 missed in the last 7 days'), findsNothing, reason: "Appa's medicine; Amma is shown");
      expect(find.text('Dose history'), findsNWidgets(1), reason: 'its own row');
      expect(find.byKey(const ValueKey('doseTrackingCard')), findsOneWidget);

      await _tap(tester, find.text('4 missed in the last 7 days'));
      expect(find.byType(MissedDosesScreen), findsOneWidget);
      expect(find.textContaining('Only '), findsOneWidget);
      expect(find.text('9 Taken · 4 Missed'), findsOneWidget);
      expect(find.textContaining('Placebin'), findsNothing);
    });

    testWidgets('"Dose history" in the Current medicines header opens the same screen for the person',
        (tester) async {
      await _pump(tester, const MedicinesScreen(), plans: [_amma, _appa], entries: _ammaEntries);
      await _tap(tester, find.byKey(const ValueKey('doseHistoryAction')));
      expect(find.byType(MissedDosesScreen), findsOneWidget);
      expect(find.textContaining('Only '), findsNothing, reason: 'every medicine of the person');
      expect(find.bySemanticsLabel('Last 7 days: 9 taken, 4 missed.'), findsOneWidget);
    });

    testWidgets('1.6x text on a small phone: no overflow', (tester) async {
      await _pump(tester, const MedicinesScreen(),
          plans: [_amma], entries: _ammaEntries, textScale: 1.6, size: const Size(360, 2400));
      expect(tester.takeException(), isNull);
    });
  });

  group('Trends: Medicines taken', () {
    testWidgets('each medicine with weekly counts in plain numbers', (tester) async {
      await _pump(tester, const TrendsScreen(), plans: [_amma], entries: _ammaEntries);
      await _tap(tester, find.text('Medicines taken'));
      expect(find.textContaining('Synthetol'), findsWidgets);
      expect(find.text('Week of 28 Sep: 6 of 9'), findsOneWidget);
      expect(find.text('Week of 21 Sep: 3 of 14'), findsOneWidget);
      expect(find.text('For Amma'), findsNothing, reason: 'one person is shown: no "For" label');
      expect(tester.getTopLeft(find.text('Week of 28 Sep: 6 of 9')).dy,
          lessThan(tester.getTopLeft(find.text('Week of 21 Sep: 3 of 14')).dy), reason: 'newest first');
    });

    testWidgets('1.6x text: no overflow', (tester) async {
      await _pump(tester, const TrendsScreen(),
          plans: [_amma], entries: _ammaEntries, textScale: 1.6, size: const Size(360, 2400));
      await _tap(tester, find.text('Medicines taken'));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Settings: the missed-doses notification is off by default and can be turned on', (tester) async {
    final store = MemorySecretStore();
    final settings = ReminderSettings(store);
    await settings.load();
    await _pump(tester, const SettingsScreen(), settings: settings);
    final tile = find.widgetWithText(SwitchListTile, 'Missed doses today, at 9 PM');
    await tester.ensureVisible(tile);
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(settings.missedNudge, isTrue);
    expect(await store.read('reminders.missed_nudge'), 'true');
  });

  test('doctor summary: per-medicine missed counts only when there were missed doses', () {
    final s = DoctorSummary.build(
      documents: sample,
      subject: PersonFilter.all,
      now: testToday,
      doses: const DoseCounts(taken: 50, missed: 4),
      missedDoses: const [
        SummaryMissedDoses(name: 'Synthetol 500 mg', missed: 3, total: 30),
        SummaryMissedDoses(name: 'Placebin 5 mg', missed: 0, total: 24),
      ],
    );
    expect(s.missedDoses.map((m) => summaryMissedLine(m.name, m.missed, m.total)),
        ['Synthetol 500 mg: 3 of 30 doses missed']);
    final none = DoctorSummary.build(documents: sample, subject: PersonFilter.all, now: testToday);
    expect(none.missedDoses, isEmpty);
  });
}
