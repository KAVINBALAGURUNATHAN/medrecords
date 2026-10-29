import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/domain/record_browse.dart';
import 'package:medrecords/features/records/domain/record_category.dart';
import 'package:medrecords/features/records/presentation/hospital_picker.dart';
import 'package:medrecords/features/records/presentation/hospitals_settings_screen.dart';
import 'package:medrecords/features/records/presentation/record_labels.dart';
import 'package:medrecords/features/records/presentation/records_browse_screens.dart';
import 'package:medrecords/features/records/presentation/visit_screen.dart';
import 'package:medrecords/features/search/presentation/search_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../widget/records_browse_test.dart' show moreDates, pumpRecords, recordsDay, recordsWorld, settleRecords;

/// Records organisation screens in Tamil and English on a 360dp phone at
/// 1.6x text: no overflow. Synthetic data only.
void main() {
  setUpAll(initAppDateFormatting);
  const phone = Size(360, 740);

  for (final tamil in [true, false]) {
    final lang = tamil ? 'Tamil' : 'English';
    group('$lang, 360dp, 1.6x', () {
      Future<void> pump(
        WidgetTester tester,
        Widget home, {
        PersonFilter? person,
        bool linked = false,
        bool severalDates = false,
      }) =>
          pumpRecords(
            tester,
            home,
            env: recordsWorld(linked: linked, extra: severalDates ? moreDates() : const []),
            person: person,
            tamil: tamil,
            textScale: 1.6,
            size: phone,
          );

      Future<void> scrollAll(WidgetTester tester) async {
        final lists = find.byType(Scrollable);
        if (lists.evaluate().isEmpty) return;
        for (var i = 0; i < 6; i++) {
          await tester.drag(lists.first, const Offset(0, -400));
          await settleRecords(tester);
        }
      }

      testWidgets('category tiles, switch and suggestion banner', (tester) async {
        await pump(tester, const RecordsTab(), person: const PersonFilter.person(1));
        expect(find.byType(RecordsModeSwitch), findsOneWidget);
        expect(find.byKey(const ValueKey('visitSuggestion')), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('default person (no Everyone family list)', (tester) async {
        await pump(tester, const RecordsTab());
        expect(find.byKey(const ValueKey('familyRow-1')), findsNothing);
        expect(find.byType(RecordsModeSwitch), findsOneWidget, reason: 'the categories of the first member');
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('hospital list', (tester) async {
        await pump(
          tester,
          const CategoryHospitalsScreen(
            filter: PersonFilter.person(1),
            category: RecordCategory.labReports,
            personName: 'Kanimozhi',
          ),
        );
        expect(find.byKey(const ValueKey('hospitalTile-unknown')), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('hospital list: "Latest" for several dates', (tester) async {
        const screen = CategoryHospitalsScreen(
          filter: PersonFilter.person(1),
          category: RecordCategory.labReports,
          personName: 'Kanimozhi',
        );
        await pump(tester, screen, severalDates: true);
        expect(find.textContaining(tamil ? 'சமீபத்தியது' : 'Latest'), findsNWidgets(2));
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('hospital list: one date shown plainly; tapping opens its records', (tester) async {
        const screen = CategoryHospitalsScreen(
          filter: PersonFilter.person(1),
          category: RecordCategory.labReports,
          personName: 'Kanimozhi',
        );
        await pump(tester, screen);
        expect(find.textContaining(tamil ? 'சமீபத்தியது' : 'Latest'), findsNothing);
        await tester.tap(find.byKey(const ValueKey('hospitalTile-1')));
        await settleRecords(tester);
        expect(find.byType(HospitalDatesScreen), findsNothing);
        expect(find.byType(DateRecordsScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('fullCrumb')), findsOneWidget, reason: 'long crumb readable in full');
        expect(find.byKey(ValueKey('createVisit-${recordsDay.toIso8601String()}')), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('date groups, several dates (Create visit only for two or more)', (tester) async {
        await pump(
          tester,
          const HospitalDatesScreen(
            filter: PersonFilter.person(1),
            category: RecordCategory.labReports,
            hospital: HospitalRef.hospital(1),
            hospitalName: 'Apollo Hospital',
            personName: 'Kanimozhi',
          ),
          severalDates: true,
        );
        expect(find.byKey(ValueKey('createVisit-${recordsDay.toIso8601String()}')), findsOneWidget);
        expect(find.byKey(ValueKey('createVisit-${DateTime(2026, 8, 5).toIso8601String()}')), findsNothing);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('date groups', (tester) async {
        await pump(
          tester,
          const HospitalDatesScreen(
            filter: PersonFilter.person(1),
            category: RecordCategory.labReports,
            hospital: HospitalRef.hospital(1),
            hospitalName: 'Apollo Hospital',
            personName: 'Kanimozhi',
          ),
        );
        expect(find.byKey(ValueKey('createVisit-${recordsDay.toIso8601String()}')), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('record cards with visit chip', (tester) async {
        await pump(
          tester,
          DateRecordsScreen(
            filter: const PersonFilter.person(1),
            category: RecordCategory.labReports,
            hospital: const HospitalRef.hospital(1),
            date: recordsDay,
            title: 'Kanimozhi · Lab reports · Apollo Hospital · 20 Oct 2026',
          ),
          linked: true,
        );
        expect(find.byKey(const ValueKey('recordEntry-document-2')), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('all records by hospital, its filter sheet and chips', (tester) async {
        await pump(
          tester,
          const CategoryHospitalsScreen(filter: PersonFilter.person(1), category: null, personName: 'Kanimozhi'),
        );
        expect(find.byKey(const ValueKey('hospitalTile-unknown')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('drillFilters')));
        await settleRecords(tester);
        expect(find.byKey(const ValueKey('filterViewing')), findsOneWidget);
        for (final key in ['filterDate-unknown', 'filterHospital-unknown']) {
          final chip = find.byKey(ValueKey(key));
          await tester.ensureVisible(chip);
          await settleRecords(tester);
          await tester.tap(chip);
          await settleRecords(tester);
        }
        expect(tester.takeException(), isNull);
        await tester.tap(find.text(currentL10n.tlShowResults));
        await settleRecords(tester);
        expect(find.byKey(const ValueKey('hospitalTile-unknown')), findsOneWidget);
        expect(find.text(currentL10n.tlClearAll), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('all-category records on one date name their category', (tester) async {
        await pump(
          tester,
          DateRecordsScreen(
            filter: const PersonFilter.person(1),
            category: null,
            hospital: const HospitalRef.hospital(1),
            date: recordsDay,
            title: 'Kanimozhi · All records by hospital · Apollo Hospital · 20 Oct 2026',
          ),
        );
        expect(find.text(RecordCategory.billsReceipts.label(currentL10n)), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Search: month and "Date not known" sections', (tester) async {
        await pump(tester, const SearchScreen(), person: const PersonFilter.person(1));
        await tester.enterText(find.byType(TextField), 'k');
        await settleRecords(tester);
        expect(find.text(currentL10n.srchFound(4)), findsOneWidget);
        // Down to the "Date not known" section at the end.
        final results = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last;
        for (var i = 0; i < 6; i++) {
          await tester.drag(results, const Offset(0, -400));
          await settleRecords(tester);
        }
        expect(find.text(currentL10n.recDateUnknown), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('hospital picker and picker field', (tester) async {
        final controller = TextEditingController(text: 'APOLLO HOSPITALS PVT LTD');
        await pump(
          tester,
          Scaffold(
            body: Builder(
              builder: (context) => ListView(
                children: [
                  HospitalPickerField(textController: controller, onChosen: (_) {}),
                  TextButton(
                    onPressed: () => showHospitalPicker(context, printedName: 'APOLLO HOSPITALS PVT LTD'),
                    child: const Text('pick'), // l10n-ignore: test
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(const ValueKey('chooseHospital')));
        await settleRecords(tester);
        expect(find.byKey(const ValueKey('hospitalSuggestion')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('hospitalOption-1')),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.byKey(const ValueKey('hospitalOption-1')));
        await settleRecords(tester);
        expect(find.byKey(const ValueKey('useHospitalName')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('pick'));
        await settleRecords(tester);
        await tester.scrollUntilVisible(find.byType(OutlinedButton), 200, scrollable: find.byType(Scrollable).last);
        await tester.tap(find.byType(OutlinedButton).last);
        await settleRecords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('visit view', (tester) async {
        await pump(tester, const HospitalVisitScreen(visitId: 1), linked: true);
        expect(find.byKey(const ValueKey('visitDocument-1')), findsOneWidget);
        await scrollAll(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Hospitals & clinics settings list and merge mode', (tester) async {
        await pump(tester, const HospitalsSettingsScreen());
        expect(find.byKey(const ValueKey('hospitalRow-1')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('mergeMode')));
        await settleRecords(tester);
        expect(find.byKey(const ValueKey('mergeSelect-1')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
