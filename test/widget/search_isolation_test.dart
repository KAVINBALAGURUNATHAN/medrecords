import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/people/application/active_person.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/search/presentation/search_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

/// Synthetic names only.
void main() {
  Future<void> pumpSearch(WidgetTester tester, PersonFilter active) async {
    // Tall enough for every result under its month heading.
    tester.view.physicalSize = const Size(1080, 3000);
    addTearDown(tester.view.reset);
    final docs = FakeRepository([
      doc(1, 'Synthetic lab Asha', DateTime(2026, 9, 10), hospital: 'Apollo Hospital', personId: 1),
      doc(2, 'Synthetic lab Ravi', DateTime(2026, 9, 10), hospital: 'Apollo Hospital', personId: 2),
      doc(3, 'Synthetic lab nobody', DateTime(2026, 9, 10), hospital: 'Apollo Hospital'),
    ]);
    final people = FakePersonRepository([
      Person(id: 1, name: 'Synthetic Asha', createdAt: DateTime(2026, 1, 1)),
      Person(id: 2, name: 'Synthetic Ravi', createdAt: DateTime(2026, 1, 2)),
    ]);
    final activePerson = ActivePerson.inMemory();
    await activePerson.select(active);
    await tester.pumpWidget(AppScope(
      documents: docs,
      search: LocalDocumentSearch(docs),
      people: people,
      activePerson: activePerson,
      child: MaterialApp(
        theme: AppTheme.light(),
        supportedLocales: AppLanguages.supported,
        localizationsDelegates: appLocalizationsDelegates,
        home: const SearchScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Synthetic lab');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  testWidgets('search shows only the active person\'s records', (tester) async {
    await pumpSearch(tester, const PersonFilter.person(1));
    expect(find.text('Synthetic lab Asha'), findsOneWidget);
    expect(find.text('Synthetic lab Ravi'), findsNothing);
    expect(find.text('Synthetic lab nobody'), findsNothing, reason: 'unassigned records only under Unassigned');
  });

  testWidgets('search under Unassigned shows only unassigned records', (tester) async {
    await pumpSearch(tester, PersonFilter.unassigned);
    expect(find.text('Synthetic lab nobody'), findsOneWidget);
    expect(find.text('Synthetic lab Asha'), findsNothing);
    expect(find.text('Synthetic lab Ravi'), findsNothing);
  });

  testWidgets('no Everyone: a not-yet-chosen person searches the first member only', (tester) async {
    await pumpSearch(tester, PersonFilter.all);
    expect(find.text('Synthetic lab Asha'), findsOneWidget);
    expect(find.text('Synthetic lab Ravi'), findsNothing);
    expect(find.text('Synthetic lab nobody'), findsNothing);
  });
}
