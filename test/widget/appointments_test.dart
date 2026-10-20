import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/home/presentation/app_navigation_bar.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/core/utils/date_format.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/presentation/appointment_details_screen.dart';
import 'package:medrecords/features/appointments/presentation/appointment_form_screen.dart';
import 'package:medrecords/features/appointments/presentation/appointments_screen.dart';
import 'package:medrecords/features/appointments/presentation/follow_up_section.dart' show noFollowUpText;
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/document_viewer_screen.dart';
import 'package:medrecords/features/home/presentation/home_shell.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/features/trends/presentation/trends_screen.dart';

import '../helpers/person_switcher.dart';
import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/test_clock.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

// One appointment system: follow-ups are document information that the
// user can schedule as an appointment. Synthetic data only.

MedicalDocument _rx({
  DateTime? documentDate,
  DateTime? followUpDate,
  String? followUpTime,
  String? instructions,
  String? doctor = 'Dr. Test Kumar',
  String? hospital = 'Test Clinic',
  bool undated = false,
}) =>
    MedicalDocument(
      id: 7,
      type: DocumentType.prescription,
      title: 'Prescription',
      fileRef: '7.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      documentDate: undated ? null : documentDate ?? DateTime(2026, 9, 15),
      followUpDate: followUpDate,
      followUpTime: followUpTime,
      followUpInstructions: instructions,
      doctor: doctor,
      hospital: hospital,
      personId: 1,
    );

class _Env {
  _Env(this.docs, this.appointments, this.medicines, this.scheduler);
  final FakeRepository docs;
  final FakeAppointmentRepository appointments;
  final FakeMedicinesRepository medicines;
  final FakeReminderScheduler scheduler;
}

