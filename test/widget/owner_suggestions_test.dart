import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/people/application/owner_backfill.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/presentation/records_browse_screens.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/memory_secret_store.dart';
import 'records_browse_test.dart' show recordsWorld, settleRecords;
import 'ui_flow_test.dart' show FakePersonRepository;

// Synthetic names only.
final _testa = Person(id: 1, name: 'Kanimozhi', relation: 'Mother', createdAt: DateTime(2026, 1, 1));

/// Unassigned records suggested for a member; confirming records the call
/// (the real repository's verified path is covered in owner_backfill_test).
class _FakeMatcher implements UnassignedOwnerMatcher {
  _FakeMatcher(this.open);

  final List<OwnerSuggestion> open;
  final confirmed = <int>[];

  @override
  Future<List<OwnerSuggestion>> suggestOwnersForUnassigned() async => List.of(open);

  @override
  Future<bool> confirmSuggestion(OwnerSuggestion s) async {
    open.removeWhere((x) => x.documentId == s.documentId);
    confirmed.add(s.documentId);
    return true;
  }
}

List<OwnerSuggestion> _suggestions() => [
      OwnerSuggestion(
        documentId: 501,
        person: _testa,
        documentName: 'Mrs. KANIMOZHI',
        title: 'Synthetic lipid panel',
        date: DateTime(2026, 3, 4),
      ),
      OwnerSuggestion(documentId: 502, person: _testa, documentName: 'Kanimozhi', title: 'Synthetic scan'),
    ];

Future<OwnerBackfill> _pump(
  WidgetTester tester,
  _FakeMatcher matcher,
  MemorySecretStore store, {
  bool tamil = false,
  double textScale = 1,
  Size size = const Size(1080, 4000),
}) async {
  final e = recordsWorld();
  final people = FakePersonRepository([_testa]);
  final backfill = OwnerBackfill(matcher: matcher, people: people, store: store);
  addTearDown(backfill.dispose);
  setCurrentLocale(tamil ? AppLanguages.tamil : AppLanguages.english);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = size.width > 500 ? 2 : 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AppScope(
      documents: e.docs,
      search: LocalDocumentSearch(e.docs),
      people: people,
      hospitals: e.world.hospitalRepo,
      hospitalVisits: e.world.visitRepo,
      recordsBrowser: e.world.browser,
      activePerson: e.active,
      recordsView: e.view,
      ownerBackfill: backfill,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: tamil ? AppLanguages.tamil : AppLanguages.english,
        supportedLocales: AppLanguages.supported,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const RecordsTab(),
      ),
    ),
  );
  await settleRecords(tester);
  return backfill;
}

void main() {
  testWidgets('Records shows "may belong to"; Review lists each record; Confirm assigns it', (tester) async {
    final matcher = _FakeMatcher(_suggestions());
    await _pump(tester, matcher, MemorySecretStore());
    final card = find.byKey(const ValueKey('ownerSuggestionCard-1'));
    expect(card, findsOneWidget);
    expect(find.text('2 records may belong to Kanimozhi'), findsOneWidget);
    expect(matcher.confirmed, isEmpty, reason: 'shown only; nothing assigned');

    await tester.tap(find.descendant(of: card, matching: find.text('Review')));
    await tester.pumpAndSettle();
    expect(find.text('Records for Kanimozhi?'), findsOneWidget);
    expect(find.text('Synthetic lipid panel'), findsOneWidget);
    expect(find.text('Name on document: Mrs. KANIMOZHI'), findsOneWidget);
    expect(find.text('No date'), findsOneWidget, reason: 'the scan has no date');

    final first = find.byKey(const ValueKey('ownerSuggestion-501'));
    await tester.tap(find.descendant(of: first, matching: find.text('Confirm')));
    await tester.pumpAndSettle();
    expect(matcher.confirmed, [501]);
    expect(first, findsNothing);
    expect(find.byKey(const ValueKey('ownerSuggestion-502')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 record may belong to Kanimozhi'), findsOneWidget);
  });

  testWidgets('Keep unassigned: hidden, nothing assigned, remembered for later sessions', (tester) async {
    final matcher = _FakeMatcher(_suggestions().take(1).toList());
    final store = MemorySecretStore();
    await _pump(tester, matcher, store);
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep unassigned'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ownerSuggestion-501')), findsNothing);
    expect(find.text('Nothing left to check.'), findsOneWidget);
    expect(matcher.confirmed, isEmpty);
    expect(store.values[OwnerBackfill.dismissedKey], '501:1');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ownerSuggestionCard-1')), findsNothing);

    // Next start: the same record is not suggested again.
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, matcher, store);
    expect(find.byKey(const ValueKey('ownerSuggestionCard-1')), findsNothing);
  });

  testWidgets('Tamil and English at 360dp, 1.6x text: the card and the list fit', (tester) async {
    for (final tamil in [false, true]) {
      await _pump(tester, _FakeMatcher(_suggestions()), MemorySecretStore(),
          tamil: tamil, textScale: 1.6, size: const Size(360, 3000));
      expect(find.byKey(const ValueKey('ownerSuggestionCard-1')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'card tamil=$tamil');
      await tester.tap(find.descendant(of: find.byKey(const ValueKey('ownerSuggestionCard-1')), matching: find.byType(TextButton)));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('ownerSuggestion-501')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'list tamil=$tamil');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
