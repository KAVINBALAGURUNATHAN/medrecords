import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/config/app_features.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/document_picker.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_pages.dart';
import 'package:medrecords/features/documents/domain/document_query.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/add_record_flow.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';
import 'package:medrecords/features/documents/presentation/widgets/document_card.dart';
import 'package:medrecords/features/home/presentation/more_screen.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/share_in/application/incoming_share_service.dart';
import 'package:medrecords/features/share_in/data/share_source.dart';
import 'package:medrecords/features/share_in/presentation/incoming_share_handler.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/features/trends/presentation/trends_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'ui_flow_test.dart' show FakePicker, FakeRepository, doc;

class _Extractor implements DocumentTextExtractor {
  int calls = 0;

  @override
  Future<TextExtractionResult> extract(String path, DocumentFileKind kind, {void Function(String status)? onProgress}) async {
    calls++;
    return const TextExtractionResult(text: 'SYNTHETIC', method: ExtractionMethod.pdfText, pageCount: 1);
  }
}

class _Repo extends FakeRepository implements DocumentPagesRepository {
  _Repo(super.docs);

  final imported = <NewDocumentMetadata>[];
  final importedPages = <List<NewPage>>[];
  Object? importError;

  MedicalDocument _add(NewDocumentMetadata metadata) {
    imported.add(metadata);
    final d = doc(100 + imported.length, metadata.title, null, type: metadata.type);
    docs.add(d);
    return d;
  }

  @override
  Future<MedicalDocument> importDocument({required String sourcePath, required NewDocumentMetadata metadata}) async {
    if (importError case final e?) throw e;
    return _add(metadata);
  }

  @override
  Future<MedicalDocument> importPages({required List<NewPage> pages, required NewDocumentMetadata metadata}) async {
    importedPages.add(pages);
    return _add(metadata);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// No disk access: cleanup of temporary copies would not finish in a widget test.
class _Picker extends FakePicker {
  final discarded = <PickedDocument>[];

  @override
  Future<void> discard(PickedDocument? document) async {
    if (document != null) discarded.add(document);
  }
}

class _NoSource implements ShareSource {
  @override
  Future<List<SharedFile>> initialFiles() async => const [];
  @override
  Stream<List<SharedFile>> fileUpdates() => const Stream.empty();
  @override
  Future<void> reset() async {}
}

class _Shares extends IncomingShareService {
  _Shares() : super(source: _NoSource(), temporaryDirectory: () async => Directory.systemTemp);

  final controller = StreamController<IncomingShare>.broadcast();

  @override
  Stream<IncomingShare> get shares => controller.stream;

  @override
  Future<void> start() async {}
}

/// Values a record may hold that must never be on screen (synthetic).
MedicalDocument _withValues(int id) => doc(
      id,
      'Synthetic Title',
      DateTime(2026, 3, 12),
      type: DocumentType.prescription,
      doctor: 'Dr. Synthetic Name',
      hospital: 'Synthetic Hospital',
    );

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

PickedDocument _pdf(String n) => PickedDocument.ownedCopy('/cache/$n.pdf', DocumentFileKind.pdf);

Future<(_Repo, _Extractor)> _pump(
  WidgetTester tester,
  List<MedicalDocument> docs, {
  DocumentPicker? picker,
  IncomingShareService? shares,
  Widget home = const TimelineScreen(),
}) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final repo = _Repo(List.of(docs));
  final extractor = _Extractor();
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    picker: picker ?? _Picker(),
    shares: shares,
    processing: DocumentProcessingService(
      textExtractor: extractor,
      documents: repo,
      fingerprinter: (path) async => 'hash-$path',
      readFile: (_) async => Uint8List(0),
    ),
    child: MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLanguages.supported,
      home: IncomingShareHandler(child: home),
    ),
  ));
  await _settle(tester);
  return (repo, extractor);
}

