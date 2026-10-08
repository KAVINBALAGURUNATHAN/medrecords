import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/appointments/presentation/appointment_form_screen.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';
import 'package:medrecords/features/medicines/application/reminder_settings.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/reminder.dart';
import 'package:medrecords/features/medicines/presentation/document_reminders_sheet.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/memory_secret_store.dart';
import '../helpers/test_clock.dart';
import 'ui_flow_test.dart' show FakeRepository;

// Reminders offered after a record is saved. Synthetic data only.

final _now = DateTime(2026, 10, 5, 8);

MedicalDocument _rx({
  DateTime? followUpDate,
  String? followUpTime,
  String? instructions,
  List<Medicine> medicines = const [
    Medicine(name: 'Tab Paracetamol', dosage: '500 mg', frequency: '1-0-1', duration: 'x 5 days'),
    Medicine(name: 'Syp Cough', frequency: 'as directed'),
  ],
}) =>
    MedicalDocument(
      id: 7,
      type: DocumentType.prescription,
      title: 'Prescription',
      fileRef: 'rx.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: _now,
      documentDate: DateTime(2026, 10, 4),
      doctor: 'Dr. Test Kumar',
      medicines: medicines,
      followUpDate: followUpDate,
      followUpTime: followUpTime,
      followUpInstructions: instructions,
    );

class _Env {
  _Env(this.medicines, this.scheduler, this.settings, this.appointments);
  final FakeMedicinesRepository medicines;
  final FakeReminderScheduler scheduler;
  final ReminderSettings settings;
  final FakeAppointmentRepository appointments;
}

