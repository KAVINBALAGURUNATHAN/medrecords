import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/features/documents/domain/document_query.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/domain/record_browse.dart';
import 'package:medrecords/features/records/domain/record_category.dart';
import 'package:medrecords/features/records/presentation/records_browse_screens.dart';
import 'package:medrecords/features/search/presentation/search_screen.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'records_browse_test.dart' show pumpRecords, recordsWorld, settleRecords, recordsDay;

/// Records filters across Timeline, Search and the drill-down screens,
/// the all-categories hospital view and "Checked by you". Synthetic only.
const _k = PersonFilter.person(1);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settleRecords(tester);
}

DocumentQuery _shared(WidgetTester tester) =>
    AppScope.of(tester.element(find.byType(MaterialApp))).recordsFilter.value;

MedicalDocument _fileOnly(int id) => MedicalDocument(
  id: id,
  type: DocumentType.other,
  title: 'Saved file only',
  fileRef: '$id.pdf',
  fileKind: DocumentFileKind.pdf,
  createdAt: DateTime(2026, 10, 2),
  personId: 1,
  extractionSource: ExtractionSource.manual,
);

void main() {
  setUpAll(initAppDateFormatting);

  group('All records by hospital', () {
    testWidgets('every category by hospital; unknown bucket last; one record opens directly', (tester) async {
      await pumpRecords(tester, const RecordsTab(), person: _k);
      await _tap(tester, find.byKey(const ValueKey('allByHospitalTile')));
      expect(find.byType(CategoryHospitalsScreen), findsOneWidget);
      expect(find.text('Kanimozhi · All records by hospital'), findsOneWidget);
      final apollo = find.byKey(const ValueKey('hospitalTile-1'));
      final unknown = find.byKey(const ValueKey('hospitalTile-unknown'));
      expect(apollo, findsOneWidget);
      expect(unknown, findsOneWidget);
      expect(find.byKey(const ValueKey('hospitalTile-2')), findsNothing, reason: 'City Lab is another person\'s');
      expect(find.descendant(of: apollo, matching: find.text('3 records')), findsOneWidget, reason: 'labs and the bill');
      expect(tester.getTopLeft(apollo).dy, lessThan(tester.getTopLeft(unknown).dy));

      // Apollo has one date: the dates list is skipped; cards name their category.
      await _tap(tester, apollo);
      expect(find.byType(HospitalDatesScreen), findsNothing);
      expect(find.byType(DateRecordsScreen), findsOneWidget);
      expect(find.text('Bills & receipts'), findsOneWidget);
      expect(find.text('Lab reports'), findsNWidgets(2));

      Navigator.of(tester.element(find.byType(DateRecordsScreen))).pop();
      await settleRecords(tester);
      // One undated record at no hospital: opens it straight away.
      await _tap(tester, unknown);
      expect(find.byType(DateRecordsScreen), findsNothing);
      expect(find.byType(DocumentDetailsScreen), findsOneWidget);
    });

    testWidgets('"Hospital not known" filter keeps only records without a hospital', (tester) async {
      await pumpRecords(tester, const CategoryHospitalsScreen(filter: _k, category: null, personName: 'Kanimozhi'));
      await _tap(tester, find.byKey(const ValueKey('drillFilters')));
      expect(find.byKey(const ValueKey('filterCategory-labReports')), findsOneWidget, reason: 'not locked here');
      expect(find.text('Viewing: Kanimozhi'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('filterHospital-unknown')));
      await _tap(tester, find.text('Show results'));
      expect(find.byKey(const ValueKey('hospitalTile-1')), findsNothing);
      expect(find.byKey(const ValueKey('hospitalTile-unknown')), findsOneWidget);
      expect(_shared(tester).unknownHospital, isTrue);
    });
  });

  group('drill-down filters', () {
    testWidgets('category screen: category section locked, Date not known AND-ed, Clear all', (tester) async {
      await pumpRecords(
        tester,
        const CategoryHospitalsScreen(filter: _k, category: RecordCategory.labReports, personName: 'Kanimozhi'),
      );
      expect(find.byKey(const ValueKey('hospitalTile-1')), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('drillFilters')));
      expect(find.byKey(const ValueKey('filterCategory-labReports')), findsNothing, reason: 'fixed by the screen');
      expect(find.byKey(const ValueKey('filterHospital-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('filterDate-unknown')), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('filterDate-unknown')));
      await _tap(tester, find.text('Show results'));
      expect(find.byKey(const ValueKey('hospitalTile-1')), findsNothing);
      expect(find.byKey(const ValueKey('hospitalTile-unknown')), findsOneWidget);
      expect(find.text('Date not known'), findsWidgets, reason: 'active filter chip');
      expect(find.text('1 record'), findsWidgets);
      await _tap(tester, find.text('Clear all'));
      expect(find.byKey(const ValueKey('hospitalTile-1')), findsOneWidget);
      expect(_shared(tester).hasFilters, isFalse);
    });

    testWidgets('hospital screen: hospital section locked; a filter with no match offers Clear filters', (
      tester,
    ) async {
      await pumpRecords(
        tester,
        const HospitalDatesScreen(
          filter: _k,
          category: null,
          hospital: HospitalRef.hospital(1),
          hospitalName: 'Apollo Hospital',
          personName: 'Kanimozhi',
        ),
      );
      expect(find.byKey(ValueKey('dateGroup-${recordsDay.toIso8601String()}')), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('drillFilters')));
      expect(find.byKey(const ValueKey('filterHospital-1')), findsNothing);
      expect(find.byKey(const ValueKey('filterHospital-unknown')), findsNothing);
      await _tap(tester, find.byKey(const ValueKey('filterCategory-billsReceipts')));
      await _tap(tester, find.text('Show results'));
      expect(find.text('1 record'), findsWidgets, reason: 'only the bill on that date');
      // Bills AND Date not known: nothing at Apollo.
      await _tap(tester, find.byKey(const ValueKey('drillFilters')));
      await _tap(tester, find.byKey(const ValueKey('filterDate-unknown')));
      await _tap(tester, find.text('Show results'));
      expect(find.text('No matching records'), findsOneWidget);
      await _tap(tester, find.text('Clear filters'));
      expect(find.byKey(ValueKey('dateGroup-${recordsDay.toIso8601String()}')), findsOneWidget);
    });

    testWidgets('Reset clears the filters but keeps whose records are shown', (tester) async {
      await pumpRecords(tester, const TimelineScreen(), person: _k);
      await _tap(tester, find.byTooltip('Filter records'));
      expect(
        find.descendant(of: find.byKey(const ValueKey('filterViewing')), matching: find.text('Viewing: Kanimozhi')),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const ValueKey('filterCategory-billsReceipts')));
      await _tap(tester, find.text('Show results'));
      expect(find.text('Thyroid K'), findsNothing);
      await _tap(tester, find.byTooltip('Filter records (filters on)'));
      await _tap(tester, find.text('Reset'));
      expect(find.text('Thyroid K'), findsOneWidget);
      expect(find.text('Blood count R'), findsNothing, reason: 'still Kanimozhi');
      expect(_shared(tester).hasFilters, isFalse);
    });
  });

  group('shared filters', () {
    testWidgets('a Timeline filter survives By category <-> Timeline', (tester) async {
      final env = recordsWorld();
      await pumpRecords(tester, const RecordsTab(), env: env, person: _k);
      await _tap(tester, find.byKey(const ValueKey('recordsView-timeline')));
      await _tap(tester, find.byTooltip('Filter records'));
      await _tap(tester, find.byKey(const ValueKey('filterCategory-billsReceipts')));
      await _tap(tester, find.text('Show results'));
      expect(find.text('Bill K'), findsOneWidget);
      expect(find.text('Thyroid K'), findsNothing);
      await _tap(tester, find.byKey(const ValueKey('recordsView-byCategory')));
      expect(_shared(tester).category, RecordCategory.billsReceipts);
      await _tap(tester, find.byKey(const ValueKey('recordsView-timeline')));
      expect(find.text('Bill K'), findsOneWidget);
      expect(find.text('Thyroid K'), findsNothing);
    });

    testWidgets('after the person changes the filters stay and "No matching records" shows', (tester) async {
      final env = recordsWorld();
      await pumpRecords(tester, const TimelineScreen(), env: env, person: _k);
      await _tap(tester, find.byTooltip('Filter records'));
      await _tap(tester, find.byKey(const ValueKey('filterCategory-billsReceipts')));
      await _tap(tester, find.text('Show results'));
      expect(find.text('Bill K'), findsOneWidget);
      await env.active.select(const PersonFilter.person(2));
      await settleRecords(tester);
      expect(find.text('Blood count R'), findsNothing);
      expect(find.text('No matching records'), findsOneWidget);
      expect(find.text('Clear all'), findsOneWidget);
      await _tap(tester, find.text('Clear filters'));
      expect(find.text('Blood count R'), findsOneWidget);
    });
  });

  group('Search', () {
    testWidgets('event-date order, "Date not known" last, and only the person\'s hospitals', (tester) async {
      await pumpRecords(tester, const SearchScreen(), person: _k);
      await tester.enterText(find.byType(TextField), 'k');
      await settleRecords(tester);
      final month = find.text('October 2026');
      // The section heading (the undated card says it too, below it).
      final undated = find.text('Date not known').first;
      expect(month, findsOneWidget);
      expect(find.text('Date not known'), findsNWidgets(2));
      final bill = tester.getTopLeft(find.text('Bill K')).dy;
      final scan = tester.getTopLeft(find.text('Old scan K')).dy;
      expect(tester.getTopLeft(month).dy, lessThan(bill));
      expect(bill, lessThan(tester.getTopLeft(undated).dy));
      expect(tester.getTopLeft(undated).dy, lessThan(scan));
      expect(find.text('Blood count R'), findsNothing);

      await _tap(tester, find.byKey(const ValueKey('searchFilters')));
      expect(find.byKey(const ValueKey('filterHospital-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('filterHospital-2')), findsNothing, reason: 'City Lab is not Kanimozhi\'s');
      expect(find.byKey(const ValueKey('filterHospital-unknown')), findsOneWidget);
      expect(find.text('Viewing: Kanimozhi'), findsOneWidget);
    });

    testWidgets('starts from the Records filters but changes only its own copy', (tester) async {
      await pumpRecords(tester, const TimelineScreen(), person: _k);
      await _tap(tester, find.byTooltip('Filter records'));
      await _tap(tester, find.byKey(const ValueKey('filterDate-unknown')));
      await _tap(tester, find.text('Show results'));
      await _tap(tester, find.byTooltip('Search'));
      expect(find.text('Old scan K'), findsOneWidget, reason: 'the undated filter applies straight away');
      expect(find.text('Thyroid K'), findsNothing);
      await _tap(tester, find.byKey(const ValueKey('searchFilters')));
      await _tap(tester, find.text('Reset'));
      expect(_shared(tester).dateFilter, DateFilter.unknown, reason: 'Records filters unchanged');
    });
  });

  testWidgets('"Checked by you" only on records with checked details', (tester) async {
    final env = recordsWorld(extra: [_fileOnly(20)]);
    await pumpRecords(
      tester,
      const DateRecordsScreen(
        filter: _k,
        category: null,
        hospital: HospitalRef.unknown(),
        date: null,
        title: 'Kanimozhi · Hospital not known · Date not known',
      ),
      env: env,
    );
    expect(find.byKey(const ValueKey('recordEntry-document-4')), findsOneWidget);
    expect(find.byKey(const ValueKey('recordEntry-document-20')), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const ValueKey('recordEntry-document-4')), matching: find.text('Checked by you')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const ValueKey('recordEntry-document-20')), matching: find.text('Checked by you')),
      findsNothing,
      reason: 'saved without details: nothing was checked',
    );
  });
}
