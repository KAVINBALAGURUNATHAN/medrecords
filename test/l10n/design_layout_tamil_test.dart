import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/presentation/appointments_screen.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/emergency/domain/emergency_details.dart';
import 'package:medrecords/features/emergency/presentation/emergency_card_screen.dart';
import 'package:medrecords/features/home/presentation/app_navigation_bar.dart';
import 'package:medrecords/features/home/presentation/home_shell.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/presentation/missed_doses_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/settings/presentation/settings_screen.dart';
import 'package:medrecords/features/today/presentation/today_screen.dart';
import 'package:medrecords/features/trends/presentation/trends_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_emergency.dart';
import '../helpers/fake_medicines.dart';
import '../widget/ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

/// The redesigned key screens in Tamil (and English) on a 360dp phone at
/// 1.6x text: no overflow anywhere, and the bottom navigation labels stay on
/// one line inside their own tab. Synthetic data only.
final _people = [
  Person(id: 1, name: 'Amma', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Appa', relation: 'Father', createdAt: DateTime(2026, 1, 1)),
];

MedicationPlan _plan(int id, String name, List<DoseTime> times, int personId) => MedicationPlan(
      id: id,
      medicineName: name,
      dosage: '1 tablet',
      personId: personId,
      startDate: DateTime(2026, 9, 1),
      times: times,
      createdAt: DateTime(2026, 9, 1),
    );

final _plans = [
  _plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0), DoseTime(20, 0)], 1),
  _plan(2, 'Placebin 5 mg', const [DoseTime(13, 0)], 2),
];

final _entries = [
  DoseEntry(id: 1, planId: 1, scheduledAt: DateTime(2026, 9, 30, 8), status: DoseStatus.taken, actedAt: DateTime(2026, 9, 30, 8)),
  DoseEntry(id: 2, planId: 1, scheduledAt: DateTime(2026, 10, 1, 20), status: DoseStatus.skipped, actedAt: DateTime(2026, 10, 1, 20)),
  DoseEntry(id: 3, planId: 1, scheduledAt: DateTime(2026, 10, 2, 8), status: DoseStatus.taken, actedAt: DateTime(2026, 10, 2, 8)),
];

final _docs = [
  doc(1, 'Complete blood count', DateTime(2026, 10, 1), hospital: 'Apollo Hospital', personId: 1),
  doc(2, 'Prescription', DateTime(2026, 9, 28), type: DocumentType.prescription, doctor: 'Dr. Arun', personId: 1),
];

final _appointments = [
  Appointment(
    id: 1,
    date: DateTime(2026, 10, 9),
    time: '10:30',
    doctor: 'Dr. Meena Raghavan',
    hospital: 'Apollo Hospital',
    personId: 1,
    createdAt: DateTime(2026, 9, 1),
    updatedAt: DateTime(2026, 9, 1),
  ),
];

const _card = EmergencyDetails(
  bloodGroup: BloodGroup.oPos,
  allergies: 'Penicillin',
  contact1: EmergencyContact(name: 'Ravi', phone: '+91 98765 43210', relation: 'Son'),
);

