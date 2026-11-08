import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/document_picker.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_analysis.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/analyze_document_flow.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/medicine_name_matcher.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'ui_flow_test.dart' show FakePersonRepository, FakePicker, FakeRepository, doc;

/// Synthetic text only.
const _text = '''
SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD
Laboratory Report
Patient: Test Patient
Doctor: Dr. Test Name
Date: 15 Sep 2026
Haemoglobin 13.1 g/dL 12.0 - 15.0
''';

class _Extractor implements DocumentTextExtractor {
  Object? error;
  Completer<void>? gate;
  int calls = 0;

  @override
  Future<TextExtractionResult> extract(String path, DocumentFileKind kind, {void Function(String status)? onProgress}) async {
    calls++;
    await gate?.future;
    if (error case final e?) throw e;
    return const TextExtractionResult(text: _text, method: ExtractionMethod.pdfText, pageCount: 1);
  }
}

class _Repo extends FakeRepository {
  _Repo(super.docs);

  final imported = <NewDocumentMetadata>[];
  DocumentFileKind nextKind = DocumentFileKind.pdf;

  @override
  Future<MedicalDocument> importDocument({required String sourcePath, required NewDocumentMetadata metadata}) async {
    imported.add(metadata);
    final d = doc(100 + imported.length, metadata.title, null, type: metadata.type, kind: nextKind);
    docs.add(d);
    await assignPerson(d.id, null); // The list hears the change.
    return d;
  }
}

MedicalDocument _unread(int id, {DocumentFileKind kind = DocumentFileKind.pdf, int? personId}) =>
    doc(id, 'Other', null, type: DocumentType.other, kind: kind, personId: personId);

/// One family member called [name], id 1.
FakePersonRepository _family(String name) =>
    FakePersonRepository([Person(id: 1, name: name, relation: 'Mother', createdAt: DateTime(2026, 1, 1))]);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<_Repo> _pump(
  WidgetTester tester,
  List<MedicalDocument> docs,
  _Extractor extractor, {
  DocumentPicker picker = const DocumentPicker(),
  FakePersonRepository? people,
}) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final repo = _Repo(List.of(docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    picker: picker,
    people: people,
    processing: DocumentProcessingService(
      textExtractor: extractor,
      documents: repo,
      fingerprinter: (_) async => 'synthetic-hash',
      readFile: (_) async => Uint8List(0),
    ),
    child: MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLanguages.supported,
      home: const TimelineScreen(),
    ),
  ));
  await _settle(tester);
  return repo;
}

