import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/document_picker.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';
import 'package:medrecords/features/appointments/presentation/appointments_screen.dart';
import 'package:medrecords/features/emergency/presentation/emergency_card_screen.dart';
import 'package:medrecords/features/home/presentation/app_navigation_bar.dart';
import 'package:medrecords/features/home/presentation/home_shell.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/people/application/active_person.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/people/presentation/active_person_widgets.dart';
import 'package:medrecords/features/people/presentation/assign_records_screen.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/features/trends/presentation/trends_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/memory_secret_store.dart';
import '../helpers/person_switcher.dart';
import '../helpers/time_picker.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakePicker, FakeRepository, doc;
import '../helpers/field_finders.dart';

/// Synthetic names only.
List<Person> _family() => [
      Person(id: 1, name: 'Kanimozhi', relation: 'Daughter', createdAt: DateTime(2026, 1, 1)),
      Person(id: 2, name: 'Test Son', relation: 'Son', createdAt: DateTime(2026, 1, 2)),
    ];

/// Imports are kept (the shared fake throws on import).
class _ImportingRepository extends FakeRepository {
  _ImportingRepository(super.docs);

  final imports = <NewDocumentMetadata>[];

  @override
  Future<MedicalDocument> importDocument({required String sourcePath, required NewDocumentMetadata metadata}) async {
    imports.add(metadata);
    final d = doc(100 + imports.length, metadata.title, metadata.documentDate, personId: metadata.personId);
    docs.add(d);
    return d;
  }
}

class _Env {
  _Env(this.docs, this.people, this.active, this.medicines, this.appointments);
  final _ImportingRepository docs;
  final FakePersonRepository people;
  final ActivePerson active;
  final FakeMedicinesRepository medicines;
  final FakeAppointmentRepository appointments;
}

Future<_Env> _pump(
  WidgetTester tester, {
  Widget home = const HomeShell(),
  List<MedicalDocument>? docs,
  ActivePerson? active,
  DocumentPicker picker = const DocumentPicker(),
  FakePersonRepository? people,
  double textScale = 1,
  Size size = const Size(1080, 4000),
  Locale? locale,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = size.width > 500 ? 2 : 1;
  addTearDown(tester.view.reset);
  if (locale != null) {
    setCurrentLocale(locale);
    addTearDown(() => setCurrentLocale(AppLanguages.english));
  }
  final env = _Env(
    _ImportingRepository(docs ?? [doc(1, 'Synthetic lab', DateTime(2026, 9, 1), personId: 1)]),
    people ?? FakePersonRepository(_family()),
    active ?? ActivePerson.inMemory(),
    FakeMedicinesRepository(),
    FakeAppointmentRepository([]),
  );
  await tester.pumpWidget(AppScope(
    documents: env.docs,
    search: LocalDocumentSearch(env.docs),
    people: env.people,
    medicines: env.medicines,
    appointments: env.appointments,
    doseLog: FakeDoseLogRepository([]),
    reminderScheduler: FakeReminderScheduler(),
    picker: picker,
    activePerson: env.active,
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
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
  return env;
}

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(AppNavigationBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

/// The Health (trends) screen is no longer a tab: open it as a page over
/// the home screen, as the records screens do.
Future<void> _openHealth(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(HomeShell))).push(MaterialPageRoute<void>(builder: (_) => const TrendsScreen()));
  await tester.pumpAndSettle();
}

Future<void> _closeHealth(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(TrendsScreen))).pop();
  await tester.pumpAndSettle();
}

