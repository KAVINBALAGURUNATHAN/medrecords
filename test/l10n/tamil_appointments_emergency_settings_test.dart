import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/about/domain/privacy_policy.dart';
import 'package:medrecords/features/about/presentation/privacy_policy_screen.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/presentation/appointment_details_screen.dart';
import 'package:medrecords/features/appointments/presentation/appointment_form_screen.dart';
import 'package:medrecords/features/backup/application/backup_actions.dart';
import 'package:medrecords/features/backup/data/backup_service.dart';
import 'package:medrecords/features/backup/presentation/backup_restore_screen.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/emergency/domain/emergency_card.dart';
import 'package:medrecords/features/emergency/domain/emergency_details.dart';
import 'package:medrecords/features/emergency/domain/emergency_text.dart';
import 'package:medrecords/features/emergency/presentation/emergency_card_screen.dart';
import 'package:medrecords/features/emergency/presentation/emergency_edit_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/security/application/app_lock_controller.dart';
import 'package:medrecords/features/security/presentation/lock_screen.dart';
import 'package:medrecords/features/security/presentation/security_scope.dart';
import 'package:medrecords/features/settings/presentation/settings_screen.dart';
import 'package:medrecords/features/summary/data/doctor_summary_pdf.dart';
import 'package:medrecords/features/summary/data/doctor_summary_pdf_fonts.dart';
import 'package:medrecords/features/summary/domain/doctor_summary.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_emergency.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/fake_security.dart';
import '../helpers/memory_secret_store.dart';
import '../widget/ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

// Tamil versions of the appointment, emergency card, settings / security /
// backup / privacy screens and the doctor-summary PDF. Synthetic data only.

final _ta = lookupAppLocalizations(AppLanguages.tamil);
final _self = Person(id: 1, name: 'Test Self', relation: 'Me', createdAt: DateTime(2026, 1, 1));
final _parent = Person(id: 2, name: 'Test Parent', relation: 'அம்மா', createdAt: DateTime(2026, 1, 2));

Appointment _appt({bool reminder = true}) => Appointment(
      id: 1,
      date: DateTime(2026, 11, 20),
      time: '10:30',
      doctor: 'Dr. Test Kumar',
      hospital: 'Test Clinic',
      notes: 'Bring reports',
      personId: 1,
      reminderEnabled: reminder,
      reminderOffset: reminder ? ReminderOffset.dayBefore : null,
      createdAt: DateTime(2026, 10, 1),
      updatedAt: DateTime(2026, 10, 1),
    );

const _card = EmergencyDetails(
  bloodGroup: BloodGroup.unknown,
  allergies: 'Penicillin',
  conditions: 'Type 2 diabetes',
  contact1: EmergencyContact(name: 'Contact One', phone: '+91 98765-43210', relation: 'மகன்'),
  doctorName: 'Dr Synthetic',
  doctorPhone: '022 9999',
);

class _NoBackup implements BackupActions {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// A 360dp-wide phone in Tamil at [textScale].
Future<void> _pumpTamil(WidgetTester tester, Widget home, {double textScale = 1}) async {
  tester.view.physicalSize = const Size(1080, 18000); // 360 x 6000 dp: long lists built in full
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  setCurrentLocale(AppLanguages.tamil);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  final repo = FakeRepository([]);
  final lock = AppLockController(
    settingsStore: MemorySecretStore()..values['app_lock.enabled'] = 'true',
    authenticator: FakeAuthenticator(),
    secureWindow: FakeSecureWindow(),
    coverWhenInactive: false,
  );
  await lock.load();
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository([_self, _parent]),
    appointments: FakeAppointmentRepository([_appt()]),
    medicines: FakeMedicinesRepository(),
    emergency: FakeEmergencyRepository({1: _card}),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: AppLanguages.tamil,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: SecurityScope(lock: lock, backup: _NoBackup(), child: home),
    ),
  ));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