void main() {
  setUp(() {
    documentAnalysis.reset();
    ReviewDocumentScreen.debugMedicineNames = MedicineNameMatcher(const []);
    analysisTempWriter = (_, name) async => '/cache/$name';
  });

  group('status of a saved record', () {
    test('nothing read and no details: not analyzed', () {
      expect(storedAnalysisStatus(_unread(1)), DocumentAnalysisStatus.notAnalyzed);
    });

    test('text read: completed, even when no details were found', () {
      final d = MedicalDocument(
        id: 1,
        type: DocumentType.other,
        title: 'Other',
        fileRef: 'a.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: DateTime(2026, 1, 1),
        extractionSource: ExtractionSource.ocr,
      );
      expect(storedAnalysisStatus(d), DocumentAnalysisStatus.completed);
    });

    test('details typed by hand: no status and no action', () {
      expect(storedAnalysisStatus(doc(1, 'Typed', DateTime(2026, 1, 1))), isNull);
    });
  });

  group('upload', () {
    for (final (label, kind, option) in [
      ('PDF', DocumentFileKind.pdf, 'Choose PDF'),
      ('image', DocumentFileKind.image, 'Choose photo'),
    ]) {
      testWidgets('a new $label is stored and offers Analyze, without reading it', (tester) async {
        final picker = FakePicker();
        final extractor = _Extractor();
        final repo = await _pump(tester, [doc(1, 'Saved', DateTime(2026, 1, 1))], extractor, picker: picker);
        repo.nextKind = kind;

        await tester.tap(find.byType(FloatingActionButton));
        await _settle(tester);
        await tester.tap(find.textContaining(option));
        await tester.pump();
        picker.next.complete(PickedDocument.ownedCopy('/cache/synthetic.${kind == DocumentFileKind.pdf ? 'pdf' : 'jpg'}', kind));
        await _settle(tester);

        expect(repo.imported.single.contentHash, 'synthetic-hash');
        expect(repo.imported.single.extractionEngine, isNull);
        expect(extractor.calls, 0);
        expect(find.text('Not analyzed'), findsOneWidget);
        expect(find.byKey(const ValueKey('analyze-101')), findsOneWidget);
        expect(find.byType(ReviewDocumentScreen), findsNothing);
      });
    }

    testWidgets('each record has its own Analyze action', (tester) async {
      await _pump(tester, [_unread(1), _unread(2, kind: DocumentFileKind.image)], _Extractor());
      expect(find.byKey(const ValueKey('analyze-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('analyze-2')), findsOneWidget);
    });
  });

  group('Analyze', () {
    testWidgets('reads through the review screen and saves onto the same record', (tester) async {
      final extractor = _Extractor();
      final repo = await _pump(tester, [_unread(1)], extractor);

      await tester.tap(find.byKey(const ValueKey('analyze-1')));
      await _settle(tester);
      expect(extractor.calls, 1);
      expect(find.byType(ReviewDocumentScreen), findsOneWidget);
      expect(find.textContaining('Save file only'), findsNothing);

      await tester.ensureVisible(find.text('Save Record'));
      await tester.tap(find.text('Save Record'));
      await _settle(tester);

      final saved = repo.updates.single;
      expect(saved.replacesReading, isTrue);
      expect(saved.extractedText, _text);
      expect(saved.extractionSource, ExtractionSource.pdfText);
      expect(repo.imported, isEmpty);
    });

    group('whose record it is', () {
      Future<_Repo> analyzeAndSave(WidgetTester tester, String memberName, {int? filedUnder}) async {
        final repo = await _pump(tester, [_unread(1, personId: filedUnder)], _Extractor(), people: _family(memberName));
        // Started directly: the list shows one person's records at a time.
        unawaited(analyzeDocumentFlow(tester.element(find.byType(TimelineScreen)), repo.docs.single));
        await _settle(tester);
        await tester.ensureVisible(find.text('Save Record'));
        await tester.tap(find.text('Save Record'));
        await _settle(tester);
        return repo;
      }

      testWidgets('a matching name keeps the record with its person, and says so', (tester) async {
        final repo = await analyzeAndSave(tester, 'Test Patient', filedUnder: 1);
        expect(repo.updates.single.personId, 1);
        expect(find.textContaining('Analysis completed. '), findsOneWidget);
        expect(find.textContaining('Test Patient'), findsWidgets);
      });

      testWidgets('another name keeps the person and waits for the user', (tester) async {
        final repo = await analyzeAndSave(tester, 'Other Name', filedUnder: 1);
        // Never moved to Unassigned without asking: the warning is up, nothing saved.
        expect(repo.updates, isEmpty);
        expect(find.text('Patient name mismatch'), findsOneWidget);
        expect(find.byType(ReviewDocumentScreen), findsOneWidget);
        // The file is already saved, so there is no import to cancel.
        expect(find.text('Cancel import'), findsNothing);

        await tester.ensureVisible(find.text('Keep it for Other Name anyway'));
        await tester.tap(find.text('Keep it for Other Name anyway'));
        await _settle(tester);
        await tester.tap(find.text("Yes, it is Other Name's record"));
        await _settle(tester);
        await tester.ensureVisible(find.text('Save Record'));
        await tester.tap(find.text('Save Record'));
        await _settle(tester);
        expect(repo.updates.single.personId, 1);
      });

      testWidgets('an Unassigned record still goes by the printed name', (tester) async {
        final repo = await analyzeAndSave(tester, 'Other Name');
        expect(repo.updates.single.personId, isNull);
      });
    });

    testWidgets('tapping repeatedly reads once', (tester) async {
      final extractor = _Extractor()..gate = Completer<void>();
      final repo = await _pump(tester, [_unread(1)], extractor);
      final context = tester.element(find.byType(TimelineScreen));

      unawaited(analyzeDocumentFlow(context, repo.docs.single));
      unawaited(analyzeDocumentFlow(context, repo.docs.single));
      await _settle(tester);

      expect(documentAnalysis.statusOf(repo.docs.single), DocumentAnalysisStatus.processing);
      expect(extractor.calls, 1);
      expect(find.byType(ReviewDocumentScreen), findsOneWidget);
      extractor.gate!.complete();
      await _settle(tester);
    });

    testWidgets('a failed reading shows the error, and Try Again reads again', (tester) async {
      final extractor = _Extractor()..error = StateError('synthetic');
      await _pump(tester, [_unread(1)], extractor);

      await tester.tap(find.byKey(const ValueKey('analyze-1')));
      await _settle(tester);
      expect(find.text('Analysis failed'), findsOneWidget);

      extractor.error = null;
      await tester.tap(find.text('Try Again'));
      await _settle(tester);
      expect(extractor.calls, 2);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Save Record'), findsOneWidget);
    });

    testWidgets('a failure stays on the record, which can be tried again', (tester) async {
      final extractor = _Extractor()..error = StateError('synthetic');
      final repo = await _pump(tester, [_unread(1)], extractor);

      await tester.tap(find.byKey(const ValueKey('analyze-1')));
      await _settle(tester);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancel')));
      await _settle(tester);

      expect(find.byType(ReviewDocumentScreen), findsNothing);
      expect(documentAnalysis.statusOf(repo.docs.single), DocumentAnalysisStatus.failed);
      expect(find.text('Analysis failed'), findsOneWidget);
      expect(find.byKey(const ValueKey('analyze-1')), findsOneWidget);
      expect(repo.deleted, isEmpty);
    });

    testWidgets('a missing stored file is an error, not a stuck screen', (tester) async {
      final repo = await _pump(tester, [_unread(1)], _Extractor());
      repo.failReads = true;

      await tester.tap(find.byKey(const ValueKey('analyze-1')));
      await _settle(tester);

      expect(find.textContaining('could not be opened'), findsOneWidget);
      expect(find.byType(ReviewDocumentScreen), findsNothing);
      await tester.tap(find.text('OK'));
      await _settle(tester);
      expect(documentAnalysis.statusOf(repo.docs.single), DocumentAnalysisStatus.failed);
    });

    testWidgets('leaving while it reads keeps the record and allows Analyze again', (tester) async {
      final extractor = _Extractor()..gate = Completer<void>();
      final repo = await _pump(tester, [_unread(1)], extractor);

      await tester.tap(find.byKey(const ValueKey('analyze-1')));
      await _settle(tester);
      await tester.tap(find.byType(BackButton).evaluate().isEmpty ? find.byTooltip('Cancel') : find.byType(BackButton));
      await _settle(tester);
      extractor.gate!.complete();
      await _settle(tester);

      expect(find.byType(ReviewDocumentScreen), findsNothing);
      expect(documentAnalysis.statusOf(repo.docs.single), DocumentAnalysisStatus.notAnalyzed);
      expect(find.byKey(const ValueKey('analyze-1')), findsOneWidget);
    });
  });
}
