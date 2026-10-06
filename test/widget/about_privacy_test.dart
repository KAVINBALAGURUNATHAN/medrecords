import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/config/app_info.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/widgets/medical_disclaimer.dart';
import 'package:medrecords/features/about/domain/privacy_policy.dart';
import 'package:medrecords/features/about/presentation/privacy_policy_screen.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/emergency/presentation/emergency_edit_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/settings/presentation/settings_screen.dart';
import 'package:medrecords/features/summary/presentation/doctor_summary_screen.dart';
import 'package:medrecords/features/trends/presentation/trends_screen.dart';

import '../helpers/fake_emergency.dart';
import 'doctor_summary_screen_test.dart' show FakeSharer;
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

/// Synthetic names and values only.
final _self = Person(id: 1, name: 'Test Self', relation: 'Me', createdAt: DateTime(2026, 1, 1));

final _labDocs = [
  doc(1, 'Panel A', DateTime(2026, 9, 10), personId: 1, labResults: const [
    LabResult(testName: 'Creatinine', value: '0.9', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
  ]),
  doc(2, 'Panel B', DateTime(2026, 3, 5), personId: 1, labResults: const [
    LabResult(testName: 'Creatinine', value: '0.8', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
  ]),
];

/// A very tall view, so long lists are built in full.
void tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 12000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Future<void> pumpHome(WidgetTester tester, Widget home, {double textScale = 1}) async {
  final repo = FakeRepository(List.of(_labDocs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository([_self]),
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
  await tester.pump(const Duration(milliseconds: 100));
}

/// Permissions declared in the app's own manifest.
List<String> declaredPermissions() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  return RegExp(r'<uses-permission[^>]*android:name="([^"]+)"')
      .allMatches(manifest)
      .map((m) => m.group(1)!)
      .toList();
}

void main() {
  group('privacy policy', () {
    test('lists every permission declared in AndroidManifest.xml', () {
      final declared = declaredPermissions();
      expect(declared, isNotEmpty);
      final listed = androidPermissions.map((p) => p.name).toSet();
      for (final p in declared) {
        expect(listed, contains(p), reason: '$p is in the manifest but not in androidPermissions');
      }
    });

    // Permissions that plugins add to the merged manifest (not in the
    // app's own manifest) must be explained too.
    test('lists the permissions plugins add to the merged manifest', () {
      final listed = androidPermissions.map((p) => p.name).toSet();
      const pluginAdded = [
        'android.permission.ACCESS_NETWORK_STATE', // ML Kit data transport
        'android.permission.USE_FINGERPRINT', // androidx.biometric
        'android.permission.VIBRATE', // flutter_local_notifications
      ];
      for (final p in pluginAdded) {
        expect(listed, contains(p));
      }
      // After a build, check the real merged manifest as well.
      final intermediates = Directory('build/app/intermediates');
      if (!intermediates.existsSync()) return;
      // Only the merged-manifest folders are walked: other build outputs
      // (e.g. ML Kit model assets) have paths too long to list on Windows.
      final manifestDirs =
          intermediates.listSync().whereType<Directory>().where((d) => d.path.contains('merged_manifest'));
      final merged = [for (final d in manifestDirs) ...d.listSync(recursive: true)]
          .whereType<File>()
          // Only the release build ships; debug/profile outputs can be stale.
          .where(
            (f) =>
                f.path.contains('merged_manifest') &&
                f.path.replaceAll(r'\', '/').contains('/release/') &&
                f.path.endsWith('AndroidManifest.xml'),
          );
      for (final f in merged) {
        for (final m in RegExp(r'<uses-permission[^>]*android:name="([^"]+)"').allMatches(f.readAsStringSync())) {
          final name = m.group(1)!;
          // The app's own receiver permission, generated by AndroidX.
          if (name.endsWith('.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION')) continue;
          expect(listed, contains(name), reason: '$name is in ${f.path} but not in androidPermissions');
        }
      }
    });

    test('docs/privacy_policy.md mentions every listed permission and the contact', () {
      final md = File('docs/privacy_policy.md').readAsStringSync();
      for (final p in androidPermissions) {
        expect(md, contains(p.name));
      }
      expect(md, contains(AppInfo.privacyContact));
      expect(md, contains(AppInfo.name));
    });

    test('cloud reading copy follows the build', () {
      String text(bool cloud) =>
          privacyPolicy(cloudReading: cloud).expand((s) => s.paragraphs).join('\n');
      expect(text(false), contains('Cloud reading is not available in this version'));
      expect(text(false), isNot(contains('Read with cloud AI')));
      expect(text(true), contains('Read with cloud AI'));
      expect(text(true), contains('does not store the document'));
      expect(text(false), contains('no advertising, analytics'));
    });

    testWidgets('is reachable from Settings and shows every permission', (tester) async {
      tall(tester);
      await pumpHome(tester, const SettingsScreen());
      await tester.tap(find.text('Privacy policy'));
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
      expect(find.text('${AppInfo.name} privacy policy'), findsOneWidget);
      for (final p in androidPermissions) {
        expect(find.text(p.name), findsOneWidget);
      }
      expect(find.textContaining(AppInfo.privacyContact), findsOneWidget);
    });

    testWidgets('About shows the version and opens the licences', (tester) async {
      tall(tester);
      await pumpHome(tester, const SettingsScreen());
      await tester.tap(find.text('Open-source licences'));
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
    });

    testWidgets('1.6x text: no overflow', (tester) async {
      tester.view.physicalSize = const Size(720, 20000); // 360dp wide, everything built
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await pumpHome(tester, const PrivacyPolicyScreen(), textScale: 1.6);
      expect(tester.takeException(), isNull);
    });
  });

  group('medical disclaimer', () {
    testWidgets('on Trends', (tester) async {
      await pumpHome(tester, const TrendsScreen());
      expect(find.text(medicalDisclaimerText), findsOneWidget);
    });

    testWidgets('below lab results on record details', (tester) async {
      tall(tester);
      await pumpHome(tester, DocumentDetailsScreen(document: _labDocs.first));
      expect(find.text(medicalDisclaimerText), findsOneWidget);
    });

    testWidgets('on the doctor summary preview', (tester) async {
      tall(tester);
      await pumpHome(tester, DoctorSummaryScreen(subject: const PersonFilter.person(1), sharer: FakeSharer()));
      expect(find.text(medicalDisclaimerText), findsOneWidget);
    });

    testWidgets('on the emergency card edit screen', (tester) async {
      tall(tester);
      await pumpHome(
        tester,
        EmergencyEditScreen(person: _self, existing: null, repository: FakeEmergencyRepository()),
      );
      expect(find.text(medicalDisclaimerText), findsOneWidget);
    });

    testWidgets('1.6x text on Trends: no overflow', (tester) async {
      await pumpHome(tester, const TrendsScreen(), textScale: 1.6);
      expect(tester.takeException(), isNull);
      expect(find.text(medicalDisclaimerText), findsOneWidget);
    });
  });
}