/// A screen with a "Saved" button that runs the post-save offer for [doc].
Future<_Env> _pump(
  WidgetTester tester,
  MedicalDocument doc, {
  MedicalDocument? before,
  bool auto = false,
  double textScale = 1,
  Size size = const Size(420, 900),
  FakeMedicinesRepository? medicines,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final settings = ReminderSettings(MemorySecretStore());
  if (auto) await settings.setAutoFromDocuments(true);
  final env = _Env(medicines ?? FakeMedicinesRepository(), FakeReminderScheduler(), settings, FakeAppointmentRepository());
  final docs = FakeRepository([doc]);
  await tester.pumpWidget(AppScope(
    documents: docs,
    search: LocalDocumentSearch(docs),
    medicines: env.medicines,
    appointments: env.appointments,
    reminderScheduler: env.scheduler,
    reminderSettings: settings,
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => offerRemindersAfterSave(context, doc, before: before, clock: () => _now),
              child: const Text('Saved'),
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('Saved'));
  await tester.pumpAndSettle();
  return env;
}

bool _ticked(WidgetTester tester, String title) => tester
    .widget<Checkbox>(find.descendant(
      of: find.ancestor(of: find.text(title), matching: find.byType(Row)).first,
      matching: find.byType(Checkbox),
    ))
    .value!;

void main() {
  // The fixtures (record of 4 Oct, follow-ups 5-18 Oct 2026) are anchored to _now.
  setUp(() => setTestToday(_now));

  testWidgets('lists medicines (unclear schedules unticked) and a follow-up row; creates only the medicines',
      (tester) async {
    final env = await _pump(tester, _rx(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30'));
    expect(find.text('Set reminders'), findsOneWidget);
    expect(_ticked(tester, 'Tab Paracetamol 500 mg'), isTrue);
    expect(find.textContaining('until 8 Oct 2026'), findsOneWidget);
    expect(_ticked(tester, 'Syp Cough'), isFalse);
    expect(find.text('Set times'), findsOneWidget);
    // The follow-up is document information: a row with [Schedule
    // appointment], no tick box, never a visit reminder.
    expect(find.text('Follow-up'), findsOneWidget);
    expect(find.text('Next visit: 12 October 2026, 10:30 AM'), findsOneWidget);
    expect(find.text('Schedule appointment'), findsOneWidget);
    expect(find.byType(Checkbox), findsNWidgets(2));

    await tester.tap(find.text('Turn on 1 reminder'));
    await tester.pumpAndSettle();
    expect(env.medicines.plans.single.medicineName, 'Tab Paracetamol');
    expect(env.medicines.plans.single.times, const [DoseTime(8, 0), DoseTime(21, 0)]);
    expect(env.medicines.plans.single.endDate, DateTime(2026, 10, 8));
    expect(env.medicines.reminders, isEmpty, reason: 'no visit reminders any more');
    expect(env.appointments.appointments, isEmpty, reason: 'never automatic');
    expect(env.scheduler.permissionRequests, 1);
    expect(find.text('Turned on 1 reminder.'), findsOneWidget);
  });

  testWidgets('unticking changes the count; Not now creates nothing', (tester) async {
    final env = await _pump(tester, _rx(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30'));
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    expect(find.text('Turn on 0 reminders'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(env.medicines.plans, isEmpty);
    expect(env.medicines.reminders, isEmpty);
    expect(env.appointments.appointments, isEmpty);
  });

  testWidgets('"after 2 weeks": a follow-up row; Schedule appointment opens the form with the suggested date',
      (tester) async {
    final env = await _pump(tester, _rx(instructions: 'after 2 weeks', medicines: const []));
    expect(find.text('Review after 2 weeks'), findsOneWidget);
    expect(find.byType(Checkbox), findsNothing);
    expect(find.text('Done'), findsOneWidget, reason: 'nothing to turn on');
    expect(env.appointments.appointments, isEmpty);

    await tester.tap(find.text('Schedule appointment'));
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentFormScreen), findsOneWidget);
    expect(find.text('18 October 2026'), findsOneWidget, reason: '2 weeks after the document date (4 Oct)');
    await tester.scrollUntilVisible(find.text('Save appointment'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Save appointment'));
    await tester.pumpAndSettle();
    expect(env.appointments.appointments.single.date, DateTime(2026, 10, 18));
    expect(env.appointments.appointments.single.sourceDocumentId, 7);
    expect(env.appointments.appointments.single.reminderEnabled, isFalse);
    expect(env.medicines.reminders, isEmpty);
  });

  testWidgets('"Set times" opens the medicine sheet; past alerts are not offered', (tester) async {
    // Visit today at 9:30: both alerts are already in the past.
    await _pump(tester, _rx(followUpDate: DateTime(2026, 10, 5), followUpTime: '09:30'));
    expect(find.text('Day before the visit'), findsNothing);
    expect(find.text('2 hours before the visit'), findsNothing);
    await tester.tap(find.text('Set times'));
    await tester.pumpAndSettle();
    expect(find.text('Syp Cough'), findsWidgets, reason: 'the existing medicine sheet opens for it');
  });

  testWidgets('reminders already set for this record are not offered again', (tester) async {
    final doc = _rx(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30');
    final env = await _pump(tester, doc);
    await tester.tap(find.text('Turn on 1 reminder'));
    await tester.pumpAndSettle();
    // Save again (e.g. a second import of the same record id).
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Set reminders'), findsOneWidget, reason: 'the unclear medicine is left');
    expect(find.text('Tab Paracetamol 500 mg'), findsNothing);
    expect(find.text('Syp Cough'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(env.medicines.plans, hasLength(1));
    expect(env.medicines.reminders, isEmpty);
  });

  testWidgets('automatic setting: creates the ticked medicine reminders only, Undo removes exactly those',
      (tester) async {
    final other = FakeMedicinesRepository();
    await other.addReminder(ReminderDraft(kind: ReminderKind.custom, title: 'Unrelated', dueAt: DateTime(2026, 12, 1, 9)));
    final env = await _pump(
      tester,
      _rx(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30', instructions: 'after 2 weeks'),
      auto: true,
      medicines: other,
    );
    expect(find.text('Set reminders'), findsNothing, reason: 'no sheet');
    expect(find.text('1 reminder set from this document.'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(env.medicines.plans.single.medicineName, 'Tab Paracetamol');
    expect(env.medicines.reminders.single.title, 'Unrelated', reason: 'no visit reminders');
    expect(env.appointments.appointments, isEmpty, reason: 'appointments are never automatic');

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(env.medicines.plans, isEmpty);
    expect(env.medicines.reminders.single.title, 'Unrelated', reason: 'only what was created is removed');
  });

  testWidgets('automatic setting: Review opens the reminders list', (tester) async {
    await _pump(tester, _rx(followUpDate: DateTime(2026, 10, 12)), auto: true);
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.byType(MedicinesScreen), findsOneWidget);
  });

  testWidgets('automatic setting: a suggested date never creates an appointment or reminder', (tester) async {
    final env = await _pump(tester, _rx(instructions: 'after 2 weeks', medicines: const []), auto: true);
    expect(env.medicines.reminders, isEmpty);
    expect(env.appointments.appointments, isEmpty);
    expect(find.textContaining('set from this document'), findsNothing);
  });

  testWidgets('edits: nothing offered unless the follow-up changed, then only the follow-up row', (tester) async {
    final doc = _rx(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30');
    await _pump(tester, doc, before: doc);
    expect(find.text('Set reminders'), findsNothing);
    expect(find.text('Schedule appointment'), findsNothing);

    await _pump(tester, doc, before: _rx(followUpDate: DateTime(2026, 10, 12), followUpTime: '09:00'));
    expect(find.text('Schedule appointment'), findsOneWidget);
    expect(find.text('Tab Paracetamol 500 mg'), findsNothing, reason: 'medicines are not offered on edits');
  });

  testWidgets('1.6x text: the sheet lays out without overflow', (tester) async {
    await _pump(
      tester,
      _rx(followUpDate: DateTime(2026, 10, 12), followUpTime: '10:30', instructions: 'review'),
      textScale: 1.6,
      size: const Size(360, 740),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Set reminders'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Turn on 1 reminder'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Turn on 1 reminder'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  group('review screen', () {
    Future<FakeRepository> pumpEdit(WidgetTester tester, MedicalDocument existing, {FakeMedicinesRepository? meds}) async {
      tester.view.physicalSize = const Size(900, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = FakeRepository([existing]);
      await tester.pumpWidget(AppScope(
        documents: repo,
        search: LocalDocumentSearch(repo),
        medicines: meds,
        appointments: FakeAppointmentRepository(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute<bool>(builder: (_) => ReviewDocumentScreen.edit(existing: existing))),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      return repo;
    }

    // Far in the future so the real clock never makes the alerts "past".
    final appointment = MedicalDocument(
      id: 5,
      type: DocumentType.appointment,
      title: 'Appointment',
      fileRef: 'a.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 10, 1),
      documentDate: DateTime(2030, 3, 12),
      followUpDate: DateTime(2030, 3, 12),
      followUpTime: '16:30',
    );

    testWidgets('visit time is shown, kept on save and can be cleared', (tester) async {
      final repo = await pumpEdit(tester, appointment);
      expect(find.text('Visit time'), findsOneWidget);
      expect(find.text('4:30 PM'), findsOneWidget);
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(repo.updates.single.followUpTime, '16:30');

      final repo2 = await pumpEdit(tester, appointment);
      await tester.tap(find.byTooltip('Clear Visit time'));
      await tester.pump();
      expect(find.text('Not specified'), findsWidgets);
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(repo2.updates.single.followUpTime, isNull);
      expect(repo2.updates.single.followUpDate, DateTime(2030, 3, 12));
    });

    testWidgets('clearing the visit date hides and drops the time', (tester) async {
      final repo = await pumpEdit(tester, appointment);
      await tester.tap(find.byTooltip('Clear Next doctor visit (follow-up date)'));
      await tester.pump();
      expect(find.text('Visit time'), findsNothing);
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(repo.updates.single.followUpTime, isNull);
    });

    testWidgets('edit save: no reminder sheet when the visit did not change', (tester) async {
      final meds = FakeMedicinesRepository();
      await pumpEdit(tester, appointment, meds: meds);
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Set reminders'), findsNothing);
      expect(meds.reminders, isEmpty);
    });

    testWidgets('edit save: changing the visit time offers to schedule an appointment, no reminder', (tester) async {
      final meds = FakeMedicinesRepository();
      await pumpEdit(tester, appointment, meds: meds);
      await tester.tap(find.byTooltip('Clear Visit time'));
      await tester.pump();
      await tester.tap(find.text('Save changes'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Schedule appointment'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(meds.reminders, isEmpty);
    });
  });
}
