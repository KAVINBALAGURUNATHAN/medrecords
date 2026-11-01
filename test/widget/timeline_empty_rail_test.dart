import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/features/documents/domain/document_query.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/presentation/records_browse_screens.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'records_browse_test.dart' show pumpRecords, recordsWorld, settleRecords, RecordsEnv;
import 'ui_flow_test.dart' show FakeRepository, doc;

/// Timeline: compact empty state and the dated rail. Synthetic data only.
const _k = PersonFilter.person(1);

const _steps = [
  'Add your first report',
  'Add a PDF or a photo of a report.',
  'Check the details found, then save.',
  'Find it here, sorted by date.',
];

RecordsEnv _empty() {
  final e = recordsWorld();
  return RecordsEnv(e.world, FakeRepository([]), e.active, e.view);
}

RecordsEnv _acrossYears() => recordsWorld(extra: [
  doc(20, 'Dec scan K', DateTime(2025, 12, 3), type: DocumentType.scan, personId: 1),
  doc(21, 'Old lipid K', DateTime(2024, 3, 9), personId: 1),
  doc(22, 'Summer urine K', DateTime(2026, 7, 1), personId: 1),
]);

double _y(WidgetTester tester, String text) => tester.getTopLeft(find.text(text).first).dy;

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settleRecords(tester);
}

void main() {
  setUpAll(initAppDateFormatting);

  testWidgets('no records: compact "Your medical history" with Add report, no steps, no FAB', (tester) async {
    await pumpRecords(tester, const TimelineScreen(), env: _empty(), person: _k);
    expect(find.text('Your medical history'), findsOneWidget);
    expect(find.text('Your medical reports will appear here, organized by date'), findsOneWidget);
    for (final s in _steps) {
      expect(find.text(s), findsNothing, reason: s);
    }
    expect(find.byType(FloatingActionButton), findsNothing);

    await _tap(tester, find.text('Add report'));
    expect(find.text('Add Medical Record'), findsOneWidget, reason: 'the existing add-record flow');
  });

  testWidgets('newest first across months and years; month headers; undated last', (tester) async {
    await pumpRecords(tester, const TimelineScreen(), env: _acrossYears(), person: _k, size: const Size(1080, 9000));
    final order = [
      'October 2026',
      'Blood count K',
      'July 2026',
      'Summer urine K',
      'December 2025',
      'Dec scan K',
      'March 2024',
      'Old lipid K',
      'Date not known',
      'Old scan K',
    ];
    for (var i = 1; i < order.length; i++) {
      expect(_y(tester, order[i - 1]), lessThan(_y(tester, order[i])), reason: '${order[i - 1]} before ${order[i]}');
    }
    // Another person's and unassigned records are not shown.
    expect(find.text('Blood count R'), findsNothing);
    expect(find.text('Unassigned Rx'), findsNothing);
    // One rail dot per record.
    final dots = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).shape == BoxShape.circle &&
          (w.decoration as BoxDecoration).color == AppColors.primary,
    );
    // The rail dots are 10dp; other blue circles (the person avatar) are not.
    expect(dots.evaluate().where((e) => e.size == const Size(10, 10)), hasLength(7));
  });

  testWidgets('two family members: each sees only their own records', (tester) async {
    final env = await pumpRecords(tester, const TimelineScreen(), env: _acrossYears(), person: _k, size: const Size(1080, 9000));
    expect(find.text('Thyroid K'), findsOneWidget);
    expect(find.text('Blood count R'), findsNothing);

    await env.active.select(const PersonFilter.person(2));
    await settleRecords(tester);
    expect(find.text('Blood count R'), findsOneWidget);
    expect(find.text('Thyroid K'), findsNothing);
    expect(find.text('Old lipid K'), findsNothing);
  });

  testWidgets('tapping an entry opens its details', (tester) async {
    await pumpRecords(tester, const TimelineScreen(), env: _acrossYears(), person: _k, size: const Size(1080, 9000));
    await _tap(tester, find.text('Dec scan K'));
    expect(find.byType(DocumentDetailsScreen), findsOneWidget);
  });

  testWidgets('filters with no match keep the "No matching records / Clear filters" state', (tester) async {
    await pumpRecords(tester, const TimelineScreen(), person: _k);
    AppScope.of(tester.element(find.byType(TimelineScreen))).recordsFilter.value =
        const DocumentQuery(type: DocumentType.vaccination);
    await settleRecords(tester);
    expect(find.text('No matching records'), findsOneWidget);
    expect(find.text('No records match the selected filters.'), findsOneWidget);
    expect(find.text('Your medical history'), findsNothing);
    await _tap(tester, find.text('Clear filters'));
    expect(find.text('Thyroid K'), findsOneWidget);
  });

  testWidgets('By category is unaffected', (tester) async {
    await pumpRecords(tester, const RecordsTab(), person: _k);
    expect(find.byType(RecordsByCategoryScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('categoryTile-otherDocuments')), findsOneWidget);
    expect(find.text('Your medical history'), findsNothing);
  });

  for (final tamil in [false, true]) {
    final lang = tamil ? 'ta' : 'en';
    testWidgets('$lang 360dp 1.6x: compact empty state fits', (tester) async {
      await pumpRecords(tester, const TimelineScreen(header: RecordsModeSwitch()),
          env: _empty(), person: _k, tamil: tamil, textScale: 1.6, size: const Size(360, 800));
      expect(tester.takeException(), isNull);
      expect(find.text(tamil ? 'உங்கள் மருத்துவ வரலாறு' : 'Your medical history'), findsOneWidget);
      expect(find.text(tamil ? 'ரிப்போர்ட்டைச் சேர்' : 'Add report'), findsOneWidget);
    });

    testWidgets('$lang 360dp 1.6x: populated rail lays out cleanly', (tester) async {
      await pumpRecords(tester, const TimelineScreen(header: RecordsModeSwitch()),
          env: _acrossYears(), person: _k, tamil: tamil, textScale: 1.6, size: const Size(360, 800));
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await settleRecords(tester);
      expect(tester.takeException(), isNull);
    });
  }
}
