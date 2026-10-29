import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/people/application/active_person.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/search/presentation/search_screen.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/features/trends/presentation/trends_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

/// Screens load only the active person's records (asked of the repository
/// per person, filtered in SQL in the app), and opening a record checks
/// whose it is. Synthetic names and values only.
void main() {
  final day = DateTime(2026, 9, 10);
  List<Person> people() => [
    Person(id: 1, name: 'Synthetic Asha', createdAt: DateTime(2026, 1, 1)),
    Person(id: 2, name: 'Synthetic Ravi', createdAt: DateTime(2026, 1, 2)),
  ];

  FakeRepository repo() => FakeRepository([
    doc(
      1,
      'Synthetic lab Asha',
      day,
      personId: 1,
      hospital: 'Shared Hospital',
      labResults: const [LabResult(testName: 'Hemoglobin', value: '11.1', unit: 'g/dL')],
    ),
    doc(
      2,
      'Synthetic lab Ravi',
      day,
      personId: 2,
      hospital: 'Shared Hospital',
      labResults: const [LabResult(testName: 'Cholesterol', value: '250', unit: 'mg/dL')],
    ),
  ]);

  Future<FakeRepository> pump(
    WidgetTester tester,
    Widget home, {
    PersonFilter active = const PersonFilter.person(1),
  }) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final docs = repo();
    final activePerson = ActivePerson.inMemory();
    await activePerson.select(active);
    await tester.pumpWidget(
      AppScope(
        documents: docs,
        search: LocalDocumentSearch(docs),
        people: FakePersonRepository(people()),
        activePerson: activePerson,
        child: MaterialApp(
          theme: AppTheme.light(),
          supportedLocales: AppLanguages.supported,
          localizationsDelegates: appLocalizationsDelegates,
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return docs;
  }

  testWidgets('Timeline asks only for the active person\'s records', (tester) async {
    final docs = await pump(tester, const TimelineScreen());
    expect(find.text('Synthetic lab Asha'), findsOneWidget);
    expect(find.text('Synthetic lab Ravi'), findsNothing);
    expect(docs.summaryRequests, isNotEmpty);
    expect(docs.summaryRequests.toSet(), {const PersonFilter.person(1)});
  });

  testWidgets('no Everyone mode: a not-yet-chosen person settles on the first member', (tester) async {
    final docs = await pump(tester, const TimelineScreen(), active: PersonFilter.all);
    expect(find.text('Synthetic lab Asha'), findsOneWidget);
    expect(find.text('Synthetic lab Ravi'), findsNothing);
    expect(docs.summaryRequests.last, const PersonFilter.person(1));
  });

  testWidgets('Health asks only for the shown person\'s results', (tester) async {
    final docs = await pump(tester, const TrendsScreen(initialPerson: PersonFilter.person(2)));
    expect(find.textContaining('Cholesterol'), findsWidgets);
    expect(find.textContaining('Hemoglobin'), findsNothing);
    expect(docs.summaryRequests.toSet(), {const PersonFilter.person(2)});
  });

  testWidgets('Search asks only for the chosen person\'s records', (tester) async {
    final docs = await pump(tester, const SearchScreen());
    await tester.enterText(find.byType(TextField), 'Synthetic lab');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Synthetic lab Asha'), findsOneWidget);
    expect(find.text('Synthetic lab Ravi'), findsNothing);
    // Besides the chosen person, only whether Unassigned records exist (for
    // the Unassigned chip) is asked; never another member or everyone.
    expect(docs.summaryRequests.toSet(), {const PersonFilter.person(1), PersonFilter.unassigned});
  });

  testWidgets('opening another person\'s record shows an error, never the record', (tester) async {
    await pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Column(
            children: [
              TextButton(
                onPressed: () => openOwnedDocument(context, 2, const PersonFilter.person(1)),
                child: const Text('open other'),
              ),
              TextButton(
                onPressed: () => openOwnedDocument(context, 1, const PersonFilter.person(1)),
                child: const Text('open mine'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('open other'));
    await tester.pumpAndSettle();
    expect(find.byType(DocumentDetailsScreen), findsNothing);
    expect(find.text('Unable to open this document.'), findsOneWidget);

    await tester.tap(find.text('open mine'));
    await tester.pumpAndSettle();
    expect(find.byType(DocumentDetailsScreen), findsOneWidget);
    expect(find.text('Synthetic lab Asha'), findsWidgets);
  });
}
