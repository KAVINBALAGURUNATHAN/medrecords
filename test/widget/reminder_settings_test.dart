import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

Future<ReminderSettings> pump(WidgetTester tester, Widget home, {MemorySecretStore? store}) async {
  final settings = ReminderSettings(store ?? MemorySecretStore());
  await settings.load();
  final repo = FakeRepository(List.of(sample));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    medicines: FakeMedicinesRepository(),
    reminderScheduler: FakeReminderScheduler(),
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

  testWidgets('Medicines is a main section in the bottom navigation', (tester) async {
    await pump(tester, const HomeShell());
    expect(find.byType(MedicinesScreen), findsNothing);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Medicines')));
    await tester.pumpAndSettle();
    expect(find.byType(MedicinesScreen), findsOneWidget);
  });
}
