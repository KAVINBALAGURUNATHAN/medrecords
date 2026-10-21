import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/document_picker.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';
import 'package:medrecords/features/share_in/application/incoming_share_service.dart';
import 'package:medrecords/features/share_in/data/share_source.dart';
import 'package:medrecords/features/share_in/presentation/incoming_share_handler.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';

import 'package:medrecords/features/people/application/active_person.dart';
import 'package:medrecords/features/people/domain/person.dart';

import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

/// Keeps imports (the shared fake throws on import).
class _ImportingRepository extends FakeRepository {
  _ImportingRepository() : super([]);

  final imports = <NewDocumentMetadata>[];

  @override
  Future<MedicalDocument> importDocument({required String sourcePath, required NewDocumentMetadata metadata}) async {
    imports.add(metadata);
    return doc(50 + imports.length, metadata.title, null, personId: metadata.personId);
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

/// Hands the UI ready-made shares (no file system). [initial] is delivered
/// from start(), like a cold start.
class _FakeShares extends IncomingShareService {
  _FakeShares({this.initial}) : super(source: _NoSource(), temporaryDirectory: () async => Directory.systemTemp);

  final IncomingShare? initial;
  final controller = StreamController<IncomingShare>.broadcast();
  int starts = 0;

  @override
  Stream<IncomingShare> get shares => controller.stream;

  @override
  Future<void> start() async {
    starts++;
    if (initial case final s?) controller.add(s);
  }
}

class _RecordingPicker extends DocumentPicker {
  final discarded = <PickedDocument>[];

  @override
  Future<void> discard(PickedDocument? document) async {
    if (document != null) discarded.add(document);
  }
}

PickedDocument _pdf(String n) => PickedDocument.ownedCopy('/cache/shared_imports/shared_$n.pdf', DocumentFileKind.pdf);
PickedDocument _photo(String n) =>
    PickedDocument.ownedCopy('/cache/shared_imports/shared_$n.jpg', DocumentFileKind.image);

Future<void> _pump(WidgetTester tester, _FakeShares shares, DocumentPicker picker) async {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeRepository([]);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    picker: picker,
    shares: shares,
    child: MaterialApp(
      theme: AppTheme.light(),
      home: const IncomingShareHandler(child: TimelineScreen()),
    ),
  ));
}

/// Lets routes and sheets animate without waiting for the PDF preview.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('a single shared PDF at launch opens the review screen after the first frame', (tester) async {
    final shares = _FakeShares(initial: IncomingShare(documents: [_pdf('1')]));
    await _pump(tester, shares, _RecordingPicker());
    expect(find.byType(ReviewDocumentScreen), findsNothing);

    await _settle(tester);

    expect(shares.starts, 1);
    expect(find.byType(ReviewDocumentScreen), findsOneWidget);
    expect(find.text('Review Medical Record'), findsOneWidget);
  });

  testWidgets('several shared files show the import sheet and review one by one', (tester) async {
    final picker = _RecordingPicker();
    final shares = _FakeShares();
    await _pump(tester, shares, picker);
    await _settle(tester);
    // The empty timeline explains sharing when it is available.
    expect(find.text('From WhatsApp or email: tap Share, then choose Medical Records.'), findsOneWidget);

    final docs = [_pdf('1'), _photo('2'), _pdf('3')];
    shares.controller.add(IncomingShare(documents: docs));
    await _settle(tester);

    expect(find.text('Add 3 documents'), findsOneWidget);
    expect(find.text('PDF 1'), findsOneWidget);
    expect(find.text('Photo 2'), findsOneWidget);
    expect(find.text('PDF 3'), findsOneWidget);
    expect(find.byType(ReviewDocumentScreen), findsNothing);

    await tester.tap(find.text('Review one by one'));
    await _settle(tester);
    expect(find.byType(ReviewDocumentScreen), findsOneWidget);

    // Cancel the first review: the sheet comes back for the next file.
    Navigator.of(tester.element(find.byType(ReviewDocumentScreen))).pop(false);
    await _settle(tester);
    expect(find.byType(ReviewDocumentScreen), findsNothing);
    expect(find.text('Next: document 2 of 3.'), findsOneWidget);
    expect(picker.discarded, [docs[0]], reason: 'the closed review discarded its copy');

    // Stop: the files not reviewed are discarded.
    await tester.tap(find.text('Stop'));
    await _settle(tester);
    expect(find.text('Add 3 documents'), findsNothing);
    expect(picker.discarded, docs);
  });

  testWidgets('unsupported files show a friendly message', (tester) async {
    final shares = _FakeShares();
    await _pump(tester, shares, _RecordingPicker());
    await _settle(tester);

    shares.controller.add(const IncomingShare(documents: [], unsupported: 1));
    await _settle(tester);

    expect(find.text(unsupportedShareMessage), findsOneWidget);
    expect(find.byType(ReviewDocumentScreen), findsNothing);
  });

  group('the shared file is for the active person', () {
    Future<_ImportingRepository> pumpWithPeople(WidgetTester tester, _FakeShares shares, ActivePerson active) async {
      tester.view.physicalSize = const Size(900, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _ImportingRepository();
      await tester.pumpWidget(AppScope(
        documents: repo,
        search: LocalDocumentSearch(repo),
        picker: _RecordingPicker(),
        shares: shares,
        people: FakePersonRepository([
          Person(id: 1, name: 'Kanimozhi', relation: 'Daughter', createdAt: DateTime(2026, 1, 1)),
          Person(id: 2, name: 'Test Son', relation: 'Son', createdAt: DateTime(2026, 1, 2)),
        ]),
        activePerson: active,
        child: MaterialApp(theme: AppTheme.light(), home: const IncomingShareHandler(child: TimelineScreen())),
      ));
      return repo;
    }

    testWidgets('one person active: "For: Kanimozhi", saved to her records', (tester) async {
      final active = ActivePerson.inMemory();
      await active.select(const PersonFilter.person(1));
      final shares = _FakeShares(initial: IncomingShare(documents: [_pdf('1')]));
      final repo = await pumpWithPeople(tester, shares, active);
      await _settle(tester);

      expect(find.text('For: Kanimozhi'), findsOneWidget);
      await tester.tap(find.text('This is for Kanimozhi'));
      await _settle(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'Title'), 'Shared report');
      await tester.tap(find.text('Save Record'));
      await _settle(tester);
      expect(repo.imports.single.personId, 1);
      expect(find.text("Saved to Kanimozhi's records"), findsOneWidget);
    });

    testWidgets('everyone shown: asks "Who is this for?"', (tester) async {
      final shares = _FakeShares(initial: IncomingShare(documents: [_pdf('1')]));
      final repo = await pumpWithPeople(tester, shares, ActivePerson.inMemory());
      await _settle(tester);

      expect(find.text('Who is this for?'), findsOneWidget);
      await tester.tap(find.text('Test Son (Son)'));
      await _settle(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'Title'), 'Shared report');
      await tester.tap(find.text('Save Record'));
      await _settle(tester);
      expect(repo.imports.single.personId, 2);
    });
  });
}
