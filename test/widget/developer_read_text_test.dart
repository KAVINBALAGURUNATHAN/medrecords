import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/read_text_screen.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/settings/application/developer_settings.dart';
import 'package:medrecords/features/settings/presentation/settings_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/memory_secret_store.dart';
import 'ui_flow_test.dart' show FakeRepository;

// Synthetic test data only. Never put real patient information in tests.

const _page1 = 'SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD\nSampletown Hospital\nDOA: 01/10/2026';
const _page2 = 'Discharge Summary\nDOD: 05/10/2026';

MedicalDocument _storedDoc({String? text = 'Sampletown Hospital\nDOA: 01/10/2026\nUHID: [removed]'}) => MedicalDocument(
      id: 1,
      type: DocumentType.dischargeSummary,
      title: 'Synthetic discharge',
      documentDate: DateTime(2026, 10, 5),
      fileRef: 'ref-1.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 6),
      extractedText: text,
      extractionSource: ExtractionSource.ocr,
    );

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  DeveloperSettings? developer,
  List<MedicalDocument> docs = const [],
  double textScale = 1,
  Size size = const Size(1080, 4000),
  double ratio = 2,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = ratio;
  addTearDown(tester.view.reset);
  final repo = FakeRepository(List.of(docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    developer: developer,
    child: MaterialApp(
      theme: AppTheme.light(),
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
}

Future<DeveloperSettings> _developer({bool on = false}) async {
  final store = MemorySecretStore();
  if (on) store.values[DeveloperSettings.key] = 'true';
  final d = DeveloperSettings(store);
  await d.load();
  return d;
}

/// What Clipboard.setData received (null: nothing copied).
class _Clipboard {
  String? text;
}

_Clipboard _mockClipboard(WidgetTester tester) {
  final clip = _Clipboard();
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') clip.text = (call.arguments as Map)['text'] as String?;
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return clip;
}

void main() {
  group('developer settings', () {
    test('off by default; an unreadable store keeps it off', () async {
      expect((await _developer()).enabled, isFalse);
      final failing = MemorySecretStore()..failReads = true;
      final d = DeveloperSettings(failing);
      await d.load();
      expect(d.enabled, isFalse);
    });

    testWidgets('7 taps on the version row toggle it, with a snackbar, and it persists', (tester) async {
      final store = MemorySecretStore();
      final dev = DeveloperSettings(store);
      await dev.load();
      await _pump(tester, const SettingsScreen(), developer: dev);
      final version = find.byKey(const ValueKey('aboutVersion'));
      await tester.ensureVisible(version);
      await tester.pumpAndSettle();

      for (var i = 0; i < 6; i++) {
        await tester.tap(version);
        await tester.pump();
      }
      expect(dev.enabled, isFalse, reason: '6 taps are not enough');
      await tester.tap(version);
      await tester.pumpAndSettle();
      expect(dev.enabled, isTrue);
      expect(find.text('Developer options on'), findsOneWidget);
      expect(store.values[DeveloperSettings.key], 'true');

      final reloaded = DeveloperSettings(store);
      await reloaded.load();
      expect(reloaded.enabled, isTrue, reason: 'persisted');

      for (var i = 0; i < 7; i++) {
        await tester.tap(version);
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(dev.enabled, isFalse);
      expect(find.text('Developer options off'), findsOneWidget);
      expect(store.values[DeveloperSettings.key], 'false');
    });
  });

  group('record details ⋮ menu', () {
    testWidgets('developer options off: no "Show read text"', (tester) async {
      final d = _storedDoc();
      await _pump(tester, DocumentDetailsScreen(document: d), developer: await _developer(), docs: [d]);
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      expect(find.text('Delete record'), findsOneWidget);
      expect(find.text('Show read text'), findsNothing);
    });

    testWidgets('no developer settings at all: no "Show read text"', (tester) async {
      final d = _storedDoc();
      await _pump(tester, DocumentDetailsScreen(document: d), docs: [d]);
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      expect(find.text('Show read text'), findsNothing);
    });

    testWidgets('developer options on: shows the stored text; Copy all copies it', (tester) async {
      final d = _storedDoc();
      final clip = _mockClipboard(tester);

      await _pump(tester, DocumentDetailsScreen(document: d), developer: await _developer(on: true), docs: [d]);
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show read text'));
      await tester.pumpAndSettle();

      expect(find.byType(ReadTextScreen), findsOneWidget);
      expect(find.textContaining('Developer view — contains medical text'), findsOneWidget);
      expect(find.textContaining('hospital ID numbers removed'), findsOneWidget);
      expect(find.text('Method: OCR'), findsOneWidget);
      expect(find.text('DOA: 01/10/2026'), findsOneWidget);
      expect(find.text('UHID: [removed]'), findsOneWidget);
      expect(find.text('3'), findsOneWidget, reason: 'line numbers');

      expect(clip.text, isNull, reason: 'nothing is copied until Copy all is tapped');
      await tester.tap(find.text('Copy all'));
      await tester.pumpAndSettle();
      expect(clip.text, d.extractedText);
      expect(find.text('Text copied to the clipboard'), findsOneWidget);
    });
  });

  group('read text viewer (review screen reading)', () {
    final joined = joinPages([_page1, _page2]);
    final extraction = TextExtractionResult(
      text: joined.text,
      method: ExtractionMethod.ocr,
      pageCount: 2,
      pageStartLines: joined.pageStartLines,
      lowConfidenceLines: const {'DOA: 01/10/2026'},
    );

    testWidgets('line numbers, page markers, low-confidence highlight, method and quality', (tester) async {
      await _pump(tester, ReadTextScreen.fromExtraction(extraction));

      expect(find.text('Method: OCR'), findsOneWidget);
      expect(find.text('Text quality: ${(extraction.quality * 100).round()}%'), findsOneWidget);
      expect(find.text('Pages: 2 of 2'), findsOneWidget);
      expect(find.text('Highlighted: OCR was unsure (1 lines)'), findsOneWidget);
      expect(find.text('Page 1'), findsOneWidget);
      expect(find.text('Page 2'), findsOneWidget);
      // Page 2 starts on line 5 (after a blank line between pages).
      expect(joined.pageStartLines, [1, 5]);
      for (var n = 1; n <= 6; n++) {
        expect(find.text('$n'), findsOneWidget, reason: 'line $n is numbered');
      }
      expect(find.text('Sampletown Hospital'), findsOneWidget);
      expect(find.text('DOD: 05/10/2026'), findsOneWidget);
      // Line 3 ("DOA: ...") is highlighted; line 2 is not.
      expect(find.byKey(const ValueKey('devUnsureLine3')), findsOneWidget);
      expect(find.byKey(const ValueKey('devUnsureLine2')), findsNothing);
      final box = tester.widget<Container>(find.byKey(const ValueKey('devUnsureLine3')));
      expect(box.color, AppColors.amberSoft);
    });

    testWidgets('PDF text: method shown, Copy all copies the text exactly', (tester) async {
      final clip = _mockClipboard(tester);
      const pdf = TextExtractionResult(text: '  Indented line\nSecond', method: ExtractionMethod.pdfText, pageCount: 1);
      await _pump(tester, ReadTextScreen.fromExtraction(pdf));
      expect(find.text('Method: PDF text'), findsOneWidget);
      expect(find.text('Page 1'), findsNothing, reason: 'no page markers for a single page');
      await tester.tap(find.text('Copy all'));
      await tester.pumpAndSettle();
      expect(clip.text, '  Indented line\nSecond');
    });

    testWidgets('empty text says so and Copy all is disabled', (tester) async {
      _mockClipboard(tester);
      await _pump(tester, const ReadTextScreen(text: '', stored: true));
      expect(find.text('No text was read from this document.'), findsOneWidget);
      final button = tester.widget<OutlinedButton>(find.descendant(
        of: find.byKey(const ValueKey('devCopyAll')),
        matching: find.byWidgetPredicate((w) => w is OutlinedButton),
      ));
      expect(button.onPressed, isNull);
    });

    for (final locale in AppLanguages.supported) {
      testWidgets('360dp at 1.6x text (${locale.languageCode}): no overflow', (tester) async {
        setCurrentLocale(locale);
        addTearDown(() => setCurrentLocale(AppLanguages.english));
        final long = TextExtractionResult(
          text: joinPages([
            List.generate(120, (i) => 'Line ${i + 1} ${'WORDWITHOUTSPACES' * 4} and some more words').join('\n'),
            'Page two text',
          ]).text,
          method: ExtractionMethod.ocr,
          pageCount: 3,
          pagesProcessed: 2,
          pageStartLines: const [1, 122],
          lowConfidenceLines: const {'Line 7'},
        );
        tester.view.physicalSize = const Size(360 * 3, 800 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final repo = FakeRepository([]);
        await tester.pumpWidget(AppScope(
          documents: repo,
          search: LocalDocumentSearch(repo),
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: locale,
            supportedLocales: AppLanguages.supported,
            localizationsDelegates: appLocalizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: ReadTextScreen.fromExtraction(long),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(ListView), const Offset(0, -20000));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
