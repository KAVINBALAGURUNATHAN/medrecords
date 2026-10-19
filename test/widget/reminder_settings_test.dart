import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/home/presentation/app_navigation_bar.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/medicines/application/reminder_settings.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/settings/presentation/settings_screen.dart';
import 'package:medrecords/features/home/presentation/home_shell.dart';

import '../helpers/fake_medicines.dart';
import '../helpers/memory_secret_store.dart';
import 'ui_flow_test.dart' show FakeRepository, sample;

Future<ReminderSettings> pump(WidgetTester tester, Widget home,
    {MemorySecretStore? store, FakeReminderScheduler? scheduler}) async {
  final settings = ReminderSettings(store ?? MemorySecretStore());
  await settings.load();
  final repo = FakeRepository(List.of(sample));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    medicines: FakeMedicinesRepository(),
    reminderScheduler: scheduler ?? FakeReminderScheduler(),
    reminderSettings: settings,
    child: MaterialApp(theme: AppTheme.light(), home: home),
  ));
  await tester.pumpAndSettle();
  return settings;
}

void main() {
  testWidgets('medicine names in notifications are off by default and can be turned on', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = MemorySecretStore();
    final settings = await pump(tester, const SettingsScreen(), store: store);

    expect(settings.showNames, isFalse);
    final tile = find.widgetWithText(SwitchListTile, 'Show medicine names in notifications');
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
    expect(find.textContaining('Time for a medicine. Open the app to see which.'), findsOneWidget);

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(settings.showNames, isTrue);
    expect(await store.read('reminders.show_names'), 'true');

    final reloaded = ReminderSettings(store);
    await reloaded.load();
    expect(reloaded.showNames, isTrue);
  });

  testWidgets('automatic reminders from new documents: off by default, can be turned on', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = MemorySecretStore();
    final settings = await pump(tester, const SettingsScreen(), store: store);
    expect(settings.autoFromDocuments, isFalse);
    final tile = find.widgetWithText(SwitchListTile, 'Set reminders automatically from new documents');
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(settings.autoFromDocuments, isTrue);
    expect(await store.read('reminders.auto_from_documents'), 'true');
    final reloaded = ReminderSettings(store);
    await reloaded.load();
    expect(reloaded.autoFromDocuments, isTrue);
    expect(reloaded.showNames, isFalse);
  });

  testWidgets('Reminders (medicines and general) is a main section in the bottom navigation', (tester) async {
    await pump(tester, const HomeShell());
    expect(find.byType(MedicinesScreen), findsNothing);
    await tester.tap(find.descendant(of: find.byType(AppNavigationBar), matching: find.text('Reminders')));
    await tester.pumpAndSettle();
    expect(find.byType(MedicinesScreen), findsOneWidget);
  });

  testWidgets('alarm mode: off by default; permission is asked only when the user turns it on', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final store = MemorySecretStore();
    final scheduler = FakeReminderScheduler();
    final settings = await pump(tester, const SettingsScreen(), store: store, scheduler: scheduler);
    expect(settings.alarmMode, isFalse);
    expect(scheduler.alarmPermissionRequests, 0, reason: 'never at launch');
    final tile = find.widgetWithText(SwitchListTile, 'Alarm mode for medicines');
    await tester.ensureVisible(tile);
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);

    // Explained first; Cancel changes nothing and asks for nothing.
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('Turn on alarm mode?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(settings.alarmMode, isFalse);
    expect(scheduler.alarmPermissionRequests, 0);

    await tester.tap(tile);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();
    expect(settings.alarmMode, isTrue);
    expect(scheduler.alarmPermissionRequests, 1);
    expect(await store.read('reminders.alarm_mode'), 'true');

    // Turning it off asks for nothing.
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(settings.alarmMode, isFalse);
    expect(scheduler.alarmPermissionRequests, 1);

    // Refused: stays on, with a note on how to allow it.
    scheduler.allow = false;
    await tester.tap(tile);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();
    expect(settings.alarmMode, isTrue);
    expect(find.textContaining('has not allowed full-screen alerts'), findsOneWidget);
  });
}
