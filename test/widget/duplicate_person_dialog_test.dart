import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/people/presentation/person_widgets.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'ui_flow_test.dart' show FakePersonRepository;

const _message = 'This person already exists. Please select the existing family member instead.';

Person _p(int id, String name, [String? relation]) =>
    Person(id: id, name: name, relation: relation, createdAt: DateTime(2026, 10, 1));

/// A screen with one button that runs [action].
Future<void> _pump(WidgetTester tester, Future<void> Function(BuildContext) action) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLanguages.supported,
    home: Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: TextButton(onPressed: () => action(context), child: const Text('go')),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('go'));
  await tester.pumpAndSettle();
}

Future<void> _typeAndSave(WidgetTester tester, String name) async {
  await tester.enterText(find.byType(TextField).first, name);
  await tester.tap(find.byKey(const ValueKey('personSave')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('adding a member whose name is taken shows the message and creates nothing', (tester) async {
    final repo = FakePersonRepository([_p(1, 'Asha Kumar', 'Mother')]);
    Person? added;
    await _pump(tester, (context) async => added = await addPersonFlow(context, repo));
    await _typeAndSave(tester, '  asha   KUMAR ');
    expect(find.text(_message), findsOneWidget);
    // The dialog stays open; nothing was created.
    expect(find.byKey(const ValueKey('personSave')), findsOneWidget);
    expect(repo.people, hasLength(1));
    // Typing again clears the message; a free name is saved.
    await _typeAndSave(tester, 'Ravi Kumar');
    expect(find.text(_message), findsNothing);
    expect(repo.people.map((p) => p.name), ['Asha Kumar', 'Ravi Kumar']);
    expect(added?.name, 'Ravi Kumar');
  });

  testWidgets('a duplicate refused by the repository is shown too (not only the form check)', (tester) async {
    final repo = FakePersonRepository([]);
    await _pump(tester, (context) => addPersonFlow(context, repo));
    // Someone else saves the same name while the dialog is open.
    await repo.add(name: 'Asha Kumar');
    await _typeAndSave(tester, 'Asha Kumar');
    expect(find.text(_message), findsOneWidget);
    expect(repo.people, hasLength(1));
  });

  testWidgets('editing: another member\'s name is refused; one\'s own name is fine', (tester) async {
    final repo = FakePersonRepository([_p(1, 'Asha Kumar'), _p(2, 'Ravi Kumar')]);
    await _pump(tester, (context) => showManagePeopleSheet(context, repository: repo));
    await tester.tap(find.byTooltip('Rename Ravi Kumar'));
    await tester.pumpAndSettle();
    await _typeAndSave(tester, 'asha kumar');
    expect(find.text(_message), findsOneWidget);
    expect(repo.people[1].name, 'Ravi Kumar');
    await _typeAndSave(tester, 'RAVI kumar');
    expect(find.text(_message), findsNothing);
    expect(repo.people[1].name, 'RAVI kumar');
  });

  testWidgets('existing duplicates are listed in Edit people, read-only', (tester) async {
    final repo = FakePersonRepository([_p(1, 'Asha Kumar'), _p(2, 'asha  kumar'), _p(3, 'Ravi Kumar')]);
    await _pump(tester, (context) => showManagePeopleSheet(context, repository: repo));
    expect(find.byKey(const ValueKey('peopleDuplicatesNotice')), findsOneWidget);
    expect(find.text('Family members with the same name'), findsOneWidget);
    expect(find.text('Same name: Asha Kumar, asha  kumar'), findsOneWidget);
    // Nothing merged or removed.
    expect(repo.people, hasLength(3));
  });
}
