import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/onboarding/application/onboarding_settings.dart';
import 'package:medrecords/features/onboarding/presentation/onboarding_gate.dart';
import 'package:medrecords/features/onboarding/presentation/onboarding_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/security/application/app_lock_controller.dart';
import 'package:medrecords/features/security/presentation/security_scope.dart';

import '../helpers/fake_security.dart';
import '../helpers/memory_secret_store.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;
import '../helpers/field_finders.dart';

const _home = 'HOME SCREEN';

/// Pumps the gate in front of a stand-in home screen. Synthetic data only.
Future<OnboardingSettings> pumpGate(
  WidgetTester tester, {
  required MemorySecretStore store,
  List<MedicalDocument> docs = const [],
  FakePersonRepository? people,
  AppLockController? lock,
  double textScale = 1,
}) async {
  final settings = OnboardingSettings(store);
  await settings.load();
  final repo = FakeRepository(List.of(docs));
  Widget home = OnboardingGate(settings: settings, child: const Scaffold(body: Text(_home)));
  if (lock != null) home = SecurityScope(lock: lock, child: home);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: people ?? FakePersonRepository(),
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return settings;
}

Future<void> next(WidgetTester tester) async {
  await tester.tap(find.text('Next'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> toSetupPage(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await next(tester);
  }
  expect(find.text(OnboardingText.setupTitle), findsOneWidget);
}

void main() {
  testWidgets('shows on first launch; Skip finishes it and it does not come back', (tester) async {
    final store = MemorySecretStore();
    await pumpGate(tester, store: store);
    expect(find.text(OnboardingText.welcomeTitle), findsOneWidget);
    expect(find.text(_home), findsNothing);

    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(find.text(_home), findsOneWidget);
    expect(store.values[OnboardingSettings.doneKey], 'true');

    // Next launch.
    await tester.pumpWidget(const SizedBox());
    await pumpGate(tester, store: store);
    expect(find.text(_home), findsOneWidget);
    expect(find.text(OnboardingText.welcomeTitle), findsNothing);
  });

  testWidgets('the app shows onboarding first, then the timeline', (tester) async {
    final settings = OnboardingSettings(MemorySecretStore());
    await settings.load();
    final repo = FakeRepository([]);
    await tester.pumpWidget(AppScope(
      documents: repo,
      search: LocalDocumentSearch(repo),
      child: MedRecordsApp(onboarding: settings),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(OnboardingText.welcomeTitle), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Your medical history'), findsOneWidget);
  });

  testWidgets('walks through every page; Get started finishes it', (tester) async {
    final store = MemorySecretStore();
    await pumpGate(tester, store: store);
    expect(find.text(OnboardingText.welcomeTitle), findsOneWidget);
    await next(tester);
    expect(find.text(OnboardingText.privateTitle), findsOneWidget);
    expect(find.text(OnboardingText.privateBody), findsOneWidget);
    await next(tester);
    expect(find.text(OnboardingText.adviceTitle), findsOneWidget);
    expect(find.textContaining('does not diagnose'), findsOneWidget);
    await next(tester);
    expect(find.text('Get started'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pump();
    expect(find.text(_home), findsOneWidget);
    expect(store.values[OnboardingSettings.doneKey], 'true');
  });

  testWidgets('private-by-design copy matches the default build (nothing uploaded)', (tester) async {
    expect(OnboardingText.privateBody, contains('stored only on this phone, encrypted'));
    expect(OnboardingText.privateBody, contains('nothing is uploaded'));
  });

  testWidgets('existing users with records skip onboarding automatically', (tester) async {
    final store = MemorySecretStore();
    await pumpGate(tester, store: store, docs: [doc(1, 'Lab Report', DateTime(2026, 10, 1))]);
    expect(find.text(_home), findsOneWidget);
    expect(find.text(OnboardingText.welcomeTitle), findsNothing);
    expect(store.values[OnboardingSettings.doneKey], 'true');
  });

  testWidgets('system back goes to the previous page', (tester) async {
    await pumpGate(tester, store: MemorySecretStore());
    await next(tester);
    await next(tester);
    expect(find.text(OnboardingText.adviceTitle), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(OnboardingText.privateTitle), findsOneWidget);
  });

  testWidgets('Add me creates a person with relation Me', (tester) async {
    final people = FakePersonRepository();
    await pumpGate(tester, store: MemorySecretStore(), people: people);
    await toSetupPage(tester);
    await tester.enterText(fieldLabelled('Your name (optional)'), 'Test Self');
    await tester.tap(find.text('Add me'));
    await tester.pump();
    expect(people.people, hasLength(1));
    expect(people.people.single.name, 'Test Self');
    expect(people.people.single.relation, 'Me');
    expect(find.text('Added Test Self (Me)'), findsOneWidget);
  });

  testWidgets('Add me without a name adds "Me"; Get started does not add twice', (tester) async {
    final people = FakePersonRepository();
    await pumpGate(tester, store: MemorySecretStore(), people: people);
    await toSetupPage(tester);
    await tester.tap(find.text('Add me'));
    await tester.pump();
    await tester.tap(find.text('Get started'));
    await tester.pump();
    expect(people.people.map((p) => (p.name, p.relation)), [('Me', 'Me')]);
    expect(find.text(_home), findsOneWidget);
  });

  testWidgets('a typed name is saved on Get started', (tester) async {
    final people = FakePersonRepository();
    await pumpGate(tester, store: MemorySecretStore(), people: people);
    await toSetupPage(tester);
    await tester.enterText(fieldLabelled('Your name (optional)'), 'Test Self');
    await tester.tap(find.text('Get started'));
    await tester.pump();
    expect(people.people.single.relation, 'Me');
  });

  testWidgets('no "Add me" when someone with relation Me exists', (tester) async {
    final people = FakePersonRepository([
      Person(id: 1, name: 'Test Self', relation: 'me', createdAt: DateTime(2026, 1, 1)),
    ]);
    await pumpGate(tester, store: MemorySecretStore(), people: people);
    await toSetupPage(tester);
    expect(find.text('Add me'), findsNothing);
    expect(find.text(OnboardingText.setupDoneBody), findsOneWidget);
  });

  group('app lock', () {
    late FakeAuthenticator auth;
    late AppLockController lock;

    setUp(() async {
      auth = FakeAuthenticator();
      lock = AppLockController(
        settingsStore: MemorySecretStore(),
        authenticator: auth,
        secureWindow: FakeSecureWindow(),
        coverWhenInactive: false,
      );
      await lock.load();
    });

    testWidgets('Turn on app lock runs the lock setup flow', (tester) async {
      await pumpGate(tester, store: MemorySecretStore(), lock: lock);
      await toSetupPage(tester);
      await tester.ensureVisible(find.text('Turn on app lock'));
      await tester.tap(find.text('Turn on app lock'));
      await tester.pump();
      expect(auth.calls, 1);
      expect(lock.enabled, isTrue);
      expect(find.text('App lock is on'), findsOneWidget);
    });

    testWidgets('without a screen lock it explains instead of turning on', (tester) async {
      auth.available = false;
      await pumpGate(tester, store: MemorySecretStore(), lock: lock);
      await toSetupPage(tester);
      await tester.ensureVisible(find.text('Turn on app lock'));
      await tester.tap(find.text('Turn on app lock'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Set up a screen lock first'), findsOneWidget);
      expect(lock.enabled, isFalse);
    });

    testWidgets('no app lock button without the lock service', (tester) async {
      await pumpGate(tester, store: MemorySecretStore());
      await toSetupPage(tester);
      expect(find.text('Turn on app lock'), findsNothing);
    });
  });

  testWidgets('1.6x text on a small phone: every page fits, targets are 48dp', (tester) async {
    tester.view.physicalSize = const Size(720, 1280); // 360 x 640 dp
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final lock = AppLockController(
      settingsStore: MemorySecretStore(),
      authenticator: FakeAuthenticator(),
      secureWindow: FakeSecureWindow(),
      coverWhenInactive: false,
    );
    await lock.load();
    await pumpGate(tester, store: MemorySecretStore(), lock: lock, textScale: 1.6);
    for (var i = 0; i < 3; i++) {
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.widgetWithText(TextButton, 'Skip')).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(find.widgetWithText(FilledButton, 'Next')).height, greaterThanOrEqualTo(48));
      await next(tester);
    }
    expect(find.text(OnboardingText.setupTitle), findsOneWidget);
    await tester.ensureVisible(find.text('Turn on app lock'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.widgetWithText(OutlinedButton, 'Add me')).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(find.byTooltip('Back')).height, greaterThanOrEqualTo(48));
  });
}
