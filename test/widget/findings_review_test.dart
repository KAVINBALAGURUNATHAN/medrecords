import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/features/medicines/domain/medicine_check.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/verification_status.dart';
import 'package:medrecords/features/documents/presentation/document_details_screen.dart';
import 'package:medrecords/features/documents/presentation/document_viewer_screen.dart';
import 'package:medrecords/features/medicines/domain/medication_plan.dart';
import 'package:medrecords/features/medicines/presentation/findings_review.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/processing/domain/full_reading_records.dart';
import 'package:medrecords/features/processing/domain/instruction_reading.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../helpers/fake_medicines.dart';
import 'ui_flow_test.dart' show FakePersonRepository, FakeRepository;

/// The family review of what the reading found: nothing is set up before
/// the user checks and confirms; the document screens never show findings.
/// Synthetic data only.

final _asha = Person(id: 1, name: 'Asha Kumar', relation: 'Mother', createdAt: DateTime(2026, 1, 1));

MedicalDocument _doc(int id, {int? personId, DateTime? date}) => MedicalDocument(
      id: id,
      type: DocumentType.prescription,
      title: 'Prescription',
      fileRef: 'doc_$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 11, 1),
      documentDate: date,
      personId: personId,
      extractionEngine: ExtractionEngine.cloudAi,
      verificationStatus: DocumentVerificationStatus.cloudChecked,
    );

DocumentFinding _med(int id, int docId,
        {String name = 'Synthocillin', bool handwritten = false, MedicineContext context = MedicineContext.newlyPrescribed}) =>
    DocumentFinding(
      id: id,
      documentId: docId,
      kind: FindingKind.medicine,
      state: handwritten ? FindingState.unclear : FindingState.found,
      handwritten: handwritten,
      needsReview: handwritten,
      name: name,
      strength: '500 mg',
      frequency: '1-0-1',
      context: context,
      page: 2,
      evidenceText: '$name 500 mg 1-0-1 (6)',
    );

DocumentFinding _followUp(int id, int docId) => DocumentFinding(
      id: id,
      documentId: docId,
      kind: FindingKind.followUp,
      state: FindingState.found,
      followUpRequired: FindingState.found,
      followUpDateKind: FollowUpDateKind.relative,
      timing: 'after 7 days',
      department: 'Cardiology',
      page: 3,
      evidenceText: 'Review in Cardiology after 7 days',
    );

/// Records plus their findings in memory.
class _Docs extends FakeRepository implements FindingReviewRecords {
  _Docs(super.docs, this.findings);

  final List<DocumentFinding> findings;
  final statuses = <int, FindingReviewStatus>{};
  final _review = StreamController<void>.broadcast();

  List<FindingForReview> _pending() => [
        for (final f in findings)
          if ((statuses[f.id] ?? FindingReviewStatus.pending) == FindingReviewStatus.pending &&
              (f.kind == FindingKind.medicine || (f.kind == FindingKind.followUp && f.state != FindingState.notMentioned)))
            FindingForReview(f, docs.firstWhere((d) => d.id == f.documentId)),
      ];

  @override
  Stream<List<FindingForReview>> watchPendingReview() async* {
    yield _pending();
    await for (final _ in _review.stream) {
      yield _pending();
    }
  }

  @override
  Future<FindingForReview?> findingForReview(int findingId) async {
    final f = findings.where((x) => x.id == findingId).firstOrNull;
    return f == null ? null : FindingForReview(f, docs.firstWhere((d) => d.id == f.documentId));
  }

  @override
  Future<void> setFindingReviewStatus(int findingId, FindingReviewStatus status) async {
    final f = findings.firstWhere((x) => x.id == findingId);
    if (status == FindingReviewStatus.confirmed && docs.firstWhere((d) => d.id == f.documentId).personId == null) {
      throw StateError('record not assigned');
    }
    statuses[findingId] = status;
    _review.add(null);
  }

  /// Same rule as the real repository (the shared medicineCheckProblems).
  @override
  Future<void> confirmMedicineFinding(int findingId, MedicineCheck check, {required bool confirmedCurrent}) async {
    final f = findings.firstWhere((x) => x.id == findingId);
    final doc = docs.firstWhere((d) => d.id == f.documentId);
    final problems = medicineCheckProblems(
      check,
      assigned: doc.personId != null,
      pastMedicine: f.context == MedicineContext.historical || f.context == MedicineContext.discontinued,
      oldPrescription: isOldPrescription(doc.documentDate, appNow()),
      confirmedCurrent: confirmedCurrent,
    );
    if (problems.isNotEmpty) throw MedicineCheckException(problems);
    statuses[findingId] = FindingReviewStatus.confirmed;
    confirmedChecks[findingId] = check;
    _review.add(null);
  }

