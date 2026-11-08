import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/people/domain/patient_identity.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/people/presentation/identity_widgets.dart';
import 'package:medrecords/l10n/l10n.dart';

// Synthetic names only.

void main() {
  final mother = Person(id: 1, name: 'Sample Mother', relation: 'Mother', createdAt: DateTime(2026, 1, 1));

  Future<int> pumpCard(
    WidgetTester tester,
    IdentityStatus status, {
    String? name,
    bool uncertain = false,
    Locale locale = const Locale('en'),
  }) async {
    var confirmed = 0;
    tester.view.physicalSize = const Size(360, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: IdentityCheckCard(
            status: status,
            documentName: name,
            uncertain: uncertain,
            person: mother,
            resolved: false,
            editing: false,
            enabled: true,
            onChooseAnother: () {},
            onAddMember: () {},
            onCancel: () {},
            onConfirmDespite: () {},
            onConfirmPerson: () => confirmed++,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return confirmed;
  }

  testWidgets('an unclear name: "couldn\'t be read clearly", shows what was read, asks to confirm', (tester) async {
    await pumpCard(tester, IdentityStatus.unverified, name: 'T3STA?', uncertain: true);
    expect(find.text("Patient name couldn't be read clearly"), findsOneWidget);
    expect(find.text('Read as: T3STA?'), findsOneWidget);
    expect(find.text('This is for Sample Mother'), findsOneWidget);
    expect(find.text('Assign to another family member'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no name: "not found on the document"', (tester) async {
    await pumpCard(tester, IdentityStatus.unverified);
    expect(find.text('Patient name not found on the document'), findsOneWidget);
    expect(find.textContaining('Read as'), findsNothing);
  });

  testWidgets('Tamil at 360dp, 1.6x: mismatch and unverified cards fit with 48dp buttons', (tester) async {
    for (final status in [IdentityStatus.mismatch, IdentityStatus.unverified]) {
      await pumpCard(tester, status, name: 'MRS TESTA', locale: const Locale('ta'));
      expect(tester.takeException(), isNull, reason: status.name);
      expect(find.text('நோயாளியின் பெயர் பொருந்தவில்லை'), status == IdentityStatus.mismatch ? findsOneWidget : findsNothing);
      for (final b in tester.widgetList<ButtonStyleButton>(find.byWidgetPredicate((w) => w is ButtonStyleButton))) {
        final size = tester.getSize(find.byWidget(b));
        expect(size.height, greaterThanOrEqualTo(48), reason: '$status button');
      }
    }
  });
}
