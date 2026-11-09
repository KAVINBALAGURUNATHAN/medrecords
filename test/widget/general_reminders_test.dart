import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/home/presentation/app_navigation_bar.dart';
import 'package:medrecords/features/home/presentation/home_shell.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/medicines/application/reminder_settings.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/medicines/presentation/reminder_settings_section.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/domain/hospital.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_medicines.dart';
import '../helpers/fake_records.dart';
import '../helpers/memory_secret_store.dart';
import '../helpers/person_switcher.dart';
import '../helpers/time_picker.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;
import '../helpers/field_finders.dart';

/// General reminders on the Reminders tab. Synthetic data only. "Today" is
/// 2 October 2026, 9:00 (test clock).
final _people = [
  Person(id: 1, name: 'Test Parent', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Test Self', createdAt: DateTime(2026, 1, 2)),
];

final _hospital = Hospital(
  id: 7,
  name: 'Synthetic Clinic',
  matchKey: 'synthetic clinic',
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

MedicationPlan _plan({int? personId = 2}) {
  final today = dateOnly(appNow());
  return MedicationPlan(
    id: 3,
    personId: personId,
    medicineName: 'Self capsule 10 mg',
    dosage: '1 capsule',
    startDate: DateTime(today.year, today.month, today.day - 2),
    times: const [DoseTime(7, 0), DoseTime(21, 0)],
    createdAt: DateTime(2026, 9, 1),
  );
}

Reminder _reminder({
  int id = 1,
  int? personId = 1,
  String title = 'Parent lab test',
  bool hasTime = true,
  String? description,
  int? hospitalId,
  DateTime? snoozedUntil,
  ReminderKind kind = ReminderKind.repeatTest,
}) =>
    Reminder(
      id: id,
      personId: personId,
      kind: kind,
      title: title,
      description: description,
      dueAt: hasTime ? DateTime(2026, 10, 5, 8, 30) : DateTime(2026, 10, 5),
      hasTime: hasTime,
      hospitalId: hospitalId,
      snoozedUntil: snoozedUntil,
      createdAt: DateTime(2026, 9, 1),
    );

class _Env {
  _Env(this.medicines, this.scheduler, this.settings);
  final FakeMedicinesRepository medicines;
  final FakeReminderScheduler scheduler;
  final ReminderSettings settings;
}

Future<_Env> _pump(
  WidgetTester tester, {
  List<Reminder> reminders = const [],
  List<MedicationPlan> plans = const [],
  DoseTime? untimedAlert,
  Widget? home,
  double textScale = 1,
  bool tamil = false,
  List<MedicalDocument> docs = const [],
}) async {
  // Tamil: 360dp wide, tall enough that long lists are built in full.
  tester.view.physicalSize = Size(1080, tamil ? 18000 : 6000);
  tester.view.devicePixelRatio = tamil ? 3 : 2;
  addTearDown(tester.view.reset);
  if (tamil) {
    setCurrentLocale(AppLanguages.tamil);
    addTearDown(() => setCurrentLocale(AppLanguages.english));
  }
  final repo = FakeRepository(List.of(docs));
  final medicines = FakeMedicinesRepository(reminders: List.of(reminders), plans: List.of(plans));
  final scheduler = FakeReminderScheduler();
  final settings = ReminderSettings(MemorySecretStore());
  if (untimedAlert != null) await settings.setUntimedAlertTime(untimedAlert);
  final world = FakeRecordsWorld(docs: [], appointments: [], hospitals: [_hospital]);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    medicines: medicines,
    reminderScheduler: scheduler,
    reminderSettings: settings,
    hospitals: world.hospitalRepo,
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: tamil ? AppLanguages.tamil : null,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home ?? const MedicinesScreen(initialTab: 1),
    ),
  ));
  await tester.pumpAndSettle();
  return _Env(medicines, scheduler, settings);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

final _addButton = find.byKey(const ValueKey('addReminder'));

