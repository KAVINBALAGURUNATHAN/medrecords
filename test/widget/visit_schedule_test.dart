import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/presentation/appointment_details_screen.dart';
import 'package:medrecords/features/appointments/presentation/appointment_flows.dart';
import 'package:medrecords/features/appointments/presentation/appointment_form_screen.dart';
import 'package:medrecords/features/appointments/presentation/appointments_screen.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/test_clock.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

// The Visit Schedule: one create action per state, duplicate warnings,
// visits from a record, English and Tamil. Synthetic data only.

final _en = lookupAppLocalizations(AppLanguages.english);
final _ta = lookupAppLocalizations(AppLanguages.tamil);

MedicalDocument _letter({int personId = 1}) => MedicalDocument(
      id: 7,
      type: DocumentType.appointment,
      title: 'Appointment',
      fileRef: '7.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      documentDate: DateTime(2026, 9, 15),
      followUpDate: DateTime(2026, 10, 10),
      followUpTime: '10:30',
      doctor: 'Dr. Test Kumar',
      hospital: 'Test Clinic',
      personId: personId,
    );

Appointment _visit(
  int id, {
  int? personId = 1,
  DateTime? date,
  String? time = '10:00',
  String? hospital = 'Test Clinic',
  String? doctor,
  int? sourceDocumentId,
}) =>
    Appointment(
      id: id,
      date: date ?? DateTime(2026, 10, 10),
      time: time,
      hospital: hospital,
      doctor: doctor,
      personId: personId,
      sourceDocumentId: sourceDocumentId,
      sourceDocumentLabel: sourceDocumentId == null ? null : 'Appointment — 15 Sep 2026',
      createdAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    );

class _Env {
  _Env(this.docs, this.appointments, this.medicines);
  final FakeRepository docs;
  final FakeAppointmentRepository appointments;
  final FakeMedicinesRepository medicines;
}

/// A 360dp-wide phone.
Future<_Env> _pump(
  WidgetTester tester,
  Widget home, {
  List<MedicalDocument> docs = const [],
  List<Appointment> appointments = const [],
  bool tamil = false,
  double textScale = 1,
  double height = 800,
}) async {
  tester.view.physicalSize = Size(1080, height * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = tamil ? AppLanguages.tamil : AppLanguages.english;
  setCurrentLocale(locale);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  final env = _Env(FakeRepository(List.of(docs)), FakeAppointmentRepository(List.of(appointments)), FakeMedicinesRepository());
  await tester.pumpWidget(AppScope(
    documents: env.docs,
    search: LocalDocumentSearch(env.docs),
    people: FakePersonRepository([
      Person(id: 1, name: 'Asha', createdAt: DateTime(2026, 1, 1)),
      Person(id: 2, name: 'Ravi', createdAt: DateTime(2026, 1, 2)),
    ]),
    medicines: env.medicines,
    appointments: env.appointments,
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: KeyedSubtree(key: UniqueKey(), child: home),
    ),
  ));
  await tester.pumpAndSettle();
  return env;
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// A screen with one button that schedules a visit from [doc].
class _ScheduleFrom extends StatelessWidget {
  const _ScheduleFrom(this.doc);
  final MedicalDocument doc;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => scheduleAppointmentFromDocument(context, doc),
            child: const Text('go'),
          ),
        ),
      );
}

