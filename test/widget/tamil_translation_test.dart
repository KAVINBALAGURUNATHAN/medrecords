import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/widgets/buttons.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/widgets/document_card.dart';
import 'package:medrecords/features/settings/application/language_settings.dart';
import 'package:medrecords/features/settings/presentation/settings_screen.dart';
import 'package:medrecords/features/translate/application/document_translation.dart';
import 'package:medrecords/features/translate/domain/medical_glossary.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_translator.dart';
import '../helpers/memory_secret_store.dart';
import 'ui_flow_test.dart' show FakeRepository;

// Synthetic test data only.
final _glossary = MedicalGlossary.fromJson(File(MedicalGlossary.assetPath).readAsStringSync());

const _diagnosis = 'Viral fever with cough. Tab Zyxomab 20 mg 1-0-1 after food x 5 days.';

final _doc = MedicalDocument(
  id: 7,
  type: DocumentType.labReport,
  title: 'Lab Report',
  hospital: 'Sample Clinic',
  doctor: 'Dr. Synthetic Test',
  documentDate: DateTime(2026, 9, 15),
  diagnosis: _diagnosis,
  notes: 'Repeat test on 12/10/2026.',
  followUpInstructions: 'Review after 2 weeks with reports',
  labResults: const [
    LabResult(testName: 'HAEMOGLOBIN, SERUM', value: '10.1', unit: 'g/dL', referenceRange: '12.0 - 15.0'),
    LabResult(testName: 'S.G.P.T', value: '30', unit: 'U/L', referenceRange: '0 - 40'),
    LabResult(testName: 'Zzyzx Marker', value: '1', unit: 'U'),
  ],
  medicines: const [Medicine(name: 'Zyxomab 20 mg tablet', instructions: 'Take with plenty of water')],
  fileRef: 'synthetic',
  fileKind: DocumentFileKind.pdf,
  createdAt: DateTime(2026, 9, 15),
);

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  required bool tamil,
  double scale = 1,
  DocumentTranslation? translation,
  LanguageSettings? language,
}) async {
  tester.view.physicalSize = const Size(360, 780) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = tamil ? AppLanguages.tamil : AppLanguages.english;
  setCurrentLocale(locale);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  final repo = FakeRepository([_doc]);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    glossary: _glossary,
    translation: translation,
    language: language,
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder f) =>
    tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);

