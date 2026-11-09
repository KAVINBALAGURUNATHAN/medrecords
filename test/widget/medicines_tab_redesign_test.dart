import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/verification_status.dart';
import 'package:medrecords/features/documents/presentation/document_viewer_screen.dart';
import 'package:medrecords/features/medicines/domain/dose_log.dart';
import 'package:medrecords/features/medicines/domain/dose_time.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/domain/medicine_check.dart';
import 'package:medrecords/features/medicines/presentation/dose_history_screen.dart';
import 'package:medrecords/features/medicines/presentation/person_dose_history_screen.dart';
import 'package:medrecords/features/medicines/presentation/findings_review.dart';
import 'package:medrecords/features/medicines/presentation/medicines_screen.dart';
import 'package:medrecords/features/medicines/presentation/missed_doses_screen.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/processing/domain/full_reading_records.dart';
import 'package:medrecords/features/processing/domain/instruction_reading.dart';

import '../helpers/fake_appointments.dart';
import '../helpers/fake_medicines.dart';
import '../helpers/test_clock.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

/// Reminders → Medicines tab (redesign 2): the header row, "Items to
/// review", medicine cards with one source row, dose tracking, dose
/// history in the section header and the "Add a medicine" floating button.
/// Synthetic data only.

final _people = [
  Person(id: 1, name: 'Asha Kumar', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
  Person(id: 2, name: 'Ravi Kumar', relation: 'Father', createdAt: DateTime(2026, 1, 1)),
];

const _disclaimer = 'Reminders repeat what is written on the prescription and what you confirm. They are not medical advice.';

MedicalDocument _doc(int id, {int? personId}) => MedicalDocument(
      id: id,
      type: DocumentType.prescription,
      title: 'Prescription',
      fileRef: 'doc_$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 9, 3),
      documentDate: DateTime(2026, 9, 1),
      personId: personId,
      extractionEngine: ExtractionEngine.cloudAi,
      verificationStatus: DocumentVerificationStatus.cloudChecked,
    );

DocumentFinding _pending(int id, int docId, String name) => DocumentFinding(
      id: id,
      documentId: docId,
      kind: FindingKind.medicine,
      state: FindingState.unclear,
      handwritten: true,
      needsReview: true,
      name: name,
      page: 1,
      evidenceText: name,
    );

MedicationPlan _plan(int id, String name, {int personId = 1, int? documentId, int? page, List<DoseTime>? times}) =>
    MedicationPlan(
      id: id,
      personId: personId,
      documentId: documentId,
      sourceFindingId: documentId == null ? null : 100 + id,
      sourcePage: page,
      medicineName: name,
      dosage: '1 tablet',
      startDate: DateTime(2026, 9, 1),
      times: times ?? const [DoseTime(8, 0)],
      createdAt: DateTime(2026, 9, 1),
    );

/// Documents with pending findings (the review count).
class _Docs extends FakeRepository implements FindingReviewRecords {
  _Docs(super.docs, this.findings);

  final List<DocumentFinding> findings;

  @override
  Stream<List<FindingForReview>> watchPendingReview() => Stream.value([
        for (final f in findings) FindingForReview(f, docs.firstWhere((d) => d.id == f.documentId)),
      ]);

  @override
  Future<FindingForReview?> findingForReview(int findingId) async => null;

  @override
  Future<void> setFindingReviewStatus(int findingId, FindingReviewStatus status) async {}

  @override
  Future<void> confirmMedicineFinding(int findingId, MedicineCheck check, {required bool confirmedCurrent}) async {}
}

/// A dose log that can't be read.
class _BrokenDoseLog extends FakeDoseLogRepository {
  @override
  Stream<List<DoseEntry>> watchBetween(DateTime from, DateTime to) => Stream.error(StateError('synthetic'));
}

/// [logical] is the screen in dp; [dpr] its pixel ratio.
Future<void> _pump(
  WidgetTester tester, {
  List<MedicalDocument> docs = const [],
  List<DocumentFinding> findings = const [],
  List<MedicationPlan> plans = const [],
  List<DoseEntry> entries = const [],
  FakeDoseLogRepository? doseLog,
  double textScale = 1,
  Size logical = const Size(411, 2400),
  double dpr = 2.625,
}) async {
  setTestToday(DateTime(2026, 10, 2, 9));
  tester.view.physicalSize = Size(logical.width * dpr, logical.height * dpr);
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  final repo = _Docs(List.of(docs), findings);
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    people: FakePersonRepository(List.of(_people)),
    medicines: FakeMedicinesRepository(plans: List.of(plans)),
    appointments: FakeAppointmentRepository([]),
    doseLog: doseLog ?? FakeDoseLogRepository(List.of(entries)),
    reminderScheduler: FakeReminderScheduler(),
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const MedicinesScreen(initialPerson: PersonFilter.person(1)),
    ),
  ));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

/// The Medicines tab's list (the one vertical scroll view of the page).
Finder get _list => find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;