Future<void> _pump(WidgetTester tester, Widget home, {required bool tamil}) async {
  setCurrentLocale(tamil ? AppLanguages.tamil : AppLanguages.english);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeRepository(List.of(_docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    medicines: FakeMedicinesRepository(plans: List.of(_plans)),
    appointments: FakeAppointmentRepository(List.of(_appointments)),
    doseLog: FakeDoseLogRepository(List.of(_entries)),
    emergency: FakeEmergencyRepository({1: _card}),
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
      home: home,
    ),
  ));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  setUpAll(initAppDateFormatting);

  for (final tamil in [true, false]) {
    final lang = tamil ? 'Tamil' : 'English';
    group('$lang at 360dp, 1.6x text', () {
      testWidgets('every tab, and navigation labels on one line inside their tab', (tester) async {
        await _pump(tester, const HomeShell(), tamil: tamil);
        expect(tester.takeException(), isNull);
        final bar = find.byType(AppNavigationBar);
        final tabs = find.descendant(of: bar, matching: find.byType(InkResponse));
        expect(tabs, findsNWidgets(5));
        for (var i = 0; i < 5; i++) {
          await tester.tap(tabs.at(i));
          for (var f = 0; f < 4; f++) {
            await tester.pump(const Duration(milliseconds: 300));
          }
          expect(tester.takeException(), isNull, reason: 'tab $i');
          // Selected tab: a filled icon (shape, not only colour).
          final icons = tester.widgetList<Icon>(find.descendant(of: bar, matching: find.byType(Icon))).toList();
          expect([for (final ic in icons) ic.fill], [for (var j = 0; j < 5; j++) j == i ? 1.0 : 0.0]);
        }
        final barRect = tester.getRect(bar);
        for (final label in tester.widget<AppNavigationBar>(bar).destinations.map((d) => d.label)) {
          final text = find.descendant(of: bar, matching: find.text(label));
          final paragraph = tester.renderObject<RenderParagraph>(text);
          // Laid out as exactly one line (a long word shrinks, never breaks).
          expect(paragraph.size.height, closeTo(paragraph.getMinIntrinsicHeight(double.infinity), 0.5), reason: label);
          final r = tester.getRect(text);
          expect(r.width, lessThanOrEqualTo(barRect.width / 5 + 0.5), reason: label);
        }
      });

      testWidgets('tabs Today, Records, Reminders, Health, More; Health opens trends; More lists Appointments',
          (tester) async {
        await _pump(tester, const HomeShell(), tamil: tamil);
        final l = tamil ? lookupAppLocalizations(AppLanguages.tamil) : englishL10n;
        final bar = find.byType(AppNavigationBar);
        expect([for (final d in tester.widget<AppNavigationBar>(bar).destinations) d.label],
            [l.navToday, l.navRecords, l.navReminders, l.navHealth, l.navMore]);
        if (tamil) {
          expect([for (final d in tester.widget<AppNavigationBar>(bar).destinations) d.label],
              ['இன்று', 'பதிவுகள்', 'நினைவூட்டல்', 'உடல்நலம்', 'மேலும்']);
        }
        Future<void> settle() async {
          for (var f = 0; f < 4; f++) {
            await tester.pump(const Duration(milliseconds: 300));
          }
        }

        await tester.tap(find.descendant(of: bar, matching: find.text(l.navHealth)));
        await settle();
        expect(find.byType(TrendsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.descendant(of: bar, matching: find.text(l.navMore)));
        await settle();
        expect(find.text(l.moreAppointments), findsOneWidget);
        // The Health screen is a tab, not a More item: its name shows only in the bar.
        expect(find.text(l.moreTrends), findsOneWidget);
        expect(find.descendant(of: bar, matching: find.text(l.moreTrends)), findsOneWidget);
        await tester.tap(find.text(l.moreAppointments));
        await settle();
        expect(find.byType(AppointmentsScreen), findsOneWidget);
        expect(find.byType(BackButton), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Today "View all" opens every appointment; a 48dp target', (tester) async {
        await _pump(tester, const TodayScreen(), tamil: tamil);
        final l = tamil ? lookupAppLocalizations(AppLanguages.tamil) : englishL10n;
        final viewAll = find.byKey(const ValueKey('todayAppointmentsViewAll'));
        final list = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
        await tester.scrollUntilVisible(viewAll, 200, scrollable: list.first);
        await tester.ensureVisible(viewAll);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.descendant(of: viewAll, matching: find.text(l.todayViewAll)), findsOneWidget);
        final size = tester.getSize(viewAll);
        expect(size.height, greaterThanOrEqualTo(48));
        expect(size.width, greaterThanOrEqualTo(48));
        await tester.tap(viewAll);
        for (var f = 0; f < 4; f++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        expect(find.byType(AppointmentsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Missed doses, Settings and the emergency card', (tester) async {
        await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)), tamil: tamil);
        expect(tester.takeException(), isNull);
        await _pump(tester, const SettingsScreen(), tamil: tamil);
        expect(tester.takeException(), isNull);
        await _pump(
          tester,
          EmergencyCardScreen(dialer: FakeDialer(), sharer: FakeTextSharer(), clock: () => DateTime(2026, 10, 5)),
          tamil: tamil,
        );
        expect(tester.takeException(), isNull);
      });
    });
  }
}