void main() {
  setUpAll(initAppDateFormatting);
  tearDown(() => setCurrentLocale(AppLanguages.english));

  final screens = <String, (Widget Function(), String)>{
    'appointment form': (() => AppointmentFormScreen.edit(existing: _appt(), startWithReminder: true), _ta.apptSave),
    'new appointment form': (() => const AppointmentFormScreen.create(personId: 1), _ta.apptNew),
    'appointment details': (() => const AppointmentDetailsScreen(appointmentId: 1), _ta.apptSingle),
    'emergency card': (
      () => EmergencyCardScreen(dialer: FakeDialer(), sharer: FakeTextSharer(), clock: () => DateTime(2026, 10, 5)),
      _ta.emergTitle,
    ),
    'emergency edit': (
      () => EmergencyEditScreen(person: _self, existing: _card, repository: FakeEmergencyRepository()),
      _ta.emergEditTitle('Test Self'),
    ),
    'settings': (() => const SettingsScreen(), _ta.secAppLock),
    'privacy policy': (() => const PrivacyPolicyScreen(), _ta.aboutPrivacyPolicy),
    'backup & restore': (() => BackupRestoreScreen(actions: _NoBackup()), _ta.bkTitle),
  };

  for (final MapEntry(key: name, value: (build, expected)) in screens.entries) {
    for (final scale in const [1.0, 1.6]) {
      testWidgets('$name in Tamil at 360dp, ${scale}x: Tamil texts, no overflow', (tester) async {
        await _pumpTamil(tester, build(), textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.textContaining(expected), findsWidgets);
      });
    }
  }

  testWidgets('lock screen in Tamil at 1.6x', (tester) async {
    final lock = AppLockController(
      settingsStore: MemorySecretStore(),
      authenticator: FakeAuthenticator(),
      secureWindow: FakeSecureWindow(),
      coverWhenInactive: false,
    );
    await _pumpTamil(tester, LockScreen(controller: lock), textScale: 1.6);
    expect(tester.takeException(), isNull);
    expect(find.text(_ta.lockTitle), findsOneWidget);
    expect(find.text(_ta.lockUnlock), findsOneWidget);
  });

  testWidgets('appointment details show the Tamil reminder and relation labels', (tester) async {
    await _pumpTamil(tester, const AppointmentDetailsScreen(appointmentId: 1));
    expect(find.textContaining('நினைவூட்டல்: 1 நாள் முன்'), findsOneWidget);
    expect(find.text(_ta.peopleFamilyMember), findsOneWidget);
    expect(find.text('Test Self (நான்)'), findsOneWidget); // stored "Me" shown in Tamil
    expect(find.text('Dr. Test Kumar'), findsOneWidget); // data is not translated
  });

  group('texts outside widgets follow the saved language', () {
    test('appointment notification in Tamil', () {
      setCurrentLocale(AppLanguages.tamil);
      final draft = _appt().toDraft();
      final body = appointmentNotificationBody(draft, DateTime(2026, 11, 19, 9), showNames: false);
      expect(body, 'நாளை ${_ta.clockAm('10:30')} மணிக்கு டாக்டர் சந்திப்பு உள்ளது.');
      expect(body, contains('நாளை'));
      expect(body, isNot(contains('Appointment')));
      final named = appointmentNotificationBody(draft, DateTime(2026, 11, 1), showNames: true);
      expect(named, contains('டாக்டர் சந்திப்பு உள்ளது (Dr. Test Kumar, Test Clinic).'));
      // English stays exactly as before.
      setCurrentLocale(AppLanguages.english);
      expect(appointmentNotificationBody(draft, DateTime(2026, 11, 19, 9), showNames: false),
          'Appointment tomorrow at 10:30 AM.');
    });

    test('date warnings, reminder labels and relation suggestions in Tamil', () {
      setCurrentLocale(AppLanguages.tamil);
      final w = appointmentDateWarnings(AppointmentDraft(date: DateTime(2026, 1, 1)), now: DateTime(2026, 10, 5));
      expect(w.single.title, 'தேதி கடந்துவிட்டது');
      expect(ReminderOffset.dayBefore.label, '1 நாள் முன்');
      expect(isMeRelation('நான்'), isTrue);
      expect(isMeRelation('Me'), isTrue);
      expect(LockDelay.oneMinute.label, _ta.lockDelayOneMinute);
      expect(privacyPolicy().first.title, _ta.ppShortTitle);
    });

    test('shared emergency card text is in Tamil; user data is unchanged', () {
      setCurrentLocale(AppLanguages.tamil);
      final card = EmergencyCard.build(
        person: _self,
        details: _card,
        documents: const [],
        plans: const [],
        now: DateTime(2026, 10, 5),
      );
      final text = emergencyCardText(card);
      expect(text, startsWith('அவசரத் தகவல்\nTest Self (நான்)'));
      expect(text, contains('இரத்த வகை: தெரியாது'));
      expect(text, contains('ஒவ்வாமைகள் (அலர்ஜி): Penicillin'));
      expect(text, contains('Contact One (மகன்): +91 98765-43210'));
      expect(text, isNot(contains('Blood group')));
      // Stored value stays the English key.
      expect(BloodGroup.unknown.label, 'Unknown');
    });
  });

  group('doctor summary PDF with Tamil labels', () {
    late SummaryPdfFonts fonts;
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      fonts = (await SummaryPdfFonts.loadBundled(rootBundle))!;
    });

    test('every Tamil heading and label can be drawn with the bundled font', () {
      for (final s in [
        _ta.sumPatient, _ta.sumName, _ta.sumAge, _ta.sumGender, _ta.sumRecordsDated, _ta.sumRecentTests,
        _ta.sumColTest, _ta.sumColLatest, _ta.sumColRange, _ta.sumColFlag, _ta.sumColPrevious,
        _ta.sumMedicinesRecent, _ta.sumDiagnoses, _ta.sumDocumentsIncluded, _ta.sumColDate, _ta.sumColType,
        _ta.sumColTitle, _ta.sumColHospital, _ta.sumDisclaimer, _ta.sumIntro, _ta.sumFlagNote,
        _ta.sumPage(1, 2), _ta.sumTitle('Test Self'), _ta.sumFlagHigh,
      ]) {
        expect(pdfSafeText(s, fallbackSupports: fonts.supports).replaced, isFalse, reason: s);
      }
    });

    test('builds a PDF in Tamil with every glyph found', () async {
      setCurrentLocale(AppLanguages.tamil);
      final summary = DoctorSummary.build(
        documents: [
          doc(1, 'Panel A', DateTime(2026, 9, 10), personId: 1, labResults: const [
            LabResult(testName: 'Creatinine', value: '1.9', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
          ]),
          doc(2, 'Panel B', DateTime(2026, 3, 5), personId: 1, labResults: const [
            LabResult(testName: 'Creatinine', value: '0.8', unit: 'mg/dL', referenceRange: '0.6 - 1.1'),
          ]),
          doc(3, 'Prescription', DateTime(2026, 9, 1), type: DocumentType.prescription, personId: 1,
              medicines: const [Medicine(name: 'Metformin 500 mg', dosage: '1 tablet')]),
        ],
        subject: const PersonFilter.person(1),
        person: _self,
        now: DateTime(2026, 10, 5),
      );
      expect(summary.title, 'உடல்நலச் சுருக்கம் — Test Self (நான்)');
      expect(summary.labTests.single.latest.flagLabel, 'அதிகம்');
      final printed = <String>[];
      final bytes = await runZoned(
        () => buildDoctorSummaryPdf(summary, fonts: fonts),
        zoneSpecification: ZoneSpecification(print: (_, _, _, line) => printed.add(line)),
      );
      expect(ascii.decode(bytes.sublist(0, 4)), '%PDF');
      expect(printed.where((l) => l.contains('Unable to find a font')), isEmpty);
      expect(latin1.decode(bytes), contains('NotoSansTamil'));
      final out = File('build/test_out/doctor_summary_tamil_labels.pdf');
      out.parent.createSync(recursive: true);
      out.writeAsBytesSync(bytes);
    });
  });
}
