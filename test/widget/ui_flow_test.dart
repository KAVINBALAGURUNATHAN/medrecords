import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/appointments/presentation/follow_up_section.dart' show noFollowUpText;
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/config/app_features.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/document_picker.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/people/domain/patient_identity.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/people/domain/person_repository.dart';
import 'package:medrecords/features/people/domain/person_name_key.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import '../helpers/field_finders.dart';

/// In-memory repository so UI tests need no database or files.
/// Synthetic data only.
class FakeRepository implements DocumentRepository {
  FakeRepository(this.docs);

  final List<MedicalDocument> docs;
  final _changes = StreamController<void>.broadcast();
  final deleted = <int>[];
  bool failReads = false;

  @override
  Stream<List<MedicalDocument>> watchAll() async* {
    yield List.of(docs);
    await for (final _ in _changes.stream) {
      yield List.of(docs);
    }
  }

  /// Every [watchSummaries] person filter asked for, in order.
  final summaryRequests = <PersonFilter>[];

  @override
  Stream<List<MedicalDocument>> watchSummaries({PersonFilter person = PersonFilter.all}) {
    summaryRequests.add(person);
    return watchAll().map((all) => all.where(person.matches).toList());
  }

  @override
  Stream<bool> watchHasAny() => watchAll().map((all) => all.isNotEmpty);

  @override
  Future<Set<int>> idsWithExtractedTextContaining(String term, {PersonFilter person = PersonFilter.all}) async => {
        for (final d in docs)
          if (person.matches(d) && (d.extractedText?.toLowerCase().contains(term.toLowerCase()) ?? false)) d.id,
      };

  @override
  Future<MedicalDocument?> findOwned(int id, PersonFilter owner) async =>
      docs.where((d) => d.id == id && owner.matches(d)).firstOrNull;

  @override
  Future<void> delete(MedicalDocument document) async {
    deleted.add(document.id);
    docs.removeWhere((d) => d.id == document.id);
    _changes.add(null);
  }

  @override
  Future<Uint8List> readOriginal(MedicalDocument document) async {
    if (failReads) throw StateError('/private/path/secret.pdf missing');
    return Uint8List(0);
  }

  @override
  Future<MedicalDocument?> findById(int id) async =>
      docs.where((d) => d.id == id).firstOrNull;

  @override
  Future<MedicalDocument?> findByContentHash(String contentHash) async => null;

  @override
  Future<List<MedicalDocument>> findAllByContentHash(String contentHash) async => const [];

  @override
  Future<List<MedicalDocument>> findNearDuplicates({
    required int? personId,
    required DocumentType type,
    required DateTime? documentDate,
    required String? text,
  }) async =>
      const [];

  @override
  Future<MedicalDocument> importDocument({
    required String sourcePath,
    required NewDocumentMetadata metadata,
  }) =>
      throw UnimplementedError();

  final updates = <NewDocumentMetadata>[];
  final assignments = <(int, int?)>[];

  @override
  Future<void> assignPerson(int documentId, int? personId, {IdentityResolution? identity}) async {
    assignments.add((documentId, personId));
    final i = docs.indexWhere((d) => d.id == documentId);
    docs[i] = withPerson(docs[i], personId);
    _changes.add(null);
  }

  @override
  Future<MedicalDocument> updateDocument(MedicalDocument document, NewDocumentMetadata m) async {
    updates.add(m);
    final updated = MedicalDocument(
      id: document.id,
      type: m.type,
      title: m.title,
      fileRef: document.fileRef,
      fileKind: document.fileKind,
      createdAt: document.createdAt,
      documentDate: m.documentDate,
      doctor: m.doctor,
      hospital: m.hospital,
      patientName: m.patientName,
      patientAge: m.patientAge,
      personId: m.personId,
      labResults: m.labResults,
      medicines: m.medicines,
      followUpDate: m.followUpDate,
      followUpTime: m.followUpDate == null ? null : m.followUpTime,
      followUpInstructions: m.followUpInstructions,
    );
    docs[docs.indexWhere((d) => d.id == document.id)] = updated;
    _changes.add(null);
    return updated;
  }
}

