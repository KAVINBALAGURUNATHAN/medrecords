// TEMPORARY design-pass renders (deleted before the final commit).
// Run: flutter test test/zz_design_render_test.dart --dart-define=RENDER_TAG=after
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/home/presentation/app_navigation_bar.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/emergency/domain/emergency_details.dart';
import 'package:medrecords/features/emergency/presentation/emergency_card_screen.dart';
import 'package:medrecords/features/home/presentation/home_shell.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/presentation/missed_doses_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/settings/presentation/settings_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'helpers/fake_appointments.dart';
import 'helpers/fake_emergency.dart';
import 'helpers/fake_medicines.dart';
import 'widget/ui_flow_test.dart' show FakePersonRepository, FakeRepository, doc;

const _tag = String.fromEnvironment('RENDER_TAG', defaultValue: 'after');
const _out = r'C:\Users\KAVIN_~1\AppData\Local\Temp\claude\C--Users-kavin-5q5isfi\f5a21e1a-26d1-4f19-ba72-8869c4890c7b\scratchpad\design_pass';

final _people = [
  Person(id: 1, name: 'Amma', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Appa', relation: 'Father', createdAt: DateTime(2026, 1, 1)),
];

MedicationPlan _plan(int id, String name, List<DoseTime> times, int personId, {String dosage = '1 tablet'}) =>
    MedicationPlan(
      id: id,
      medicineName: name,
      dosage: dosage,
      personId: personId,
      startDate: DateTime(2026, 9, 1),
      times: times,
      createdAt: DateTime(2026, 9, 1),
    );

final _plans = [
  _plan(1, 'Synthetol 500 mg', const [DoseTime(8, 0), DoseTime(20, 0)], 1),
  _plan(2, 'Testamine 10 mg', const [DoseTime(13, 0)], 1, dosage: '2 tablets'),
  _plan(3, 'Placebin 5 mg', const [DoseTime(8, 0)], 2),
];

DoseEntry _e(int id, DateTime at, DoseStatus s) => DoseEntry(id: id, planId: 1, scheduledAt: at, status: s, actedAt: at);

final _entries = [
  _e(1, DateTime(2026, 9, 26, 8), DoseStatus.taken),
  _e(2, DateTime(2026, 9, 26, 20), DoseStatus.taken),
  _e(3, DateTime(2026, 9, 27, 8), DoseStatus.taken),
  _e(4, DateTime(2026, 9, 29, 8), DoseStatus.taken),
  _e(5, DateTime(2026, 9, 29, 20), DoseStatus.skipped),
  _e(6, DateTime(2026, 9, 30, 8), DoseStatus.taken),
  _e(7, DateTime(2026, 9, 30, 20), DoseStatus.taken),
  _e(8, DateTime(2026, 10, 1, 8), DoseStatus.taken),
  _e(9, DateTime(2026, 10, 1, 20), DoseStatus.taken),
  _e(10, DateTime(2026, 10, 2, 8), DoseStatus.taken),
];

final _docs = [
  doc(1, 'Complete blood count', DateTime(2026, 10, 1), hospital: 'Apollo Hospital', personId: 1),
  doc(2, 'Prescription', DateTime(2026, 9, 28), type: DocumentType.prescription, doctor: 'Dr. Arun', personId: 1),
  doc(3, 'Thyroid profile', DateTime(2026, 9, 12), hospital: 'City Lab', personId: 2),
  doc(4, 'Discharge summary', DateTime(2026, 8, 2), type: DocumentType.other, hospital: 'Fortis', personId: 2),
];

final _appointments = [
  Appointment(
    id: 1,
    date: DateTime(2026, 10, 9),
    time: '10:30',
    doctor: 'Dr. Meena Raghavan',
    hospital: 'Apollo Hospital',
    personId: 1,
    createdAt: DateTime(2026, 9, 1),
    updatedAt: DateTime(2026, 9, 1),
  ),
  Appointment(
    id: 2,
    date: DateTime(2026, 10, 21),
    doctor: 'Dr. Suresh Kumar',
    hospital: 'City Clinic',
    personId: 2,
    createdAt: DateTime(2026, 9, 1),
    updatedAt: DateTime(2026, 9, 1),
  ),
];

const _card = EmergencyDetails(
  bloodGroup: BloodGroup.oPos,
  allergies: 'Penicillin',
  conditions: 'Type 2 diabetes',
  contact1: EmergencyContact(name: 'Ravi', phone: '+91 98765 43210', relation: 'Son'),
  doctorName: 'Dr. Meena Raghavan',
  doctorPhone: '044 2345 6789',
);

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    final bytes = File(p).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

String _pkg(String name) {
  final cfg = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map;
  for (final p in cfg['packages'] as List) {
    if (p['name'] == name) return Uri.parse(p['rootUri'] as String).toFilePath();
  }
  return '';
}

Future<void> _loadFonts() async {
  const f = 'assets/fonts';
  if (appFontFamily == 'AppRoboto') {
    await _loadFont('AppRoboto', ['$f/Roboto-Regular.ttf', '$f/Roboto-Medium.ttf', '$f/Roboto-Bold.ttf']);
  } else {
    await _loadFont(appFontFamily, [
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) '$f/PlusJakartaSans-$w.ttf',
    ]);
  }
  await _loadFont('NotoSansTamil', ['$f/NotoSansTamil-Regular.ttf', '$f/NotoSansTamil-Bold.ttf']);
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  await _loadFont('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  final symbols = _pkg('material_symbols_icons');
  if (symbols.isNotEmpty) {
    await _loadFont('packages/material_symbols_icons/MaterialSymbolsRounded',
        ['$symbols/lib/fonts/MaterialSymbolsRounded.ttf']);
  }
}

final _boundary = GlobalKey();

Future<void> _pump(WidgetTester tester, Widget home, {required bool tamil, required double scale}) async {
  setCurrentLocale(tamil ? AppLanguages.tamil : AppLanguages.english);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  tester.view.physicalSize = const Size(360, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeRepository(List.of(_docs));
  await tester.pumpWidget(RepaintBoundary(
    key: _boundary,
    child: AppScope(
      documents: repo,
      search: LocalDocumentSearch(repo),
      people: FakePersonRepository(List.of(_people)),
      medicines: FakeMedicinesRepository(plans: List.of(_plans)),
      appointments: FakeAppointmentRepository(List.of(_appointments)),
      doseLog: FakeDoseLogRepository(List.of(_entries)),
      emergency: FakeEmergencyRepository({1: _card}),
      reminderScheduler: FakeReminderScheduler(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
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
    ),
  ));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _snap(WidgetTester tester, String name) async {
  // Real shadows (tests draw them as black outlines by default).
  debugDisableShadows = false;
  void repaint(RenderObject o) {
    o.markNeedsPaint();
    o.visitChildren(repaint);
  }

  repaint(_boundary.currentContext!.findRenderObject()!);
  await tester.pump();
  await tester.runAsync(() async {
    final ro = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await ro.toImage(pixelRatio: 1.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out\\${_tag}_$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

void main() {
  setUpAll(() async {
    await initAppDateFormatting();
    await _loadFonts();
  });

  for (final tamil in [false, true]) {
    for (final scale in [1.0, 1.6]) {
      final suffix = '${tamil ? 'ta' : 'en'}_${scale == 1.0 ? '1x' : '16x'}';
      final tabs = ['today', 'records', 'visits', 'medicines', 'more'];
      for (final (i, tab) in tabs.indexed) {
        testWidgets('$tab $suffix', (tester) async {
          await _pump(tester, const HomeShell(), tamil: tamil, scale: scale);
          if (i > 0) {
            await tester.tap(find.descendant(of: find.byType(AppNavigationBar), matching: find.byType(InkResponse)).at(i));
            await _settle(tester);
          }
          await _snap(tester, '${tab}_$suffix');
        });
      }
      testWidgets('missed $suffix', (tester) async {
        await _pump(tester, const MissedDosesScreen(initialPerson: PersonFilter.person(1)), tamil: tamil, scale: scale);
        await _snap(tester, 'missed_$suffix');
      });
      testWidgets('settings $suffix', (tester) async {
        await _pump(tester, const SettingsScreen(), tamil: tamil, scale: scale);
        await _snap(tester, 'settings_$suffix');
      });
      testWidgets('emergency $suffix', (tester) async {
        await _pump(
          tester,
          EmergencyCardScreen(dialer: FakeDialer(), sharer: FakeTextSharer(), clock: () => DateTime(2026, 10, 5)),
          tamil: tamil,
          scale: scale,
        );
        await _snap(tester, 'emergency_$suffix');
      });
    }
  }
}