Future<_Env> _pump(
  WidgetTester tester,
  Widget home, {
  List<MedicalDocument> docs = const [],
  List<Appointment> appointments = const [],
  double textScale = 1,
  Size size = const Size(1080, 5000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = size.width > 500 ? 2 : 1;
  addTearDown(tester.view.reset);
  final env = _Env(
    FakeRepository(List.of(docs)),
    FakeAppointmentRepository(List.of(appointments)),
    FakeMedicinesRepository(),
    FakeReminderScheduler(),
  );
  await tester.pumpWidget(AppScope(
    documents: env.docs,
    search: LocalDocumentSearch(env.docs),
    people: FakePersonRepository([Person(id: 1, name: 'Asha', createdAt: DateTime(2026, 1, 1))]),
    medicines: env.medicines,
    appointments: env.appointments,
    reminderScheduler: env.scheduler,
    child: MaterialApp(
      theme: AppTheme.light(),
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
  // Lazily built lists (large text, small phone): scroll to it first.
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(f, 200,
        scrollable: find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first);
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) => _tap(tester, find.text('Save visit'));

Appointment _appt({
  int id = 1,
  DateTime? date,
  String? time = '10:00',
  String? doctor = 'Dr. Test Kumar',
  int? sourceDocumentId = 7,
  bool reminder = false,
  AppointmentDateOrigin? origin = AppointmentDateOrigin.user,
}) =>
    Appointment(
      id: id,
      date: date ?? DateTime(2030, 3, 12),
      time: time,
      doctor: doctor,
      hospital: 'Test Clinic',
      personId: 1,
      sourceDocumentId: sourceDocumentId,
      sourceDocumentLabel: sourceDocumentId == null ? null : 'Prescription — 15 Sep 2026',
      reminderEnabled: reminder,
      reminderOffset: reminder ? ReminderOffset.dayBefore : null,
      dateOrigin: origin,
      createdAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    );

void main() {
  group('follow-up section on the record', () {
    testWidgets('exact next-visit date with time', (tester) async {
      final doc = _rx(followUpDate: DateTime(2026, 10, 10), followUpTime: '10:30');
      await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      expect(find.text('Follow-up'), findsOneWidget);
      expect(find.text('Next visit: 10 October 2026, 10:30 AM'), findsOneWidget);
      expect(find.text('Schedule a visit'), findsOneWidget);
      expect(find.text('Add next visit date'), findsNothing);
    });

    testWidgets('interval: text, suggested date and what it is based on', (tester) async {
      final doc = _rx(instructions: 'Review after 4 weeks');
      await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      expect(find.text('Review after 4 weeks'), findsOneWidget);
      expect(find.text('Suggested: 13 October 2026'), findsOneWidget);
      expect(find.text('Based on 4 weeks after 15 September 2026'), findsOneWidget);
      expect(find.text('Schedule a visit'), findsOneWidget);
    });

    testWidgets('no follow-up and nothing written', (tester) async {
      final none = _rx(instructions: 'No follow-up required');
      await _pump(tester, DocumentDetailsScreen(document: none), docs: [none]);
      expect(find.text('No follow-up required'), findsOneWidget);
      expect(find.text('Schedule a visit'), findsOneWidget);

      final empty = _rx(doctor: 'Dr. Test Kumar');
      await _pump(tester, DocumentDetailsScreen(document: empty), docs: [empty]);
      expect(find.text(noFollowUpText), findsOneWidget);
      expect(find.text('Schedule a visit'), findsOneWidget);
    });

    testWidgets('conditional follow-up, and an unclear one asks to check', (tester) async {
      final doc = _rx(instructions: 'Return if symptoms worsen');
      await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      expect(find.text('Return if symptoms worsen'), findsOneWidget);
      expect(find.textContaining('Suggested'), findsNothing);
      expect(find.text('Schedule a visit'), findsOneWidget);

      final unclear = _rx(instructions: 'Review with reports');
      await _pump(tester, DocumentDetailsScreen(document: unclear), docs: [unclear]);
      expect(find.text('Review with reports'), findsOneWidget);
      expect(find.text('Check this against the original document.'), findsOneWidget);
    });

    testWidgets('an appointment already scheduled from the record is shown with View appointment', (tester) async {
      final doc = _rx(followUpDate: DateTime(2030, 3, 12));
      await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc], appointments: [_appt()]);
      expect(find.text('Visit scheduled: 12 March 2030, 10:00 AM'), findsOneWidget);
      expect(find.text('Schedule a visit'), findsNothing);
      await _tap(tester, find.text('View scheduled visit'));
      expect(find.byType(AppointmentDetailsScreen), findsOneWidget);
    });
  });

  group('schedule appointment', () {
    // Fixture follow-ups (10, 13, 20 Oct 2026) must stay in the future.
    setUp(() => setTestToday(defaultTestToday));

    testWidgets('from an exact date: pre-filled from this record; the record is not changed', (tester) async {
      final doc = _rx(followUpDate: DateTime(2026, 10, 10), followUpTime: '10:30');
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      await _tap(tester, find.text('Schedule a visit'));
      expect(find.byType(AppointmentFormScreen), findsOneWidget);
      expect(find.text('10 October 2026'), findsOneWidget);
      expect(find.text('10:30 AM'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Dr. Test Kumar'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Test Clinic'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Follow-up from Prescription — 15 Sep 2026'), findsOneWidget);
      expect(find.text('Asha'), findsOneWidget);
      expect(find.text('Linked record: Prescription — 15 Sep 2026'), findsOneWidget);
      expect(find.text('Date from the document'), findsOneWidget);
      expect(find.textContaining('From: '), findsNothing);
      // Reminder is off by default.
      expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isFalse);

      await _save(tester);
      final a = env.appointments.appointments.single;
      expect(a.date, DateTime(2026, 10, 10));
      expect(a.time, '10:30');
      expect(a.doctor, 'Dr. Test Kumar');
      expect(a.hospital, 'Test Clinic');
      expect(a.personId, 1);
      expect(a.sourceDocumentId, 7);
      expect(a.reminderEnabled, isFalse);
      expect(env.docs.updates, isEmpty, reason: 'scheduling never changes the record');
      expect(env.docs.docs.single.followUpDate, DateTime(2026, 10, 10));
      expect(env.scheduler.permissionRequests, 0, reason: 'no reminder, no permission prompt');
      expect(find.textContaining('Visit scheduled:'), findsOneWidget, reason: 'the details screen updates');
    });

    testWidgets('from the suggested date', (tester) async {
      final doc = _rx(instructions: 'Review after 4 weeks');
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      await _tap(tester, find.text('Schedule a visit'));
      expect(find.text('13 October 2026'), findsOneWidget);
      expect(find.textContaining('Based on 4 weeks after 15 September 2026'), findsOneWidget);
      expect(find.text('Not set'), findsOneWidget, reason: 'no time is invented');
      await _save(tester);
      expect(env.appointments.appointments.single.date, DateTime(2026, 10, 13));
      expect(env.appointments.appointments.single.time, isNull);
    });

    testWidgets('the user changes the suggested date', (tester) async {
      final doc = _rx(instructions: 'Review after 4 weeks');
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      await _tap(tester, find.text('Schedule a visit'));
      await _tap(tester, find.text('13 October 2026'));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('20 October 2026'), findsOneWidget);
      expect(find.textContaining('Based on'), findsNothing, reason: 'no longer the suggestion');
      expect(find.text('Date chosen by you'), findsOneWidget);
      await _save(tester);
      expect(env.appointments.appointments.single.date, DateTime(2026, 10, 20));
      expect(env.appointments.appointments.single.dateOrigin, AppointmentDateOrigin.user);
    });

    testWidgets('missing doctor, hospital and time stay empty ("Not specified")', (tester) async {
      final doc = _rx(followUpDate: DateTime(2030, 3, 12), doctor: null, hospital: null);
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      await _tap(tester, find.text('Schedule a visit'));
      expect(find.text('Not set'), findsOneWidget);
      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields[0].controller!.text, isEmpty, reason: 'doctor');
      expect(fields[1].controller!.text, isEmpty, reason: 'hospital');
      expect(fields[0].decoration!.hintText, 'Not specified');
      await _save(tester);
      final a = env.appointments.appointments.single;
      expect((a.doctor, a.hospital, a.time), (null, null, null));
    });

    testWidgets('the document date never becomes the appointment date', (tester) async {
      final doc = _rx(instructions: 'Return if symptoms worsen');
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      await _tap(tester, find.text('Schedule a visit'));
      expect(find.text('Choose a date'), findsOneWidget);
      expect(find.text('15 September 2026'), findsNothing);
      await _save(tester);
      expect(find.text('Choose the visit date.'), findsOneWidget);
      expect(env.appointments.appointments, isEmpty);
    });

    testWidgets('opening a record with a suggested date never creates an appointment', (tester) async {
      final doc = _rx(instructions: 'Review after 4 weeks');
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      expect(find.text('Suggested: 13 October 2026'), findsOneWidget);
      expect(env.appointments.appointments, isEmpty);
      expect(env.medicines.reminders, isEmpty);
    });

    testWidgets('source document: View original document opens the viewer', (tester) async {
      final doc = _rx(followUpDate: DateTime(2030, 3, 12));
      await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      await _tap(tester, find.text('Schedule a visit'));
      expect(find.text('Linked record: Prescription — 15 Sep 2026'), findsOneWidget);
      await _tap(tester, find.text('View original document'));
      expect(find.byType(DocumentViewerScreen), findsOneWidget);
    });

    testWidgets('reminder enabled: 1 day before by default, the time can be seen and saved', (tester) async {
      final doc = _rx(followUpDate: DateTime(2030, 3, 12), followUpTime: '10:00');
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      await _tap(tester, find.text('Schedule a visit'));
      await _tap(tester, find.byType(SwitchListTile));
      expect(find.text('Same day'), findsOneWidget);
      expect(find.text('1 day before'), findsOneWidget);
      expect(find.text('Custom'), findsOneWidget);
      expect(find.text('Reminder time: 9:00 AM'), findsOneWidget);
      await _tap(tester, find.text('Same day'));
      expect(find.text('Reminder time: 8:00 AM'), findsOneWidget, reason: '2 hours before 10:00 AM');
      await _tap(tester, find.text('1 day before'));
      await _save(tester);
      final a = env.appointments.appointments.single;
      expect(a.reminderEnabled, isTrue);
      expect(a.reminderOffset, ReminderOffset.dayBefore);
      expect(a.reminderAlertAt, DateTime(2030, 3, 11, 9));
      expect(env.scheduler.permissionRequests, 1);
    });
  });

  group('appointments screen', () {
    testWidgets('empty state, then a manual appointment without a document', (tester) async {
      final env = await _pump(tester, const AppointmentsScreen());
      expect(find.text('No visits scheduled yet'), findsOneWidget);
      await _tap(tester, find.text('Schedule a visit').first);
      expect(find.text('Schedule a visit'), findsWidgets);
      expect(find.text('Choose a date'), findsOneWidget);
      expect(find.textContaining('Source'), findsNothing);
      await _tap(tester, find.text('Choose a date'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await _save(tester);
      final a = env.appointments.appointments.single;
      expect(a.sourceDocumentId, isNull);
      expect(a.reminderEnabled, isFalse);
      expect(find.text('Time not set'), findsOneWidget);
      // No doctor or hospital: the line is left out, not filled with a blank.
      expect(find.text('Not specified'), findsNothing);
    });

    testWidgets('upcoming soonest first, then past; reminder state; person filter', (tester) async {
      await _pump(tester, const AppointmentsScreen(), appointments: [
        _appt(id: 1, date: DateTime(2031, 1, 5), doctor: 'Dr. Later'),
        _appt(id: 2, date: DateTime(2030, 1, 5), doctor: 'Dr. Sooner', reminder: true),
        _appt(id: 3, date: DateTime(2020, 1, 5), doctor: 'Dr. Past', time: null),
      ]);
      double y(String t) => tester.getTopLeft(t.startsWith('Dr.') ? find.textContaining(t) : find.text(t)).dy;
      expect(y('Upcoming'), lessThan(y('Dr. Sooner')));
      expect(y('Dr. Sooner'), lessThan(y('Dr. Later')));
      expect(y('Dr. Later'), lessThan(y('Past')));
      expect(y('Past'), lessThan(y('Dr. Past')));
      expect(find.text('Reminder: 1 day before, 9:00 AM'), findsOneWidget);
      expect(find.text('No reminder'), findsNWidgets(2));
      expect(find.text('Time not set'), findsOneWidget);
      expect(find.text('View'), findsNWidgets(3));
      // Everyone belongs to Asha here; Unassigned shows none.
      await switchPerson(tester, 'Unassigned');
      expect(find.textContaining('Dr. '), findsNothing);
    });

    testWidgets('detail view: edit an appointment', (tester) async {
      final env = await _pump(tester, const AppointmentsScreen(), appointments: [_appt()]);
      await _tap(tester, find.text('View'));
      expect(find.text('12 March 2030'), findsOneWidget);
      expect(find.text('10:00 AM'), findsOneWidget);
      expect(find.text('Linked record: Prescription — 15 Sep 2026'), findsOneWidget);
      expect(find.text('Date chosen by you'), findsOneWidget);
      expect(find.text('Set reminder'), findsOneWidget);
      // Each action once: one Edit, and no Delete button on the page.
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete scheduled visit'), findsNothing);
      await _tap(tester, find.text('Edit'));
      await tester.enterText(find.widgetWithText(TextField, 'Dr. Test Kumar'), 'Dr. New Name');
      await _save(tester);
      expect(env.appointments.appointments.single.doctor, 'Dr. New Name');
      expect(find.text('Dr. New Name'), findsOneWidget, reason: 'the detail view follows the change');
    });

    testWidgets('detail view: Set reminder turns it on; then shows "Reminder: 1 day before"', (tester) async {
      final env = await _pump(tester, AppointmentDetailsScreen(appointmentId: 1), appointments: [_appt()]);
      await _tap(tester, find.text('Set reminder'));
      expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);
      await _save(tester);
      expect(env.appointments.appointments.single.reminderEnabled, isTrue);
      expect(find.text('Reminder: 1 day before, 9:00 AM'), findsOneWidget);
    });

    testWidgets('detail view: delete with confirmation', (tester) async {
      final env = await _pump(tester, const AppointmentsScreen(), appointments: [_appt(reminder: true)]);
      await _tap(tester, find.text('View'));
      // Delete is in the ⋮ menu, out of the way of everyday actions.
      expect(find.text('Delete scheduled visit'), findsNothing);
      await _tap(tester, find.byTooltip('More options'));
      await _tap(tester, find.text('Delete scheduled visit'));
      expect(find.text('Delete this scheduled visit?'), findsOneWidget);
      await _tap(tester, find.text('Delete'));
      expect(env.appointments.appointments, isEmpty);
      expect(find.text('Scheduled visit deleted.'), findsOneWidget);
      expect(find.text('No visits scheduled yet'), findsOneWidget);
    });

    testWidgets('a deleted source document is shown as such', (tester) async {
      final a = Appointment(
        id: 4,
        date: DateTime(2030, 3, 12),
        sourceDocumentLabel: 'Prescription — 15 Sep 2026',
        createdAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 10, 1),
      );
      await _pump(tester, AppointmentDetailsScreen(appointmentId: 4), appointments: [a]);
      expect(find.text('Source document deleted'), findsOneWidget);
    });

    testWidgets('1.6x text: list and form lay out without overflow', (tester) async {
      await _pump(
        tester,
        const AppointmentsScreen(),
        appointments: [_appt(reminder: true), _appt(id: 2, date: DateTime(2020, 1, 5), time: null)],
        textScale: 1.6,
        size: const Size(360, 740),
      );
      expect(tester.takeException(), isNull);
      await _tap(tester, find.text('View').first);
      expect(tester.takeException(), isNull);
      await _tap(tester, find.text('Edit'));
      expect(tester.takeException(), isNull);
      await _tap(tester, find.byType(SwitchListTile));
      expect(tester.takeException(), isNull);
      // It was on: now off, then on again with the choices shown.
      expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isFalse);
      await _tap(tester, find.byType(SwitchListTile));
      await _tap(tester, find.text('Custom'));
      expect(tester.takeException(), isNull);
      await _save(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('1.6x text, reminder on: Save appointment stays pinned on screen', (tester) async {
      final env = await _pump(
        tester,
        AppointmentDetailsScreen(appointmentId: 1),
        appointments: [_appt()],
        textScale: 1.6,
        size: const Size(360, 740),
      );
      await _tap(tester, find.text('Set reminder'));
      await _tap(tester, find.text('Custom'));
      expect(tester.takeException(), isNull);
      // The form is taller than the screen, yet Save is visible without
      // scrolling, at least 48dp tall, and inside the screen.
      final save = find.widgetWithText(FilledButton, 'Save visit');
      final rect = tester.getRect(save);
      expect(rect.height, greaterThanOrEqualTo(48));
      expect(rect.bottom, lessThanOrEqualTo(740));
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(
        find.ancestor(of: save, matching: find.byWidgetPredicate((w) => w is Scaffold && w.bottomNavigationBar != null)),
        findsOneWidget,
        reason: 'pinned in the bottom bar, not in the scrolling form',
      );
      await tester.tap(save.hitTestable());
      await tester.pumpAndSettle();
      expect(env.appointments.appointments.single.reminderEnabled, isTrue);
    });
  });

  testWidgets('timeline shows appointments as separate entries on their date', (tester) async {
    final doc = _rx(documentDate: DateTime(2026, 9, 15), instructions: 'Review after 4 weeks');
    await _pump(tester, const TimelineScreen(), docs: [doc], appointments: [_appt(date: DateTime(2026, 10, 13))]);
    expect(find.text('Scheduled visit'), findsOneWidget);
    expect(find.text('13 October 2026, 10:00 AM'), findsOneWidget);
    expect(find.text('Linked record: Prescription — 15 Sep 2026'), findsOneWidget);
    expect(find.text('Date chosen by you'), findsOneWidget);
    expect(find.textContaining('From: '), findsNothing);
    expect(find.text('October 2026'), findsOneWidget);
    // The interval-only follow-up is on the record card, not an appointment.
    expect(find.text('Follow-up: Review after 4 weeks'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Scheduled visit')).dy, lessThan(tester.getTopLeft(find.text('Prescription').first).dy));
    await _tap(tester, find.text('Scheduled visit'));
    expect(find.byType(AppointmentDetailsScreen), findsOneWidget);
  });

  testWidgets('an interval-only follow-up adds no timeline appointment', (tester) async {
    final doc = _rx(instructions: 'Review after 4 weeks');
    await _pump(tester, const TimelineScreen(), docs: [doc]);
    expect(find.text('Scheduled visit'), findsNothing);
  });

  testWidgets('bottom navigation: Records, Medicines, Health, More; Appointments in More', (tester) async {
    final doc = _rx();
    await _pump(tester, const HomeShell(), docs: [doc], appointments: [_appt(date: DateTime(2026, 8, 1), doctor: 'Dr Past Synthetic')]);
    final bar = find.byType(AppNavigationBar);
    expect([for (final d in tester.widget<AppNavigationBar>(bar).destinations) d.label],
        ['Records', 'Reminders', 'Health', 'More']);
    expect(find.descendant(of: bar, matching: find.text('Visits')), findsNothing);
    expect(find.byType(TimelineScreen), findsOneWidget);
    expect(tester.getSize(find.descendant(of: bar, matching: find.byType(InkResponse)).first).height, greaterThanOrEqualTo(48));

    await _tap(tester, find.descendant(of: bar, matching: find.text('Reminders')));
    expect(find.byType(MedicinesScreen), findsOneWidget);
    await _tap(tester, find.descendant(of: bar, matching: find.text('Health')));
    expect(find.byType(TrendsScreen), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('Health')), findsOneWidget,
        reason: 'the screen is titled like its tab');
    expect(find.text('Trends'), findsNothing);
    // A tab root: no back button.
    expect(find.byType(BackButton), findsNothing);
    await _tap(tester, find.descendant(of: bar, matching: find.text('More')));
    for (final item in ['Visit Schedule', 'Share with doctor', 'Settings']) {
      expect(find.text(item), findsOneWidget);
    }
    expect(find.text('Trends'), findsNothing, reason: 'the Health screen is a tab, not a More item');

    // Appointments open as a pushed screen with a back button and Add.
    await _tap(tester, find.text('Visit Schedule'));
    expect(find.byType(AppointmentsScreen), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.text('Schedule a visit'), findsOneWidget);
    expect(find.textContaining('Dr Past Synthetic'), findsWidgets, reason: 'past appointments are listed');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentsScreen), findsNothing);
    await _tap(tester, find.text('Settings'));
    expect(find.text('Settings'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, find.descendant(of: bar, matching: find.text('Records')));
    expect(find.text('Prescription'), findsWidgets, reason: 'the timeline is kept');
  });

  group('date consistency', () {
    final now = appNow();
    final today = DateTime(now.year, now.month, now.day);

    testWidgets('interval follow-up without a document date: no suggested date', (tester) async {
      final doc = _rx(instructions: 'Review after 4 weeks', undated: true);
      await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      expect(find.text('Review after 4 weeks'), findsOneWidget);
      expect(find.text('Suggested date not available — the document date is not known'), findsOneWidget);
      expect(find.textContaining('Based on'), findsNothing);
    });

    testWidgets('source document without a date: "date not specified"', (tester) async {
      final doc = _rx(followUpDate: DateTime(2030, 3, 12), undated: true);
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      await _tap(tester, find.text('Schedule a visit'));
      expect(find.text('Linked record: Prescription — date not specified'), findsOneWidget);
      expect(find.text('Date from the document'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Follow-up from Prescription'), findsOneWidget);
      await _save(tester);
      final a = env.appointments.appointments.single;
      await _pump(tester, AppointmentDetailsScreen(appointmentId: a.id), docs: [doc], appointments: [a]);
      expect(find.text('Linked record: Prescription — date not specified'), findsOneWidget);
      expect(find.text('Date from the document'), findsOneWidget);
    });

    testWidgets('an appointment before the document date asks first; Cancel saves nothing', (tester) async {
      final docDate = today.add(const Duration(days: 30));
      final doc = _rx(documentDate: docDate, followUpDate: today.add(const Duration(days: 20)));
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      await _tap(tester, find.text('Schedule a visit'));
      await _save(tester);
      expect(find.text('This visit is before the document date (${formatShortDate(docDate)}). Save anyway?'),
          findsOneWidget);
      await _tap(tester, find.text('Cancel'));
      expect(env.appointments.appointments, isEmpty);
      expect(find.byType(AppointmentFormScreen), findsOneWidget);

      await _save(tester);
      await _tap(tester, find.text('Save anyway'));
      expect(env.appointments.appointments.single.date, today.add(const Duration(days: 20)));
    });

    testWidgets('a date that has passed asks to save as a past appointment', (tester) async {
      final past = today.subtract(const Duration(days: 3));
      final doc = _rx(documentDate: today.subtract(const Duration(days: 30)), followUpDate: past);
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      await _tap(tester, find.text('Schedule a visit'));
      await _save(tester);
      expect(find.text('This date has passed. Save as a past visit?'), findsOneWidget);
      await _tap(tester, find.text('Save as past'));
      expect(env.appointments.appointments.single.date, past, reason: 'the date is never changed');
    });

    testWidgets('a reminder time that has passed is said before and after saving', (tester) async {
      // Today, 1 day before: the alert was yesterday.
      final doc = _rx(documentDate: today.subtract(const Duration(days: 30)), followUpDate: today, followUpTime: '23:59');
      final env = await _pump(tester, DocumentDetailsScreen(document: doc), docs: [doc]);
      await _tap(tester, find.text('Schedule a visit'));
      await _tap(tester, find.byType(SwitchListTile));
      final yesterday = formatLongDate(today.subtract(const Duration(days: 1)));
      expect(
          find.text('Reminder time has passed: $yesterday at 9:00 AM. No notification will be sent for that time.'),
          findsOneWidget);
      expect(find.text('Change reminder time'), findsOneWidget);
      await _save(tester);
      expect(find.text('This date has passed. Save as a past visit?'), findsNothing);
      expect(env.appointments.appointments, hasLength(1));
      expect(find.textContaining(reminderPassedMessage), findsOneWidget);
      expect(env.scheduler.permissionRequests, 0, reason: 'nothing will be scheduled');
    });
  });

  group('reminder status in the form (reported case: 20 Oct 2026 11:56)', () {
    final now = DateTime(2026, 10, 20, 11, 56);
    const passed =
        'Reminder time has passed: 20 October 2026 at 9:00 AM. No notification will be sent for that time.';
    Appointment visit({bool morningOf = false}) => Appointment(
          id: 4,
          date: DateTime(2026, 10, 21),
          time: '10:00',
          reminderEnabled: true,
          reminderOffset: ReminderOffset.dayBefore,
          reminderTime: '09:00',
          reminderMorningOf: morningOf,
          createdAt: DateTime(2026, 10, 1),
          updatedAt: DateTime(2026, 10, 1),
        );

    // Opened from a screen with a Scaffold, so the snackbar shown after
    // Save (when the form closes) can be read.
    Future<_Env> openForm(WidgetTester tester, Appointment a) async {
      final env = await _pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context)
                  .push<void>(MaterialPageRoute(builder: (_) => AppointmentFormScreen.edit(existing: a))),
              child: const Text('open form'),
            ),
          ),
        ),
        appointments: [a],
      );
      await _tap(tester, find.text('open form'));
      return env;
    }

    testWidgets('passed reminder: exact date and time, Change opens the time picker', (tester) async {
      setTestToday(now);
      await openForm(tester, visit());
      expect(find.text(passed), findsOneWidget);
      expect(find.textContaining("You'll be reminded"), findsNothing);
      await _tap(tester, find.text('Change reminder time'));
      expect(find.byType(TimePickerDialog), findsOneWidget);
    });

    testWidgets('one-tap suggestion moves it to the visit day; saving then requests permission', (tester) async {
      setTestToday(now);
      final env = await openForm(tester, visit());
      await _tap(tester, find.text('Remind on 21 October 2026 at 9:00 AM instead'));
      expect(find.text(passed), findsNothing);
      expect(find.text("You'll be reminded on 21 October 2026 at 9:00 AM."), findsOneWidget);
      await _save(tester);
      final saved = env.appointments.appointments.single;
      expect(saved.reminderOffset, ReminderOffset.sameDay);
      expect(saved.reminderAlertAt, DateTime(2026, 10, 21, 9));
      expect(find.text('Changes saved.'), findsOneWidget);
      expect(env.scheduler.permissionRequests, 1);
    });

    testWidgets('saving with a passed reminder never says a reminder was set', (tester) async {
      setTestToday(now);
      final env = await openForm(tester, visit());
      await _save(tester);
      expect(find.text('Changes saved. $reminderPassedMessage'), findsOneWidget);
      expect(find.textContaining("You'll"), findsNothing);
      expect(env.scheduler.permissionRequests, 0);
    });

    testWidgets('extra day-of alert still to come: its own line, and the save note says so', (tester) async {
      setTestToday(now);
      final env = await openForm(tester, visit(morningOf: true));
      expect(find.text(passed), findsOneWidget);
      expect(find.text('The reminder on the day of the visit is still set: 21 October 2026 at 8:00 AM.'),
          findsOneWidget);
      await _save(tester);
      expect(
          find.text("Changes saved. The first reminder time has passed; you'll still be reminded on "
              '21 October 2026 at 8:00 AM.'),
          findsOneWidget);
      expect(env.scheduler.permissionRequests, 1);
    });

    testWidgets('future reminder: confirmation line only', (tester) async {
      setTestToday(DateTime(2026, 10, 20, 8));
      await openForm(tester, visit());
      expect(find.text("You'll be reminded on 20 October 2026 at 9:00 AM."), findsOneWidget);
      expect(find.text('Change reminder time'), findsNothing);
    });
  });
}