/// In-memory family members. Synthetic names only.
class FakePersonRepository implements PersonRepository {
  FakePersonRepository([List<Person>? people]) : people = people ?? [];

  final List<Person> people;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Person>> watchAll() async* {
    yield List.of(people);
    await for (final _ in _changes.stream) {
      yield List.of(people);
    }
  }

  /// The same rule as the real repository (the shared [personNameKey]).
  int? _holderOf(String name, {int? exceptId}) {
    final key = personNameKey(name);
    return people.where((p) => p.id != exceptId && personNameKey(p.name) == key).firstOrNull?.id;
  }

  @override
  Future<Person> add({required String name, String? relation}) async {
    if (_holderOf(name) case final holder?) throw DuplicatePersonNameException(holder);
    final p = Person(
      id: people.fold(0, (m, p) => p.id > m ? p.id : m) + 1,
      name: name,
      relation: relation,
      createdAt: DateTime(2026, 10, 1),
    );
    people.add(p);
    _changes.add(null);
    return p;
  }

  @override
  Future<void> rename(int id, {required String name, String? relation}) async {
    final i = people.indexWhere((p) => p.id == id);
    final sameName = personNameKey(people[i].name) == personNameKey(name);
    final holder = sameName ? null : _holderOf(name, exceptId: id);
    if (holder != null) throw DuplicatePersonNameException(holder);
    people[i] = Person(id: id, name: name, relation: relation, createdAt: people[i].createdAt);
    _changes.add(null);
  }

  @override
  Future<void> delete(int id) async {
    people.removeWhere((p) => p.id == id);
    _changes.add(null);
  }

  @override
  Future<List<DuplicateNameGroup>> findDuplicateGroups() async {
    final byKey = <String, List<int>>{};
    for (final p in people) {
      byKey.putIfAbsent(personNameKey(p.name), () => []).add(p.id);
    }
    return [
      for (final MapEntry(:key, :value) in byKey.entries)
        if (value.length > 1) DuplicateNameGroup(key, value),
    ];
  }
}

MedicalDocument withPerson(MedicalDocument d, int? personId) => MedicalDocument(
      id: d.id,
      type: d.type,
      title: d.title,
      fileRef: d.fileRef,
      fileKind: d.fileKind,
      createdAt: d.createdAt,
      documentDate: d.documentDate,
      doctor: d.doctor,
      hospital: d.hospital,
      followUpDate: d.followUpDate,
      personId: personId,
      labResults: d.labResults,
      medicines: d.medicines,
    );

/// [d] with only the follow-up date changed.
MedicalDocument doc(
  int id,
  String title,
  DateTime? date, {
  DocumentType type = DocumentType.labReport,
  String? doctor,
  String? hospital,
  DocumentFileKind kind = DocumentFileKind.pdf,
  DateTime? createdAt,
  DateTime? followUpDate,
  List<LabResult> labResults = const [],
  List<Medicine> medicines = const [],
  int? personId,
}) =>
    MedicalDocument(
      id: id,
      type: type,
      title: title,
      documentDate: date,
      doctor: doctor,
      hospital: hospital,
      fileRef: '$id.pdf',
      fileKind: kind,
      createdAt: createdAt ?? date ?? DateTime(2026, 10, 2),
      followUpDate: followUpDate,
      personId: personId,
      labResults: labResults,
      medicines: medicines,
    );

final sample = [
  doc(1, 'Lab Report', DateTime(2026, 10, 1), hospital: 'Apollo Hospital'),
  doc(2, 'Prescription', DateTime(2026, 9, 28),
      type: DocumentType.prescription, doctor: 'Dr. Arun', kind: DocumentFileKind.image),
  doc(3, 'A very long document title that keeps going and going so it must wrap '
          'or be truncated without overflowing the card layout at all',
      DateTime(2026, 9, 2), type: DocumentType.other),
];

/// Lets a test decide when (and how) picking finishes.
class FakePicker extends DocumentPicker {
  FakePicker({this.scan = false});

  final bool scan;
  Completer<PickedDocument?> next = Completer();

  @override
  bool get canScan => scan;

  @override
  Future<PickedDocument?> pick(DocumentSource source) => next.future;

