import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medicine_readable.dart';
import 'package:medrecords/features/medicines/application/reminder_settings.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/prescription_prefill.dart';
import 'package:medrecords/features/medicines/domain/schedule_suggestions.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/medicines/presentation/medicines_tab.dart';
import 'package:medrecords/features/medicines/presentation/plan_setup_sheet.dart';
import 'package:medrecords/features/medicines/presentation/reminder_settings_section.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_medicines.dart';
import '../helpers/memory_secret_store.dart';
import '../helpers/time_picker.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

/// The medicine reminder sheet: part-of-day tiles whose exact times the
/// user picks, other times, amount, food, usual times. Synthetic data only.

final _people = [Person(id: 1, name: 'Test Parent', relation: 'Mother', createdAt: DateTime(2026, 1, 1))];

MedicationPlanDraft _blank({List<DoseTime> times = const [], String? instructions}) => MedicationPlanDraft(
      medicineName: 'Synthetic tablet',
      startDate: dateOnly(appNow()),
      personId: 1,
      times: times,
      instructions: instructions,
    );

class _Host {
  MedicationPlanDraft? result;
  bool closed = false;
}

Future<_Host> _pumpSheet(
  WidgetTester tester,
  MedicationPlanDraft initial, {
  ReminderSettings? settings,
  bool editing = false,
  bool tamil = false,
  double textScale = 1,
  Size size = const Size(1080, 4000),
}) async {
  setCurrentLocale(tamil ? AppLanguages.tamil : AppLanguages.english);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = size.width > 1000 ? 2 : 1;
  addTearDown(tester.view.reset);
  final host = _Host();
  final repo = FakeRepository(const []);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    reminderSettings: settings,
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: tamil ? AppLanguages.tamil : AppLanguages.english,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                host.result = await showPlanSetupSheet(context, initial: initial, editing: editing);
                host.closed = true;
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return host;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens the picker from [finder] and checks it asks about [part].
Future<void> _openPicker(WidgetTester tester, Finder finder, String part) async {
  await _tap(tester, finder);
  expect(find.text('Choose the time for $part'), findsOneWidget);
}

bool _chipSelected(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

/// Tiles drawn with the filled check mark.
int _checkedTiles(WidgetTester tester) =>
    tester.widgetList<Icon>(find.byType(Icon)).where((i) => i.icon == AppIcons.checkCircle && i.fill == 1).length;

Finder _save() => find.widgetWithText(FilledButton, 'Save');

bool _saveEnabled(WidgetTester tester) => tester.widget<FilledButton>(_save()).onPressed != null;

void main() {
  setUpAll(initAppDateFormatting);

  testWidgets('no time chosen: Save is disabled with a hint; times come from the picker', (tester) async {
    final host = await _pumpSheet(tester, _blank());
    expect(find.text('When do you take it?'), findsOneWidget);
    for (final t in ['Morning', 'Afternoon', 'Evening', 'Night']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    // No time is assumed: every tile asks for one.
    expect(find.text('Tap to choose a time'), findsNWidgets(4));
    expect(find.text('8:00 AM'), findsNothing);
    expect(_checkedTiles(tester), 0);
    expect(_saveEnabled(tester), isFalse);
    expect(find.text('Choose at least one time, or turn on “Only when needed (SOS)”.'), findsOneWidget);

    // The picker starts at the usual time; OK keeps it.
    await _openPicker(tester, find.text('Morning'), 'Morning');
    await acceptTimePicker(tester);
    await _openPicker(tester, find.text('Night'), 'Night');
    await pickTimeInPicker(tester, 21, 30);
    // Selected = check icon, not only colour.
    expect(_checkedTiles(tester), 2);
    expect(find.text('Tap to choose a time'), findsNWidgets(2));
    expect(find.bySemanticsLabel('Change Morning time, 8:00 AM'), findsOneWidget);
    expect(find.bySemanticsLabel('Change Night time, 9:30 PM'), findsOneWidget);
    expect(find.text('Reminders at 8:00 AM and 9:30 PM (morning and night, 1-0-1)'), findsOneWidget);
    expect(_saveEnabled(tester), isTrue);

    await _tap(tester, _save());
    expect(host.result!.times, const [DoseTime(8, 0), DoseTime(21, 30)]);
    expect(host.result!.asNeeded, isFalse);
  });

  testWidgets('no quick picks; cancelling the picker selects nothing; tapping a chosen tile clears it', (tester) async {
    final host = await _pumpSheet(tester, _blank());
    for (final code in ['1-0-1', '1-0-0', '0-0-1', '1-1-1', '1-1-1-1', 'Quick pick']) {
      expect(find.text(code), findsNothing, reason: code);
    }

    await _openPicker(tester, find.text('Afternoon'), 'Afternoon');
    await cancelTimePicker(tester);
    expect(_checkedTiles(tester), 0);
    expect(find.text('Tap to choose a time'), findsNWidgets(4));
    expect(_saveEnabled(tester), isFalse);

    await _openPicker(tester, find.text('Afternoon'), 'Afternoon');
    await pickTimeInPicker(tester, 14, 0);
    expect(find.bySemanticsLabel('Change Afternoon time, 2:00 PM'), findsOneWidget);
    expect(_checkedTiles(tester), 1);

    // Tapping the chosen tile again removes it.
    await _tap(tester, find.text('Afternoon'));
    expect(_checkedTiles(tester), 0);
    expect(find.textContaining('Reminders at'), findsNothing);
    expect(_saveEnabled(tester), isFalse);

    await _openPicker(tester, find.text('Evening'), 'Evening');
    await pickTimeInPicker(tester, 19, 15);
    await _tap(tester, _save());
    expect(host.result!.times, const [DoseTime(19, 15)]);
  });

  testWidgets('SOS needs no time', (tester) async {
    final host = await _pumpSheet(tester, _blank());
    await _tap(tester, find.text('Only when needed (SOS)'));
    expect(find.text('When do you take it?'), findsNothing);
    await _tap(tester, _save());
    expect(host.result!.asNeeded, isTrue);
    expect(host.result!.times, isEmpty);
  });

  testWidgets('the time button in a tile changes that time only', (tester) async {
    final host = await _pumpSheet(tester, _blank());
    await _openPicker(tester, find.text('Morning'), 'Morning');
    await acceptTimePicker(tester);
    await _openPicker(tester, find.text('Night'), 'Night');
    await acceptTimePicker(tester);
    await _openPicker(tester, find.bySemanticsLabel('Change Morning time, 8:00 AM'), 'Morning');
    await pickTimeInPicker(tester, 7, 30);
    expect(find.bySemanticsLabel('Change Morning time, 7:30 AM'), findsOneWidget);
    expect(find.bySemanticsLabel('Change Night time, 9:00 PM'), findsOneWidget);
    expect(find.text('Reminders at 7:30 AM and 9:00 PM (morning and night, 1-0-1)'), findsOneWidget);
    await _tap(tester, _save());
    expect(host.result!.times, const [DoseTime(7, 30), DoseTime(21, 0)]);
  });

  testWidgets('a picked time goes to the part of the day it falls in', (tester) async {
    final host = await _pumpSheet(tester, _blank());
    // Chosen from Morning, but 2:15 PM is in the afternoon.
    await _openPicker(tester, find.text('Morning'), 'Morning');
    await pickTimeInPicker(tester, 14, 15);
    expect(find.bySemanticsLabel('Change Afternoon time, 2:15 PM'), findsOneWidget);
    expect(find.bySemanticsLabel('Change Morning time, 2:15 PM'), findsNothing);
    expect(_checkedTiles(tester), 1);
    expect(find.textContaining('between'), findsNothing);

    // Moving a chosen time to a part that already has one makes it an
    // "other time".
    await _openPicker(tester, find.text('Evening'), 'Evening');
    await pickTimeInPicker(tester, 18, 0);
    await _openPicker(tester, find.bySemanticsLabel('Change Evening time, 6:00 PM'), 'Evening');
    await pickTimeInPicker(tester, 15, 0);
    expect(find.bySemanticsLabel('Change Afternoon time, 2:15 PM'), findsOneWidget);
    expect(find.widgetWithText(InputChip, '3:00 PM'), findsOneWidget);
    expect(find.text('Other times'), findsOneWidget);
    expect(_checkedTiles(tester), 1);

    await _tap(tester, _save());
    expect(host.result!.times, const [DoseTime(14, 15), DoseTime(15, 0)]);
  });

  testWidgets('other time: exact time chip, removable', (tester) async {
    final host = await _pumpSheet(tester, _blank());
    await _openPicker(tester, find.text('Morning'), 'Morning');
    await acceptTimePicker(tester);
    await _tap(tester, find.text('Other time…'));
    await pickTimeInPicker(tester, 15, 15);
    expect(find.widgetWithText(InputChip, '3:15 PM'), findsOneWidget);
    expect(find.text('Reminders at 8:00 AM and 3:15 PM (morning)'), findsOneWidget);
    expect(find.text('Other times'), findsOneWidget);
    await _tap(tester, _save());
    expect(host.result!.times, const [DoseTime(8, 0), DoseTime(15, 15)]);
  });

  testWidgets('other time chip can be removed', (tester) async {
    final host = await _pumpSheet(
      tester,
      _blank(times: const [DoseTime(8, 0), DoseTime(10, 30)]),
      editing: true,
    );
    expect(find.bySemanticsLabel('Change Morning time, 8:00 AM'), findsOneWidget);
    expect(find.widgetWithText(InputChip, '10:30 AM'), findsOneWidget);
    expect(find.text('Reminders at 8:00 AM and 10:30 AM (morning)'), findsOneWidget);
    await _tap(tester, find.byTooltip('Remove 10:30 AM'));
    await _tap(tester, _save());
    expect(host.result!.times, const [DoseTime(8, 0)]);
  });

  testWidgets('amount and food are saved in dose and instructions', (tester) async {
    final host = await _pumpSheet(tester, _blank());
    await _openPicker(tester, find.text('Night'), 'Night');
    await acceptTimePicker(tester);
    await _tap(tester, find.text('½ tablet'));
    expect(find.widgetWithText(TextField, '½ tablet'), findsOneWidget);
    await _tap(tester, find.text('2 tablets'));
    await _tap(tester, find.text('Before food'));
    await _tap(tester, find.text('After food'));
    expect(_chipSelected(tester, 'After food'), isTrue);
    expect(_chipSelected(tester, 'Before food'), isFalse);
    await _tap(tester, _save());
    expect(host.result!.dosage, '2 tablets');
    expect(host.result!.instructions, 'After food');
    // The readable card reads it back.
    expect(readableMedicine(Medicine(name: 'x', instructions: host.result!.instructions)).food, 'After food');
  });

  testWidgets('food choice keeps other typed instructions; Doesn\'t matter removes it', (tester) async {
    final host = await _pumpSheet(
      tester,
      _blank(times: const [DoseTime(8, 0)], instructions: 'Avoid milk'),
      editing: true,
    );
    await _tap(tester, find.text('With food'));
    expect(find.widgetWithText(TextField, 'With food. Avoid milk'), findsOneWidget);
    await _tap(tester, find.text('Doesn’t matter'));
    expect(_chipSelected(tester, 'Doesn’t matter'), isTrue);
    await _tap(tester, _save());
    expect(host.result!.instructions, 'Avoid milk');
  });

  test('food helpers', () {
    expect(foodTimingIn('1-0-1 after food'), FoodTiming.after);
    expect(foodTimingIn('A/F'), FoodTiming.after);
    expect(foodTimingIn('before food, after food'), isNull);
    expect(setFoodTiming('after food', FoodTiming.before), 'Before food');
    expect(setFoodTiming('Take after meals. Avoid alcohol', null), 'Take. Avoid alcohol');
    final l = lookupAppLocalizations(AppLanguages.english);
    expect(planInstructionsText('After food. Avoid alcohol', l), 'After food · Avoid alcohol');
    expect(planInstructionsText('Before food', lookupAppLocalizations(AppLanguages.tamil)), 'சாப்பாட்டுக்கு முன்');
  });

  testWidgets('prescription 1-0-1 after food: Morning and Night wait for a time; Save waits for both', (tester) async {
    final rx = doc(1, 'Rx', DateTime(2026, 10, 1), type: DocumentType.prescription, personId: 1, medicines: const [
      Medicine(name: 'Test tablet', frequency: '1-0-1', instructions: 'after food'),
    ]);
    final prefill = prefillFromPrescription(rx, rx.medicines.single, today: DateTime(2026, 10, 1));
    final host = await _pumpSheet(tester, prefill.draft);
    // The parts are marked, but no time is set for them.
    expect(find.text('Choose a time'), findsNWidgets(2));
    expect(find.text('Tap to choose a time'), findsNWidgets(2));
    expect(find.text('The prescription says morning and night. Tap each one to choose the exact time.'), findsOneWidget);
    expect(find.bySemanticsLabel('Change Morning time, 8:00 AM'), findsNothing);
    expect(_checkedTiles(tester), 0);
    expect(_chipSelected(tester, 'After food'), isTrue);
    expect(_saveEnabled(tester), isFalse);

    await _openPicker(tester, find.text('Morning'), 'Morning');
    await pickTimeInPicker(tester, 7, 45);
    expect(find.text('Choose a time'), findsOneWidget);
    expect(find.text('The prescription says night. Tap each one to choose the exact time.'), findsOneWidget);
    expect(_saveEnabled(tester), isFalse);

    await _openPicker(tester, find.text('Night'), 'Night');
    await pickTimeInPicker(tester, 22, 0);
    expect(find.text('Choose a time'), findsNothing);
    expect(find.textContaining('The prescription says'), findsNothing);
    expect(_saveEnabled(tester), isTrue);

    await _tap(tester, _save());
    expect(host.result!.times, const [DoseTime(7, 45), DoseTime(22, 0)]);
    expect(host.result!.instructions, 'after food');
  });

  testWidgets('prescription: cancelling leaves the part waiting; an other time in that part fills it', (tester) async {
    final rx = doc(1, 'Rx', DateTime(2026, 10, 1), type: DocumentType.prescription, personId: 1, medicines: const [
      Medicine(name: 'Test tablet', frequency: '0-0-1'),
    ]);
    final prefill = prefillFromPrescription(rx, rx.medicines.single, today: DateTime(2026, 10, 1));
    final host = await _pumpSheet(tester, prefill.draft);
    await _openPicker(tester, find.text('Night'), 'Night');
    await cancelTimePicker(tester);
    expect(find.text('Choose a time'), findsOneWidget);
    expect(_saveEnabled(tester), isFalse);

    await _tap(tester, find.text('Other time…'));
    await pickTimeInPicker(tester, 21, 30);
    expect(find.bySemanticsLabel('Change Night time, 9:30 PM'), findsOneWidget);
    expect(find.byType(InputChip), findsNothing);
    expect(_saveEnabled(tester), isTrue);
    await _tap(tester, _save());
    expect(host.result!.times, const [DoseTime(21, 30)]);
  });

  test('usual times: prefill uses them; encode / decode', () {
    const usual = UsualTimes(morning: DoseTime(7, 0), night: DoseTime(22, 30));
    final rx = doc(1, 'Rx', DateTime(2026, 10, 1), type: DocumentType.prescription, medicines: const [
      Medicine(name: 'Test tablet', frequency: 'TDS'),
    ]);
    final prefill = prefillFromPrescription(rx, rx.medicines.single, today: DateTime(2026, 10, 1), usual: usual);
    expect(prefill.draft.times, const [DoseTime(7, 0), DoseTime(13, 0), DoseTime(22, 30)]);
    expect(UsualTimes.decode(usual.encode()), usual);
    expect(UsualTimes.decode('junk'), UsualTimes.defaults);
    expect(UsualTimes.defaults.encode(), '08:00,13:00,18:00,21:00');
  });

  testWidgets('usual times setting: new plans use it, saved plans keep their times', (tester) async {
    final store = MemorySecretStore();
    final settings = ReminderSettings(store);
    await settings.load();
    await settings.setUsualTimes(UsualTimes.defaults.withAt(0, const DoseTime(7, 0)));
    expect(store.values['reminders.usual_times'], '07:00,13:00,18:00,21:00');

    // New plan: the Morning picker starts at 7:00 AM.
    final host = await _pumpSheet(tester, _blank(), settings: settings);
    await _openPicker(tester, find.text('Morning'), 'Morning');
    await acceptTimePicker(tester);
    expect(find.bySemanticsLabel('Change Morning time, 7:00 AM'), findsOneWidget);
    await _tap(tester, _save());
    expect(host.result!.times, const [DoseTime(7, 0)]);

    // A saved plan at 8:00 keeps 8:00.
    final edit = await _pumpSheet(tester, _blank(times: const [DoseTime(8, 0)]), settings: settings, editing: true);
    expect(find.bySemanticsLabel('Change Morning time, 8:00 AM'), findsOneWidget);
    await _tap(tester, _save());
    expect(edit.result!.times, const [DoseTime(8, 0)]);

    // Reloaded from storage.
    final reloaded = ReminderSettings(store);
    await reloaded.load();
    expect(reloaded.usualTimes.morning, const DoseTime(7, 0));
  });

  testWidgets('Settings → Reminders → Usual times changes a default and says it is for new medicines', (tester) async {
    final settings = ReminderSettings(MemorySecretStore());
    await settings.load();
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final repo = FakeRepository(const []);
    await tester.pumpWidget(AppScope(
      documents: repo,
      search: LocalDocumentSearch(repo),
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: SingleChildScrollView(child: ReminderSettingsSection(settings: settings))),
      ),
    ));
    expect(find.text('Usual times'), findsOneWidget);
    expect(find.text('Used when you set up a new medicine. Medicines already saved keep their times.'), findsOneWidget);
    expect(find.text('9:00 PM'), findsOneWidget);
    await _tap(tester, find.text('Night'));
    await pickTimeInPicker(tester, 22, 0);
    expect(settings.usualTimes.night, const DoseTime(22, 0));
    expect(find.text('10:00 PM'), findsOneWidget);
    expect(find.text('Night: 10:00 PM. New medicines will use this time.'), findsOneWidget);
  });

  testWidgets('saved plan card shows exact times and the food', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final repo = FakeRepository(const []);
    final plan = MedicationPlan(
      id: 1,
      personId: 1,
      medicineName: 'Synthetic tablet',
      dosage: '1 tablet',
      instructions: 'After food',
      startDate: dateOnly(appNow()),
      times: const [DoseTime(8, 0), DoseTime(21, 0)],
      createdAt: DateTime(2026, 10, 1),
    );
    await tester.pumpWidget(AppScope(
      documents: repo,
      search: LocalDocumentSearch(repo),
      people: FakePersonRepository(List.of(_people)),
      medicines: FakeMedicinesRepository(plans: [plan]),
      child: MaterialApp(theme: AppTheme.light(), home: const MedicinesScreen()),
    ));
    await tester.pumpAndSettle();
    // One schedule line: the exact times (never split across lines) and how often.
    expect(find.textContaining('8:00 AM, 9:00 PM · 2 times a day'), findsOneWidget);
    expect(find.text('After food'), findsOneWidget);
  });

  for (final tamil in [false, true]) {
    testWidgets('${tamil ? 'Tamil' : 'English'} at 360dp, 1.6x text: no overflow', (tester) async {
      // From a prescription: morning, afternoon and night wait for a time.
      await _pumpSheet(
        tester,
        _blank(times: const [DoseTime(8, 0), DoseTime(13, 0), DoseTime(21, 0)]),
        tamil: tamil,
        textScale: 1.6,
        size: const Size(360, 740),
      );
      expect(tester.takeException(), isNull);
      final l = lookupAppLocalizations(tamil ? AppLanguages.tamil : AppLanguages.english);
      expect(find.text(l.medWhenTakeIt), findsOneWidget);
      final scrollable = find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first;
      // Each tile scrolled into view shows its state.
      Future<void> show(Finder f) => tester.scrollUntilVisible(f, 100, scrollable: scrollable);
      await show(find.text(l.medDayPartNight));
      expect(find.text(l.medTimeNeeded), findsWidgets);
      expect(find.text(l.medTapToChooseTime), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Choose the morning time: that tile is selected, the rest wait.
      await show(find.text(l.medDayPartMorning));
      await _tap(tester, find.text(l.medDayPartMorning));
      expect(find.text(l.medChooseTimeFor(l.medDayPartMorning)), findsOneWidget);
      await acceptTimePicker(tester);
      expect(tester.takeException(), isNull);
      final timeButton = find.widgetWithText(TextButton, '8:00 AM');
      expect(timeButton, findsOneWidget);
      // The time button is at least 48dp tall.
      expect(tester.getSize(timeButton).height, greaterThanOrEqualTo(48));
      await show(find.text(l.medDayPartNight));
      expect(find.text(l.medTimeNeeded), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).last, const Offset(0, 3000));
      await tester.pumpAndSettle();
      // Scroll through the whole sheet.
      for (var i = 0; i < 12; i++) {
        await tester.drag(find.byType(ListView).last, const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
