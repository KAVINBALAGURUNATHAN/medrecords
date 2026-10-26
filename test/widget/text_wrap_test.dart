import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/today/presentation/today_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

// Synthetic test data only. Never put real patient information in tests.

const _longTitle = 'SYNTHETIC DISCHARGE SUMMARY Testvale Heart Institute Department of Cardiology';
const _longDiagnosis = 'CAG - Minimal Coronary Artery Disease with synthetic lesion in the proximal segment';
const _longFindings = 'No RWMA, Normal LV Systolic Function, EF 60%, synthetic trivial MR, no pericardial effusion';
const _longHospital = 'Testvale Heart Institute and Synthetic Multispeciality Research Hospital';

MedicalDocument _discharge() => MedicalDocument(
      id: 7,
      type: DocumentType.dischargeSummary,
      title: _longTitle,
      documentDate: DateTime(2026, 6, 24),
      hospital: _longHospital,
      patientName: 'Synthetic Kumar',
      patientAge: '64',
      fileRef: '7.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 6, 25),
      discharge: DischargeSummaryDetails(
        dischargeDate: DateTime(2026, 6, 24),
        items: const [
          DischargeItem(kind: DischargeItemKind.diagnosis, text: _longDiagnosis),
          DischargeItem(kind: DischargeItemKind.echo, text: 'ECHO', detail: _longFindings),
        ],
      ),
    );

MedicalDocument _lab() => MedicalDocument(
      id: 8,
      type: DocumentType.labReport,
      title: 'Synthetic lab report',
      documentDate: DateTime(2026, 6, 24),
      patientAge: '64',
      fileRef: '8.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 6, 25),
      labResults: const [LabResult(testName: 'Haemoglobin', value: '13.2', unit: 'g/dL')],
    );

/// The app's real fonts, so line breaks match a phone (the test font draws
/// every glyph 1em wide).
Future<void> _loadFonts() async {
  final jakarta = FontLoader('PlusJakartaSans');
  for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    jakarta.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$f.ttf'));
  }
  final tamil = FontLoader('NotoSansTamil')
    ..addFont(rootBundle.load('assets/fonts/NotoSansTamil-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/NotoSansTamil-Bold.ttf'));
  await Future.wait([jakarta.load(), tamil.load()]);
}

Future<void> _pump(WidgetTester tester, Widget home, {bool tamil = false, double scale = 1}) async {
  setCurrentLocale(tamil ? AppLanguages.tamil : AppLanguages.english);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  tester.view.physicalSize = const Size(360, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeRepository([]);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository([Person(id: 1, name: 'Amma', relation: 'Mother', createdAt: DateTime(2026, 1, 1))]),
    medicines: FakeMedicinesRepository(plans: [
      MedicationPlan(
        id: 1,
        medicineName: 'Synthetol 500 mg',
        dosage: '1 tablet',
        personId: 1,
        startDate: DateTime(2026, 9, 1),
        times: const [DoseTime(8, 0)],
        createdAt: DateTime(2026, 9, 1),
      ),
    ]),
    appointments: FakeAppointmentRepository(),
    doseLog: FakeDoseLogRepository(),
    reminderScheduler: FakeReminderScheduler(),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: tamil ? AppLanguages.tamil : AppLanguages.english,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    ),
  ));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// The EditableText showing exactly [value].
Finder _editable(String value) =>
    find.byWidgetPredicate((w) => w is EditableText && w.controller.text == value, description: 'field "$value"');

void main() {
  setUpAll(() async {
    await initAppDateFormatting();
    await _loadFonts();
  });

  group('review: long values wrap instead of being cut off', () {
    testWidgets('title, hospital, diagnosis and ECHO findings grow to show all text', (tester) async {
      await _pump(tester, ReviewDocumentScreen.edit(existing: _discharge()));
      expect(tester.takeException(), isNull);
      for (final v in [_longTitle, _longHospital, _longDiagnosis, _longFindings]) {
        final f = _editable(v);
        expect(f, findsOneWidget, reason: v);
        final e = tester.widget<EditableText>(f);
        expect(e.maxLines, isNull, reason: '$v: no line limit');
        // Taller than one line: the whole value is laid out, not scrolled.
        final lineHeight = (e.style.fontSize ?? 16) * (e.style.height ?? 1.2);
        expect(tester.getSize(f).height, greaterThan(lineHeight * 1.5), reason: '$v wraps');
        final render = tester.renderObject<RenderBox>(f);
        expect(render.size.width, lessThanOrEqualTo(360));
      }
    });

    testWidgets('short values (age, lab result, unit) stay on one line', (tester) async {
      await _pump(tester, ReviewDocumentScreen.edit(existing: _lab()));
      expect(tester.takeException(), isNull);
      for (final v in ['64', '13.2', 'g/dL']) {
        expect(tester.widget<EditableText>(_editable(v)).maxLines, 1, reason: v);
      }
      // A lab test name may be long: it wraps.
      expect(tester.widget<EditableText>(_editable('Haemoglobin')).maxLines, isNull);
    });

    for (final tamil in [false, true]) {
      testWidgets('${tamil ? 'Tamil' : 'English'} at 360dp, 1.6x text: no overflow', (tester) async {
        await _pump(tester, ReviewDocumentScreen.edit(existing: _discharge()), tamil: tamil, scale: 1.6);
        expect(tester.takeException(), isNull);
        expect(_editable(_longFindings), findsOneWidget);
      });
    }
  });

  group('Today card headers: "View all" beside the title', () {
    Finder title(String text) => find.text(text);

    testWidgets('English 360dp 1.0x: View all on the same row as each title', (tester) async {
      await _pump(tester, const TodayScreen());
      expect(tester.takeException(), isNull);
      for (final (text, key) in [
        ('Today’s Medicine Reminders', 'todayMedicinesViewAll'),
        ('Next Appointment', 'todayAppointmentsViewAll'),
      ]) {
        final t = tester.getRect(title(text));
        final v = tester.getRect(find.byKey(ValueKey(key)));
        expect(v.left, greaterThanOrEqualTo(t.right - 0.5), reason: '$text: View all to the right');
        expect(tester.widget<Text>(title(text)).overflow, isNot(TextOverflow.ellipsis));
        expect(v.top, lessThan(t.top + 1), reason: '$text: View all level with the first line');
        expect(v.bottom, greaterThan(t.top), reason: '$text: on the same row');
      }
    });

    for (final tamil in [false, true]) {
      testWidgets('${tamil ? 'Tamil' : 'English'} 360dp 1.6x: no overflow, View all clear of the icon', (tester) async {
        await _pump(tester, const TodayScreen(), tamil: tamil, scale: 1.6);
        expect(tester.takeException(), isNull);
        final l = tamil ? lookupAppLocalizations(AppLanguages.tamil) : lookupAppLocalizations(AppLanguages.english);
        for (final (text, key) in [
          (l.todayMedicinesToday, 'todayMedicinesViewAll'),
          (l.todayNextAppointment, 'todayAppointmentsViewAll'),
        ]) {
          final t = tester.getRect(title(text));
          final v = tester.getRect(find.byKey(ValueKey(key)));
          // Never under the icon well: it starts at or after the title's start.
          expect(v.left, greaterThanOrEqualTo(t.left - 0.5), reason: text);
          expect(v.right, lessThanOrEqualTo(360));
          expect(tester.getSize(find.byKey(ValueKey(key))).height, greaterThanOrEqualTo(48));
        }
      });
    }
  });
}
