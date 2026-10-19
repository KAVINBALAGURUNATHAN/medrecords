import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/presentation/appointment_details_screen.dart';
import 'package:medrecords/features/appointments/presentation/appointment_form_screen.dart';
import 'package:medrecords/features/appointments/presentation/appointments_screen.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import '../widget/ui_flow_test.dart' show FakePersonRepository, FakeRepository, sample;

// The linked-record and date-origin lines (and the opt-in "on the day"
// alert) in Tamil and English, on a 360dp phone at 1.6x text: no overflow.
// Synthetic data only.

final _ta = lookupAppLocalizations(AppLanguages.tamil);
final _en = lookupAppLocalizations(AppLanguages.english);

Appointment _appt(AppointmentDateOrigin origin) => Appointment(
      id: 1,
      date: DateTime(2026, 10, 15),
      doctor: 'Dr. Arun Kumar',
      hospital: 'Test Hospital',
      personId: 1,
      sourceDocumentId: 7,
      sourceDocumentLabel: 'Prescription — date not specified',
      dateOrigin: origin,
      reminderEnabled: true,
      reminderOffset: ReminderOffset.dayBefore,
      reminderTime: '09:00',
      reminderMorningOf: true,
      createdAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    );

Future<void> _pump(WidgetTester tester, Widget home, Appointment a, {required bool tamil, double textScale = 1.6}) async {
  tester.view.physicalSize = const Size(1080, 18000);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final locale = tamil ? AppLanguages.tamil : AppLanguages.english;
  setCurrentLocale(locale);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  final repo = FakeRepository(home is TimelineScreen ? List.of(sample) : []);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository([Person(id: 1, name: 'Test Self', createdAt: DateTime(2026, 1, 1))]),
    appointments: FakeAppointmentRepository([a]),
    medicines: FakeMedicinesRepository(),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  ));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  setUpAll(initAppDateFormatting);

  final screens = <String, Widget Function(Appointment)>{
    'appointment details': (_) => const AppointmentDetailsScreen(appointmentId: 1),
    'appointment form': (a) => AppointmentFormScreen.edit(existing: a, startWithReminder: true),
    'Appointments list': (_) => const AppointmentsScreen(),
    'timeline entry': (_) => const TimelineScreen(),
  };

  final origins = {
    AppointmentDateOrigin.documentExact: (_en.apptDateOriginExact, _ta.apptDateOriginExact),
    // The record is not loaded here (deleted from the fake store): general wording.
    AppointmentDateOrigin.documentSuggested: (_en.apptDateOriginSuggestedGeneral, _ta.apptDateOriginSuggestedGeneral),
    AppointmentDateOrigin.user: (_en.apptDateOriginUser, _ta.apptDateOriginUser),
  };

  for (final MapEntry(key: name, value: build) in screens.entries) {
    for (final MapEntry(key: origin, value: (en, ta)) in origins.entries) {
      for (final tamil in const [false, true]) {
        testWidgets('$name, ${origin.dbValue}, ${tamil ? 'Tamil' : 'English'} at 360dp 1.6x: wording, no overflow',
            (tester) async {
          final a = _appt(origin);
          await _pump(tester, build(a), a, tamil: tamil);
          expect(tester.takeException(), isNull);
          final l = tamil ? _ta : _en;
          expect(find.text(l.apptLinkedRecord('Prescription — date not specified')), findsOneWidget);
          expect(find.text(tamil ? ta : en), findsOneWidget);
          expect(find.textContaining('From: '), findsNothing);
          expect(find.textContaining('Source: '), findsNothing);
        });
      }
    }
  }

  testWidgets('form: the opt-in "on the day" alert in Tamil at 1.6x', (tester) async {
    final a = _appt(AppointmentDateOrigin.user);
    await _pump(tester, AppointmentFormScreen.edit(existing: a, startWithReminder: true), a, tamil: true);
    expect(tester.takeException(), isNull);
    final option = find.text(_ta.apptMorningAlertOption(_ta.clockAm('8:00')));
    expect(option, findsOneWidget);
    expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value, isTrue);
  });
}
