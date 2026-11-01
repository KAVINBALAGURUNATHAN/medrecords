import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/records/domain/record_category.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../../helpers/fake_appointments.dart';
import '../../helpers/fake_medicines.dart';
import '../../helpers/person_switcher.dart';
import '../../widget/ui_flow_test.dart' show FakePersonRepository, FakeRepository;

// The timeline places records by when the medical event happened, never by
// upload date. Synthetic data only.

MedicalDocument _doc(
  int id,
  String title, {
  DocumentType type = DocumentType.labReport,
  DateTime? date,
  DocumentDateKind? kind,
  DateTime? report,
  DateTime? followUp,
  DateTime? uploaded,
  String? hospital,
  int? personId,
}) =>
    MedicalDocument(
      id: id,
      type: type,
      title: title,
      fileRef: 'synthetic-$id',
      fileKind: DocumentFileKind.pdf,
      createdAt: uploaded ?? appNow(),
      documentDate: date,
      documentDateKind: kind,
      reportDate: report,
      followUpDate: followUp,
      hospital: hospital,
      personId: personId,
    );

Appointment _appt(int id, DateTime date, {int? personId, int? sourceDocumentId, String? doctor}) => Appointment(
      id: id,
      date: date,
      doctor: doctor,
      personId: personId,
      sourceDocumentId: sourceDocumentId,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

/// The ids in order: documents as `d<id>`, appointments as `a<id>`,
/// month headers as "YYYY-MM", the undated header as "?".
List<String> _ids(List<Object> items) => [
      for (final i in items)
        switch (i) {
          final MedicalDocument d => 'd${d.id}',
          final Appointment a => 'a${a.id}',
          final DateTime m => '${m.year}-${m.month.toString().padLeft(2, '0')}',
          _ => '?',
        },
    ];

Future<void> _pump(
  WidgetTester tester,
  List<MedicalDocument> docs, {
  List<Appointment> appointments = const [],
  List<Person>? people,
  bool tamil = false,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(1080, 18000);
  tester.view.devicePixelRatio = 3; // 360dp wide
  addTearDown(tester.view.reset);
  final locale = tamil ? AppLanguages.tamil : AppLanguages.english;
  setCurrentLocale(locale);
  addTearDown(() => setCurrentLocale(AppLanguages.english));
  final repo = FakeRepository(List.of(docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: people == null ? null : FakePersonRepository(people),
    appointments: FakeAppointmentRepository(appointments),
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
      home: const TimelineScreen(),
    ),
  ));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Rect _rectOf(Element e) {
  final box = e.renderObject! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

void main() {
  setUpAll(initAppDateFormatting);

  group('timelineEntries (order)', () {
    test('an old report uploaded today sorts by its report date, not today', () {
      final today = appNow();
      final items = timelineEntries([
        _doc(1, 'Old report', report: DateTime(2025, 3, 10), uploaded: today),
        _doc(2, 'Recent bill', type: DocumentType.invoice, date: DateTime(2026, 9, 1), uploaded: DateTime(2026, 1, 1)),
      ]);
      expect(_ids(items), ['2026-09', 'd2', '2025-03', 'd1']);
    });

    test('newest event first; ties newest id first; collection date before the later report date', () {
      final items = timelineEntries([
        _doc(1, 'A', date: DateTime(2026, 8, 5), uploaded: DateTime(2026, 10, 1)),
        // Collected 20 Aug, reported 2 Sep: filed under 20 Aug.
        _doc(2, 'B', date: DateTime(2026, 8, 20), report: DateTime(2026, 9, 2)),
        _doc(3, 'C', type: DocumentType.prescription, date: DateTime(2026, 8, 5), uploaded: DateTime(2026, 8, 6)),
        _doc(4, 'D', type: DocumentType.invoice, date: DateTime(2026, 9, 1)),
      ]);
      expect(_ids(items), ['2026-09', 'd4', '2026-08', 'd2', 'd3', 'd1']);
    });

    test('records without a date go to a separate section at the end, not sorted by upload', () {
      final today = appNow();
      final items = timelineEntries([
        _doc(1, 'Zeta letter', type: DocumentType.other, uploaded: today),
        _doc(2, 'Dated', date: DateTime(2026, 1, 5), uploaded: DateTime(2026, 1, 6)),
        _doc(3, 'Alpha note', type: DocumentType.other, uploaded: DateTime(2025, 1, 1)),
        // An appointment slip with neither its appointment date nor a printed date.
        _doc(4, 'Slip', type: DocumentType.appointment, uploaded: today),
      ]);
      expect(_ids(items), ['2026-01', 'd2', '?', 'd3', 'd4', 'd1']);
    });

    test('no duplicates: a record listed twice is shown once; documents only', () {
      final rx = _doc(1, 'Prescription', type: DocumentType.prescription, date: DateTime(2026, 9, 1));
      final items = timelineEntries([rx, rx, _doc(2, 'Lab', date: DateTime(2026, 9, 1))]);
      expect(_ids(items), ['2026-09', 'd2', 'd1']);
    });

    test('an appointment slip is filed under the appointment date it states', () {
      final items = timelineEntries([
        _doc(1, 'Slip', type: DocumentType.appointment, date: DateTime(2026, 9, 1), followUp: DateTime(2026, 11, 2)),
        _doc(2, 'Lab', date: DateTime(2026, 10, 1)),
      ]);
      expect(_ids(items), ['2026-11', 'd1', '2026-10', 'd2']);
    });
  });

  group('timeline cards', () {
    testWidgets('event date with its kind; upload date only as "Uploaded on"', (tester) async {
      final uploaded = DateTime(2026, 10, 2);
      await _pump(tester, [
        _doc(1, 'Blood test', date: DateTime(2026, 9, 1), report: DateTime(2026, 9, 3), uploaded: uploaded),
        _doc(2, 'Kidney panel', report: DateTime(2026, 8, 3), uploaded: uploaded),
        _doc(3, 'Pharmacy bill', type: DocumentType.invoice, date: DateTime(2026, 8, 2), uploaded: uploaded),
        _doc(4, 'Clinic letter', type: DocumentType.other, date: DateTime(2026, 7, 2), uploaded: uploaded),
        _doc(5, 'Slip', type: DocumentType.appointment, date: DateTime(2026, 7, 1), followUp: DateTime(2026, 7, 20),
            uploaded: uploaded),
        _doc(6, 'Undated note', type: DocumentType.other, uploaded: uploaded),
      ]);
      expect(tester.takeException(), isNull);
      expect(find.text('1 September 2026 · Collection date'), findsOneWidget);
      expect(find.text('3 August 2026 · Report date'), findsOneWidget);
      expect(find.text('2 August 2026 · Bill date'), findsOneWidget);
      expect(find.text('2 July 2026 · Date on document'), findsOneWidget);
      expect(find.text('20 July 2026 · Appointment date'), findsOneWidget);
      // Header and the card's own date line.
      expect(find.text('Date not known'), findsNWidgets(2));
      expect(find.text('Uploaded on 2 Oct 2026'), findsNWidgets(6));
      // The upload day is never a month group or an event date.
      expect(find.text('October 2026'), findsNothing);
      expect(find.textContaining('2 October 2026'), findsNothing);

      // The "Date not known" section is after every dated record.
      final header = tester.getTopLeft(find.text('Date not known').first).dy;
      expect(tester.getTopLeft(find.text('Clinic letter')).dy, lessThan(header));
      expect(tester.getTopLeft(find.text('Undated note')).dy, greaterThan(header));
    });

    testWidgets('patient isolation: only the active person\'s records; no scheduled visits', (tester) async {
      final people = [
        Person(id: 1, name: 'Synthetic Asha', createdAt: DateTime(2026, 1, 1)),
        Person(id: 2, name: 'Synthetic Ravi', createdAt: DateTime(2026, 1, 1)),
      ];
      await _pump(
        tester,
        [
          _doc(1, 'Asha lab', date: DateTime(2026, 9, 1), personId: 1),
          _doc(2, 'Ravi lab', date: DateTime(2026, 9, 1), personId: 2),
          _doc(3, 'Ravi undated', type: DocumentType.other, personId: 2),
        ],
        appointments: [
          _appt(10, DateTime(2026, 9, 5), personId: 1, doctor: 'Dr. Asha Visit'),
          _appt(11, DateTime(2026, 9, 5), personId: 2, doctor: 'Dr. Ravi Visit'),
        ],
        people: people,
      );
      await switchPerson(tester, 'Synthetic Asha');
      expect(find.text('Asha lab'), findsOneWidget);
      expect(find.text('Dr. Asha Visit'), findsNothing, reason: 'scheduled visits are not on the Timeline');
      expect(find.text('Ravi lab'), findsNothing);
      expect(find.text('Ravi undated'), findsNothing);
      expect(find.text('Dr. Ravi Visit'), findsNothing);
      expect(find.text('Date not known'), findsNothing, reason: "Ravi's undated record is not in Asha's timeline");
    });

    for (final tamil in const [false, true]) {
      testWidgets('${tamil ? 'Tamil' : 'English'} at 360dp, 1.6x text: dated and undated cards, no overflow',
          (tester) async {
        await _pump(
          tester,
          [
            _doc(1, 'Blood test', date: DateTime(2026, 9, 1), report: DateTime(2026, 9, 3), hospital: 'Synthetic Hospital',
                uploaded: DateTime(2026, 10, 2)),
            _doc(2, 'Undated note', type: DocumentType.other, uploaded: DateTime(2026, 10, 2)),
          ],
          appointments: [_appt(10, DateTime(2026, 9, 10), doctor: 'Dr. Synthetic')],
          tamil: tamil,
          textScale: 1.6,
        );
        expect(tester.takeException(), isNull);
        final l = lookupAppLocalizations(tamil ? AppLanguages.tamil : AppLanguages.english);
        expect(find.textContaining(l.recKindCollection), findsOneWidget);
        expect(find.text(l.recDateUnknown), findsNWidgets(2));
        expect(find.textContaining(l.recAddedOn('').trim()), findsNWidgets(2));
      });
    }

    testWidgets('the printed kind of date labels the card (v18); unknown kinds keep the old label', (tester) async {
      await _pump(tester, [
        _doc(1, 'Visit', type: DocumentType.prescription, date: DateTime(2026, 9, 4), kind: DocumentDateKind.consultation),
        _doc(2, 'Blood test', date: DateTime(2026, 9, 1), kind: DocumentDateKind.collection),
        _doc(3, 'Kidney panel', date: DateTime(2026, 8, 20), report: DateTime(2026, 8, 22), kind: DocumentDateKind.issue),
        _doc(4, 'Rx', type: DocumentType.prescription, date: DateTime(2026, 8, 10), kind: DocumentDateKind.prescription),
        _doc(5, 'Old lab', date: DateTime(2026, 8, 1), report: DateTime(2026, 8, 3)),
      ]);
      expect(tester.takeException(), isNull);
      expect(find.text('4 September 2026 · Consultation date'), findsOneWidget);
      expect(find.text('1 September 2026 · Collection date'), findsOneWidget);
      expect(find.text('20 August 2026 · Date on document'), findsOneWidget, reason: 'a plain "Date:" is not a collection date');
      expect(find.text('10 August 2026 · Prescription date'), findsOneWidget);
      expect(find.text('1 August 2026 · Collection date'), findsOneWidget, reason: 'legacy rule unchanged');
    });

    for (final tamil in const [false, true]) {
      testWidgets('${tamil ? 'Tamil' : 'English'} at 360dp, 1.6x text: consultation and prescription dates fit',
          (tester) async {
        await _pump(
          tester,
          [
            _doc(1, 'Visit', type: DocumentType.doctorVisit, date: DateTime(2026, 9, 4), kind: DocumentDateKind.consultation,
                hospital: 'Synthetic Hospital'),
            _doc(2, 'Rx', type: DocumentType.prescription, date: DateTime(2026, 9, 2), kind: DocumentDateKind.prescription),
          ],
          tamil: tamil,
          textScale: 1.6,
        );
        expect(tester.takeException(), isNull);
        final l = lookupAppLocalizations(tamil ? AppLanguages.tamil : AppLanguages.english);
        expect(find.textContaining(l.recKindConsultation), findsOneWidget);
        expect(find.textContaining(l.recKindPrescription), findsOneWidget);
      });
    }
  });

  group('timeline rail layout', () {
    for (final scale in const [1.0, 1.6]) {
      testWidgets('one line per month, under its heading to the last dot; dots centred on it (${scale}x)', (tester) async {
        await _pump(
          tester,
          [
            _doc(1, 'Nov A', date: DateTime(2025, 11, 27), hospital: 'Synthetic Hospital with a long name that wraps'),
            _doc(2, 'Nov B', date: DateTime(2025, 11, 3)),
            _doc(3, 'Jun only', date: DateTime(2024, 6, 20)),
          ],
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        final lines = [
          for (final e in find.byWidgetPredicate((w) => w is ColoredBox && w.color == AppColors.rail).evaluate())
            _rectOf(e),
        ]..sort((a, b) => a.top.compareTo(b.top));
        final dots = [
          for (final e in find.byWidgetPredicate((w) =>
                  w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).shape == BoxShape.circle &&
                  (w.decoration as BoxDecoration).color == AppColors.primary)
              .evaluate())
            _rectOf(e),
        ]..sort((a, b) => a.top.compareTo(b.top));
        expect(lines, hasLength(3));
        expect(dots, hasLength(3));

        // One rail position, set in from the screen edge; dots centred on it.
        final x = lines.first.center.dx;
        for (final r in [...lines, ...dots]) {
          expect(r.center.dx, closeTo(x, 0.5));
        }
        expect(lines.first.left, greaterThanOrEqualTo(24));
        expect(lines.first.width, inInclusiveRange(1.5, 2));
        expect(dots.first.width, inInclusiveRange(8, 10));

        // Cards sit to the right of the rail.
        for (final t in ['Nov A', 'Nov B', 'Jun only']) {
          expect(tester.getRect(find.text(t)).left, greaterThan(dots.first.right + 8));
        }

        final nov = tester.getRect(find.text('November 2025'));
        final jun = tester.getRect(find.text('June 2024'));
        // November: starts under its heading, continuous through the gap to
        // the next card, ends at the last dot.
        expect(lines[0].top, greaterThanOrEqualTo(nov.bottom));
        expect(lines[0].top - nov.bottom, lessThan(16));
        expect(lines[1].top, closeTo(lines[0].bottom, 0.5));
        expect(lines[1].bottom, closeTo(dots[1].center.dy, 0.5));
        expect(lines[0].bottom, greaterThan(dots[0].bottom));
        // Nothing crosses the space between months; June starts below its heading.
        expect(jun.top, greaterThan(lines[1].bottom + 16));
        expect(lines[2].top, greaterThanOrEqualTo(jun.bottom));
        expect(lines[2].bottom, closeTo(dots[2].center.dy, 0.5));
      });
    }
  });
}