  final confirmedChecks = <int, MedicineCheck>{};
}

class _Meds extends FakeMedicinesRepository {
  final drafts = <MedicationPlanDraft>[];

  @override
  Future<MedicationPlan> addPlan(MedicationPlanDraft draft) {
    drafts.add(draft);
    return super.addPlan(draft);
  }
}

Future<void> _pump(WidgetTester tester, _Docs docs, Widget home, {_Meds? meds}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(AppScope(
    documents: docs,
    search: LocalDocumentSearch(docs),
    people: FakePersonRepository([_asha]),
    medicines: meds ?? _Meds(),
    child: MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLanguages.supported,
      home: home,
    ),
  ));
  await tester.pumpAndSettle();
}

/// Scrolls the innermost list until [finder] is built and on screen.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    // The innermost vertical list (a text field's own scrollable is horizontal),
    // from its top down.
    final vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last;
    await tester.drag(vertical, const Offset(0, 5000));
    await tester.pumpAndSettle();
    if (finder.evaluate().isEmpty) await tester.scrollUntilVisible(finder, 200, scrollable: vertical);
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await _reveal(tester, find.text(text));
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  await _reveal(tester, find.byKey(ValueKey(key)));
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

Future<bool> _enabled(WidgetTester tester, String key) async {
  await _reveal(tester, find.byKey(ValueKey(key)));
  final button = find.descendant(of: find.byKey(ValueKey(key)), matching: find.byWidgetPredicate((w) => w is ButtonStyleButton));
  return tester.widget<ButtonStyleButton>(button.first).onPressed != null;
}

/// Ticks the single "I checked all the above details" box.
Future<void> _tickVerified(WidgetTester tester) => _tapKey(tester, 'fndVerifiedAll');