void main() {
  setUpAll(initAppDateFormatting);

  testWidgets('bottom tab Reminders: Medicines sub-tab manages medicines, General has the one Add button',
      (tester) async {
    final env = await _pump(
      tester,
      home: const HomeShell(),
      plans: [_plan()],
      reminders: [_reminder(personId: 2, title: 'Self reminder'), _reminder(id: 2, personId: 1, title: 'Parent reminder')],
    );
    final bar = find.byType(AppNavigationBar);
    expect([for (final d in tester.widget<AppNavigationBar>(bar).destinations) d.label],
        ['Records', 'Reminders', 'More'],
        reason: 'no Today without a dose log; no separate Medicines tab; no Health tab');
    await _tap(tester, find.descendant(of: bar, matching: find.text('Reminders')));
    expect(find.byType(MedicinesScreen), findsOneWidget);
    expect(find.byType(BackButton), findsNothing, reason: 'a tab root');
    expect(find.widgetWithText(Tab, 'Medicines'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'General'), findsOneWidget);

    // Medicines sub-tab (first): full medicine management, per person.
    await switchPerson(tester, 'Test Self');
    expect(find.text('Self capsule 10 mg'), findsOneWidget);
    await _tap(tester, find.text('Add a medicine').first);
    await tester.enterText(fieldLabelled('Medicine'), 'Synthetic tablet');
    await _tap(tester, find.text('Morning').last);
    await pickTimeInPicker(tester, 7, 15);
    await _tap(tester, find.text('Save'));
    final added = env.medicines.plans.firstWhere((p) => p.medicineName == 'Synthetic tablet');
    expect(added.personId, 2);
    expect(added.times, const [DoseTime(7, 15)]);
    await _tap(tester, find.byTooltip('Options for Synthetic tablet'));
    await _tap(tester, find.text('Edit').last);
    await tester.enterText(fieldLabelled('Medicine'), 'Synthetic tablet 20 mg');
    await _tap(tester, find.text('Save'));
    expect(env.medicines.plans.map((p) => p.medicineName), contains('Synthetic tablet 20 mg'));
    await switchPerson(tester, 'Test Parent');
    expect(find.text('Self capsule 10 mg'), findsNothing);

    // General sub-tab: only the active person's reminders and one Add button.
    await _tap(tester, find.widgetWithText(Tab, 'General'));
    expect(find.text('Parent reminder'), findsOneWidget);
    expect(find.text('Self reminder'), findsNothing);
    expect(_addButton, findsOneWidget);
    await switchPerson(tester, 'Test Self');
    expect(find.text('Self reminder'), findsOneWidget);
    expect(find.text('Parent reminder'), findsNothing);
  });

  testWidgets('General: create and complete a general reminder', (tester) async {
    final env = await _pump(tester);
    await _tap(tester, _addButton);
    await tester.enterText(find.byKey(const ValueKey('reminderTitle')), 'Renew insurance card');
    await _tap(tester, find.byKey(const ValueKey('reminderKind-custom')));
    await _tap(tester, find.byKey(const ValueKey('reminderDate')));
    await tester.tap(find.text('9'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Save reminder'));
    expect(find.text('Renew insurance card'), findsOneWidget);
    await _tap(tester, find.byType(Checkbox).first);
    expect(env.medicines.reminders.single.done, isTrue);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('lists only the active person\'s reminders', (tester) async {
    await _pump(tester, reminders: [
      _reminder(id: 1, personId: 1, title: 'Parent lab test'),
      _reminder(id: 2, personId: 2, title: 'Self document'),
      _reminder(id: 3, personId: null, title: 'Unassigned other'),
    ], docs: [doc(1, 'Synthetic unassigned record', DateTime(2026, 9, 1))]); // so Unassigned is offered
    await switchPerson(tester, 'Test Parent');
    expect(find.text('Parent lab test'), findsOneWidget);
    expect(find.text('Self document'), findsNothing);
    expect(find.text('Unassigned other'), findsNothing);
    await switchPerson(tester, 'Test Self');
    expect(find.text('Parent lab test'), findsNothing);
    expect(find.text('Self document'), findsOneWidget);
    await switchPerson(tester, 'Unassigned');
    expect(find.text('Unassigned other'), findsOneWidget);
    expect(find.text('Self document'), findsNothing);
  });

  testWidgets('tile: category, description, no time, hospital and snooze', (tester) async {
    await _pump(tester, reminders: [
      _reminder(
        title: 'Collect scan',
        kind: ReminderKind.document,
        hasTime: false,
        description: 'Bring the receipt and the old films',
        hospitalId: 7,
        snoozedUntil: DateTime(2026, 10, 2, 10, 0),
      ),
    ]);
    await switchPerson(tester, 'Test Parent');
    expect(find.text('Document'), findsOneWidget);
    expect(find.text('Bring the receipt and the old films'), findsOneWidget);
    expect(find.textContaining('No time set'), findsOneWidget);
    expect(find.text('Synthetic Clinic'), findsOneWidget);
    expect(find.textContaining('Snoozed until'), findsOneWidget);
  });

  testWidgets('create: every field, person defaults to the active person, untimed hint follows the setting', (tester) async {
    final env = await _pump(tester);
    await switchPerson(tester, 'Test Self');
    await _tap(tester, _addButton);
    expect(find.text('New reminder'), findsOneWidget);
    // No time and no alert-time setting: the form says there is no notification.
    expect(find.text('Without a time there is no notification until you choose an alert time for reminders without a time in Settings.'),
        findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('reminderPerson')), matching: find.text('Test Self')), findsOneWidget,
        reason: 'defaults to the active person');

    await tester.enterText(find.byKey(const ValueKey('reminderTitle')), '  Blood test  ');
    await tester.enterText(find.byKey(const ValueKey('reminderDescription')), 'Fasting from 10 PM');
    await _tap(tester, find.byKey(const ValueKey('reminderKind-repeat_test')));
    await _tap(tester, find.byKey(const ValueKey('reminderDate')));
    await tester.tap(find.text('6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await _tap(tester, find.byKey(const ValueKey('reminderTime')));
    await pickTimeInPicker(tester, 7, 45);
    expect(find.byKey(const ValueKey('untimedHint')), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('reminderHospital')));
    await _tap(tester, find.text('Synthetic Clinic').last);
    await _tap(tester, find.text('Save reminder'));

    final r = env.medicines.reminders.single;
    expect(r.title, 'Blood test');
    expect(r.description, 'Fasting from 10 PM');
    expect(r.kind, ReminderKind.repeatTest);
    expect(r.dueAt, DateTime(2026, 10, 6, 7, 45));
    expect(r.hasTime, isTrue);
    expect(r.personId, 2);
    expect(r.hospitalId, 7);
    expect(r.notify, isTrue);
    expect(env.scheduler.permissionRequests, 1);
  });

  testWidgets('untimed hint names the chosen alert time; clearing the time works', (tester) async {
    await _pump(tester, untimedAlert: const DoseTime(8, 0));
    await _tap(tester, _addButton);
    expect(find.text('Without a time the notification comes at 8:00 AM on the due date.'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('reminderTime')));
    await pickTimeInPicker(tester, 18, 0);
    expect(find.byKey(const ValueKey('untimedHint')), findsNothing);
    await _tap(tester, find.descendant(of: find.byKey(const ValueKey('reminderTime')), matching: find.byType(IconButton)));
    expect(find.byKey(const ValueKey('untimedHint')), findsOneWidget);
  });

  testWidgets('edit: change title and mark completed', (tester) async {
    final env = await _pump(tester, reminders: [_reminder(snoozedUntil: DateTime(2026, 10, 2, 10))]);
    await switchPerson(tester, 'Test Parent');
    await _tap(tester, find.byKey(const ValueKey('editReminder-1')));
    expect(find.text('Edit reminder'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('reminderTitle')), 'Parent HbA1c');
    await _tap(tester, find.byKey(const ValueKey('reminderDone')));
    await _tap(tester, find.text('Save reminder'));
    final r = env.medicines.reminders.single;
    expect(r.title, 'Parent HbA1c');
    expect(r.done, isTrue);
    expect(r.snoozedUntil, isNull, reason: 'completion clears the snooze');
    expect(r.dueAt, DateTime(2026, 10, 5, 8, 30));
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('complete checkbox and delete with confirmation', (tester) async {
    final env = await _pump(tester, reminders: [_reminder(), _reminder(id: 2, title: 'Second')]);
    await switchPerson(tester, 'Test Parent');
    await _tap(tester, find.byType(Checkbox).first);
    expect(env.medicines.reminders.firstWhere((r) => r.id == 1).done, isTrue);
    await _tap(tester, find.byKey(const ValueKey('deleteReminder-2')));
    await _tap(tester, find.widgetWithText(FilledButton, 'Delete'));
    expect(env.medicines.reminders.map((r) => r.id), [1]);
  });

  testWidgets('snooze: 1 hour, tomorrow at the same time; untimed tomorrow needs the setting', (tester) async {
    final env = await _pump(tester, reminders: [_reminder(), _reminder(id: 2, title: 'No time', hasTime: false)]);
    await switchPerson(tester, 'Test Parent');
    final start = appNow();
    await _tap(tester, find.byKey(const ValueKey('snoozeReminder-1')));
    await _tap(tester, find.byKey(const ValueKey('snoozeHour')));
    final snoozed = env.medicines.reminders.firstWhere((r) => r.id == 1).snoozedUntil!;
    expect(snoozed.difference(start).inMinutes, inInclusiveRange(59, 61));
    expect(env.medicines.reminders.firstWhere((r) => r.id == 1).dueAt, DateTime(2026, 10, 5, 8, 30));

    await _tap(tester, find.byKey(const ValueKey('snoozeReminder-1')));
    await _tap(tester, find.byKey(const ValueKey('snoozeTomorrow')));
    expect(env.medicines.reminders.firstWhere((r) => r.id == 1).snoozedUntil, DateTime(2026, 10, 3, 8, 30));

    await _tap(tester, find.byKey(const ValueKey('snoozeReminder-2')));
    expect(tester.widget<ListTile>(find.byKey(const ValueKey('snoozeTomorrow'))).enabled, isFalse);
    expect(find.text('Choose an alert time for reminders without a time in Settings first.'), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(env.medicines.reminders.firstWhere((r) => r.id == 2).snoozedUntil, isNull);
  });

  testWidgets('settings: alert time for reminders without a time is empty until chosen, and can be cleared',
      (tester) async {
    final settings = ReminderSettings(MemorySecretStore());
    await _pump(
      tester,
      home: Scaffold(body: ListView(children: [ReminderSettingsSection(settings: settings)])),
    );
    // The section uses its own settings object.
    expect(find.text('Not set: reminders without a time give no notification.'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('untimedAlertTime')));
    await pickTimeInPicker(tester, 8, 30);
    expect(settings.untimedAlertTime, const DoseTime(8, 30));
    expect(find.text('8:30 AM on the due date.'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('clearUntimedAlertTime')));
    expect(settings.untimedAlertTime, isNull);
  });

  group('Tamil at 360dp, text 1.6x', () {
    testWidgets('reminders tab (both views), form and snooze sheet do not overflow', (tester) async {
      final ta = lookupAppLocalizations(AppLanguages.tamil);
      await _pump(
        tester,
        tamil: true,
        textScale: 1.6,
        plans: [_plan(personId: 1)],
        reminders: [
          _reminder(
            description: 'பரிசோதனைக்கு முன் 10 மணி நேரம் சாப்பிட வேண்டாம், பழைய ரிப்போர்ட்டுகளைக் கொண்டு வாருங்கள்',
            hospitalId: 7,
            snoozedUntil: DateTime(2026, 10, 2, 10),
          ),
          _reminder(id: 2, hasTime: false, kind: ReminderKind.document, title: 'ஆவணம் வாங்க'),
        ],
      );
      expect(tester.takeException(), isNull);
      await switchPerson(tester, 'Test Parent');
      expect(find.text(ta.medRemindersViewGeneral), findsOneWidget);
      expect(find.text(ta.medReminderKindRepeatTest), findsOneWidget);
      expect(find.textContaining(ta.medNoTimeSet), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _tap(tester, find.widgetWithText(Tab, ta.medMedicinesTitle));
      expect(find.text('Self capsule 10 mg'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _tap(tester, find.widgetWithText(Tab, ta.medRemindersViewGeneral));
      await _tap(tester, find.byKey(const ValueKey('snoozeReminder-1')));
      expect(find.text(ta.medSnoozeTitle), findsOneWidget);
      expect(find.text(ta.medSnoozePick), findsOneWidget);
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.text(ta.medSnoozeTitle))).pop();
      await tester.pumpAndSettle();

      await _tap(tester, _addButton);
      expect(find.text(ta.medNewReminder), findsOneWidget);
      expect(find.text(ta.medUntimedNoAlertHint), findsOneWidget);
      await _tap(tester, find.text(ta.medSaveReminder));
      expect(find.text(ta.medReminderTitleMissing), findsOneWidget);
      expect(find.text(ta.medReminderDateMissing), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings row does not overflow', (tester) async {
      final settings = ReminderSettings(MemorySecretStore());
      await settings.setUntimedAlertTime(const DoseTime(20, 0));
      await _pump(
        tester,
        tamil: true,
        textScale: 1.6,
        home: Scaffold(body: ListView(children: [ReminderSettingsSection(settings: settings)])),
      );
      final ta = lookupAppLocalizations(AppLanguages.tamil);
      expect(find.text(ta.medUntimedAlertTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
