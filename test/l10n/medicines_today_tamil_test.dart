import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/medicines/application/dose_actions.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/dose_trends.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/notification_plan.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/medicines/presentation/missed_doses_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/settings/application/language_settings.dart';
import 'package:medrecords/features/today/presentation/today_screen.dart';
import 'package:medrecords/features/trends/presentation/trends_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/memory_secret_store.dart';
import '../widget/ui_flow_test.dart' show FakePersonRepository, FakeRepository, sample;

/// Synthetic data only. "Today" is Friday 2 October 2026, 09:00 (test clock).
final _people = [
  Person(id: 1, name: 'Amma', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
];

MedicationPlan _plan(int id, String name, List<DoseTime> times) => MedicationPlan(
      id: id,
      medicineName: name,
      dosage: '1 tablet',
      personId: 1,
      startDate: DateTime(2026, 9, 1),
      times: times,
      createdAt: DateTime(2026, 9, 1),
    );

/// 08:00 and 20:00; 3 doses missed this week (27 Sep 20:00, 28 Sep both).
final _amma = _plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0), DoseTime(20, 0)]);

DoseEntry _e(int id, DateTime at, DoseStatus s) => DoseEntry(id: id, planId: 1, scheduledAt: at, status: s, actedAt: at);

final _entries = [
  _e(1, DateTime(2026, 9, 26, 8), DoseStatus.taken),
  _e(2, DateTime(2026, 9, 26, 20), DoseStatus.taken),
  _e(3, DateTime(2026, 9, 27, 8), DoseStatus.taken),
  _e(4, DateTime(2026, 9, 29, 8), DoseStatus.taken),
  // Saved as 'skipped' by an older version: read as missed.
  _e(5, DateTime(2026, 9, 29, 20), DoseStatus.fromDb('skipped')),
  _e(6, DateTime(2026, 9, 30, 8), DoseStatus.taken),
  _e(7, DateTime(2026, 9, 30, 20), DoseStatus.taken),
  _e(8, DateTime(2026, 10, 1, 8), DoseStatus.taken),
  _e(9, DateTime(2026, 10, 1, 20), DoseStatus.taken),
];

