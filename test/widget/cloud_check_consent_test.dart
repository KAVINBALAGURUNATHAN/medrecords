import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/features/processing/application/cloud_check_settings.dart';
import 'package:medrecords/features/processing/domain/page_verification.dart';
import 'package:medrecords/features/processing/presentation/cloud_check_consent.dart';
import 'package:medrecords/features/settings/presentation/cloud_check_mode_section.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/memory_secret_store.dart';

void main() {
  Widget app(Widget home) => MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLanguages.supported,
        home: home,
      );

  testWidgets('the consent screen explains what is sent and the free tier; agreeing records version and time',
      (tester) async {
    final store = MemorySecretStore();
    final settings = CloudCheckSettings(store);
    {
      await tester.pumpWidget(app(CloudCheckConsentGate(
        settings: settings,
        cloudAvailable: true,
        isUpdate: false,
        child: const Text('HOME'),
      )));
      expect(find.text('HOME'), findsNothing);
      expect(find.text('Cloud check of your documents'), findsOneWidget);
      expect(find.textContaining('Google Gemini'), findsWidgets);
      expect(find.textContaining('the page photo and the text the phone read'), findsOneWidget);
      expect(find.textContaining('free Gemini tier'), findsOneWidget);
      expect(find.textContaining('may still be visible'), findsOneWidget);
      // No way to decline or switch it off.
      expect(find.byType(Switch), findsNothing);
      expect(find.byType(Checkbox), findsNothing);
      await tester.tap(find.text('Agree and continue'));
      await tester.pumpAndSettle();
    }
    expect(find.text('HOME'), findsOneWidget);
    expect(settings.agreed, isTrue);
    expect(settings.agreedAt!.difference(appNow()).abs(), lessThan(const Duration(seconds: 5)), reason: 'appNow()');
    final again = CloudCheckSettings(store);
    await again.load();
    expect(again.agreed, isTrue, reason: 'asked once, remembered on this phone');
    expect(again.agreedAt, settings.agreedAt);
  });

  testWidgets('existing users see it once after the update, titled as new', (tester) async {
    final settings = CloudCheckSettings.memory();
    await tester.pumpWidget(app(CloudCheckConsentGate(
      settings: settings,
      cloudAvailable: true,
      isUpdate: true,
      child: const Text('HOME'),
    )));
    expect(find.text('New: cloud check of your documents'), findsOneWidget);
  });

  testWidgets('builds without the cloud service never show it', (tester) async {
    await tester.pumpWidget(app(CloudCheckConsentGate(
      settings: CloudCheckSettings.memory(),
      cloudAvailable: false,
      isUpdate: true,
      child: const Text('HOME'),
    )));
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('developer option: mode defaults to Balanced and can be changed', (tester) async {
    final store = MemorySecretStore();
    final settings = CloudCheckSettings(store);
    await settings.load();
    expect(settings.mode, VerificationMode.balanced);
    await tester.pumpWidget(app(Scaffold(body: SingleChildScrollView(child: CloudCheckModeSection(settings: settings)))));
    await tester.tap(find.byKey(const ValueKey('cloudCheckMode:high')));
    await tester.pumpAndSettle();
    expect(settings.mode, VerificationMode.high);
    final again = CloudCheckSettings(store);
    await again.load();
    expect(again.mode, VerificationMode.high);
  });
}
