import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/home/presentation/app_navigation_bar.dart';
import 'package:medrecords/app.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/utils/clock_time.dart';
import 'package:medrecords/core/utils/date_format.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/onboarding/application/onboarding_settings.dart';
import 'package:medrecords/features/settings/application/language_settings.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/memory_secret_store.dart';
import '../widget/ui_flow_test.dart' show FakePersonRepository, FakeRepository;

/// The whole app (no onboarding unless given) with a language setting.
Future<LanguageSettings> pumpApp(
  WidgetTester tester, {
  required MemorySecretStore store,
  OnboardingSettings? onboarding,
  bool allTabs = false,
}) async {
  final language = LanguageSettings(store);
  await language.load();
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  final repo = FakeRepository([]);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(),
    language: language,
    medicines: allTabs ? FakeMedicinesRepository() : null,
    doseLog: allTabs ? FakeDoseLogRepository() : null,
    appointments: allTabs ? FakeAppointmentRepository() : null,
    child: MedRecordsApp(onboarding: onboarding),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return language;
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  group('LanguageSettings', () {
    tearDown(() => setCurrentLocale(AppLanguages.english));

    test('English by default; the choice is saved and loaded again', () async {
      final store = MemorySecretStore();
      final settings = LanguageSettings(store);
      await settings.load();
      expect(settings.locale, AppLanguages.english);
      await settings.setLocale(AppLanguages.tamil);
      expect(store.values[LanguageSettings.key], 'ta');
      expect(currentL10n.localeName, 'ta');

      final again = LanguageSettings(store);
      await again.load();
      expect(again.locale, AppLanguages.tamil);
    });

    test('an unreadable or unknown value falls back to English', () async {
      final store = MemorySecretStore()..values[LanguageSettings.key] = 'xx';
      final settings = LanguageSettings(store);
      await settings.load();
      expect(settings.locale, AppLanguages.english);
      store.failReads = true;
      await settings.load();
      expect(settings.locale, AppLanguages.english);
    });
  });

  testWidgets('Settings → Language → தமிழ் switches the app at once and is remembered', (tester) async {
    final store = MemorySecretStore();
    await pumpApp(tester, store: store);
    expect(find.text('Records'), findsWidgets);

    await tester.tap(find.text('More'));
    await settle(tester);
    // More has its own language row too.
    expect(find.text('Language / மொழி'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await settle(tester);

    // First section of Settings.
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.text('Language / மொழி'));
    await settle(tester);
    // Each option in its own script.
    expect(find.text('தமிழ் (Tamil)'), findsOneWidget);
    await tester.tap(find.text('தமிழ் (Tamil)'));
    await settle(tester);

    // No restart: the open screen is already in Tamil.
    expect(find.text('அமைப்புகள்'), findsOneWidget);
    expect(find.text('தமிழ்'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    expect(store.values[LanguageSettings.key], 'ta');

    // Back on the home screen the tabs are in Tamil.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('பதிவுகள்'), findsWidgets);
    expect(find.text('மேலும்'), findsWidgets);

    // Next start: still Tamil.
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, store: store);
    expect(find.text('பதிவுகள்'), findsWidgets);

    // And back to English.
    await tester.tap(find.text('மேலும்'));
    await settle(tester);
    await tester.tap(find.text('Language / மொழி'));
    await settle(tester);
    await tester.tap(find.text('English'));
    await settle(tester);
    expect(find.text('More'), findsWidgets);
    expect(store.values[LanguageSettings.key], 'en');
  });

  testWidgets('first onboarding page has an English | தமிழ் toggle', (tester) async {
    final store = MemorySecretStore();
    final onboarding = OnboardingSettings(store);
    await onboarding.load();
    await pumpApp(tester, store: store, onboarding: onboarding);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('தமிழ்'));
    await settle(tester);
    expect(find.text('தவிர்'), findsOneWidget);
    expect(find.text('அடுத்து'), findsOneWidget);
    expect(store.values[LanguageSettings.key], 'ta');

    // Not on the following pages.
    await tester.tap(find.text('அடுத்து'));
    await settle(tester);
    expect(find.text('English'), findsNothing);
  });

  for (final scale in [1.0, 1.6]) {
    testWidgets('five Tamil tabs fit at 360 dp, text ${scale}x', (tester) async {
      tester.view.physicalSize = const Size(360, 780) * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final store = MemorySecretStore()..values[LanguageSettings.key] = 'ta';
      await pumpApp(tester, store: store, allTabs: true);
      await settle(tester);
      for (final label in ['இன்று', 'பதிவுகள்', 'நினைவூட்டல்', 'உடல்நலம்', 'மேலும்']) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      expect(tester.takeException(), isNull);
      // Each label fits its tab (no clipping into the neighbour).
      final bar = tester.getRect(find.byType(AppNavigationBar));
      for (final label in ['இன்று', 'பதிவுகள்', 'நினைவூட்டல்', 'உடல்நலம்', 'மேலும்']) {
        final r = tester.getRect(find.descendant(of: find.byType(AppNavigationBar), matching: find.text(label)).first);
        expect(r.width, lessThanOrEqualTo(bar.width / 5 + 0.5), reason: label);
        expect(r.left, greaterThanOrEqualTo(bar.left - 0.5), reason: label);
        expect(r.right, lessThanOrEqualTo(bar.right + 0.5), reason: label);
      }
    });
  }

  group('dates, times and plurals', () {
    tearDown(() => setCurrentLocale(AppLanguages.english));

    test('English dates are unchanged', () {
      final d = DateTime(2026, 9, 28);
      expect(formatLongDate(d), '28 September 2026');
      expect(formatShortDate(d), '28 Sep 2026');
      expect(formatDayMonth(d), '28 Sep');
      expect(formatMonthYear(d), 'September 2026');
      expect(formatClockTime12('16:30'), '4:30 PM');
      expect(formatClockTime12('00:05'), '12:05 AM');
    });

    test('Tamil month names and times', () {
      setCurrentLocale(AppLanguages.tamil);
      final d = DateTime(2026, 10, 2);
      expect(formatLongDate(d), contains('அக்டோபர்'));
      expect(formatLongDate(d), contains('2026'));
      expect(formatMonthYear(d), contains('அக்டோபர்'));
      expect(formatClockTime12('16:30'), 'பிற்பகல் 4:30');
      expect(formatClockTime12('09:00'), 'முற்பகல் 9:00');
      // An explicit locale wins over the setting.
      expect(formatLongDate(d, locale: 'en'), '2 October 2026');
    });

    test('relative days, English and Tamil', () {
      final now = DateTime(2026, 10, 2, 9);
      expect(relativeDay(DateTime(2026, 10, 8), now: now), 'In 6 days');
      expect(relativeDay(DateTime(2026, 9, 29), now: now), '3 days ago');
      expect(relativeDay(DateTime(2026, 10, 3), now: now), 'Tomorrow');
      final ta = lookupAppLocalizations(AppLanguages.tamil);
      expect(relativeDay(DateTime(2026, 10, 8), now: now, l10n: ta), 'இன்னும் 6 நாட்களில்');
      expect(relativeDay(DateTime(2026, 10, 3), now: now, l10n: ta), 'நாளை');
      expect(relativeDay(DateTime(2026, 10, 2), now: now, l10n: ta), 'இன்று');
    });
  });
}