/// Fills the dose and chooses today as the start date (both required).
Future<void> _fillRequired(WidgetTester tester, {String dose = '1 tablet'}) async {
  await _reveal(tester, find.byKey(const ValueKey('fndField-dose')));
  await tester.enterText(find.byKey(const ValueKey('fndField-dose')), dose);
  await tester.pumpAndSettle();
  await _tapKey(tester, 'fndStartDate');
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the review list groups by person and document, labels AI and links the source page', (tester) async {
    final docs = _Docs([_doc(1, personId: 1, date: DateTime(2026, 11, 1))], [_med(10, 1), _followUp(11, 1)]);
    await _pump(tester, docs, const FindingsReviewScreen());
    expect(find.text('Asha Kumar (Mother)'), findsOneWidget);
    expect(find.text('Synthocillin'), findsOneWidget);
    expect(find.text('Follow-up'), findsOneWidget);
    expect(find.textContaining('Read by AI — check against the original'), findsNWidgets(2));
    expect(find.textContaining('Timing written: after 7 days'), findsOneWidget);

    await _tapText(tester, 'Synthocillin');
    // A. Source document: type and date, whose record and the page.
    expect(find.text('Source document'), findsOneWidget);
    expect(find.text('Prescription · 1 November 2026'), findsOneWidget);
    expect(find.text('For: Asha Kumar (Mother) · Page 2'), findsOneWidget);
    expect(find.text('View original (page 2)'), findsOneWidget);
    // B. What the AI read, apart from the editable details, with the exact text.
    expect(find.text('Read by AI'), findsOneWidget);
    expect(find.text('Written on the prescription'), findsOneWidget);
    expect(find.text('“Synthocillin 500 mg 1-0-1 (6)”'), findsOneWidget);
    // C. Reminder details, each labelled required or optional.
    await _reveal(tester, find.text('Reminder details'));
    for (final label in ['Medicine name (required)', 'Strength (optional)', 'Dose (optional)', 'How often (required)']) {
      await _reveal(tester, find.text(label));
      expect(find.text(label), findsOneWidget);
    }
    // "View source (page 2)" opens the original at that page.
    await _tapKey(tester, 'findingViewPage-1-2');
    final viewer = tester.widget<DocumentViewerScreen>(find.byType(DocumentViewerScreen));
    expect((viewer.document.id, viewer.page), (1, 2));
  });

  testWidgets('tapping the record opens that record, for a medicine and a follow-up', (tester) async {
    final docs = _Docs([_doc(1, personId: 1, date: DateTime(2026, 11, 1))], [_med(10, 1), _followUp(11, 1)]);
    for (final screen in <Widget>[
      MedicineVerifyScreen(item: FindingForReview(docs.findings[0], docs.docs.first)),
      FollowUpReviewScreen(item: FindingForReview(docs.findings[1], docs.docs.first)),
    ]) {
      // A fresh app for each screen (else the record opened before stays on top).
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, docs, screen);
      await _tapKey(tester, 'findingRecord-1');
      expect(tester.widget<DocumentDetailsScreen>(find.byType(DocumentDetailsScreen)).document.id, 1);
    }
  });

  testWidgets('an unassigned record says so on its record card', (tester) async {
    final docs = _Docs([_doc(1, date: DateTime(2026, 11, 1))], [_med(10, 1)]);
    await _pump(tester, docs, MedicineVerifyScreen(item: FindingForReview(docs.findings.first, docs.docs.first)));
    expect(find.textContaining('Not assigned to a family member'), findsOneWidget);
  });

  testWidgets('a handwritten medicine stays unverified until the one box is ticked (and an old prescription confirmed)',
      (tester) async {
    final meds = _Meds();
    final docs = _Docs([_doc(1, personId: 1)], [_med(10, 1, handwritten: true)]);
    await _pump(tester, docs, MedicineVerifyScreen(item: FindingForReview(docs.findings.first, docs.docs.first)), meds: meds);
    expect(find.text('Handwritten — not verified'), findsOneWidget);
    expect(await _enabled(tester, 'fndActivate'), isFalse);
    await _fillRequired(tester);
    // One box for the whole medicine, no per-field boxes; unticked to start.
    expect(find.byKey(const ValueKey('fndCheck-name')), findsNothing);
    await _reveal(tester, find.byKey(const ValueKey('fndVerifiedAll')));
    expect(tester.widget<CheckboxListTile>(find.byKey(const ValueKey('fndVerifiedAll'))).value, isFalse);
    expect(find.text('I checked all the above details against the original prescription.'), findsOneWidget);
    expect(await _enabled(tester, 'fndActivate'), isFalse, reason: 'handwritten stays unverified until ticked');
    await _tickVerified(tester);
    // It says which details the tick covers.
    expect(find.text('Checked: Medicine name, Strength, Dose, How often, Start date'), findsOneWidget);
    // No date on the document: "is it still current?" must be answered.
    expect(await _enabled(tester, 'fndActivate'), isFalse);
    await _tapKey(tester, 'fndStillCurrent');
    expect(await _enabled(tester, 'fndActivate'), isTrue);
    expect(meds.drafts, isEmpty);
    expect(docs.statuses, isEmpty);
  });

  testWidgets('Duration (optional) never blocks; changing any detail after ticking clears the box', (tester) async {
    final docs = _Docs([_doc(1, personId: 1, date: DateTime.now())], [_med(10, 1, handwritten: true)]);
    await _pump(tester, docs, MedicineVerifyScreen(item: FindingForReview(docs.findings.first, docs.docs.first)));
    await _reveal(tester, find.text('Duration (optional)'));
    expect(find.text('Duration (optional)'), findsOneWidget);
    expect(find.text('How long'), findsNothing);
    await _fillRequired(tester);
    await _tickVerified(tester);
    expect(await _enabled(tester, 'fndActivate'), isTrue, reason: 'blank duration is allowed');
    // Typing a duration changes the details: the box must be ticked again.
    await _reveal(tester, find.byKey(const ValueKey('fndField-duration')));
    await tester.enterText(find.byKey(const ValueKey('fndField-duration')), '5 days');
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(find.byKey(const ValueKey('fndVerifiedAll'))).value, isFalse);
    expect(await _enabled(tester, 'fndActivate'), isFalse);
    await _tickVerified(tester);
    expect(await _enabled(tester, 'fndActivate'), isTrue);
  });

  testWidgets('Activate opens the usual setup; cancelling creates nothing; saving links the plan to the source',
      (tester) async {
    final meds = _Meds();
    final docs = _Docs([_doc(1, personId: 1, date: DateTime.now().subtract(const Duration(days: 2)))], [_med(10, 1)]);
    await _pump(tester, docs, MedicineVerifyScreen(item: FindingForReview(docs.findings.first, docs.docs.first)), meds: meds);
    // Dose and start date are required before a reminder can be set up.
    expect(await _enabled(tester, 'fndActivate'), isFalse);
    expect(find.byKey(const ValueKey('fndFillRequired')), findsOneWidget);
    await _fillRequired(tester);
    expect(await _enabled(tester, 'fndActivate'), isFalse, reason: 'not ticked yet');
    await _tickVerified(tester);
    expect(await _enabled(tester, 'fndActivate'), isTrue);
    await _tapKey(tester, 'fndActivate');
    // Cancel the sheet: nothing created, still pending.
    expect(find.text('Only when needed (SOS)'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    expect(find.text('Only when needed (SOS)'), findsNothing);
    expect(meds.drafts, isEmpty);
    expect(docs.statuses, isEmpty);

    await _tapKey(tester, 'fndActivate');
    // In the usual setup sheet: "Only when needed (SOS)" needs no time; Save.
    final sheetList = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last;
    await tester.ensureVisible(find.text('Only when needed (SOS)'));
    await tester.tap(find.text('Only when needed (SOS)'));
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save');
    if (save.evaluate().isEmpty) await tester.scrollUntilVisible(save, 200, scrollable: sheetList);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(meds.drafts, hasLength(1));
    final d = meds.drafts.single;
    expect((d.medicineName, d.personId, d.documentId, d.sourceFindingId, d.sourcePage), ('Synthocillin', 1, 1, 10, 2));
    final today = appNow(); // the date chosen in the picker (its default)
    expect((d.startDate.year, d.startDate.month, d.startDate.day), (today.year, today.month, today.day));
    expect(docs.statuses[10], FindingReviewStatus.confirmed);
  });

  testWidgets('name and how often are required; strength, dose and duration may stay blank', (tester) async {
    final docs = _Docs([_doc(1, personId: 1, date: DateTime.now())], [_med(10, 1)]);
    await _pump(tester, docs, MedicineVerifyScreen(item: FindingForReview(docs.findings.first, docs.docs.first)));
    await _fillRequired(tester);
    Future<void> set(String key, String text) async {
      await _reveal(tester, find.byKey(ValueKey('fndField-$key')));
      await tester.enterText(find.byKey(ValueKey('fndField-$key')), text);
      await tester.pumpAndSettle();
    }

    // Strength blank: allowed.
    await set('strength', '');
    await _tickVerified(tester);
    expect(await _enabled(tester, 'fndActivate'), isTrue);
    // Dose blank: allowed, never filled in for the user.
    await set('dose', '');
    await _tickVerified(tester);
    expect(await _enabled(tester, 'fndActivate'), isTrue, reason: 'dose is optional');
    expect(tester.widget<TextField>(find.byKey(const ValueKey('fndField-dose'))).controller!.text, isEmpty);
    for (final key in ['name', 'frequency']) {
      await set(key, '');
      await _tickVerified(tester);
      expect(await _enabled(tester, 'fndActivate'), isFalse, reason: '$key is required');
      await set(key, key == 'name' ? 'Synthocillin' : '1-0-1');
      await _tickVerified(tester);
      expect(await _enabled(tester, 'fndActivate'), isTrue);
    }
  });

  testWidgets('a past or stopped medicine can only be dismissed', (tester) async {
    final docs = _Docs([_doc(1, personId: 1)], [_med(10, 1, name: 'Oldamine', context: MedicineContext.historical)]);
    await _pump(tester, docs, MedicineVerifyScreen(item: FindingForReview(docs.findings.first, docs.docs.first)));
    expect(find.byKey(const ValueKey('fndPastNote')), findsOneWidget);
    expect(find.byKey(const ValueKey('fndActivate')), findsNothing);
    await _tapKey(tester, 'fndDismiss');
    expect(docs.statuses[10], FindingReviewStatus.dismissed);
  });

  testWidgets('an unassigned record cannot be activated until its person is confirmed', (tester) async {
    final docs = _Docs([_doc(1, date: DateTime.now())], [_med(10, 1), _followUp(11, 1)]);
    await _pump(tester, docs, MedicineVerifyScreen(item: FindingForReview(docs.findings.first, docs.docs.first)));
    expect(find.byKey(const ValueKey('fndOwnerFirst')), findsOneWidget);
    expect(await _enabled(tester, 'fndActivate'), isFalse);
    // The follow-up too.
    await _pump(tester, docs, FollowUpReviewScreen(item: FindingForReview(docs.findings[1], docs.docs.first)));
    expect(find.byKey(const ValueKey('fndOwnerFirst')), findsOneWidget);
    expect(await _enabled(tester, 'fndSchedule'), isFalse);
  });

  testWidgets('the review banner counts pending items for the person and disappears when none are left', (tester) async {
    final docs = _Docs([_doc(1, personId: 1)], [_med(10, 1), _followUp(11, 1)]);
    await _pump(tester, docs, const Scaffold(body: FindingsReviewBanner(person: PersonFilter.all)));
    expect(find.text('2 items to review'), findsOneWidget);
    await docs.setFindingReviewStatus(10, FindingReviewStatus.dismissed);
    await docs.setFindingReviewStatus(11, FindingReviewStatus.dismissed);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('findingsReviewBanner')), findsNothing);
  });

  testWidgets('the document details screen never shows findings', (tester) async {
    final docs = _Docs([_doc(1, personId: 1, date: DateTime(2026, 11, 1))], [_med(10, 1), _followUp(11, 1)]);
    await _pump(tester, docs, DocumentDetailsScreen(document: docs.docs.first));
    for (final t in ['Synthocillin', '500 mg', '1-0-1', 'after 7 days', 'Cardiology', 'Read by AI — check against the original']) {
      expect(find.textContaining(t), findsNothing, reason: t);
    }
  });
}