void main() {
  setUp(() => AppFeatures.fileOnlyRecords = true);
  tearDown(() => AppFeatures.fileOnlyRecords = false);

  void expectNoValues() {
    expect(find.textContaining('Synthetic Title'), findsNothing);
    expect(find.textContaining('Synthetic Name'), findsNothing);
    expect(find.textContaining('Synthetic Hospital'), findsNothing);
  }

  group('upload never reads the file', () {
    testWidgets('one file is stored, with no review and no Analyze', (tester) async {
      final picker = _Picker();
      final (repo, extractor) = await _pump(tester, [_withValues(1)], picker: picker);

      await tester.tap(find.byType(FloatingActionButton));
      await _settle(tester);
      await tester.tap(find.textContaining('Choose PDF'));
      await tester.pump();
      picker.next.complete(_pdf('synthetic'));
      await _settle(tester);

      expect(repo.imported.single.contentHash, 'hash-/cache/synthetic.pdf');
      expect(extractor.calls, 0);
      expect(find.byType(ReviewDocumentScreen), findsNothing);
      expect(find.byType(DocumentDetailsScreen), findsNothing);
      expect(find.text('Analyze'), findsNothing);
      expect(find.textContaining('Tap Analyze'), findsNothing);
      expect(picker.discarded, hasLength(1));
    });

    testWidgets('several pages become one record', (tester) async {
      final (repo, extractor) = await _pump(tester, []);
      final context = tester.element(find.byType(TimelineScreen));

      final saved = await storeRecordFile(context, [_pdf('a'), _pdf('b')]);
      await _settle(tester);

      expect(saved, isNotNull);
      expect(repo.importedPages.single.map((p) => p.contentHash), ['hash-/cache/a.pdf', 'hash-/cache/b.pdf']);
      expect(repo.imported.single.contentHash, combinedPagesHash(['hash-/cache/a.pdf', 'hash-/cache/b.pdf']));
      expect(extractor.calls, 0);
    });

    testWidgets('the same file again is still refused', (tester) async {
      final (repo, _) = await _pump(tester, []);
      repo.importError = const DuplicateDocumentException(existingId: 1, existingPersonId: null, samePerson: true);

      final context = tester.element(find.byType(TimelineScreen));
      unawaited(storeRecordFile(context, [_pdf('a')]));
      await _settle(tester);

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(repo.imported, isEmpty);
    });

    testWidgets('files shared from another app are each stored', (tester) async {
      final shares = _Shares();
      final (repo, extractor) = await _pump(tester, [], shares: shares);

      shares.controller.add(IncomingShare(documents: [_pdf('a'), _pdf('b')]));
      await _settle(tester);

      expect(repo.imported, hasLength(2));
      expect(extractor.calls, 0);
      expect(find.byType(ReviewDocumentScreen), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
    });
  });

  group('what is shown', () {
    testWidgets('a card has the type, the date and the AI-read label only', (tester) async {
      await _pump(tester, [_withValues(1)]);

      expect(find.text('Prescription'), findsOneWidget);
      expect(find.textContaining('12 March 2026'), findsOneWidget);
      expect(find.byKey(const ValueKey('aiReadLabel')), findsOneWidget);
      expect(find.text('Analyze'), findsNothing);
      expectNoValues();
    });

    testWidgets('a file with nothing read has no AI-read label', (tester) async {
      await _pump(tester, [doc(1, 'Other', null, type: DocumentType.other)]);
      expect(find.byType(DocumentCard), findsOneWidget);
      expect(find.byKey(const ValueKey('aiReadLabel')), findsNothing);
    });

    testWidgets('details: no values and no Edit; the original opens', (tester) async {
      await _pump(tester, [], home: DocumentDetailsScreen(document: _withValues(1)));

      expect(find.text('Prescription'), findsOneWidget);
      expect(find.byKey(const ValueKey('aiReadLabel')), findsOneWidget);
      expect(find.text(currentL10n.detViewOriginal), findsOneWidget);
      expect(find.text(currentL10n.edit), findsNothing);
      expect(find.text(currentL10n.detMoreDetails), findsNothing);
      expect(find.text('Analyze'), findsNothing);
      expectNoValues();
    });

    test('search matches the type and date, never stored values', () async {
      final repo = _Repo([_withValues(1)]);
      final search = LocalDocumentSearch(repo);
      Future<int> hits(String text) async => (await search.search(DocumentQuery(text: text)).first).length;

      expect(await hits('prescription'), 1);
      expect(await hits('march'), 1);
      expect(await hits('synthetic'), 0);
    });

    testWidgets('filters offer no hospital or category', (tester) async {
      await _pump(tester, [_withValues(1)]);
      await tester.tap(find.byIcon(AppIcons.filterList));
      await _settle(tester);

      expect(find.text(currentL10n.tlTypeOfRecord), findsOneWidget);
      expect(find.text(currentL10n.recFilterCategory), findsNothing);
      expect(find.text(currentL10n.recFilterHospital), findsNothing);
    });

    testWidgets('Health has no test results', (tester) async {
      await _pump(tester, [_withValues(1)], home: const TrendsScreen());
      expect(find.text(currentL10n.trendsTestResultsTab), findsNothing);
      expect(find.text(currentL10n.trendsEmptyTitle), findsNothing);
    });

    testWidgets('More has no doctor summary', (tester) async {
      await _pump(tester, [], home: const MoreScreen());
      expect(find.text(currentL10n.settingsTitle), findsOneWidget);
      expect(find.text(currentL10n.moreShareWithDoctor), findsNothing);
    });
  });

  testWidgets('with the switch off, the card shows the record details', (tester) async {
    AppFeatures.fileOnlyRecords = false;
    await _pump(tester, [_withValues(1)]);
    expect(find.textContaining('Synthetic Hospital'), findsOneWidget);
    expect(find.byKey(const ValueKey('aiReadLabel')), findsNothing);
  });
}
