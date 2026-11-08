import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/config/app_features.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/features/documents/data/document_picker.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/verification_status.dart';
import 'package:medrecords/features/people/application/active_person.dart';
import 'package:medrecords/features/people/domain/patient_identity.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'ui_flow_test.dart' show FakePersonRepository, FakePicker, FakeRepository;

/// No document can be filed under a family member without the user's
/// explicit confirmation (file-only records). Synthetic names only.

final _asha = Person(id: 1, name: 'Asha Kumar', relation: 'Mother', createdAt: DateTime(2026, 1, 1));
final _meena = Person(id: 2, name: 'Meena Raj', relation: 'Sister', createdAt: DateTime(2026, 1, 1));

MedicalDocument _record(int id, {int? personId, String? patientName, bool read = true}) => MedicalDocument(
      id: id,
      type: DocumentType.labReport,
      title: 'Lab Report',
      fileRef: 'doc_$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 9, 30),
      documentDate: DateTime(2026, 9, 1),
      personId: personId,
      patientName: patientName,
      extractionEngine: read ? ExtractionEngine.cloudAi : null,
      verificationStatus: read ? DocumentVerificationStatus.cloudChecked : DocumentVerificationStatus.pending,
    );

MedicalDocument _withPerson(MedicalDocument d, int? personId) => MedicalDocument(
      id: d.id,
      type: d.type,
      title: d.title,
      fileRef: d.fileRef,
      fileKind: d.fileKind,
      createdAt: d.createdAt,
      documentDate: d.documentDate,
      personId: personId,
      patientName: d.patientName,
      extractionEngine: d.extractionEngine,
      verificationStatus: d.verificationStatus,
    );

/// Records in memory. Assigning runs the repository's identity rule against
/// the stored printed name, as the real repository does.
class _Docs extends FakeRepository {
  _Docs(super.docs, this.people);

  final List<Person> people;
  final imported = <NewDocumentMetadata>[];
  final assigned = <(int, int?, IdentityDecision?)>[];

  /// Content hash -> owner of an existing copy (simulates a saved copy).
  final copies = <String, int?>{};

  @override
  Future<MedicalDocument> importDocument({required String sourcePath, required NewDocumentMetadata metadata}) async {
    final hash = metadata.contentHash;
    if (hash != null && copies.containsKey(hash)) {
      final owner = copies[hash];
      if (owner == metadata.personId) {
        throw DuplicateDocumentException(existingId: 900, existingPersonId: owner, samePerson: true);
      }
      if (!metadata.sharedFileConfirmed) {
        throw DuplicateDocumentException(existingId: 900, existingPersonId: owner, samePerson: false);
      }
    }
    // The repository checks every save too.
    enforceIdentity(
      person: people.where((p) => p.id == metadata.personId).firstOrNull,
      savedName: metadata.patientName,
      resolution: metadata.identity,
    );
    imported.add(metadata);
    final d = _record(100 + imported.length, personId: metadata.personId, read: false);
    docs.add(d);
    return d;
  }

  @override
  Future<void> assignPerson(int documentId, int? personId, {IdentityResolution? identity}) async {
    final i = docs.indexWhere((d) => d.id == documentId);
    enforceIdentity(
      person: people.where((p) => p.id == personId).firstOrNull,
      savedName: docs[i].patientName,
      resolution: identity,
    );
    assigned.add((documentId, personId, identity?.decision));
    docs[i] = _withPerson(docs[i], personId);
  }
}

class _NoExtractor implements DocumentTextExtractor {
  @override
  Future<TextExtractionResult> extract(String path, DocumentFileKind kind, {void Function(String status)? onProgress}) =>
      throw StateError('nothing is read on the phone');
}