/// [home] in Tamil on a 360dp wide phone.
Future<void> _pumpTamil(WidgetTester tester, Widget home, {double textScale = 1}) async {
  setCurrentLocale(AppLanguages.tamil);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  tester.view.physicalSize = const Size(360, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeRepository(List.of(sample));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    medicines: FakeMedicinesRepository(plans: [_amma]),
    appointments: FakeAppointmentRepository([]),
    doseLog: FakeDoseLogRepository(List.of(_entries)),
    reminderScheduler: FakeReminderScheduler(),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: AppLanguages.tamil,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initAppDateFormatting);

  for (final scale in const [1.0, 1.6]) {
    group('Tamil at 360dp, ${scale}x text', () {
      testWidgets('Today', (tester) async {
        await _pumpTamil(tester, const TodayScreen(), textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.textContaining('இன்று'), findsWidgets);
        expect(find.text('வெள்ளி, 2 அக்டோபர் 2026'), findsOneWidget);
        expect(find.text('இன்றைய மருந்து நினைவூட்டல்கள்'), findsOneWidget);
        expect(find.text('குடும்பம்'), findsOneWidget);
        expect(find.text('இந்த வாரம்'), findsOneWidget);
        expect(find.text('இந்த வாரம் 4 டோஸ் தவறின'), findsOneWidget);
        expect(find.text('எடுக்க வேண்டியது'), findsNWidgets(2));
        // Data is not translated.
        expect(find.textContaining('Synthetol 500 mg'), findsWidgets);
        for (final english in ['Today’s Medicine Reminders', 'Family', 'This week', 'Pending', 'Due soon']) {
          expect(find.text(english), findsNothing, reason: english);
        }
        // Mark as taken (no Skip) in the dose's sheet.
        await tester.tap(find.byType(TodayDoseRow).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('எடுத்ததாகக் குறி'), findsOneWidget);
        expect(find.text('தவிர்'), findsNothing);
        for (final english in ['Mark as taken', 'Skip']) {
          expect(find.text(english), findsNothing, reason: english);
        }
      });

      testWidgets('Medicines', (tester) async {
        await _pumpTamil(tester, const MedicinesScreen(), textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text('மருந்துகள்'), findsWidgets);
        expect(find.text('நினைவூட்டல்கள்'), findsOneWidget);
        expect(find.text('இப்போதைய மருந்துகள்'), findsOneWidget);
        expect(find.textContaining('தினமும் 2 முறை'), findsOneWidget);
        // "Started <short date>" (the card shows one start line, no part-of-day labels).
        expect(find.textContaining('2026 முதல்'), findsOneWidget);
        expect(find.text('செயலில்'), findsOneWidget, reason: 'Active');
        expect(find.text('Synthetol 500 mg'), findsOneWidget);
        for (final english in ['Current medicines', 'Morning', 'Add a medicine', 'Dose history']) {
          expect(find.text(english), findsNothing, reason: english);
        }
      });

      testWidgets('Dose history', (tester) async {
        await _pumpTamil(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)), textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text('டோஸ் வரலாறு'), findsOneWidget, reason: 'title');
        expect(find.text('தவறிய டோஸ்'), findsOneWidget, reason: 'missed doses section');
        expect(find.text('7 நாட்கள்'), findsOneWidget);
        expect(find.text('எடுத்தவை, தவறியவை — கடந்த 7 நாட்கள்'), findsOneWidget);
        expect(find.text('டோஸ் எடுத்த விகிதம்'), findsOneWidget, reason: 'adherence');
        expect(tester.widget<Text>(find.byKey(const ValueKey('adherencePercent'))).data, '67%');
        expect(
          find.text('குறித்த நேரத்திலிருந்து 2 மணி நேரத்துக்குள் உறுதிசெய்யப்படாத டோஸ் தவறியதாகக் குறிக்கப்படும்.'),
          findsOneWidget,
        );
        expect(find.text('Taken'), findsNothing);
        expect(find.bySemanticsLabel(RegExp('^தவிர்')), findsNothing);
        expect(find.text('Skipped: you chose Skip.'), findsNothing);
        // Missed status chips in Tamil, one per missed dose.
        expect(find.byType(MissedStatusChip), findsWidgets, reason: 'the list is lazy at large text');
        expect(find.descendant(of: find.byType(MissedStatusChip).first, matching: find.text('தவறியது')), findsOneWidget);
        // By medicine, further down at large text.
        await tester.scrollUntilVisible(find.text('மருந்து வாரியாக'), 300,
            scrollable: find.descendant(of: find.byKey(const ValueKey('doseHistoryList')), matching: find.byType(Scrollable)));
        expect(find.text('மருந்து வாரியாக'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Trends: medicines taken', (tester) async {
        await _pumpTamil(tester, const TrendsScreen(), textScale: scale);
        await tester.tap(find.text('எடுத்த மருந்துகள்'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('ஒவ்வொரு வாரமும் எடுத்த டோஸ் (திங்கள் முதல் ஞாயிறு வரை)'), findsOneWidget);
      });
    });
  }

  group('notification texts follow the saved language', () {
    tearDown(() => setCurrentLocale(AppLanguages.english));

    List<PlannedNotification> plan({required bool showNames}) => NotificationPlanner.plan(
          plans: [_amma],
          reminders: const [],
          now: DateTime(2026, 10, 2, 9),
          showNames: showNames,
        );

    test('English by default, Tamil after switching the language', () async {
      expect(plan(showNames: false).first.title, 'Medicine reminder · 8:00 PM');
      expect(DoseNotificationActions.takenLabel, 'Taken');

      await LanguageSettings(MemorySecretStore()).setLocale(AppLanguages.tamil);

      final hidden = plan(showNames: false).first;
      expect(hidden.title, 'மருந்து நினைவூட்டல் · பிற்பகல் 8:00');
      expect(hidden.body, 'மருந்து எடுக்கும் நேரம். எந்த மருந்து என்று பார்க்க ஆப்பைத் திறங்கள்.');
      expect(plan(showNames: true).first.body, 'நினைவூட்டல்: Synthetol 500 mg, 1 tablet');
      expect(DoseNotificationActions.takenLabel, 'எடுத்தேன்');
      expect(
        NotificationText.missedBody(['Synthetol 500 mg', 'Placebin'], showNames: true),
        'இன்று 2 டோஸ் எடுத்ததாகக் குறிக்கப்படவில்லை: Synthetol 500 mg, Placebin.',
      );
    });
  });

  group('plural messages', () {
    final en = englishL10n;
    final ta = lookupAppLocalizations(AppLanguages.tamil);

    test('English', () {
      expect(en.medPlanTimesADay(1), 'Once a day');
      expect(en.medPlanTimesADay(3), '3 times a day');
      expect(en.medMissedThisWeek(0), 'No doses missed this week');
      expect(en.medMissedThisWeek(1), '1 dose missed this week');
      expect(en.medMissedThisWeek(4), '4 doses missed this week');
      expect(en.medNotifMissedBodyHidden(1), startsWith('1 dose today was not marked'));
      expect(en.medNotifMissedBodyHidden(2), startsWith('2 doses today were not marked'));
      expect(en.medTurnOnReminders(1), 'Turn on 1 reminder');
      expect(en.medTurnOnReminders(3), 'Turn on 3 reminders');
      expect(en.medInMonths(1), 'In 1 month');
      expect(en.trendsResultsCount(1), '1 result');
      expect(en.trendsPrintedTimes(2), 'Printed twice in this report');
      expect(en.trendsPrintedTimes(3), 'Printed 3 times in this report');
      expect(adherenceLine(const DoseCounts(taken: 1), days: 7, l10n: en), '1 of 1 dose taken in the last 7 days');
      expect(adherenceLine(const DoseCounts(taken: 12, missed: 2), days: 7, l10n: en),
          '12 of 14 doses taken in the last 7 days');
    });

    test('Tamil', () {
      expect(ta.medPlanTimesADay(1), 'தினமும் ஒரு முறை');
      expect(ta.medPlanTimesADay(3), 'தினமும் 3 முறை');
      expect(ta.medMissedThisWeek(0), 'இந்த வாரம் டோஸ் எதுவும் தவறவில்லை');
      expect(ta.medMissedThisWeek(1), 'இந்த வாரம் 1 டோஸ் தவறியது');
      expect(ta.medMissedThisWeek(4), 'இந்த வாரம் 4 டோஸ் தவறின');
      expect(ta.medTurnOnReminders(1), '1 நினைவூட்டலை இயக்கு');
      expect(ta.medTurnOnReminders(3), '3 நினைவூட்டல்களை இயக்கு');
      expect(ta.trendsResultsCount(5), '5 முடிவுகள்');
      expect(missedThisWeekLine(2, l10n: ta), 'இந்த வாரம் 2 டோஸ் தவறின');
    });

    test('day parts and statuses', () {
      expect(DayPart.morning.labelIn(en), 'Morning');
      expect(DayPart.night.labelIn(ta), 'இரவு');
      expect(DoseStatus.missed.labelIn(ta), 'தவறியது');
      expect(DayDoseStatus.allTaken.labelIn(ta), 'எல்லாம் எடுக்கப்பட்டது');
      expect(DayPart.afternoon.label, 'Afternoon', reason: 'English until the language is changed');
    });
  });
}