void main() {
  testWidgets('header: title and person chip on one row, then the Medicines | General control', (tester) async {
    await _pump(tester);
    final title = tester.getRect(find.text('Reminders').first);
    final chip = tester.getRect(find.byKey(const ValueKey('remindersPersonChip')));
    expect(chip.top < title.bottom && chip.bottom > title.top, isTrue, reason: 'same vertical band');
    expect(chip.left > title.left, isTrue, reason: 'right of the title');
    expect(find.widgetWithText(Tab, 'Medicines'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'General'), findsOneWidget);
    expect(tester.getRect(find.widgetWithText(Tab, 'Medicines')).top >= chip.bottom, isTrue);
  });

  testWidgets('"Items to review": one compact card (≤ 80dp) with the count for this person; opens the review',
      (tester) async {
    await _pump(
      tester,
      docs: [_doc(1, personId: 1), _doc(2, personId: 2)],
      findings: [_pending(1, 1, 'Pendomycin'), _pending(2, 1, 'Pendolol'), _pending(3, 2, 'Otherzine')],
    );
    expect(find.text('Items to review'), findsOneWidget);
    final card = find.byKey(const ValueKey('findingsReviewBanner'));
    expect(card, findsOneWidget);
    expect(tester.getSize(card).height, lessThanOrEqualTo(80));
    expect(find.text('2 items to review'), findsOneWidget, reason: "Ravi's finding is not counted for Asha");
    expect(find.text('Medicines and follow-ups read by AI from your documents.'), findsOneWidget);
    // Pending findings are never listed as reminders.
    expect(find.text('Pendomycin'), findsNothing);
    expect(find.text('No medicine reminders yet'), findsOneWidget);
    await _tap(tester, card);
    expect(find.byType(FindingsReviewScreen), findsOneWidget);
  });

  testWidgets('no review section when nothing is pending', (tester) async {
    await _pump(tester, plans: [_plan(1, 'Synthocillin')]);
    expect(find.byKey(const ValueKey('findingsReviewBanner')), findsNothing);
    expect(find.text('Items to review'), findsNothing);
  });

  testWidgets('a medicine card: status, one schedule line, start date and one source row; no nested card',
      (tester) async {
    await _pump(tester, docs: [_doc(5, personId: 1)], plans: [_plan(1, 'Synthocillin', documentId: 5, page: 2)]);
    final card = find.byKey(const ValueKey('planCard-1'));
    expect(find.descendant(of: card, matching: find.byType(Card)), findsNothing);
    expect(find.text('Synthocillin'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('1 tablet · 8:00 AM · Once a day'), findsOneWidget);
    expect(find.text('Started 1 Sep 2026'), findsOneWidget);
    expect(find.text('Prescription · 1 Sep 2026 · Page 2'), findsOneWidget);
    // The person is chosen in the header: no "For:" / "Uploaded on" lines.
    expect(find.textContaining('For:'), findsNothing);
    expect(find.textContaining('Uploaded on'), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('planViewSource-1')));
    final viewer = tester.widget<DocumentViewerScreen>(find.byType(DocumentViewerScreen));
    expect((viewer.document.id, viewer.page), (5, 2));
  });

  testWidgets('a paused medicine says Paused', (tester) async {
    final paused = MedicationPlan(
      id: 1,
      personId: 1,
      medicineName: 'Pausamol',
      startDate: DateTime(2026, 9, 1),
      times: const [DoseTime(8, 0)],
      active: false,
      createdAt: DateTime(2026, 9, 1),
    );
    await _pump(tester, plans: [paused]);
    expect(find.text('Paused'), findsOneWidget);
  });

  testWidgets('a medicine added by hand has no source row', (tester) async {
    await _pump(tester, plans: [_plan(1, 'Handadded')]);
    expect(find.text('Handadded'), findsOneWidget);
    expect(find.byKey(const ValueKey('planViewSource-1')), findsNothing);
    expect(find.descendant(of: find.byKey(const ValueKey('planCard-1')), matching: find.byType(Divider)), findsNothing);
  });

  testWidgets('the card or its arrow opens the actions (edit, dose history, pause, finish, delete)', (tester) async {
    await _pump(tester, plans: [_plan(1, 'Synthocillin')]);
    await _tap(tester, find.byTooltip('Options for Synthocillin'));
    for (final label in ['Edit', 'Dose history', 'Pause reminders', 'Course finished', 'Delete']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
  });

  testWidgets("only this person's medicines are listed", (tester) async {
    await _pump(tester, plans: [_plan(1, 'Ashamol'), _plan(2, 'Ravizole', personId: 2)]);
    expect(find.text('Ashamol'), findsOneWidget);
    expect(find.text('Ravizole'), findsNothing);
  });

  group('dose tracking card', () {
    DoseEntry e(int id, DateTime at, DoseStatus s) => DoseEntry(id: id, planId: 1, scheduledAt: at, status: s, actedAt: at);

    testWidgets('its own compact section (≤ 80dp); missed doses; opens Missed doses', (tester) async {
      await _pump(tester, plans: [_plan(1, 'Synthocillin')], entries: [
        e(1, DateTime(2026, 9, 30, 8), DoseStatus.taken),
        e(2, DateTime(2026, 10, 1, 8), DoseStatus.taken),
        e(3, DateTime(2026, 10, 2, 8), DoseStatus.taken),
      ]);
      expect(find.text('Dose tracking'), findsOneWidget);
      final card = find.byKey(const ValueKey('doseTrackingCard'));
      expect(tester.getSize(card).height, lessThanOrEqualTo(80));
      // 26–29 September had no entry: 4 missed.
      expect(find.text('4 missed in the last 7 days'), findsOneWidget);
      await _tap(tester, card);
      expect(find.byType(MissedDosesScreen), findsOneWidget);
    });

    testWidgets('none missed only when every due dose was taken', (tester) async {
      await _pump(tester, plans: [_plan(1, 'Synthocillin')], entries: [
        for (var d = 0; d < 7; d++) e(d + 1, DateTime(2026, 9, 26 + d, 8), DoseStatus.taken),
      ]);
      expect(find.text('None missed in the last 7 days'), findsOneWidget);
    });

    testWidgets('no doses due: says so, never a success line', (tester) async {
      final fresh = MedicationPlan(
        id: 1,
        personId: 1,
        medicineName: 'Newmed',
        startDate: DateTime(2026, 10, 2),
        times: const [DoseTime(21, 0)],
        createdAt: DateTime(2026, 10, 2, 9),
      );
      await _pump(tester, plans: [fresh]);
      expect(find.text('No doses due in the last 7 days'), findsOneWidget);
      expect(find.textContaining('None missed'), findsNothing);
    });

    testWidgets("dose log can't be read: an error line, never a success line", (tester) async {
      await _pump(tester, plans: [_plan(1, 'Synthocillin')], doseLog: _BrokenDoseLog());
      expect(find.text("Couldn't load dose tracking"), findsOneWidget);
      expect(find.textContaining('None missed'), findsNothing);
    });

    testWidgets('no tracking or dose history for "only when needed" medicines', (tester) async {
      final sos = MedicationPlan(
        id: 1,
        personId: 1,
        medicineName: 'Sosamol',
        startDate: DateTime(2026, 9, 1),
        asNeeded: true,
        createdAt: DateTime(2026, 9, 1),
      );
      await _pump(tester, plans: [sos]);
      expect(find.byKey(const ValueKey('doseTrackingCard')), findsNothing);
      expect(find.byKey(const ValueKey('doseHistoryAction')), findsNothing);
    });
  });

  testWidgets('Dose history sits in the Current medicines header and opens the dose history of the person', (tester) async {
    await _pump(tester, plans: [_plan(1, 'Synthocillin'), _plan(2, 'Placebol')]);
    final header = tester.getRect(find.text('Current medicines'));
    final action = tester.getRect(find.byKey(const ValueKey('doseHistoryAction')));
    expect(action.top < header.bottom && action.bottom > header.top, isTrue, reason: 'same row');
    await _tap(tester, find.byKey(const ValueKey('doseHistoryAction')));
    // One screen for every medicine of the person: no chooser.
    expect(find.text('Dose history: choose a medicine'), findsNothing);
    expect(find.byType(PersonDoseHistoryScreen), findsOneWidget);
    expect(find.byType(DoseHistoryScreen), findsNothing);
  });

  testWidgets('"Add a medicine" is the floating button and opens the add flow; no mid-page button', (tester) async {
    await _pump(tester, plans: [_plan(1, 'Synthocillin')]);
    expect(find.widgetWithText(FilledButton, 'Add a medicine'), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('addMedicineFab')));
    expect(find.text('Morning'), findsWidgets, reason: 'the medicine setup is open');
  });

  testWidgets('the floating button is on the Medicines tab only', (tester) async {
    await _pump(tester);
    expect(find.byKey(const ValueKey('addMedicineFab')), findsOneWidget);
    await _tap(tester, find.widgetWithText(Tab, 'General'));
    expect(find.byKey(const ValueKey('addMedicineFab')), findsNothing);
  });

  for (final (size, label) in const [(Size(411, 914), '411x914dp'), (Size(360, 760), '360dp')]) {
    for (final scale in const [1.0, 1.6]) {
      testWidgets('$label at ${scale}x text: no overflow; the last item scrolls clear of the floating button',
          (tester) async {
        await _pump(
          tester,
          docs: [_doc(5, personId: 1)],
          findings: [_pending(1, 5, 'Pendomycin')],
          plans: [
            _plan(1, 'Synthocillin with a long medicine name', documentId: 5, page: 2),
            _plan(2, 'Placebol', times: const [DoseTime(8, 0), DoseTime(14, 0), DoseTime(20, 0)]),
          ],
          textScale: scale,
          logical: size,
        );
        expect(tester.takeException(), isNull);
        final last = find.text(_disclaimer);
        await tester.scrollUntilVisible(last, 200, scrollable: _list);
        // To the very end of the list.
        await tester.drag(_list, const Offset(0, -3000));
        await tester.pumpAndSettle();
        final item = tester.getRect(last);
        final fab = tester.getRect(find.byKey(const ValueKey('addMedicineFab')));
        expect(item.bottom <= fab.top, isTrue, reason: 'the last line ends above the Add a medicine button');
        expect(item.bottom <= size.height, isTrue);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