void main() {
  setUp(() => AppFeatures.fileOnlyRecords = true);
  tearDown(() => AppFeatures.fileOnlyRecords = false);

  Future<_Docs> pump(
    WidgetTester tester,
    List<MedicalDocument> docs, {
    PersonFilter? active,
    DocumentPicker picker = const DocumentPicker(),
  }) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final repo = _Docs(List.of(docs), [_asha, _meena]);
    final activePerson = ActivePerson.inMemory();
    if (active != null) await activePerson.select(active);
    await tester.pumpWidget(AppScope(
      documents: repo,
      search: LocalDocumentSearch(repo),
      people: FakePersonRepository([_asha, _meena]),
      picker: picker,
      activePerson: activePerson,
      processing: DocumentProcessingService(
        textExtractor: _NoExtractor(),
        documents: repo,
        fingerprinter: (_) async => 'synthetic-hash',
        readFile: (_) async => Uint8List(0),
      ),
      child: MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLanguages.supported,
        home: const TimelineScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    return repo;
  }

  Future<void> upload(WidgetTester tester, FakePicker picker, String path) async {
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Choose PDF'));
    await tester.pump();
    picker.next.complete(PickedDocument.ownedCopy(path, DocumentFileKind.pdf));
    await tester.pumpAndSettle();
  }

  group('upload', () {
    testWidgets('with a family member selected, the record is still saved Unassigned', (tester) async {
      final picker = FakePicker();
      final repo = await pump(tester, [_record(1, personId: 1)], active: PersonFilter.person(_asha.id), picker: picker);
      await upload(tester, picker, '/cache/synthetic.pdf');
      final saved = repo.imported.single;
      expect(saved.personId, isNull);
      expect(saved.identity?.decision, IdentityDecision.autoUnassigned);
      expect(repo.assigned, isEmpty);
      expect(find.textContaining('Saved to Unassigned'), findsOneWidget);
    });

    testWidgets("a file name with a member's name does not assign it", (tester) async {
      final picker = FakePicker();
      final repo = await pump(tester, [_record(1, personId: 1)], active: PersonFilter.person(_asha.id), picker: picker);
      await upload(tester, picker, '/cache/Asha_Kumar_LabTest.pdf');
      expect(repo.imported.single.personId, isNull);
      expect(repo.imported.single.patientName, isNull);
    });

    testWidgets('"Add anyway" on a copy saved for someone else keeps the new copy Unassigned', (tester) async {
      final picker = FakePicker();
      final repo = await pump(tester, [_record(1, personId: 1)], active: PersonFilter.person(_asha.id), picker: picker);
      repo.copies['synthetic-hash'] = _meena.id;
      await upload(tester, picker, '/cache/synthetic.pdf');
      expect(find.text('Add anyway'), findsOneWidget);
      await tester.tap(find.text('Add anyway'));
      await tester.pumpAndSettle();
      expect(repo.imported.single.personId, isNull);
      expect(repo.imported.single.sharedFileConfirmed, isTrue);
    });
  });

  group('confirming whose record it is', () {
    Finder confirm(int id) => find.byKey(ValueKey('confirmOwner-$id'));

    testWidgets('a matching printed name is only suggested; assigned only after the tap', (tester) async {
      final repo = await pump(tester, [_record(1, patientName: 'Mrs. Asha Kumar')], active: PersonFilter.unassigned);
      expect(repo.docs.single.personId, isNull);
      expect(confirm(1), findsOneWidget);
      // The printed name is not shown on the card, only on the confirmation step.
      expect(find.textContaining('Mrs. Asha Kumar'), findsNothing);
      await tester.tap(confirm(1));
      await tester.pumpAndSettle();
      expect(find.text('Confirm whose record this is'), findsWidgets);
      expect(find.text('The document says: Mrs. Asha Kumar'), findsOneWidget);
      expect(find.text('Name matches'), findsOneWidget);
      expect(find.text('Leave Unassigned'), findsOneWidget);
      expect(find.textContaining('Meena Raj'), findsOneWidget, reason: 'every member is offered');
      expect(repo.assigned, isEmpty, reason: 'nothing is assigned until a tap');
      await tester.tap(find.textContaining('Asha Kumar').last);
      await tester.pumpAndSettle();
      expect(repo.assigned, [(1, _asha.id, IdentityDecision.userChoseOtherPerson)]);
    });

    testWidgets('dismissing the confirmation changes nothing', (tester) async {
      final repo = await pump(tester, [_record(1, patientName: 'Asha Kumar')], active: PersonFilter.unassigned);
      await tester.tap(confirm(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repo.assigned, isEmpty);
      expect(repo.docs.single.personId, isNull);
    });

    testWidgets('Leave Unassigned keeps it Unassigned', (tester) async {
      final repo = await pump(tester, [_record(1, patientName: 'Asha Kumar')], active: PersonFilter.unassigned);
      await tester.tap(confirm(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave Unassigned'));
      await tester.pumpAndSettle();
      expect(repo.assigned, isEmpty);
      expect(repo.docs.single.personId, isNull);
      expect(find.text('Kept in Unassigned'), findsOneWidget);
    });

    testWidgets('a member the name does not match: warning, and assigned only after both confirmations',
        (tester) async {
      final repo = await pump(tester, [_record(1, patientName: 'Asha Kumar')], active: PersonFilter.unassigned);
      await tester.tap(confirm(1));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Meena Raj'));
      await tester.pumpAndSettle();
      expect(find.text('Move to Meena Raj anyway'), findsOneWidget);
      expect(repo.assigned, isEmpty);
      // Cancel at the first step: nothing.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repo.assigned, isEmpty);

      await tester.tap(confirm(1));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Meena Raj'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('identityConfirmDespite')));
      await tester.pumpAndSettle();
      expect(repo.assigned, isEmpty, reason: 'the second confirmation is still needed');
      await tester.tap(find.text("Yes, it is Meena Raj's record"));
      await tester.pumpAndSettle();
      expect(repo.assigned, [(1, _meena.id, IdentityDecision.userConfirmedDespiteMismatch)]);
    });

    testWidgets('no printed name: no confirmation prompt on the card', (tester) async {
      await pump(tester, [_record(1)], active: PersonFilter.unassigned);
      expect(confirm(1), findsNothing);
    });
  });

  group('mismatch flag', () {
    testWidgets('a record filed for a member whose name differs is flagged, not moved', (tester) async {
      final repo = await pump(tester, [_record(1, personId: _asha.id, patientName: 'Meena Raj')]);
      expect(find.text('Name on document doesn’t match Asha Kumar — check'), findsOneWidget);
      expect(repo.docs.single.personId, _asha.id);
      await tester.tap(find.byKey(const ValueKey('confirmOwner-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave Unassigned'));
      await tester.pumpAndSettle();
      expect(repo.assigned, [(1, null, IdentityDecision.userChoseOtherPerson)]);
    });

    testWidgets('a matching name is not flagged', (tester) async {
      await pump(tester, [_record(1, personId: _asha.id, patientName: 'ASHA KUMAR')]);
      expect(find.byKey(const ValueKey('ownerCheck-1')), findsNothing);
    });
  });

  test('the repository rule refuses a mismatched member without the explicit confirmation', () {
    for (final d in IdentityDecision.values) {
      if (d == IdentityDecision.userConfirmedDespiteMismatch) continue;
      expect(
        () => enforceIdentity(person: _meena, savedName: 'Asha Kumar', resolution: IdentityResolution(d, personId: _meena.id)),
        throwsA(isA<IdentityNotResolvedException>()),
        reason: d.name,
      );
    }
    expect(
      () => enforceIdentity(person: _meena, savedName: 'Asha Kumar', resolution: null),
      throwsA(isA<IdentityNotResolvedException>()),
    );
  });
}