void main() {
  group('Tamil test names', () {
    testWidgets('shown under test names in Tamil only; tap opens the meaning sheet', (tester) async {
      await _pump(tester, DocumentDetailsScreen(document: _doc), tamil: true);
      await _scrollTo(tester, find.text('ஹீமோகுளோபின்'));
      expect(find.text('ஹீமோகுளோபின்'), findsOneWidget);
      expect(find.text('எஸ்.ஜி.பி.டி (SGPT / ALT)'), findsOneWidget);
      // The original printed names are still there.
      expect(find.text('Haemoglobin'), findsWidgets);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('ஹீமோகுளோபின்'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ஹீமோகுளோபின்'));
      await tester.pumpAndSettle();
      expect(find.text(_glossary.lookup('Hb')!.meaning), findsOneWidget);
      expect(find.text('ரிப்போர்ட்டில் உள்ள பெயர்: HAEMOGLOBIN, SERUM'), findsOneWidget);
    });

    testWidgets('English mode is unchanged', (tester) async {
      await _pump(tester, DocumentDetailsScreen(document: _doc), tamil: false, translation: DocumentTranslation(translator: FakeTextTranslator()));
      expect(find.text('ஹீமோகுளோபின்'), findsNothing);
      expect(find.text('தமிழில் காட்டு'), findsNothing);
      expect(find.text('Show in Tamil'), findsNothing);
      expect(find.text('Medical words'), findsNothing);
    });

    testWidgets('record card shows the Tamil name in Tamil mode only', (tester) async {
      for (final tamil in [true, false]) {
        await _pump(
          tester,
          Scaffold(body: DocumentCard(document: _doc, onTap: () {})),
          tamil: tamil,
        );
        expect(find.text('ஹீமோகுளோபின்'), tamil ? findsOneWidget : findsNothing);
      }
    });
  });

  group('Show in Tamil', () {
    testWidgets('consent once, then a labelled translation below the original', (tester) async {
      final fake = FakeTextTranslator();
      final translation = DocumentTranslation(translator: fake, glossary: _glossary);
      await _pump(tester, DocumentDetailsScreen(document: _doc), tamil: true, translation: translation);

      // Medical words from the glossary, offline.
      expect(find.text('Viral fever · வைரஸ் காய்ச்சல்'), findsOneWidget);

      final button = find.text('தமிழில் காட்டு');
      await tester.tap(button.first);
      await tester.pumpAndSettle();
      expect(find.text('தமிழ் மொழிபெயர்ப்பு மாதிரியைப் பதிவிறக்கவா?'), findsOneWidget);
      expect(fake.downloads, 0, reason: 'nothing downloaded before agreeing');
      await tester.tap(find.text('பதிவிறக்கு'));
      await tester.pumpAndSettle();
      expect(fake.downloads, 1);

      expect(find.text('இயந்திர மொழிபெயர்ப்பு — தவறாக இருக்கலாம்'), findsOneWidget);
      // The original stays, and the protected pieces are unchanged.
      expect(find.text(_diagnosis), findsOneWidget);
      final box = find.byKey(const ValueKey('machine-translation'));
      final shown = tester.widgetList<Text>(find.descendant(of: box, matching: find.byType(Text))).map((t) => t.data).join('\n');
      for (final kept in ['Zyxomab', '20 mg', '1-0-1', 'x 5 days']) {
        expect(shown, contains(kept));
      }
      expect(tester.getTopLeft(box).dy, greaterThan(tester.getTopLeft(find.text(_diagnosis)).dy));

      // A second field (notes): no consent sheet again.
      await _scrollTo(tester, find.text('தமிழில் காட்டு'));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -100));
      await tester.pumpAndSettle();
      await tester.tap(find.text('தமிழில் காட்டு').first);
      await tester.pumpAndSettle();
      expect(find.text('தமிழ் மொழிபெயர்ப்பு மாதிரியைப் பதிவிறக்கவா?'), findsNothing);
      expect(fake.downloads, 1);
      expect(fake.requests.length, greaterThan(1));
      expect(find.text('இயந்திர மொழிபெயர்ப்பு — தவறாக இருக்கலாம்'), findsWidgets);
    });

    testWidgets('"Not now" downloads nothing and translates nothing', (tester) async {
      final fake = FakeTextTranslator();
      await _pump(tester, DocumentDetailsScreen(document: _doc), tamil: true,
          translation: DocumentTranslation(translator: fake));
      await tester.tap(find.text('தமிழில் காட்டு').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('இப்போது வேண்டாம்'));
      await tester.pumpAndSettle();
      expect(fake.downloads, 0);
      expect(fake.requests, isEmpty);
      expect(find.text('இயந்திர மொழிபெயர்ப்பு — தவறாக இருக்கலாம்'), findsNothing);
    });

    testWidgets('an altered translation is not shown', (tester) async {
      final fake = FakeTextTranslator(downloaded: true, tamper: (s) => s.replaceAll('[3]', '1-1-1'));
      await _pump(tester, DocumentDetailsScreen(document: _doc), tamil: true,
          translation: DocumentTranslation(translator: fake));
      await tester.tap(find.text('தமிழில் காட்டு').first);
      await tester.pumpAndSettle();
      expect(find.text('இந்த உரையை பாதுகாப்பாக மொழிபெயர்க்க முடியவில்லை'), findsOneWidget);
      expect(find.text('இயந்திர மொழிபெயர்ப்பு — தவறாக இருக்கலாம்'), findsNothing);
      expect(find.text(_diagnosis), findsOneWidget);
    });

    testWidgets('a failed download says so', (tester) async {
      final fake = FakeTextTranslator(failDownload: true);
      await _pump(tester, DocumentDetailsScreen(document: _doc), tamil: true,
          translation: DocumentTranslation(translator: fake));
      await tester.tap(find.text('தமிழில் காட்டு').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('பதிவிறக்கு'));
      await tester.pumpAndSettle();
      expect(find.textContaining('தமிழ் மாதிரியைப் பதிவிறக்க முடியவில்லை'), findsOneWidget);
      expect(fake.requests, isEmpty);
    });
  });

  group('Settings → Language', () {
    testWidgets('delete the downloaded model', (tester) async {
      final fake = FakeTextTranslator(downloaded: true);
      final language = LanguageSettings(MemorySecretStore());
      await _pump(tester, const SettingsScreen(), tamil: true,
          translation: DocumentTranslation(translator: fake), language: language);
      expect(find.text('தமிழ் மொழிபெயர்ப்பு மாதிரி'), findsOneWidget);
      expect(find.text('பதிவிறக்கப்பட்டது, இந்த போனில் உள்ளது (சுமார் 30 MB).'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'நீக்கு'));
      await tester.pumpAndSettle();
      expect(find.text('தமிழ் மொழிபெயர்ப்பு மாதிரியை நீக்கவா?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'நீக்கு').last);
      await tester.pumpAndSettle();
      expect(fake.deletes, 1);
      expect(find.text('தமிழ் மொழிபெயர்ப்பு மாதிரி நீக்கப்பட்டது'), findsOneWidget);
      expect(find.textContaining('பதிவிறக்கப்படவில்லை'), findsOneWidget);
    });
  });

  group('no overflow in Tamil at 360dp', () {
    for (final scale in [1.0, 1.6]) {
      testWidgets('details with translations at ${scale}x', (tester) async {
        final fake = FakeTextTranslator(downloaded: true);
        await _pump(tester, DocumentDetailsScreen(document: _doc), tamil: true, scale: scale,
            translation: DocumentTranslation(translator: fake, glossary: _glossary));
        final scrollable = find.byType(Scrollable).first;
        // Above the pinned "View original" bar (taller with large text).
        final visibleBottom = tester.getRect(find.byType(PrimaryButton)).top - 24;
        for (var i = 0; i < 40; i++) {
          final buttons = find.text('தமிழில் காட்டு');
          if (buttons.evaluate().isNotEmpty && tester.getCenter(buttons.first).dy < visibleBottom) {
            await tester.tap(buttons.first);
            await tester.pumpAndSettle();
          } else {
            await tester.drag(scrollable, const Offset(0, -200));
            await tester.pumpAndSettle();
          }
        }
        expect(tester.takeException(), isNull);
        expect(find.text('இயந்திர மொழிபெயர்ப்பு — தவறாக இருக்கலாம்'), findsWidgets);
      });

      testWidgets('settings and card at ${scale}x', (tester) async {
        await _pump(tester, const SettingsScreen(), tamil: true, scale: scale,
            translation: DocumentTranslation(translator: FakeTextTranslator(downloaded: true)),
            language: LanguageSettings(MemorySecretStore()));
        expect(tester.takeException(), isNull);
        await _pump(tester, Scaffold(body: ListView(children: [DocumentCard(document: _doc, onTap: () {})])),
            tamil: true, scale: scale);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
