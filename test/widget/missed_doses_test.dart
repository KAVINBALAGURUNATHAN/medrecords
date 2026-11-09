import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/medicines/application/reminder_settings.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/presentation/dose_trend_widgets.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/medicines/presentation/dose_history_screen.dart';
import 'package:medrecords/features/medicines/presentation/missed_doses_screen.dart';
import 'package:medrecords/features/medicines/presentation/person_dose_history_screen.dart';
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

  group('Missed doses screen', () {
    testWidgets('summary, per medicine, grouped list newest first, 7 / 30 days', (tester) async {
      await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)),
          plans: [_amma, _appa], entries: _ammaEntries);
      expect(find.text('Missed doses'), findsOneWidget);
      expect(find.bySemanticsLabel('Last 7 days: 9 taken, 4 missed.'), findsOneWidget);
      // Stat tiles and list chips in words (no chart, no legend).
      expect(find.text('Taken'), findsOneWidget, reason: 'tile');
      expect(find.text(planCountsDotText(const DoseCounts(taken: 9, missed: 4))), findsOneWidget);
      expect(find.text('Missed'), findsNWidgets(5), reason: 'tile + 4 missed doses');
      expect(find.byWidgetPredicate((w) => w.runtimeType.toString().contains('Chart')), findsNothing, reason: 'no chart');
      expect(find.text('Skipped'), findsNothing, reason: 'only Taken and Missed');
      // Day groups, newest first; short visible date, full date for screen readers.
      final d29 = find.text('Tue, 29 Sep');
      final d28 = find.text('Mon, 28 Sep');
      final d27 = find.text('Sun, 27 Sep');
      expect(tester.getTopLeft(d29).dy, lessThan(tester.getTopLeft(d28).dy));
      expect(tester.getTopLeft(d28).dy, lessThan(tester.getTopLeft(d27).dy));
      expect(find.bySemanticsLabel('Monday, 28 September 2026'), findsOneWidget);
      expect(find.text('Wed, 30 Sep'), findsNothing, reason: 'nothing missed that day');
      expect(find.text(keepTogether('2 missed')), findsOneWidget, reason: '28 Sep header count');

      await _tap(tester, find.text('30 days'));
      expect(find.text('Taken and missed, last 30 days'), findsOneWidget);
      // 3 to 25 September: 46 doses not marked.
      expect(find.bySemanticsLabel('Last 30 days: 9 taken, 50 missed.'), findsOneWidget);

      // Person chips.
      await switchPerson(tester, 'Appa');
      expect(find.bySemanticsLabel('Last 30 days: 0 taken, 29 missed.'), findsOneWidget);
    });

    testWidgets('empty state when nothing was missed', (tester) async {
      final fresh = _plan(3, 'Testamine 10 mg', const [DoseTime(8, 0)], personId: 1, createdAt: DateTime(2026, 10, 2, 7));
      await _pump(tester, const MissedDosesScreen(), plans: [fresh], entries: [
        DoseEntry(id: 1, planId: 3, scheduledAt: DateTime(2026, 10, 2, 8), status: DoseStatus.taken),
      ]);
      expect(find.text('No missed doses in the last 7 days.'), findsOneWidget);
      expect(find.bySemanticsLabel('Last 7 days: 1 taken, 0 missed.'), findsOneWidget);
    });

    testWidgets('1.6x text, 30 days: no overflow', (tester) async {
      await _pump(tester, const MissedDosesScreen(),
          plans: [_amma, _appa], entries: _ammaEntries, textScale: 1.6, size: const Size(360, 2400));
      await _tap(tester, find.text('30 days'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('stat tiles: taken / missed numbers (no skipped) and the taken percentage', (tester) async {
      await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)),
          plans: [_amma, _appa], entries: _ammaEntries);
      expect(find.bySemanticsLabel('Taken: 9'), findsOneWidget);
      expect(find.bySemanticsLabel('Missed: 4'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Skipped')), findsNothing);
      // 9 of 13 counted doses; today's 20:00 (still due) is not counted.
      expect(find.text('69% of doses taken'), findsOneWidget);
      // The numbers are the dominant text of each tile.
      final number = tester.widget<Text>(find.descendant(of: find.byType(DoseStatTiles), matching: find.text('9')));
      expect(number.style!.fontSize, greaterThanOrEqualTo(28));

      await switchPerson(tester, 'Appa');
      expect(find.bySemanticsLabel('Taken: 0'), findsOneWidget);
      expect(find.bySemanticsLabel('Missed: 6'), findsOneWidget);
      expect(find.text('0% of doses taken'), findsOneWidget);
    });

    testWidgets('what Missed means, under the tiles, using the grace window (no Skipped)', (tester) async {
      await _pump(tester, const MissedDosesScreen(), plans: [_amma], entries: _ammaEntries);
      expect(find.textContaining('Skip'), findsNothing);
      expect(find.text('Missed: not marked within ${DoseSchedule.graceWindow.inHours} hours of the time.'), findsOneWidget);
      expect(find.text('Missed: not marked within 2 hours of the time.'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Missed: not marked within 2 hours of the time.')).dy,
        greaterThan(tester.getBottomLeft(find.byType(DoseStatTiles)).dy),
      );
    });

    testWidgets('a day with many doses shows 4 and "Show N more"; groups say Today / Yesterday', (tester) async {
      final many = _plan(
        5,
        'Multidose 1 mg',
        [for (var h = 10; h < 18; h++) DoseTime(h, 0)],
        personId: 2,
        createdAt: DateTime(2026, 10, 1),
      );
      await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(2)), plans: [many]);
      expect(find.text('Yesterday · Thu, 1 Oct'), findsOneWidget);
      expect(find.bySemanticsLabel('Yesterday, Thursday, 1 October 2026'), findsOneWidget);
      final rows = find.textContaining('Multidose');
      expect(rows, findsNWidgets(1 + 4), reason: 'by medicine + 4 rows');
      expect(find.text('Show 4 more'), findsOneWidget);

      await _tap(tester, find.text('Show 4 more'));
      expect(rows, findsNWidgets(1 + 8));
      expect(find.text('Show fewer'), findsOneWidget);
      await _tap(tester, find.text('Show fewer'));
      expect(rows, findsNWidgets(1 + 4));
    });

    testWidgets('empty states: nothing counted yet', (tester) async {
      final fresh = _plan(3, 'Testamine 10 mg', const [DoseTime(20, 0)], createdAt: DateTime(2026, 10, 2, 7));
      await _pump(tester, const MissedDosesScreen(), plans: [fresh]);
      expect(find.text('No doses to count in the last 7 days yet.'), findsOneWidget);
      expect(find.text('No missed doses in the last 7 days.'), findsOneWidget);
      expect(find.byType(DoseStatTiles), findsNothing);
    });
  });

  group('Dose history (person)', () {
    Finder inTile(String key, String text) => find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(text));
    Finder dayCard(String text) => find.descendant(of: find.byKey(const ValueKey('dhDayCard')), matching: find.text(text));
    final noChart = find.byWidgetPredicate((w) => w.runtimeType.toString().contains('Chart'));

    testWidgets('Taken / Missed totals for 7 days (an old Skipped dose counts as Missed); no chart', (tester) async {
      await _pump(tester, const PersonDoseHistoryScreen(initialPerson: PersonFilter.person(1)),
          plans: [_amma, _appa], entries: _ammaEntries);
      expect(find.text('Dose history'), findsOneWidget);
      expect(find.text('Your medication activity · Last 7 days'), findsOneWidget);
      expect(inTile('dhTakenTile', '9'), findsOneWidget);
      expect(inTile('dhMissedTile', '4'), findsOneWidget);
      expect(find.text('Skipped'), findsNothing);
      expect(noChart, findsNothing);
      expect(find.text('Taken (dose completed)'), findsOneWidget);
      expect(find.text('Missed (dose not taken)'), findsOneWidget);
    });

    testWidgets('7-day strip: counts per day, today selected; tapping a day lists its doses', (tester) async {
      await _pump(tester, const PersonDoseHistoryScreen(initialPerson: PersonFilter.person(1)),
          plans: [_amma], entries: _ammaEntries);
      for (var i = 0; i < 7; i++) {
        expect(find.byKey(ValueKey('dhDay-$i')), findsOneWidget);
      }
      // Monday 28 September: both missed.
      Finder cell(int i, String t) => find.descendant(of: find.byKey(ValueKey('dhDay-$i')), matching: find.text(t));
      expect(cell(2, '0✓'), findsOneWidget);
      expect(cell(2, '2!'), findsOneWidget);
      // Today (selected): 1 taken, 20:00 still to come, never Missed.
      expect(dayCard('Friday, 2 October'), findsOneWidget);
      expect(dayCard('2 scheduled doses'), findsOneWidget);
      expect(dayCard('1 Taken · 0 Missed'), findsOneWidget);
      expect(dayCard('✓ Taken'), findsOneWidget);
      expect(dayCard('Due at 8:00 PM'), findsOneWidget);
      expect(dayCard('✕ Missed'), findsNothing);

      await _tap(tester, find.byKey(const ValueKey('dhDay-2')));
      expect(dayCard('Monday, 28 September'), findsOneWidget);
      expect(dayCard('0 Taken · 2 Missed'), findsOneWidget);
      expect(dayCard('✕ Missed'), findsNWidgets(2));
    });

    testWidgets('a dose within its 2-hour grace window is Pending, not Missed', (tester) async {
      await _pump(tester, const PersonDoseHistoryScreen(initialPerson: PersonFilter.person(2)), plans: [_appa]);
      // 08:00 today, unmarked, at 09:00.
      expect(dayCard('Pending'), findsOneWidget);
      expect(dayCard('✕ Missed'), findsNothing);
      expect(find.byKey(const ValueKey('dhDayPill')), findsNothing, reason: 'nothing counted yet');
    });

    testWidgets('status chips are labels, not buttons', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, const PersonDoseHistoryScreen(initialPerson: PersonFilter.person(1)),
          plans: [_amma], entries: _ammaEntries);
      await _tap(tester, find.byKey(const ValueKey('dhDay-2')));
      final chipText = dayCard('✕ Missed').first;
      expect(tester.getSemantics(chipText), isSemantics(isButton: false));
      expect(find.ancestor(of: chipText, matching: find.byType(InkWell)), findsNothing);
      expect(find.ancestor(of: chipText, matching: find.byType(GestureDetector)), findsNothing);
      semantics.dispose();
    });

    testWidgets('by medicine: taken out of counted doses with a bar; tap opens that medicine', (tester) async {
      await _pump(tester, const PersonDoseHistoryScreen(initialPerson: PersonFilter.person(1)),
          plans: [_amma], entries: _ammaEntries);
      expect(find.text('9 of 13 doses taken (69%)'), findsOneWidget);
      expect(
        tester.widget<LinearProgressIndicator>(find.byKey(const ValueKey('dhBar-1'))).value,
        closeTo(9 / 13, 0.001),
      );
      await _tap(tester, find.byKey(const ValueKey('dhMedicine-1')));
      expect(tester.widget<DoseHistoryScreen>(find.byType(DoseHistoryScreen)).plan.id, 1);
    });

    testWidgets('"View by medicine" scrolls to the medicines', (tester) async {
      await _pump(tester, const PersonDoseHistoryScreen(initialPerson: PersonFilter.person(1)),
          plans: [_amma], entries: _ammaEntries, size: const Size(360, 640));
      final row = find.byKey(const ValueKey('dhMedicine-1'));
      final before = tester.getTopLeft(row).dy;
      expect(before, greaterThan(640), reason: 'below the screen at first');
      await tester.tap(find.byKey(const ValueKey('dhViewByMedicine')));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(row).dy, lessThan(640));
    });

    for (final scale in const [1.0, 1.6]) {
      testWidgets('360dp at ${scale}x text: no overflow', (tester) async {
        await _pump(tester, const PersonDoseHistoryScreen(initialPerson: PersonFilter.person(1)),
            plans: [_amma, _appa], entries: _ammaEntries, size: const Size(360, 800), textScale: scale);
        expect(tester.takeException(), isNull);
        await tester.drag(find.byKey(const ValueKey('personDoseHistoryList')), const Offset(0, -3000));
        await tester.pumpAndSettle();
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
      expect(find.text(planCountsDotText(const DoseCounts(taken: 9, missed: 4))), findsOneWidget);
      expect(find.textContaining('Placebin'), findsNothing);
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
