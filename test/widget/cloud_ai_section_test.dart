import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/processing/application/cloud_consent_preference.dart';
import 'package:medrecords/features/settings/presentation/cloud_ai_section.dart';

import '../helpers/memory_secret_store.dart';

void main() {
  testWidgets('Cloud AI settings section is read-only: explains use, what is sent; no key entry', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: const Scaffold(body: SingleChildScrollView(child: CloudAiSection())),
    ));
    expect(find.textContaining('only when you tap “Read with cloud AI”'), findsOneWidget);
    expect(find.textContaining('What is sent: only the text'), findsOneWidget);
    expect(find.textContaining('The app does not store it.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('API key'), findsNothing);
    expect(find.textContaining('Anthropic'), findsNothing);
  });

  testWidgets('"Ask before sending handwriting" is on by default and can be turned off', (tester) async {
    final store = MemorySecretStore();
    final consent = CloudConsentPreference(store);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: SingleChildScrollView(child: CloudAiSection(consent: consent))),
    ));
    await tester.pumpAndSettle();
    final tile = find.widgetWithText(SwitchListTile, 'Ask before sending handwriting');
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(consent.askEveryTime, isFalse);
    expect(await CloudConsentPreference(store).load(), isFalse, reason: 'remembered on this phone');
  });
}