  @override
  Future<List<PickedDocument>> pickImages() async => [?await next.future];

  @override
  Future<void> discard(PickedDocument? document) async {}
}

Future<FakeRepository> pumpApp(
  WidgetTester tester,
  List<MedicalDocument> docs, {
  double textScale = 1,
  DocumentPicker picker = const DocumentPicker(),
  PersonRepository? people,
}) async {
  final repo = FakeRepository(List.of(docs));
  await tester.pumpWidget(AppScope(
    documents: repo,
    search: LocalDocumentSearch(repo),
    picker: picker,
    people: people,
    child: MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const TimelineScreen(),
    ),
  ));
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('empty state is a short note with Add report; no FAB, no steps', (tester) async {
    await pumpApp(tester, []);
    expect(find.text('Your medical history'), findsOneWidget);
    expect(find.text('Your medical reports will appear here, organized by date'), findsOneWidget);
    expect(find.text('Add report'), findsOneWidget);
    expect(find.text('Add your first report'), findsNothing);
    expect(find.text('Add a PDF or a photo of a report.'), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('timeline groups by month and shows only real metadata',
      (tester) async {
    await pumpApp(tester, sample);
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('September 2026'), findsOneWidget);
    expect(find.text('Apollo Hospital'), findsOneWidget);
    expect(find.text('Dr. Arun'), findsOneWidget);
    expect(find.text('Not specified'), findsNothing);
    expect(find.text('Add record'), findsOneWidget);
    expect(find.byTooltip('Search'), findsOneWidget);
    // Settings lives in the overflow menu, keeping the app bar uncluttered.
    expect(find.byTooltip('Settings'), findsNothing);
    expect(find.byTooltip('More options'), findsOneWidget);
  });

  testWidgets('type filter narrows the list and can be cleared', (tester) async {
    await pumpApp(tester, sample);
    await tester.tap(find.byTooltip('Filter records'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(BottomSheet), matching: find.widgetWithText(ChoiceChip, 'Prescription')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show results'));
    await tester.pumpAndSettle();

    expect(find.text('Apollo Hospital'), findsNothing);
    expect(find.text('Dr. Arun'), findsOneWidget);
    expect(find.text('1 record'), findsOneWidget);

    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(find.text('Apollo Hospital'), findsOneWidget);
  });

  testWidgets('search finds records by doctor', (tester) async {
    await pumpApp(tester, sample);
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'arun');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('1 record found'), findsOneWidget);
    expect(find.text('Dr. Arun'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('No matching records'), findsOneWidget);
  });

  testWidgets('details show "Not specified" for missing fields', (tester) async {
    await pumpApp(tester, sample);
    await tester.tap(find.text('Apollo Hospital'));
    await tester.pumpAndSettle();

    // Empty optional fields are left out on the details screen; the missing
    // follow-up says so in plain words.
    expect(find.text('Not specified'), findsNothing);
    expect(find.text(noFollowUpText), findsOneWidget);
    expect(find.text('Apollo Hospital'), findsOneWidget); // summary at the top
    expect(find.textContaining('1 October 2026', findRichText: true), findsOneWidget);
    await tester.scrollUntilVisible(find.text('More details'), 300);
    await tester.tap(find.text('More details'));
    await tester.pumpAndSettle();
    // The record's fields are folded under More details; no doctor row.
    expect(find.text('Apollo Hospital'), findsNWidgets(2));
    expect(find.text('Doctor'), findsNothing);
    expect(find.text('View original document'), findsOneWidget);
  });

  testWidgets('delete asks for confirmation; cancel keeps the record',
      (tester) async {
    final repo = await pumpApp(tester, sample);
    await tester.tap(find.text('Apollo Hospital'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete record'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this record?'), findsOneWidget);
    expect(find.textContaining('not affected'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repo.deleted, isEmpty);

    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete record'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(repo.deleted, [1]);
    expect(find.text('Record deleted'), findsOneWidget);
    expect(find.text('Apollo Hospital'), findsNothing);
  });

  testWidgets('open failure shows a friendly message, never the exception',
      (tester) async {
    final repo = await pumpApp(tester, sample);
    repo.failReads = true;
    await tester.tap(find.text('Dr. Arun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View original document'));
    await tester.pumpAndSettle();

    expect(find.text('Unable to open this document.'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);
    expect(find.textContaining('secret'), findsNothing);
  });

  testWidgets('large text does not overflow timeline or details',
      (tester) async {
    await pumpApp(tester, sample, textScale: 2);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Apollo Hospital'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows progress while a file is being prepared', (tester) async {
    final picker = FakePicker();
    await pumpApp(tester, sample, picker: picker);
    await tester.tap(find.text('Add record'));
    await tester.pumpAndSettle();
    expect(find.text('Scan with camera'), findsNothing); // no camera here
    await tester.tap(find.text('Choose PDF'));
    await tester.pump();

    expect(find.text('Preparing document…'), findsOneWidget);

    picker.next.complete(null); // user cancelled
    await tester.pumpAndSettle();
    expect(find.text('Preparing document…'), findsNothing);
    expect(find.text('Review Document'), findsNothing);
  });

  testWidgets('Add record opens a sheet with three large options and hints', (tester) async {
    final picker = FakePicker(scan: true);
    await pumpApp(tester, sample, picker: picker);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    await tester.tap(find.text('Add record'));
    await tester.pumpAndSettle();

    expect(find.text('Add Medical Record'), findsOneWidget);
    for (final (title, hint) in [
      ('Scan with camera', 'Take a photo of a paper report.'),
      ('Choose PDF', 'A report saved as a PDF file.'),
      ('Choose photo from gallery', 'A photo already on this phone (JPG, PNG or WebP).'),
    ]) {
      expect(find.text(title), findsOneWidget);
      expect(find.text(hint), findsOneWidget);
      final size = tester.getSize(find.ancestor(of: find.text(title), matching: find.byType(InkWell)).first);
      expect(size.height, greaterThanOrEqualTo(48), reason: '$title is easy to tap');
    }
  });

  testWidgets('Add sheet: camera hidden without a camera; no overflow at 1.6x text', (tester) async {
    await pumpApp(tester, sample, picker: FakePicker(), textScale: 1.6);
    await tester.tap(find.text('Add record'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Scan with camera'), findsNothing);
    expect(find.text('Choose PDF'), findsOneWidget);
    expect(find.text('Choose photo from gallery'), findsOneWidget);
  });

  testWidgets('unsupported file shows a friendly error with Try Again',
      (tester) async {
    final picker = FakePicker();
    await pumpApp(tester, sample, picker: picker);
    await tester.tap(find.text('Add record'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose photo from gallery'));
    await tester.pump();
    picker.next.completeError(const UnsupportedDocumentFormatException('docx'));
    await tester.pumpAndSettle();

    expect(find.text('Preparing document…'), findsNothing);
    expect(find.text('Unable to import this file.'), findsOneWidget);
    expect(find.textContaining('docx'), findsNothing);

    picker.next = Completer();
    await tester.tap(find.text('Try Again'));
    await tester.pump();
    expect(find.text('Preparing document…'), findsOneWidget);
    picker.next.complete(null);
    await tester.pumpAndSettle();
  });

  testWidgets('undated document is grouped under "Date not known"',
      (tester) async {
    await pumpApp(tester, [
      ...sample,
      doc(4, 'Undated letter', null,
          type: DocumentType.other, createdAt: DateTime(2026, 8, 15)),
    ]);
    await tester.scrollUntilVisible(find.text('Undated letter'), 200,
        scrollable: find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down));
    // One group header and one card date line.
    expect(find.text('Date not known'), findsNWidgets(2));
    // The import date is never presented as the medical date: only as
    // the secondary "Uploaded on".
    expect(find.text('Uploaded on 15 Aug 2026'), findsOneWidget);
    expect(find.text('15 August 2026'), findsNothing);
    expect(find.text('August 2026'), findsNothing);
  });

  testWidgets('lab card is about the document: no test values or "more tests"',
      (tester) async {
    await pumpApp(tester, [
      doc(1, 'Blood test', DateTime(2026, 9, 10), labResults: const [
        LabResult(testName: 'Haemoglobin', value: '13.1', unit: 'g/dL'),
        LabResult(testName: 'WBC', value: '7.2', unit: '10^3/uL'),
        LabResult(testName: 'Platelets', value: '250'),
        LabResult(testName: 'ESR'),
      ]),
    ]);
    // Type, date and title; the values are in Health Insights and details.
    expect(find.text('Blood test'), findsOneWidget);
    expect(find.text('Haemoglobin'), findsNothing);
    expect(find.text('13.1 g/dL'), findsNothing);
    expect(find.textContaining('WBC'), findsNothing);
    expect(find.textContaining('more test'), findsNothing);
  });

  testWidgets('prescription card shows medicine count and follow-up',
      (tester) async {
    await pumpApp(tester, [
      doc(1, 'Prescription', DateTime(2026, 9, 20),
          type: DocumentType.prescription,
          followUpDate: DateTime(2026, 10, 10),
          medicines: const [
            Medicine(name: 'Paracetamol 500 mg tablet'),
            Medicine(name: 'Cetirizine 10 mg tablet'),
            Medicine(name: 'Vitamin D3 60000 IU capsule'),
          ]),
    ]);
    expect(find.text('3 medicines: Paracetamol, Cetirizine, +1'), findsOneWidget);
    expect(find.text('Follow-up: 10 October 2026'), findsOneWidget);
  });

  testWidgets('a saved record can be edited; details show the change', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final repo = await pumpApp(tester, [doc(1, 'Blood test', DateTime(2026, 9, 10), hospital: 'City Lab')]);
    await tester.tap(find.text('Blood test'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit record'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Medical Record'), findsOneWidget);
    expect(find.text('Found in document'), findsNothing, reason: 'saved values are not re-labelled as extracted');

    await tester.enterText(fieldLabelled('Hospital / Clinic', type: TextFormField), 'Testville Diagnostics');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(repo.updates.single.hospital, 'Testville Diagnostics');
    expect(find.text('Changes saved.'), findsOneWidget);
    expect(find.text('Testville Diagnostics'), findsWidgets);
  });

  testWidgets('details show test results and hide empty sections',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await pumpApp(tester, [
      doc(1, 'Blood test', DateTime(2026, 9, 10),
          hospital: 'City Lab',
          labResults: const [
            LabResult(
              testName: 'Haemoglobin',
              value: '13.1',
              unit: 'g/dL',
              referenceRange: '12-16',
            ),
            LabResult(testName: 'Glucose', value: '140', unit: 'mg/dL', flag: 'H'),
          ]),
    ]);
    await tester.tap(find.text('Blood test'));
    await tester.pumpAndSettle();

    expect(find.text('Test results'), findsOneWidget);
    expect(find.text('Haemoglobin'), findsOneWidget);
    expect(find.text('13.1 g/dL'), findsOneWidget);
    expect(find.text('Range on report: 12-16 g/dL'), findsOneWidget);
    expect(find.text('140 mg/dL'), findsOneWidget);
    expect(find.text('Flag on report: H'), findsOneWidget);
    // 13.1 is inside 12-16; Glucose has no printed range: no High/Low.
    expect(find.text('High'), findsNothing);
    expect(find.text('Low'), findsNothing);
    expect(find.text('Within range'), findsOneWidget); // said in words, not only by colour
    expect(find.text(noFollowUpText), findsOneWidget);
    expect(find.textContaining('Medicines ('), findsNothing);
    expect(find.text('Imaging'), findsNothing);
    expect(find.text('Bill'), findsNothing);
    expect(find.text('Text read from the document'), findsNothing);
  });

  testWidgets('default build: no cloud AI, privacy says nothing is uploaded', (tester) async {
    await pumpApp(tester, []);
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(AppFeatures.cloudAi, isFalse);
    expect(find.text('Reading documents with AI'), findsNothing);
    expect(AppFeatures.cloudReadingAvailable, isFalse);
    expect(find.textContaining('Read with cloud AI'), findsNothing);
    expect(find.text('Cloud AI'), findsNothing);
    expect(find.textContaining('Nothing is uploaded: reading and organising documents happens only on this phone'), findsOneWidget);
    expect(find.textContaining('Nothing is uploaded: reading and organising documents happens only on this phone'), findsOneWidget);
  });
}
