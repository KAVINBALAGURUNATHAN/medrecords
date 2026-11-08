import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/date_suggestion.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/date_suggestion_prompt.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'ui_flow_test.dart' show FakeRepository;

/// Synthetic data only.
MedicalDocument _doc({DateTime? date}) => MedicalDocument(
      id: 7,
      type: DocumentType.prescription,
      title: 'Prescription',
      fileRef: 'doc_7.jpg',
      fileKind: DocumentFileKind.image,
      createdAt: DateTime(2026, 11, 8),
      documentDate: date,
    );

class _Store extends FakeRepository implements DateSuggestionRecords {
  _Store() : super([]);

  final confirmed = <(int, DateTime)>[];
  final dismissed = <int>[];
  final _c = StreamController<Map<int, DateSuggestion>>.broadcast();
  Map<int, DateSuggestion> current = {
    7: DateSuggestion(id: 70, documentId: 7, date: DateTime(2025, 11, 25), evidence: '25/11/25', handwritten: true),
  };

  @override
  Stream<Map<int, DateSuggestion>> watchDateSuggestions() async* {
    yield current;
    yield* _c.stream;
  }

  void _clear() {
    current = {};
    _c.add(current);
  }

  @override
  Future<void> confirmDateSuggestion(int suggestionId, DateTime date) async {
    confirmed.add((suggestionId, date));
    _clear();
  }

  @override
  Future<void> dismissDateSuggestion(int suggestionId) async {
    dismissed.add(suggestionId);
    _clear();
  }

  @override
  Future<List<MedicalDocument>> awaitingDateSuggestion() async => const [];

  @override
  Future<void> saveDateSuggestion(int documentId, {DateTime? date, String? evidence, int? page, bool handwritten = false}) async {}
}

Future<_Store> _pump(WidgetTester tester, {MedicalDocument? doc}) async {
  final store = _Store();
  await tester.pumpWidget(AppScope(
    documents: store,
    search: LocalDocumentSearch(store),
    child: MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLanguages.supported,
      home: Scaffold(body: DateSuggestionPrompt(document: doc ?? _doc())),
    ),
  ));
  await tester.pumpAndSettle();
  return store;
}

void main() {
  testWidgets('asks about the written date, shows it as written, and sets nothing by itself', (tester) async {
    final store = await _pump(tester);
    expect(find.text('Date not confirmed — is it 25 Nov 2025?'), findsOneWidget);
    expect(find.text('Handwritten on the document: “25/11/25”'), findsOneWidget);
    expect(find.text('Yes'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    expect(find.text('Not known'), findsOneWidget);
    expect(find.bySemanticsLabel('Yes, the date is 25 Nov 2025'), findsOneWidget);
    expect(store.confirmed, isEmpty);
    expect(store.dismissed, isEmpty);
  });

  testWidgets('Yes confirms the suggested date', (tester) async {
    final store = await _pump(tester);
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(store.confirmed, [(70, DateTime(2025, 11, 25))]);
    expect(find.text('Date saved'), findsOneWidget);
    expect(find.byKey(const ValueKey('dateSuggestion-7')), findsNothing);
  });

  testWidgets('Change lets the user pick another date', (tester) async {
    final store = await _pump(tester);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('24'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(store.confirmed, [(70, DateTime(2025, 11, 24))]);
  });

  testWidgets('cancelling Change keeps the question; Not known keeps the date unknown', (tester) async {
    final store = await _pump(tester);
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(store.confirmed, isEmpty);
    expect(find.byKey(const ValueKey('dateSuggestion-7')), findsOneWidget);

    await tester.tap(find.text('Not known'));
    await tester.pumpAndSettle();
    expect(store.confirmed, isEmpty);
    expect(store.dismissed, [70]);
    expect(find.text('Kept as “Date not known”'), findsOneWidget);
  });

  testWidgets('a record that has a date shows nothing', (tester) async {
    await _pump(tester, doc: _doc(date: DateTime(2025, 11, 25)));
    expect(find.byKey(const ValueKey('dateSuggestion-7')), findsNothing);
  });
}
