import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/presentation/appointment_details_screen.dart';
import 'package:medrecords/features/appointments/presentation/appointment_form_screen.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_query.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';
import 'package:medrecords/features/people/application/active_person.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/application/records_view_mode.dart';
import 'package:medrecords/features/records/domain/hospital.dart';
import 'package:medrecords/features/records/domain/hospital_name.dart';
import 'package:medrecords/features/records/domain/record_browse.dart';
import 'package:medrecords/features/records/domain/record_category.dart';
import 'package:medrecords/features/records/presentation/browse_widgets.dart';
import 'package:medrecords/features/records/presentation/hospital_picker.dart';
import 'package:medrecords/features/records/presentation/hospitals_settings_screen.dart';
import 'package:medrecords/features/records/presentation/records_browse_screens.dart';
import 'package:medrecords/features/records/presentation/visit_flows.dart';
import 'package:medrecords/features/records/presentation/visit_screen.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_records.dart';
import '../helpers/memory_secret_store.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

/// Records organisation UI (v15 step 2). Synthetic names and data only.
final recordsDay = DateTime(2026, 10, 20);

Hospital _hospital(int id, String name, {String? location}) => Hospital(
  id: id,
  name: name,
  matchKey: hospitalMatchKey(name),
  location: location,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

MedicalDocument _doc(
  int id,
  String title, {
  int? personId,
  DocumentType type = DocumentType.labReport,
  DateTime? date,
  DateTime? reportDate,
  int? hospitalId,
  String? hospital,
  List<Medicine> medicines = const [],
  int? visitId,
}) => MedicalDocument(
  id: id,
  type: type,
  title: title,
  fileRef: '$id.pdf',
  fileKind: DocumentFileKind.pdf,
  createdAt: DateTime(2026, 10, 2),
  documentDate: date,
  reportDate: reportDate,
  hospital: hospital,
  hospitalId: hospitalId,
  hospitalVisitId: visitId,
  personId: personId,
  medicines: medicines,
  extractionSource: ExtractionSource.pdfText,
  extractionEngine: ExtractionEngine.rules,
);

class RecordsEnv {
  RecordsEnv(this.world, this.docs, this.active, this.view);
  final FakeRecordsWorld world;
  final FakeRepository docs;
  final ActivePerson active;
  final RecordsViewMode view;
}

List<Person> _people() => [
  Person(id: 1, name: 'Kanimozhi', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Test Ravi', relation: 'Son', createdAt: DateTime(2026, 1, 1)),
];

/// Extra records for Kanimozhi's lab tests: a second Apollo date (one
/// record) and a dated record with no hospital, so Apollo and "Hospital
/// not known" each have two date groups.
List<MedicalDocument> moreDates() => [
  _doc(7, 'Lipid K', personId: 1, date: DateTime(2026, 8, 5), hospitalId: 1, hospital: 'Apollo Hospital'),
  _doc(8, 'Urine K', personId: 1, date: DateTime(2026, 7, 1)),
];

RecordsEnv recordsWorld({List<HospitalVisit>? visits, bool linked = false, List<MedicalDocument> extra = const []}) {
  final docs = [
    _doc(
      1,
      'Blood count K',
      personId: 1,
      date: recordsDay,
      reportDate: recordsDay,
      hospitalId: 1,
      hospital: 'APOLLO HOSPITALS PVT LTD',
      visitId: linked ? 1 : null,
    ),
    _doc(2, 'Thyroid K', personId: 1, date: recordsDay, hospitalId: 1, hospital: 'Apollo Hospital'),
    _doc(3, 'Bill K', personId: 1, type: DocumentType.invoice, date: recordsDay, hospitalId: 1, hospital: 'Apollo Hospital'),
    _doc(4, 'Old scan K', personId: 1),
    _doc(5, 'Blood count R', personId: 2, date: recordsDay, hospitalId: 1, hospital: 'Apollo Hospital'),
    _doc(
      6,
      'Unassigned Rx',
      type: DocumentType.prescription,
      date: DateTime(2026, 9, 1),
      hospitalId: 2,
      hospital: 'City Lab',
      medicines: const [Medicine(name: 'Synthetol 500')],
    ),
    ...extra,
  ];
  final appointments = [
    Appointment(
      id: 1,
      date: recordsDay,
      time: '10:30',
      doctor: 'Dr. Synthetic Meena',
      hospital: 'Apollo Hospital',
      personId: 1,
      hospitalId: 1,
      hospitalVisitId: linked ? 1 : null,
      createdAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    ),
  ];
  final world = FakeRecordsWorld(
    docs: docs,
    appointments: appointments,
    hospitals: [
      _hospital(1, 'Apollo Hospital', location: 'Chennai'),
      _hospital(2, 'City Lab'),
    ],
    visits:
        visits ??
        (linked
            ? [
                HospitalVisit(
                  id: 1,
                  personId: 1,
                  hospitalId: 1,
                  visitDate: recordsDay,
                  notes: 'Fasting sample',
                  createdAt: DateTime(2026, 10, 1),
                  updatedAt: DateTime(2026, 10, 1),
                ),
              ]
            : []),
    personIds: {1, 2},
  );
  return RecordsEnv(world, FakeRepository(docs), ActivePerson.inMemory(), RecordsViewMode.inMemory());
}

Future<void> settleRecords(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<RecordsEnv> pumpRecords(
  WidgetTester tester,
  Widget home, {
  RecordsEnv? env,
  PersonFilter? person,
  bool tamil = false,
  double textScale = 1,
  Size size = const Size(1080, 4000),
  FakeAppointmentRepository? appointmentsRepo,
}) async {
  final e = env ?? recordsWorld();
  if (person != null) await e.active.select(person);
  setCurrentLocale(tamil ? AppLanguages.tamil : AppLanguages.english);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = size.width > 500 ? 2 : 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AppScope(
      documents: e.docs,
      search: LocalDocumentSearch(e.docs),
      people: FakePersonRepository(_people()),
      appointments: appointmentsRepo ?? FakeAppointmentRepository(e.world.appointments),
      hospitals: e.world.hospitalRepo,
      hospitalVisits: e.world.visitRepo,
      recordsBrowser: e.world.browser,
      activePerson: e.active,
      recordsView: e.view,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: tamil ? AppLanguages.tamil : AppLanguages.english,
        supportedLocales: AppLanguages.supported,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await settleRecords(tester);
  return e;
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await settleRecords(tester);
}

class _DraftsRepository extends FakeAppointmentRepository {
  _DraftsRepository(super.appointments);
  final drafts = <AppointmentDraft>[];

  @override
  Future<Appointment> update(int id, AppointmentDraft draft) {
    drafts.add(draft);
    return super.update(id, draft);
  }
}

void main() {
  setUpAll(initAppDateFormatting);

  group('By category navigation', () {
    testWidgets('Person -> Category -> Hospital (one date) -> Records shows only that person', (tester) async {
      await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(1));
      expect(find.text('By category'), findsOneWidget);
      expect(find.text('Timeline'), findsOneWidget);
      // Eight category tiles with counts and hints; no Appointments.
      expect(find.text('Lab reports'), findsOneWidget);
      expect(find.text('Lab tests'), findsNothing);
      expect(find.text('Appointments'), findsNothing);
      expect(find.byKey(const ValueKey('categoryTile-appointments')), findsNothing);
      expect(find.text('Dr. Synthetic Meena'), findsNothing);
      expect(find.text('Blood, urine and other test results'), findsOneWidget);
      for (final c in RecordCategory.values) {
        expect(find.byKey(ValueKey('categoryTile-${c.name}'), skipOffstage: false), findsOneWidget, reason: c.name);
      }
      expect(find.text('3 records'), findsOneWidget, reason: 'K has 3 lab tests (incl. one without hospital/date)');
      expect(find.text('Bills & receipts'), findsOneWidget);
      expect(find.text('Prescriptions'), findsOneWidget);
      expect(find.text('Other documents'), findsOneWidget);

      await _tap(tester, find.byKey(const ValueKey('categoryTile-labReports')));
      expect(find.text('Kanimozhi · Lab reports'), findsOneWidget);
      expect(find.text('Apollo Hospital'), findsOneWidget);
      expect(find.text('Chennai'), findsOneWidget);
      expect(find.text('Hospital not known'), findsOneWidget);
      // One date each: shown plainly, never as "Latest".
      expect(find.text('20 Oct 2026'), findsOneWidget);
      expect(find.text('Date not known'), findsOneWidget);
      expect(find.textContaining('Latest'), findsNothing);
      expect(find.text('2 records'), findsOneWidget);
      // Unknown bucket last.
      expect(
        tester.getTopLeft(find.text('Hospital not known')).dy,
        greaterThan(tester.getTopLeft(find.text('Apollo Hospital')).dy),
      );

      // One date with two records: straight to the records (no Dates screen).
      await _tap(tester, find.byKey(const ValueKey('hospitalTile-1')));
      expect(find.byType(HospitalDatesScreen), findsNothing);
      expect(find.byType(DateRecordsScreen), findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('Kanimozhi · Lab reports · Apollo Hospital · 20 Oct 2026')),
        findsOneWidget,
      );
      expect(find.text('Blood count K'), findsOneWidget);
      expect(find.text('Thyroid K'), findsOneWidget);
      expect(find.text('Blood count R'), findsNothing, reason: 'another patient at the same hospital and date');
      // The bar names hospital and date: the cards do not repeat them.
      expect(find.text('Apollo Hospital'), findsNothing);
      expect(find.textContaining('20 October 2026'), findsNothing);
      expect(find.text('Uploaded on 2 Oct 2026'), findsNWidgets(2));
      expect(find.text('Read from the PDF text'), findsNWidgets(2));
      expect(find.text('Checked by you'), findsNWidgets(2));
      expect(find.byKey(ValueKey('createVisit-${recordsDay.toIso8601String()}')), findsOneWidget);

      Navigator.of(tester.element(find.byType(DateRecordsScreen))).pop();
      await settleRecords(tester);
      expect(find.byType(CategoryHospitalsScreen), findsOneWidget, reason: 'back returns to the hospitals');
    });

    testWidgets('a hospital with one date and one record opens the record; back returns to the hospitals', (
      tester,
    ) async {
      await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(2));
      await _tap(tester, find.byKey(const ValueKey('categoryTile-labReports')));
      expect(find.text('Hospital not known'), findsNothing);
      await _tap(tester, find.byKey(const ValueKey('hospitalTile-1')));
      expect(find.byType(DocumentDetailsScreen), findsOneWidget);
      expect(find.byType(HospitalDatesScreen), findsNothing);
      expect(find.byType(DateRecordsScreen), findsNothing);
      expect(find.text('Blood count R'), findsWidgets);
      expect(find.text('Blood count K'), findsNothing);
      Navigator.of(tester.element(find.byType(DocumentDetailsScreen))).pop();
      await settleRecords(tester);
      expect(find.byType(CategoryHospitalsScreen), findsOneWidget);
      expect(find.byType(DocumentDetailsScreen), findsNothing);
    });

    testWidgets('unknown hospital with one undated record opens it directly', (tester) async {
      await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(1));
      await _tap(tester, find.byKey(const ValueKey('categoryTile-labReports')));
      await _tap(tester, find.byKey(const ValueKey('hospitalTile-unknown')));
      expect(find.byType(DocumentDetailsScreen), findsOneWidget);
      expect(find.text('Old scan K'), findsWidgets);
      Navigator.of(tester.element(find.byType(DocumentDetailsScreen))).pop();
      await settleRecords(tester);
      expect(find.byType(CategoryHospitalsScreen), findsOneWidget);
    });

    testWidgets('several dates: hospital card shows "Latest", the Dates screen lists them', (tester) async {
      await pumpRecords(
        tester,
        const RecordsTab(),
        env: recordsWorld(extra: moreDates()),
        person: const PersonFilter.person(1),
      );
      await _tap(tester, find.byKey(const ValueKey('categoryTile-labReports')));
      expect(find.text('Latest: 20 Oct 2026'), findsOneWidget, reason: 'Apollo: 2 dates');
      expect(find.text('Latest: 1 Jul 2026'), findsOneWidget, reason: 'not known: a date and no date');
      expect(find.text('3 records'), findsOneWidget);

      await _tap(tester, find.byKey(const ValueKey('hospitalTile-1')));
      expect(find.byType(HospitalDatesScreen), findsOneWidget);
      // The longer "Lab reports" crumb may also be shown in full below the bar.
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('Kanimozhi · Lab reports · Apollo Hospital')),
        findsOneWidget,
      );
      expect(find.text('Apollo Hospital'), findsNothing, reason: 'no heading repeating the bar');
      expect(find.text('20 October 2026'), findsOneWidget);
      expect(find.text('5 August 2026'), findsOneWidget);
      expect(find.text('Date on document / Report date'), findsOneWidget);
      // Create visit only for the date with two records.
      expect(find.byKey(ValueKey('createVisit-${recordsDay.toIso8601String()}')), findsOneWidget);
      expect(find.byKey(ValueKey('createVisit-${DateTime(2026, 8, 5).toIso8601String()}')), findsNothing);

      // One record on 5 Aug: opens it; back returns to the dates.
      await _tap(tester, find.byKey(ValueKey('dateGroup-${DateTime(2026, 8, 5).toIso8601String()}')));
      expect(find.byType(DocumentDetailsScreen), findsOneWidget);
      expect(find.byType(DateRecordsScreen), findsNothing);
      Navigator.of(tester.element(find.byType(DocumentDetailsScreen))).pop();
      await settleRecords(tester);
      expect(find.byType(HospitalDatesScreen), findsOneWidget);

      // Two records on 20 Oct: the list.
      await _tap(tester, find.byKey(ValueKey('dateGroup-${recordsDay.toIso8601String()}')));
      expect(find.byType(DateRecordsScreen), findsOneWidget);
      expect(find.text('Blood count K'), findsOneWidget);
      expect(find.text('Thyroid K'), findsOneWidget);
    });

    testWidgets('Dates screen: breadcrumb in the bar, in full below only when the bar cuts it', (tester) async {
      Future<void> pumpDates(Size size) => pumpRecords(
        tester,
        const HospitalDatesScreen(
          filter: PersonFilter.person(1),
          category: RecordCategory.labReports,
          hospital: HospitalRef.hospital(1),
          hospitalName: 'Apollo Hospital',
          personName: 'Kanimozhi',
        ),
        env: recordsWorld(extra: moreDates()),
        size: size,
      );
      const crumb = 'Kanimozhi · Lab reports · Apollo Hospital';
      await pumpDates(const Size(2400, 4000));
      expect(find.descendant(of: find.byType(AppBar), matching: find.text(crumb)), findsOneWidget);
      expect(find.byKey(const ValueKey('fullCrumb')), findsNothing, reason: 'fits in the bar: not repeated');
      expect(find.text('Apollo Hospital'), findsNothing, reason: 'no separate hospital heading');

      await pumpDates(const Size(360, 740));
      expect(find.byKey(const ValueKey('fullCrumb')), findsOneWidget, reason: 'cut in the bar: readable in full');
      expect(tester.takeException(), isNull);
    });

    testWidgets('unknown hospital and unknown date buckets with several dates', (tester) async {
      await pumpRecords(
        tester,
        const RecordsTab(),
        env: recordsWorld(extra: moreDates()),
        person: const PersonFilter.person(1),
      );
      await _tap(tester, find.byKey(const ValueKey('categoryTile-labReports')));
      await _tap(tester, find.byKey(const ValueKey('hospitalTile-unknown')));
      expect(find.byType(HospitalDatesScreen), findsOneWidget);
      expect(find.text('Date not known'), findsOneWidget);
      expect(find.text('No date on these records'), findsOneWidget);
      expect(find.text('1 July 2026'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('dateGroup-unknown')));
      expect(find.byType(DocumentDetailsScreen), findsOneWidget, reason: 'one undated record opens directly');
      expect(find.text('Old scan K'), findsWidgets);
    });

    testWidgets('bills and appointment slips with one record open directly', (tester) async {
      final env = recordsWorld(extra: [
        _doc(9, 'Slip K', personId: 1, type: DocumentType.appointment, date: recordsDay, hospitalId: 1,
            hospital: 'Apollo Hospital'),
      ]);
      await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(1), env: env);
      await _tap(tester, find.byKey(const ValueKey('categoryTile-billsReceipts')));
      expect(find.text('20 Oct 2026'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('hospitalTile-1')));
      expect(find.byType(DocumentDetailsScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(DocumentDetailsScreen))).popUntil((r) => r.isFirst);
      await settleRecords(tester);
      // The slip is under Other records; the scheduled visit is nowhere.
      await _tap(tester, find.byKey(const ValueKey('categoryTile-otherDocuments')));
      await _tap(tester, find.byKey(const ValueKey('hospitalTile-1')));
      expect(find.byType(DocumentDetailsScreen), findsOneWidget, reason: 'the slip opens directly');
      expect(find.byType(AppointmentDetailsScreen), findsNothing);
      expect(find.byType(DateRecordsScreen), findsNothing);
    });

    testWidgets('record cards elsewhere keep hospital and date; in context they leave them out', (tester) async {
      final env = recordsWorld();
      final docEntry = (await env.world.browser.entries(
        const PersonFilter.person(1),
        category: RecordCategory.billsReceipts,
      )).single;
      await pumpRecords(
        tester,
        Scaffold(
          body: ListView(
            children: [
              RecordEntryCard(key: const ValueKey('plain'), entry: docEntry),
              RecordEntryCard(key: const ValueKey('ctx'), entry: docEntry, inHospitalDateContext: true),
            ],
          ),
        ),
        env: env,
      );
      Finder inCard(String key, Finder f) => find.descendant(of: find.byKey(ValueKey(key)), matching: f);
      expect(inCard('plain', find.text('Apollo Hospital')), findsOneWidget);
      expect(inCard('plain', find.text('20 October 2026 · Bill date')), findsOneWidget);
      expect(inCard('ctx', find.text('Apollo Hospital')), findsNothing);
      expect(inCard('ctx', find.textContaining('20 October 2026')), findsNothing);
      expect(inCard('ctx', find.text('Uploaded on 2 Oct 2026')), findsOneWidget);
      expect(inCard('ctx', find.text('Checked by you')), findsOneWidget);
    });

    testWidgets('Everyone shows the Family list; a person opens their categories without changing Viewing', (
      tester,
    ) async {
      final env = await pumpRecords(tester, const RecordsTab());
      expect(find.text('Family'), findsOneWidget);
      expect(find.byKey(const ValueKey('familyRow-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('familyRow-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('familyRow-unassigned')), findsOneWidget);
      expect(find.text('4 records'), findsOneWidget, reason: 'K: 4 documents; the scheduled visit is not a record');
      expect(find.bySemanticsLabel(RegExp('Lab reports: 3')), findsOneWidget);

      await _tap(tester, find.byKey(const ValueKey('familyRow-2')));
      expect(find.byType(PersonRecordsScreen), findsOneWidget);
      expect(find.text('1 record'), findsNWidgets(2), reason: 'its one category and "All records by hospital"');
      expect(env.active.value, PersonFilter.all, reason: 'app-wide Viewing stays Everyone');

      Navigator.of(tester.element(find.byType(PersonRecordsScreen))).pop();
      await settleRecords(tester);
      await _tap(tester, find.byKey(const ValueKey('familyRow-unassigned')));
      await _tap(tester, find.byKey(const ValueKey('categoryTile-prescriptions')));
      expect(find.text('City Lab'), findsOneWidget);
    });

    testWidgets('empty category shows its empty state', (tester) async {
      await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(2));
      await _tap(tester, find.byKey(const ValueKey('categoryTile-otherDocuments')));
      expect(find.text('Nothing in this category yet'), findsOneWidget);
    });

    testWidgets('the By category | Timeline choice is remembered', (tester) async {
      final store = MemorySecretStore();
      final mode = RecordsViewMode(store);
      await mode.load();
      expect(mode.value, RecordsView.byCategory, reason: 'default');
      final env = recordsWorld();
      final withMode = RecordsEnv(env.world, env.docs, env.active, mode);
      await pumpRecords(tester, const RecordsTab(), env: withMode, person: const PersonFilter.person(1));
      await _tap(tester, find.byKey(const ValueKey('recordsView-timeline')));
      expect(find.byType(TimelineScreen), findsOneWidget);
      expect(find.byType(RecordsModeSwitch), findsOneWidget, reason: 'the switch stays under the Viewing pill');
      expect(store.values[RecordsViewMode.key], 'timeline');
      final again = RecordsViewMode(store);
      await again.load();
      expect(again.value, RecordsView.timeline);
      await _tap(tester, find.byKey(const ValueKey('recordsView-byCategory')));
      expect(find.byType(RecordsByCategoryScreen), findsOneWidget);
      expect(store.values[RecordsViewMode.key], 'byCategory');
    });
  });

  group('visits', () {
    testWidgets('suggestion banner links only after the user confirms', (tester) async {
      final env = await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(1));
      expect(find.text('4 records from Apollo Hospital on 20 Oct 2026 look like one visit'), findsOneWidget);
      expect(env.world.visits, isEmpty, reason: 'never auto-linked');
      await _tap(tester, find.byKey(const ValueKey('linkSuggestion')));
      expect(find.text('Link these records as one visit?'), findsOneWidget);
      await _tap(tester, find.widgetWithText(FilledButton, 'Link'));
      expect(env.world.visits, hasLength(1));
      expect(env.world.visits.single.personId, 1);
      expect(
        [
          for (final d in env.world.docs)
            if (d.hospitalVisitId == 1) d.id,
        ],
        [1, 2, 3],
      );
      expect(env.world.appointments.single.hospitalVisitId, 1);
      expect(find.byKey(const ValueKey('visitSuggestion')), findsNothing);
    });

    testWidgets('"Not now" hides the suggestion; cancel links nothing', (tester) async {
      final env = await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(1));
      await _tap(tester, find.byKey(const ValueKey('linkSuggestion')));
      await _tap(tester, find.widgetWithText(OutlinedButton, 'Cancel'));
      expect(env.world.visits, isEmpty);
      await _tap(tester, find.text('Not now'));
      expect(find.byKey(const ValueKey('visitSuggestion')), findsNothing);
    });

    testWidgets('"Create visit from these records" on the records of a single-date hospital', (tester) async {
      final env = await pumpRecords(tester, const RecordsTab(), person: const PersonFilter.person(1));
      await _tap(tester, find.byKey(const ValueKey('categoryTile-labReports')));
      await _tap(tester, find.byKey(const ValueKey('hospitalTile-1')));
      expect(find.byType(DateRecordsScreen), findsOneWidget, reason: 'one date: the Dates screen is skipped');
      await _tap(tester, find.byKey(ValueKey('createVisit-${recordsDay.toIso8601String()}')));
      expect(find.text('Visit created'), findsOneWidget);
      expect(env.world.visits.single.visitDate, recordsDay);
      expect(
        [
          for (final d in env.world.docs)
            if (d.hospitalVisitId != null) d.id,
        ],
        [1, 2],
      );
      expect(find.byKey(ValueKey('createVisit-${recordsDay.toIso8601String()}')), findsNothing, reason: 'all linked');
      // The record cards now show the visit chip.
      expect(find.text('Part of visit · Apollo Hospital 20 Oct 2026'), findsNWidgets(2));
    });

    testWidgets('visit view lists linked documents and appointments; delete only unlinks', (tester) async {
      final env = recordsWorld(linked: true);
      await pumpRecords(tester, const HospitalVisitScreen(visitId: 1), env: env);
      expect(find.text('Apollo Hospital 20 Oct 2026'), findsOneWidget);
      expect(find.text('Apollo Hospital, Chennai'), findsOneWidget);
      expect(find.text('Fasting sample'), findsOneWidget);
      expect(find.text('Lab reports'), findsOneWidget);
      expect(find.text('Blood count K'), findsOneWidget);
      expect(find.text('From your Visit Schedule'), findsOneWidget);
      expect(find.text('Dr. Synthetic Meena'), findsOneWidget);
      expect(find.text('Thyroid K'), findsNothing);

      await _tap(tester, find.byTooltip('Delete visit'));
      expect(find.text('Delete this visit?'), findsOneWidget);
      await _tap(tester, find.widgetWithText(FilledButton, 'Delete'));
      expect(env.world.visits, isEmpty);
      expect(env.world.docs.where((d) => d.id == 1).single.hospitalVisitId, isNull);
      expect(env.world.docs, hasLength(6), reason: 'records are kept');
      expect(env.world.appointments, hasLength(1));
    });

    testWidgets('"Add to a visit…" links to a visit of the same person', (tester) async {
      final env = recordsWorld(linked: true);
      await pumpRecords(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => addToVisit(context, const VisitTarget.document(2, personId: 1, hospitalId: 1)),
              child: const Text('go'), // l10n-ignore: test
            ),
          ),
        ),
        env: env,
      );
      await _tap(tester, find.text('go'));
      expect(find.text('Add to which visit?'), findsOneWidget);
      expect(find.text('Apollo Hospital 20 Oct 2026'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('visitOption-1')));
      expect(find.text('Added to the visit'), findsOneWidget);
      expect(env.world.docs.firstWhere((d) => d.id == 2).hospitalVisitId, 1);
    });

    testWidgets('"Add to a visit…" refuses another person\'s record with a message', (tester) async {
      final env = recordsWorld(
        visits: [HospitalVisit(id: 7, personId: 2, hospitalId: 1, visitDate: recordsDay, createdAt: recordsDay, updatedAt: recordsDay)],
      );
      await pumpRecords(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                // A stale owner: record 1 belongs to person 1, not 2.
                TextButton(
                  onPressed: () => addToVisit(context, const VisitTarget.document(1, personId: 2)),
                  child: const Text('stale'), // l10n-ignore: test
                ),
                TextButton(
                  onPressed: () => addToVisit(context, const VisitTarget.document(6, personId: null)),
                  child: const Text('unassigned'), // l10n-ignore: test
                ),
              ],
            ),
          ),
        ),
        env: env,
      );
      await _tap(tester, find.text('stale'));
      await _tap(tester, find.byKey(const ValueKey('visitOption-7')));
      expect(
        find.text('This record belongs to someone else. It can only be added to their own visits.'),
        findsOneWidget,
      );
      expect(env.world.visitRepo.refused, ['document 1']);
      expect(env.world.docs.firstWhere((d) => d.id == 1).hospitalVisitId, isNull);

      ScaffoldMessenger.of(tester.element(find.text('stale'))).removeCurrentSnackBar();
      await settleRecords(tester);
      await _tap(tester, find.text('unassigned'));
      expect(find.text('Assign this record to a family member first.'), findsOneWidget);
      expect(find.text('Add to which visit?'), findsNothing);
    });
  });

  group('hospital picker', () {
    Future<Hospital?> openPicker(WidgetTester tester, RecordsEnv env, {String? printed}) async {
      Hospital? result;
      await pumpRecords(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await showHospitalPicker(context, printedName: printed),
              child: const Text('pick'), // l10n-ignore: test
            ),
          ),
        ),
        env: env,
      );
      await _tap(tester, find.text('pick'));
      return result;
    }

    testWidgets('suggests a similar saved hospital and shows the printed name', (tester) async {
      final env = recordsWorld();
      await openPicker(tester, env, printed: 'APOLLO HOSPITALS PVT LTD');
      expect(find.text('Printed on the document: APOLLO HOSPITALS PVT LTD'), findsOneWidget);
      expect(find.text('This looks like Apollo Hospital, Chennai — use it?'), findsOneWidget);
      await _tap(tester, find.text('Use it'));
      expect(find.byType(HospitalPickerSheet), findsNothing);
      expect(env.world.hospitals, hasLength(2), reason: 'nothing new created');
    });

    testWidgets('typing a near-duplicate suggests it; Add new with the same key reuses it', (tester) async {
      final env = recordsWorld();
      await openPicker(tester, env);
      await tester.enterText(find.byKey(const ValueKey('hospitalSearch')), 'Apolo Hospital');
      await settleRecords(tester);
      expect(find.text('This looks like Apollo Hospital, Chennai — use it?'), findsOneWidget);
      await _tap(tester, find.text('Add new'));
      await tester.enterText(find.byKey(const ValueKey('newHospitalName')), 'APOLLO HOSPITAL.');
      await settleRecords(tester);
      await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
      expect(env.world.hospitals, hasLength(2), reason: 'same name key: no duplicate');
      expect(find.byType(HospitalPickerSheet), findsNothing);
    });

    testWidgets('Add new creates a hospital with its location', (tester) async {
      final env = recordsWorld();
      await openPicker(tester, env);
      await _tap(tester, find.text('Add new'));
      await tester.enterText(find.byKey(const ValueKey('newHospitalName')), 'Synthetic Care Clinic');
      await tester.enterText(find.byKey(const ValueKey('newHospitalLocation')), 'Test Nagar');
      await settleRecords(tester);
      await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
      expect(env.world.hospitals.last.name, 'Synthetic Care Clinic');
      expect(env.world.hospitals.last.location, 'Test Nagar');
    });

    testWidgets('appointment form saves the chosen hospital id and keeps the typed text', (tester) async {
      final env = recordsWorld();
      final repo = _DraftsRepository(env.world.appointments);
      await pumpRecords(
        tester,
        AppointmentFormScreen.edit(existing: env.world.appointments.single),
        env: env,
        appointmentsRepo: repo,
      );
      await _tap(tester, find.byKey(const ValueKey('chooseHospital')));
      await _tap(tester, find.byKey(const ValueKey('hospitalOption-2')));
      expect(find.text('Filed under: City Lab'), findsOneWidget);
      await _tap(tester, find.text('Save visit'));
      expect(repo.drafts.single.hospitalId, 2);
      expect(repo.drafts.single.hospital, 'Apollo Hospital', reason: 'typed text kept');
    });

    testWidgets('record edit (review screen) saves the chosen hospital and keeps the printed text', (tester) async {
      final env = recordsWorld();
      await pumpRecords(tester, ReviewDocumentScreen.edit(existing: env.world.docs.first), env: env);
      expect(find.text('Filed under: Apollo Hospital, Chennai'), findsOneWidget, reason: 'current filing shown');
      await _tap(tester, find.byKey(const ValueKey('chooseHospital')));
      expect(find.text('Printed on the document: APOLLO HOSPITALS PVT LTD'), findsWidgets);
      await _tap(tester, find.byKey(const ValueKey('hospitalOption-2')));
      await _tap(tester, find.text('Save changes'));
      expect(env.docs.updates.single.hospitalId, 2);
      expect(env.docs.updates.single.hospital, 'APOLLO HOSPITALS PVT LTD');
    });

    testWidgets('picker field keeps the printed text unless the user opts in', (tester) async {
      final env = recordsWorld();
      final controller = TextEditingController(text: 'APOLLO HOSPITALS PVT LTD');
      int? chosen;
      await pumpRecords(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: HospitalPickerField(textController: controller, onChosen: (id) => chosen = id),
          ),
        ),
        env: env,
      );
      await _tap(tester, find.byKey(const ValueKey('chooseHospital')));
      await _tap(tester, find.byKey(const ValueKey('hospitalOption-1')));
      expect(chosen, 1);
      expect(controller.text, 'APOLLO HOSPITALS PVT LTD', reason: 'printed text kept');
      expect(find.text('Filed under: Apollo Hospital, Chennai'), findsOneWidget);
      expect(find.text('Printed on the document: APOLLO HOSPITALS PVT LTD'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('useHospitalName')));
      expect(controller.text, 'Apollo Hospital');
      await _tap(tester, find.byKey(const ValueKey('useHospitalName')));
      expect(controller.text, 'APOLLO HOSPITALS PVT LTD');
    });
  });

  group('Hospitals & clinics settings', () {
    testWidgets('edit a name and location', (tester) async {
      final env = await pumpRecords(tester, const HospitalsSettingsScreen());
      expect(find.text('Apollo Hospital'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('hospitalRow-2')));
      await tester.enterText(find.byKey(const ValueKey('editHospitalName')), 'City Diagnostics Lab');
      await tester.enterText(find.byKey(const ValueKey('editHospitalLocation')), 'Madurai');
      await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
      expect(env.world.hospital(2)!.name, 'City Diagnostics Lab');
      expect(env.world.hospital(2)!.location, 'Madurai');
      expect(find.text('Hospital saved'), findsOneWidget);
    });

    testWidgets('a name clash offers to merge', (tester) async {
      final env = await pumpRecords(tester, const HospitalsSettingsScreen());
      await _tap(tester, find.byKey(const ValueKey('hospitalRow-2')));
      await tester.enterText(find.byKey(const ValueKey('editHospitalName')), 'APOLLO HOSPITALS');
      await _tap(tester, find.widgetWithText(FilledButton, 'Save'));
      expect(find.text('Apollo Hospital already exists'), findsOneWidget);
      await _tap(tester, find.widgetWithText(FilledButton, 'Merge'));
      expect(env.world.hospitals.map((h) => h.id), [1]);
      expect(env.world.docs.firstWhere((d) => d.id == 6).hospitalId, 1, reason: 'records moved');
      expect(env.world.docs.firstWhere((d) => d.id == 6).hospital, 'City Lab', reason: 'printed text kept');
    });

    testWidgets('merge duplicates: select, then choose the name to keep', (tester) async {
      final env = await pumpRecords(tester, const HospitalsSettingsScreen());
      await _tap(tester, find.byKey(const ValueKey('mergeMode')));
      await _tap(tester, find.byKey(const ValueKey('mergeSelect-1')));
      await _tap(tester, find.byKey(const ValueKey('mergeSelect-2')));
      await _tap(tester, find.byKey(const ValueKey('mergeSelected')));
      expect(find.text('Keep which name?'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('mergeTarget-2')));
      expect(env.world.hospitals.map((h) => h.name), ['City Lab']);
      expect(env.world.docs.where((d) => d.hospitalId == 2), hasLength(5));
      expect(find.text('Hospitals merged'), findsOneWidget);
    });

    testWidgets('delete explains records are kept', (tester) async {
      final env = await pumpRecords(tester, const HospitalsSettingsScreen());
      await _tap(tester, find.byKey(const ValueKey('hospitalMenu-1')));
      await _tap(tester, find.text('Delete').last);
      expect(find.text('Delete Apollo Hospital?'), findsOneWidget);
      expect(find.textContaining('Its records are kept.'), findsOneWidget);
      await _tap(tester, find.widgetWithText(FilledButton, 'Delete'));
      expect(env.world.hospital(1), isNull);
      expect(env.world.docs, hasLength(6));
      expect(env.world.docs.firstWhere((d) => d.id == 1).hospitalId, isNull);
      expect(env.world.docs.firstWhere((d) => d.id == 1).hospital, 'APOLLO HOSPITALS PVT LTD');
    });
  });

  group('filters', () {
    test('category and hospital filters match documents', () {
      final w = recordsWorld().world;
      const labs = DocumentQuery(category: RecordCategory.labReports);
      expect(w.docs.where(labs.matches).map((d) => d.id), [1, 2, 4, 5]);
      const apollo = DocumentQuery(hospitalId: 1);
      expect(w.docs.where(apollo.matches).map((d) => d.id), [1, 2, 3, 5]);
      const both = DocumentQuery(category: RecordCategory.billsReceipts, hospitalId: 1);
      expect(w.docs.where(both.matches).map((d) => d.id), [3]);
      expect(both.hasFilters, isTrue);
      expect(both.withoutCategory().withoutHospital().hasFilters, isFalse);
      expect(both.withText('x').category, RecordCategory.billsReceipts);
    });

    testWidgets('timeline filter sheet: category and hospital, for the active person', (tester) async {
      await pumpRecords(tester, const TimelineScreen(), person: const PersonFilter.person(1));
      expect(find.text('Old scan K'), findsOneWidget);
      await _tap(tester, find.byTooltip('Filter records'));
      expect(find.text('Category'), findsOneWidget);
      expect(find.text('Hospital or clinic'), findsOneWidget);
      expect(find.byKey(const ValueKey('filterCategory-appointments')), findsNothing);
      expect(find.byKey(const ValueKey('filterCategory-otherDocuments')), findsOneWidget);
      expect(find.byKey(const ValueKey('filterHospital-2')), findsNothing, reason: 'only hospitals of this person');
      await _tap(tester, find.byKey(const ValueKey('filterCategory-labReports')));
      await _tap(tester, find.byKey(const ValueKey('filterHospital-1')));
      await _tap(tester, find.text('Show results'));
      expect(find.text('Blood count K'), findsOneWidget);
      expect(find.text('Thyroid K'), findsOneWidget);
      expect(find.text('Old scan K'), findsNothing);
      expect(find.text('Bill K'), findsNothing);
      expect(find.text('Blood count R'), findsNothing);
      expect(find.text('Lab reports'), findsWidgets, reason: 'active filter chip');
    });
  });
}