void main() {
  setUp(() => setTestToday(defaultTestToday));

  group('one create action', () {
    testWidgets('empty: the empty state button only, no FAB', (tester) async {
      await _pump(tester, const AppointmentsScreen());
      expect(find.text('Visit Schedule'), findsOneWidget);
      expect(find.text('No visits scheduled yet'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('Schedule a visit'), findsOneWidget);
    });

    testWidgets('with visits: the list and exactly one FAB', (tester) async {
      await _pump(tester, const AppointmentsScreen(), appointments: [_visit(1)]);
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.text('Schedule a visit'), findsOneWidget);
      expect(find.byType(AppointmentCard), findsOneWidget);
      expect(find.text('No visits scheduled yet'), findsNothing);
    });

    testWidgets('another person selected with no visits: empty state, no FAB', (tester) async {
      await _pump(tester, const AppointmentsScreen(initialPerson: PersonFilter.person(2)), appointments: [_visit(1)]);
      expect(find.text('No visits scheduled for Ravi'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('Schedule a visit'), findsOneWidget);
      expect(find.byType(AppointmentCard), findsNothing, reason: "Asha's visit is not shown for Ravi");
    });
  });

  group('English and Tamil at 360dp, 1.6x text', () {
    for (final tamil in [false, true]) {
      final l = tamil ? _ta : _en;
      final lang = tamil ? 'Tamil' : 'English';

      testWidgets('$lang: Visit Schedule empty and listed, form and duplicate dialog lay out', (tester) async {
        await _pump(tester, const AppointmentsScreen(), tamil: tamil, textScale: 1.6);
        expect(find.text(l.apptTitle), findsOneWidget);
        expect(find.text(l.apptEmptyTitle), findsOneWidget);
        expect(find.text(l.apptNew), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _pump(tester, const AppointmentsScreen(initialPerson: PersonFilter.person(1)), tamil: tamil, textScale: 1.6, height: 2000, appointments: [
          _visit(1, date: DateTime(2026, 10, 2), time: null, hospital: null),
          _visit(2, date: DateTime(2026, 9, 1), doctor: 'Dr. Test Kumar'),
        ]);
        expect(find.text(l.apptUpcoming), findsOneWidget);
        expect(find.text(l.apptPast), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(tester.takeException(), isNull);

        // New visit on a day that already has one with nothing to tell
        // them apart: the duplicate dialog.
        await _tap(tester, find.byType(FloatingActionButton));
        expect(find.byType(AppointmentFormScreen), findsOneWidget);
        expect(find.text(l.apptNew), findsWidgets, reason: 'form title');
        await _tap(tester, find.text(l.apptChooseADate));
        await tester.tap(find.byType(TextButton).last); // the date picker's OK
        await tester.pumpAndSettle();
        await _tap(tester, find.text(l.apptSave));
        expect(find.text(l.apptDupTitle), findsOneWidget);
        expect(find.text(l.apptDupOpenExisting), findsOneWidget);
        expect(find.text(l.apptDupScheduleAnyway), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('duplicate warning', () {
    testWidgets('a likely match warns; Open existing saves nothing and opens it', (tester) async {
      final env = await _pump(tester, const AppointmentsScreen(initialPerson: PersonFilter.person(1)),
          appointments: [_visit(1, date: DateTime(2026, 10, 2), time: null, hospital: null)]);
      await _tap(tester, find.byType(FloatingActionButton));
      await _tap(tester, find.text('Choose a date'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Save visit'));
      expect(find.text('This visit may already be scheduled'), findsOneWidget);
      expect(find.byKey(const ValueKey('duplicateVisit-1')), findsOneWidget);
      await _tap(tester, find.text('Open existing'));
      expect(find.byType(AppointmentDetailsScreen), findsOneWidget);
      expect(find.byType(AppointmentFormScreen), findsNothing);
      expect(env.appointments.appointments, hasLength(1), reason: 'nothing merged, nothing added');
    });

    testWidgets('Schedule anyway saves a second visit; the first is kept', (tester) async {
      final env = await _pump(tester, const AppointmentsScreen(initialPerson: PersonFilter.person(1)),
          appointments: [_visit(1, date: DateTime(2026, 10, 2), time: null, hospital: null)]);
      await _tap(tester, find.byType(FloatingActionButton));
      await _tap(tester, find.text('Choose a date'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Save visit'));
      await _tap(tester, find.text('Schedule anyway'));
      expect(env.appointments.appointments.map((a) => a.id), [1, 2]);
    });

    testWidgets('from a record: a visit at the same place and time warns', (tester) async {
      final doc = _letter();
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc], appointments: [_visit(1)]);
      await _tap(tester, find.text('Schedule a visit'));
      await _tap(tester, find.text('Save visit'));
      expect(find.text('This visit may already be scheduled'), findsOneWidget);
      await _tap(tester, find.text('Cancel'));
      expect(find.byType(AppointmentFormScreen), findsOneWidget, reason: 'Cancel keeps the form');
      expect(env.appointments.appointments, hasLength(1));
    });

    testWidgets('legitimate separate visits are not warned (other time, day, hospital or person)', (tester) async {
      final doc = _letter();
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc], appointments: [
        _visit(1, time: '15:00'),
        _visit(2, date: DateTime(2026, 10, 11), time: '10:30'),
        _visit(3, time: '10:30', hospital: 'Lakeview Hospital'),
        _visit(4, time: '10:30', personId: 2),
      ]);
      await _tap(tester, find.text('Schedule a visit'));
      await _tap(tester, find.text('Save visit'));
      expect(find.text('This visit may already be scheduled'), findsNothing);
      expect(env.appointments.appointments, hasLength(5));
      final saved = env.appointments.appointments.last;
      expect(saved.sourceDocumentId, 7);
      expect(saved.personId, 1);
    });
  });

  group('from a record already linked to a visit', () {
    testWidgets('offers the existing visit; Open existing creates nothing', (tester) async {
      final doc = _letter();
      final env = await _pump(tester, _ScheduleFrom(doc), docs: [doc], appointments: [_visit(1, sourceDocumentId: 7)]);
      await _tap(tester, find.text('go'));
      expect(find.text('A visit is already scheduled from this record'), findsOneWidget);
      await _tap(tester, find.text('Open existing'));
      expect(find.byType(AppointmentDetailsScreen), findsOneWidget);
      expect(find.byType(AppointmentFormScreen), findsNothing);
      expect(env.appointments.appointments, hasLength(1));
    });

    testWidgets('Schedule anyway opens the form and is not asked again on Save', (tester) async {
      final doc = _letter();
      final env = await _pump(tester, _ScheduleFrom(doc), docs: [doc], appointments: [_visit(1, sourceDocumentId: 7)]);
      await _tap(tester, find.text('go'));
      await _tap(tester, find.text('Schedule anyway'));
      expect(find.byType(AppointmentFormScreen), findsOneWidget);
      await _tap(tester, find.text('Save visit'));
      expect(find.text('This visit may already be scheduled'), findsNothing);
      expect(env.appointments.appointments, hasLength(2));
      expect(env.medicines.reminders, isEmpty, reason: 'no general reminder from scheduling a visit');
    });

    testWidgets("another person's visit linked to the record is not offered", (tester) async {
      final doc = _letter();
      await _pump(tester, _ScheduleFrom(doc), docs: [doc], appointments: [_visit(1, sourceDocumentId: 7, personId: 2)]);
      await _tap(tester, find.text('go'));
      expect(find.text('A visit is already scheduled from this record'), findsNothing);
      expect(find.byType(AppointmentFormScreen), findsOneWidget);
    });
  });

  testWidgets('a visit without a document shows no linked record', (tester) async {
    await _pump(tester, const AppointmentDetailsScreen(appointmentId: 1), appointments: [_visit(1)]);
    expect(find.text('Scheduled visit'), findsOneWidget);
    expect(find.textContaining('Linked record'), findsNothing);
    expect(find.text('Open record'), findsNothing);
  });

  testWidgets('Linked record opens the record itself', (tester) async {
    final doc = _letter();
    await _pump(tester, const AppointmentDetailsScreen(appointmentId: 1),
        docs: [doc], appointments: [_visit(1, sourceDocumentId: 7)]);
    expect(find.textContaining('Linked record'), findsOneWidget);
    await _tap(tester, find.text('Open record'));
    expect(find.byType(DocumentDetailsScreen), findsOneWidget);
  });
}