/// The PDF preview keeps a spinner going: pump fixed steps, not settle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Review of a newly picked file, as several pages still get straight away
/// (one file is stored first: see analyze_document_test.dart).
Future<void> _addRecordFor(WidgetTester tester, FakePicker picker) async {
  final context = tester.element(find.byType(TimelineScreen));
  final scope = AppScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  unawaited(Navigator.of(context).push<bool>(MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => ReviewDocumentScreen(
      document: PickedDocument.ownedCopy('/cache/synthetic.pdf', DocumentFileKind.pdf),
      initialPerson: scope.activePerson.value,
      onSaved: (d) async {
        final message = await savedToMessageFor(scope, d.personId, currentL10n);
        messenger.showSnackBar(SnackBar(content: Text(message)));
      },
    ),
  )));
  await _settle(tester);
}

Future<void> _saveRecord(WidgetTester tester) async {
  await tester.enterText(fieldLabelled('Title', type: TextFormField), 'Synthetic report');
  await tester.tap(find.text('Save Record'));
  await _settle(tester);
}

void main() {
  group('ActivePerson', () {
    test('is saved and restored on the next start', () async {
      final store = MemorySecretStore();
      final first = ActivePerson(store);
      await first.load();
      expect(first.value, PersonFilter.all);
      await first.select(const PersonFilter.person(7));

      final restarted = ActivePerson(store);
      await restarted.load();
      expect(restarted.value, const PersonFilter.person(7));

      await restarted.select(PersonFilter.unassigned);
      final again = ActivePerson(store);
      await again.load();
      expect(again.value, PersonFilter.unassigned);
    });

    test('unknown or unreadable values are not settled until the family is known', () async {
      expect(ActivePerson.decode('person:x'), PersonFilter.all);
      expect(ActivePerson.decode(null), PersonFilter.all);
      final store = MemorySecretStore()..failReads = true;
      final active = ActivePerson(store);
      await active.load();
      expect(active.value, PersonFilter.all);
    });

    test('a removed person resets to the first family member (and is saved)', () async {
      final store = MemorySecretStore();
      final active = ActivePerson(store);
      await active.select(const PersonFilter.person(2));
      var heard = 0;
      active.addListener(() => heard++);
      active.reconcile(_family());
      expect(active.value, const PersonFilter.person(2));
      active.reconcile(_family().where((p) => p.id != 2));
      expect(active.value, const PersonFilter.person(1));
      await Future<void>.delayed(Duration.zero);
      expect(heard, 1);
      expect(store.values[ActivePerson.key], 'person:1');
    });
  });

  group('stale stored person: one rule for every tab', () {
    test('resolve: stored member if it exists, else the first member, else Unassigned; never Everyone', () {
      final family = _family();
      expect(ActivePerson.resolve(const PersonFilter.person(9), family), const PersonFilter.person(1));
      expect(ActivePerson.resolve(const PersonFilter.person(9), const []), PersonFilter.unassigned);
      expect(ActivePerson.resolve(const PersonFilter.person(2), family), const PersonFilter.person(2));
      expect(ActivePerson.resolve(PersonFilter.unassigned, family), PersonFilter.unassigned, reason: 'chosen by the user');
      expect(ActivePerson.resolve(PersonFilter.unassigned, const []), PersonFilter.unassigned);
      expect(ActivePerson.resolve(PersonFilter.all, family), const PersonFilter.person(1), reason: 'old "Everyone" value');
      expect(ActivePerson.resolve(PersonFilter.all, const []), PersonFilter.unassigned);
    });

    test('a stored legacy "Everyone" migrates to the default and is saved', () async {
      final store = MemorySecretStore()..values[ActivePerson.key] = 'all';
      final active = ActivePerson(store);
      await active.load();
      active.reconcile(_family());
      expect(active.value, const PersonFilter.person(1));
      expect(store.values[ActivePerson.key], 'person:1');
      await active.select(PersonFilter.all);
      expect(active.value, const PersonFilter.person(1), reason: 'Everyone can never be chosen');
    });

    test('a stored person missing from the database is reset once at start (and saved)', () async {
      // The database was emptied (reinstall) but the OS kept the preference.
      final store = MemorySecretStore()..values[ActivePerson.key] = 'person:9';
      final active = ActivePerson(store);
      await active.load();
      expect(active.value, const PersonFilter.person(9), reason: 'the family is not known yet');
      active.reconcile(const []);
      expect(active.value, PersonFilter.unassigned);
      expect(store.values[ActivePerson.key], 'unassigned');
    });

    test('the family list arriving before the preference is applied when it loads', () async {
      final store = MemorySecretStore()..values[ActivePerson.key] = 'person:9';
      final active = ActivePerson(store);
      active.reconcile(_family());
      await active.load();
      expect(active.value, const PersonFilter.person(1));
      expect(store.values[ActivePerson.key], 'person:1');
    });

    test('a stored Unassigned is kept, with or without a family', () async {
      final store = MemorySecretStore()..values[ActivePerson.key] = 'unassigned';
      final fresh = ActivePerson(store);
      await fresh.load();
      fresh.reconcile(const []);
      expect(fresh.value, PersonFilter.unassigned);

      final store2 = MemorySecretStore()..values[ActivePerson.key] = 'unassigned';
      final kept = ActivePerson(store2);
      await kept.load();
      kept.reconcile(_family());
      expect(kept.value, PersonFilter.unassigned);
    });

    Future<void> expectEverywhere(WidgetTester tester, String name) async {
      await _tab(tester, 'Today');
      expect(find.byKey(const ValueKey('familyChip-all')), findsNothing);
      expect(find.text('Everyone'), findsNothing);
      await _tab(tester, 'Records');
      expect(find.text('Viewing: $name'), findsOneWidget);
      expect(find.text('Viewing: Everyone'), findsNothing);
      expect(find.text('Viewing: Unknown'), findsNothing);
      await _openHealth(tester);
      expect(find.textContaining('Viewing: Everyone'), findsNothing);
      expect(find.textContaining('Viewing: Unknown'), findsNothing);
      await _closeHealth(tester);
    }

    testWidgets('stored person no longer exists and no family: every tab shows Unassigned', (tester) async {
      final store = MemorySecretStore()..values[ActivePerson.key] = 'person:9';
      final active = ActivePerson(store);
      await active.load();
      // As main.dart: the family list reconciles the active person centrally.
      final people = FakePersonRepository([]);
      active.reconcile(const []);
      await _pump(tester, active: active, people: people, docs: [doc(1, 'Synthetic lab', DateTime(2026, 9, 1))]);
      await expectEverywhere(tester, 'Unassigned');
      expect(store.values[ActivePerson.key], 'unassigned');
      await _tab(tester, 'Today');
      expect(find.byKey(const ValueKey('familyChip-unassigned')), findsOneWidget,
          reason: 'with no family members Unassigned is offered');
    });

    testWidgets('a stale person caught by a screen (no central list yet) is the first member on every tab',
        (tester) async {
      final store = MemorySecretStore()..values[ActivePerson.key] = 'person:9';
      final active = ActivePerson(store);
      await active.load();
      await _pump(tester, active: active);
      await expectEverywhere(tester, 'Kanimozhi');
      expect(store.values[ActivePerson.key], 'person:1');
    });
  });

  group('Everyone is never offered', () {
    for (final locale in [AppLanguages.english, AppLanguages.tamil]) {
      testWidgets('${locale.languageCode}: no Everyone on any main tab or person selector', (tester) async {
        final l = lookupAppLocalizations(locale);
        final everyone = locale == AppLanguages.english ? 'Everyone' : 'அனைவரும்';
        await _pump(tester, locale: locale, docs: [
          doc(1, 'Synthetic lab', DateTime(2026, 9, 1), personId: 1),
          doc(2, 'Loose report', DateTime(2026, 9, 2)),
        ]);
        for (final tab in [l.navToday, l.navRecords, l.navReminders]) {
          await _tab(tester, tab);
          expect(find.textContaining(everyone), findsNothing, reason: tab);
          if (activePersonPill.evaluate().isNotEmpty) {
            await tester.tap(activePersonPill.first);
            await tester.pumpAndSettle();
            final sheet = find.byType(BottomSheet);
            expect(find.descendant(of: sheet, matching: find.textContaining(everyone)), findsNothing, reason: tab);
            expect(find.descendant(of: sheet, matching: find.text(l.peopleUnassigned)), findsOneWidget,
                reason: '$tab: an unassigned record exists');
            Navigator.of(tester.element(sheet)).pop();
            await tester.pumpAndSettle();
          }
        }
        // The trends screen (no longer a tab) never offers Everyone either.
        await _openHealth(tester);
        expect(find.textContaining(everyone), findsNothing, reason: 'trends');
        await _closeHealth(tester);
        // Today's Family chips: members and Unassigned only.
        await _tab(tester, l.navToday);
        expect(find.byKey(const ValueKey('familyChip-all')), findsNothing);
        expect(find.byKey(const ValueKey('familyChip-unassigned')), findsOneWidget);
      });
    }
  });

  group('one person for every tab', () {
    testWidgets('choosing a person on Records changes Today, Medicines and the trends screen', (tester) async {
      final store = MemorySecretStore();
      final active = ActivePerson(store);
      await _pump(tester, active: active);
      expect(find.text('Today'), findsWidgets);

      await _tab(tester, 'Records');
      expect(find.text('Viewing: Kanimozhi'), findsOneWidget, reason: 'default: the first family member');
      await switchPerson(tester, 'Test Son');
      expect(find.text('Records — Test Son'), findsOneWidget);
      expect(find.text('Viewing: Test Son'), findsOneWidget);
      expect(store.values[ActivePerson.key], 'person:2');

      await _tab(tester, 'Today');
      expect(find.text('Today — Test Son'), findsOneWidget);
      await _tab(tester, 'Reminders');
      expect(find.text('Viewing: Test Son'), findsOneWidget);
      await _openHealth(tester);
      expect(find.text('Viewing: Test Son'), findsOneWidget);
      await _closeHealth(tester);

      // Back to Kanimozhi from another tab: Records follows.
      await switchPerson(tester, 'Kanimozhi');
      await _tab(tester, 'Records');
      expect(find.text('Viewing: Kanimozhi'), findsOneWidget);
      expect(find.text('Records — Kanimozhi'), findsOneWidget);
    });

    for (final locale in [AppLanguages.english, AppLanguages.tamil]) {
      testWidgets('${locale.languageCode} 360dp 1.6x: the Viewing pill is at the end (right) on every main tab but Today',
          (tester) async {
        final l = lookupAppLocalizations(locale);
        await _pump(tester, size: const Size(360, 1600), textScale: 1.6, locale: locale);
        // Today chooses the person on its Family card instead of the pill.
        await _tab(tester, l.navToday);
        expect(find.byKey(const ValueKey('activePersonPill')), findsNothing);
        final add = find.byKey(const ValueKey('todayAddMember'));
        expect(tester.getRect(add).right, lessThanOrEqualTo(360 - AppSpacing.screen));
        expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
        expect(find.byKey(const ValueKey('familyChip-all')), findsNothing);
        expect(find.byKey(const ValueKey('familyChip-1')), findsOneWidget);
        expect(tester.takeException(), isNull);
        for (final tab in [l.navRecords, l.navReminders]) {
          await _tab(tester, tab);
          final pill = find.byKey(const ValueKey('activePersonPill'));
          expect(pill, findsOneWidget, reason: tab);
          final rect = tester.getRect(pill);
          expect(rect.right, moreOrLessEquals(360 - AppSpacing.screen, epsilon: 0.5), reason: tab);
          expect(rect.height, greaterThanOrEqualTo(48), reason: tab);
          final appBar = tester.getRect(find.byType(AppBar).hitTestable().first);
          if (tab == l.navReminders) {
            // Reminders: on the title row, right of "Reminders".
            expect(rect.top >= appBar.top && rect.bottom <= appBar.bottom, isTrue, reason: '$tab: on the title row');
          } else {
            expect(rect.top, greaterThanOrEqualTo(appBar.bottom), reason: '$tab: under the title, on its own row');
          }
          expect(tester.takeException(), isNull, reason: tab);
        }
      });
    }

    testWidgets('the active person survives a restart', (tester) async {
      final store = MemorySecretStore();
      await ActivePerson(store).select(const PersonFilter.person(1));
      final restarted = ActivePerson(store);
      await restarted.load();
      await _pump(tester, active: restarted);
      expect(find.text('Today — Kanimozhi'), findsOneWidget);
    });

    testWidgets('removing the active person goes to the first family member', (tester) async {
      final active = ActivePerson.inMemory();
      await active.select(const PersonFilter.person(2));
      final env = await _pump(tester, active: active, home: const TimelineScreen());
      expect(find.text('Viewing: Test Son'), findsOneWidget);

      await env.people.delete(2);
      await _settle(tester);
      expect(active.value, const PersonFilter.person(1));
      expect(find.text('Viewing: Kanimozhi'), findsOneWidget);
    });

    testWidgets('the switcher sheet lists people with relation, Unassigned only when needed, and add', (tester) async {
      Finder inSheet(String t) => find.descendant(of: find.byType(BottomSheet), matching: find.text(t));
      // Every record has a person: no Unassigned choice.
      await _pump(tester, home: const TimelineScreen());
      await tester.tap(activePersonPill);
      await _settle(tester);
      expect(inSheet('Unassigned'), findsNothing);
      expect(inSheet('Everyone'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await _settle(tester);
      await tester.pumpWidget(const SizedBox()); // a fresh screen for the new repositories

      await _pump(tester, home: const TimelineScreen(), docs: [
        doc(1, 'Synthetic lab', DateTime(2026, 9, 1), personId: 1),
        doc(2, 'Loose report', DateTime(2026, 9, 2)),
      ]);
      await tester.tap(activePersonPill);
      await _settle(tester);
      expect(find.text('Whose records to show?'), findsOneWidget);
      expect(inSheet('Everyone'), findsNothing);
      expect(inSheet('Kanimozhi'), findsOneWidget);
      expect(inSheet('Daughter'), findsOneWidget);
      expect(inSheet('Unassigned'), findsOneWidget, reason: 'an unassigned record exists');
      await tester.tap(find.text('Add family member'));
      await _settle(tester);
      await tester.enterText(fieldLabelled('Name'), 'Test Mother');
      await tester.tap(find.text('Save'));
      await _settle(tester);
      expect(find.text('Viewing: Test Mother'), findsOneWidget);
    });
  });

  group('new records are for the active person', () {
    testWidgets('Kanimozhi active: review shows "For: Kanimozhi" and saves for her', (tester) async {
      final picker = FakePicker();
      final active = ActivePerson.inMemory();
      await active.select(const PersonFilter.person(1));
      final env = await _pump(tester, home: const TimelineScreen(), active: active, picker: picker);

      await _addRecordFor(tester, picker);
      expect(find.text('For: Kanimozhi'), findsOneWidget);
      expect(find.text('Who is this for?'), findsNothing);
      // Nothing was read, so no name to compare: the preselected active
      // person must be confirmed (it is never evidence by itself).
      expect(find.text('Patient name not found on the document'), findsOneWidget);
      await tester.tap(find.text('This is for Kanimozhi'));
      await _settle(tester);
      await _saveRecord(tester);

      expect(env.docs.imports.single.personId, 1);
      expect(find.text("Saved to Kanimozhi's records"), findsOneWidget);
    });

    testWidgets('"For" can be changed before saving', (tester) async {
      final picker = FakePicker();
      final active = ActivePerson.inMemory();
      await active.select(const PersonFilter.person(1));
      final env = await _pump(tester, home: const TimelineScreen(), active: active, picker: picker);

      await _addRecordFor(tester, picker);
      await tester.tap(find.text('For: Kanimozhi'));
      await _settle(tester);
      await tester.tap(find.text('Test Son (Son)'));
      await _settle(tester);
      expect(find.text('For: Test Son'), findsOneWidget);
      await _saveRecord(tester);
      expect(env.docs.imports.single.personId, 2);
      // Saving does not change whose records are shown.
      expect(active.value, const PersonFilter.person(1));
    });

    testWidgets('Unassigned active: asks "Who is this for?"; the choice is saved', (tester) async {
      final picker = FakePicker();
      final active = ActivePerson.inMemory();
      await active.select(PersonFilter.unassigned);
      final env = await _pump(tester, home: const TimelineScreen(), picker: picker, active: active);

      await _addRecordFor(tester, picker);
      expect(find.text('Who is this for?'), findsOneWidget);
      expect(find.text('Not sure — decide later'), findsOneWidget);
      await tester.tap(find.text('Test Son (Son)'));
      await _settle(tester);
      expect(find.text('Who is this for?'), findsNothing);
      expect(find.text('For: Test Son'), findsOneWidget);
      await _saveRecord(tester);
      expect(env.docs.imports.single.personId, 2);
      expect(find.text("Saved to Test Son's records"), findsOneWidget);
    });

    testWidgets('"Not sure — decide later" saves it unassigned, and says so', (tester) async {
      final picker = FakePicker();
      final active = ActivePerson.inMemory();
      await active.select(PersonFilter.unassigned);
      final env = await _pump(tester, home: const TimelineScreen(), picker: picker, active: active);

      await _addRecordFor(tester, picker);
      await tester.tap(find.text('Not sure — decide later'));
      await _settle(tester);
      expect(find.text('For: Unassigned'), findsOneWidget);
      await _saveRecord(tester);
      expect(env.docs.imports.single.personId, isNull);
      expect(find.text('Saved · not assigned to anyone yet'), findsOneWidget);
    });

    testWidgets('Save file only also uses the active person', (tester) async {
      final picker = FakePicker();
      final active = ActivePerson.inMemory();
      await active.select(const PersonFilter.person(1));
      final env = await _pump(tester, home: const TimelineScreen(), active: active, picker: picker);

      await _addRecordFor(tester, picker);
      await tester.tap(find.text('This is for Kanimozhi'));
      await _settle(tester);
      await tester.tap(find.textContaining('Save file only'));
      await _settle(tester);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.textContaining('Save file only')));
      await _settle(tester);
      expect(env.docs.imports.single.personId, 1);
      expect(find.text("Saved to Kanimozhi's records"), findsOneWidget);
    });
  });

  group('other things added default to the active person', () {
    Future<void> tapVisible(WidgetTester tester, Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    testWidgets('a medicine added by hand is for the active person', (tester) async {
      final active = ActivePerson.inMemory();
      await active.select(const PersonFilter.person(2));
      final env = await _pump(tester, home: const MedicinesScreen(), active: active);
      expect(find.text('Viewing: Test Son'), findsOneWidget);

      await tapVisible(tester, find.text('Add a medicine').first);
      await tester.enterText(fieldLabelled('Medicine'), 'Synthetic tablet');
      // The Morning tile asks for the exact time.
      await tapVisible(tester, find.text('Morning').last);
      await pickTimeInPicker(tester, 7, 15);
      await tapVisible(tester, find.text('Save'));
      expect(env.medicines.plans.single.personId, 2);
      expect(env.medicines.plans.single.times, const [DoseTime(7, 15)]);
    });

    testWidgets('a new appointment is for the active person', (tester) async {
      final active = ActivePerson.inMemory();
      await active.select(const PersonFilter.person(1));
      final env = await _pump(tester, home: const AppointmentsScreen(), active: active);

      await tapVisible(tester, find.text('Schedule a visit').first);
      expect(find.text('Kanimozhi (Daughter)'), findsOneWidget);
      await tapVisible(tester, find.text('Choose a date'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Save visit'));
      expect(env.appointments.appointments.single.personId, 1);
    });

    testWidgets('emergency card opens on the active person', (tester) async {
      final active = ActivePerson.inMemory();
      await active.select(const PersonFilter.person(2));
      await _pump(tester, home: const EmergencyCardScreen(), active: active);
      expect(find.widgetWithText(ChoiceChip, 'Test Son (Son)'), findsOneWidget);
      expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Test Son (Son)')).selected, isTrue);
    });
  });

  group('unassigned records', () {
    List<MedicalDocument> docs() => [
          doc(1, 'Synthetic lab', DateTime(2026, 9, 1), personId: 1),
          doc(2, 'Loose report A', DateTime(2026, 9, 2)),
          doc(3, 'Loose report B', DateTime(2026, 9, 3)),
          doc(4, 'Loose report C', DateTime(2026, 9, 4)),
        ];

    testWidgets('Unassigned shows only the loose records; Assign moves selected records', (tester) async {
      final active = ActivePerson.inMemory();
      await active.select(PersonFilter.unassigned);
      await _pump(tester, home: const TimelineScreen(), docs: docs(), active: active);
      expect(find.text('Viewing: Unassigned'), findsOneWidget);
      expect(find.text('Synthetic lab'), findsNothing, reason: "Kanimozhi's record is not unassigned");
      expect(find.text('Loose report A'), findsOneWidget);
      expect(find.byKey(const ValueKey('unassignedBanner')), findsNothing, reason: 'no Everyone banner any more');

      final env = await _pump(tester, home: const AssignRecordsScreen(), docs: docs());
      expect(find.text('Assign 0 records'), findsOneWidget);
      await tester.tap(find.text('Loose report A'));
      await tester.tap(find.text('Loose report C'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Assign 2 records'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kanimozhi (Daughter)'));
      await tester.pumpAndSettle();
      expect(env.docs.assignments, [(2, 1), (4, 1)]);
      expect(find.text('2 records assigned to Kanimozhi'), findsOneWidget);
      expect(find.text('Loose report B'), findsOneWidget);
    });

    testWidgets('Assign: a record naming someone else needs the warning and an explicit confirmation',
        (tester) async {
      final env = await _pump(tester, home: const AssignRecordsScreen(), docs: [
        MedicalDocument(
          id: 5,
          type: DocumentType.labReport,
          title: 'Loose report D',
          patientName: 'MRS TESTA',
          fileRef: 'd.pdf',
          fileKind: DocumentFileKind.pdf,
          createdAt: DateTime(2026, 9, 5),
        ),
      ]);
      Future<void> pickKanimozhi() async {
        await tester.tap(find.text('Loose report D'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Assign 1 record'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kanimozhi (Daughter)'));
        await tester.pumpAndSettle();
      }

      await pickKanimozhi();
      expect(find.text('Patient name mismatch'), findsOneWidget);
      expect(find.text('Name on document: MRS TESTA'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(env.docs.assignments, isEmpty, reason: 'never moved silently');

      await tester.tap(find.text('Loose report D')); // clear the selection
      await tester.pumpAndSettle();
      await pickKanimozhi();
      await tester.tap(find.text('Move to Kanimozhi anyway'));
      await tester.pumpAndSettle();
      expect(env.docs.assignments, isEmpty, reason: 'second step still to come');
      await tester.tap(find.text("Yes, it is Kanimozhi's record"));
      await tester.pumpAndSettle();
      expect(env.docs.assignments, [(5, 1)]);
    });

  });

  group('Tamil, large text, 360 dp', () {
    for (final scale in [1.0, 1.6]) {
      testWidgets('switcher and sheet fit at ${scale}x', (tester) async {
        final active = ActivePerson.inMemory();
        await _pump(
          tester,
          home: const TimelineScreen(),
          active: active,
          docs: [doc(1, 'Synthetic lab', DateTime(2026, 9, 1)), doc(2, 'Loose', DateTime(2026, 9, 2))],
          people: FakePersonRepository([
            Person(id: 1, name: 'கனிமொழி செல்வராஜ்', relation: 'மகள்', createdAt: DateTime(2026, 1, 1)),
          ]),
          textScale: scale,
          size: const Size(360, 1600),
          locale: AppLanguages.tamil,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('பார்ப்பது: கனிமொழி செல்வராஜ்'), findsOneWidget);
        expect(find.textContaining('அனைவரும்'), findsNothing);
        await tester.tap(activePersonPill);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('அனைவரும்'), findsNothing);
        await tester.tap(find.text('ஒதுக்கப்படாதவை').last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('பார்ப்பது: ஒதுக்கப்படாதவை'), findsOneWidget);
      });

      testWidgets('review "For" row and "Who is this for?" fit at ${scale}x', (tester) async {
        final picker = FakePicker();
        final active = ActivePerson.inMemory();
        await active.select(PersonFilter.unassigned);
        await _pump(
          tester,
          home: const TimelineScreen(),
          picker: picker,
          active: active,
          people: FakePersonRepository([
            Person(id: 1, name: 'கனிமொழி செல்வராஜ்', relation: 'மகள்', createdAt: DateTime(2026, 1, 1)),
          ]),
          textScale: scale,
          size: const Size(360, 2400),
          locale: AppLanguages.tamil,
        );
        await _addRecordFor(tester, picker);
        expect(tester.takeException(), isNull);
        expect(find.text('இது யாருக்கு?'), findsOneWidget);
        await tester.tap(find.textContaining('கனிமொழி செல்வராஜ்'));
        await _settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('யாருக்கு: கனிமொழி செல்வராஜ்'), findsOneWidget);
      });
    }
  });

  group('one new file is stored first', () {
    Future<void> upload(WidgetTester tester, FakePicker picker) async {
      await tester.tap(find.byType(FloatingActionButton));
      await _settle(tester);
      await tester.tap(find.text('Choose PDF'));
      await tester.pump();
      picker.next.complete(PickedDocument.ownedCopy('/cache/synthetic.pdf', DocumentFileKind.pdf));
      await _settle(tester);
    }

    testWidgets("under the active person, so it shows in that person's list", (tester) async {
      final picker = FakePicker();
      final active = ActivePerson.inMemory();
      await active.select(const PersonFilter.person(1));
      final env = await _pump(tester, home: const TimelineScreen(), active: active, picker: picker);

      await upload(tester, picker);

      expect(env.docs.imports.single.personId, 1);
      expect(find.textContaining("Saved to Kanimozhi's records"), findsOneWidget);
      expect(find.byType(ReviewDocumentScreen), findsNothing);
    });

    testWidgets('unassigned when no one person is active', (tester) async {
      final picker = FakePicker();
      final active = ActivePerson.inMemory();
      await active.select(PersonFilter.unassigned);
      final env = await _pump(tester, home: const TimelineScreen(), active: active, picker: picker);

      await upload(tester, picker);

      expect(env.docs.imports.single.personId, isNull);
      expect(find.textContaining('not assigned to anyone yet'), findsOneWidget);
    });
  });

  testWidgets('savedToMessage names the person or says it is unassigned', (tester) async {
    final l = lookupAppLocalizations(AppLanguages.english);
    expect(savedToMessage(1, _family(), l), "Saved to Kanimozhi's records");
    expect(savedToMessage(null, _family(), l), 'Saved · not assigned to anyone yet');
  });
}
