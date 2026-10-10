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

/// Last 7 days of Amma: 9 taken, 1 skipped, 3 missed (27 Sep 20:00,
/// 28 Sep both); today 20:00 still to come.
final _ammaEntries = [
  _e(1, DateTime(2026, 9, 26, 8), DoseStatus.taken),
  _e(2, DateTime(2026, 9, 26, 20), DoseStatus.taken),
  _e(3, DateTime(2026, 9, 27, 8), DoseStatus.taken),
  _e(4, DateTime(2026, 9, 29, 8), DoseStatus.taken),
  _e(5, DateTime(2026, 9, 29, 20), DoseStatus.skipped),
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
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  ));
  await tester.pumpAndSettle();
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
      // Above "Medicines today".
      expect(tester.getTopLeft(find.text('This week')).dy, lessThan(tester.getTopLeft(find.text('Medicines today')).dy));
      expect(find.bySemanticsLabel('Saturday, 26 September 2026: All taken: 2 taken'), findsOneWidget);
      expect(find.bySemanticsLabel('Sunday, 27 September 2026: Some missed: 1 taken, 1 missed'), findsOneWidget);
      expect(find.bySemanticsLabel('Monday, 28 September 2026: All missed: 2 missed'), findsOneWidget);
      expect(find.bySemanticsLabel('Tuesday, 29 September 2026: None missed: 1 taken, 1 skipped'), findsOneWidget);
      expect(find.bySemanticsLabel('Today, Friday, 2 October 2026: In progress: 1 taken, 1 still due'), findsOneWidget);
      // Shape as well as colour.
      expect(find.byIcon(Icons.cancel), findsOneWidget);
      expect(find.byIcon(Icons.more_horiz), findsOneWidget);
      expect(find.text('3 doses missed this week'), findsOneWidget);

      await _tap(tester, find.text('3 doses missed this week'));
      expect(find.byType(MissedDosesScreen), findsOneWidget);
      expect(find.text('Last 7 days: 9 taken, 3 missed, 1 skipped'), findsOneWidget, reason: 'only Amma');
    });

    testWidgets('Everyone: one compact strip per person; no strip without active plans', (tester) async {
      await _pump(tester, const TodayScreen(), plans: [_amma, _appa], entries: _ammaEntries);
      expect(find.text('3 doses missed this week'), findsOneWidget);
      expect(find.text('6 doses missed this week'), findsOneWidget);
      expect(find.bySemanticsLabel('Appa: 6 doses missed this week. Open missed doses'), findsOneWidget);
      await _tap(tester, find.text('6 doses missed this week'));
      expect(find.byType(MissedDosesScreen), findsOneWidget);
      expect(find.text('Last 7 days: 0 taken, 6 missed, 0 skipped'), findsOneWidget);
    });

    testWidgets('no plans: no strip', (tester) async {
      await _pump(tester, const TodayScreen(), entries: _ammaEntries);
      expect(find.text('This week'), findsNothing);
    });

    testWidgets('nothing missed: "No doses missed this week"', (tester) async {
      final fresh = _plan(3, 'Testamine 10 mg', const [DoseTime(8, 0)], createdAt: DateTime(2026, 10, 2, 7));
      await _pump(tester, const TodayScreen(), plans: [fresh]);
      expect(find.text('No doses missed this week'), findsOneWidget);
    });

    testWidgets('1.6x text on a small phone: no overflow', (tester) async {
      await _pump(tester, const TodayScreen(),
          plans: [_amma, _appa], entries: _ammaEntries, textScale: 1.6, size: const Size(360, 3000));
      expect(tester.takeException(), isNull);
      expect(find.text('3 doses missed this week'), findsOneWidget);
    });
  });

  group('Missed doses screen', () {
    testWidgets('chart summary, per medicine, grouped list newest first, 7 / 30 days', (tester) async {
      await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)),
          plans: [_amma, _appa], entries: _ammaEntries);
      expect(find.text('Missed doses'), findsOneWidget);
      expect(find.bySemanticsLabel('Last 7 days: 9 taken, 3 missed, 1 skipped.'), findsOneWidget);
      expect(find.text('Taken'), findsOneWidget, reason: 'legend in words');
      expect(find.text('9 of 13 taken (3 missed, 1 skipped)'), findsOneWidget);
      expect(find.text('Missed'), findsNWidgets(4), reason: 'legend + 3 missed doses');
      expect(find.text('Skipped'), findsNWidgets(2), reason: 'legend + 1 skipped dose');
      final d29 = find.textContaining('29 September 2026');
      final d28 = find.textContaining('28 September 2026');
      final d27 = find.textContaining('27 September 2026');
      expect(tester.getTopLeft(d29).dy, lessThan(tester.getTopLeft(d28).dy));
      expect(tester.getTopLeft(d28).dy, lessThan(tester.getTopLeft(d27).dy));
      expect(find.textContaining('30 September 2026'), findsNothing, reason: 'nothing missed that day');

      await _tap(tester, find.text('30 days'));
      expect(find.text('Taken and missed, last 30 days'), findsOneWidget);
      // 3 to 25 September: 46 doses not marked.
      expect(find.bySemanticsLabel('Last 30 days: 9 taken, 49 missed, 1 skipped.'), findsOneWidget);

      // Person chips.
      await _tap(tester, find.text('Appa'));
      expect(find.bySemanticsLabel('Last 30 days: 0 taken, 29 missed, 0 skipped.'), findsOneWidget);
    });

    testWidgets('empty state when nothing was missed', (tester) async {
      final fresh = _plan(3, 'Testamine 10 mg', const [DoseTime(8, 0)], createdAt: DateTime(2026, 10, 2, 7));
      await _pump(tester, const MissedDosesScreen(), plans: [fresh], entries: [
        DoseEntry(id: 1, planId: 3, scheduledAt: DateTime(2026, 10, 2, 8), status: DoseStatus.taken),
      ]);
      expect(find.text('No missed doses in the last 7 days.'), findsOneWidget);
      expect(find.bySemanticsLabel('Last 7 days: 1 taken, 0 missed, 0 skipped.'), findsOneWidget);
    });

    testWidgets('1.6x text, 30 days: no overflow', (tester) async {
      await _pump(tester, const MissedDosesScreen(),
          plans: [_amma, _appa], entries: _ammaEntries, textScale: 1.6, size: const Size(360, 2400));
      await _tap(tester, find.text('30 days'));
      expect(tester.takeException(), isNull);
    });
  });

  group('Medicines tab', () {
    testWidgets('a 7-day dot row and "3 missed in the last 7 days" under each medicine; opens Missed doses for it',
        (tester) async {
      await _pump(tester, const MedicinesScreen(), plans: [_amma, _appa], entries: _ammaEntries);
      expect(find.text('3 missed in the last 7 days'), findsOneWidget);
      expect(find.text('6 missed in the last 7 days'), findsOneWidget);
      expect(find.bySemanticsLabel('Monday, 28 September 2026: All missed: 2 missed'), findsOneWidget);
      expect(find.text('Dose history'), findsNWidgets(2), reason: 'kept');
      expect(find.widgetWithText(TextButton, 'Missed doses'), findsOneWidget, reason: 'header link');

      await _tap(tester, find.text('3 missed in the last 7 days'));
      expect(find.byType(MissedDosesScreen), findsOneWidget);
      expect(find.textContaining('Only '), findsOneWidget);
      expect(find.text('9 of 13 taken (3 missed, 1 skipped)'), findsOneWidget);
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
      expect(find.text('For Amma'), findsOneWidget);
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
      doses: const DoseCounts(taken: 50, missed: 3, skipped: 1),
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
