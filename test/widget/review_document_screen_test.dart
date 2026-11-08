import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/widgets/buttons.dart';
import 'package:medrecords/core/widgets/label_above.dart';
import 'package:medrecords/features/documents/data/document_picker.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_repository.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/field_review.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/presentation/review_document_screen.dart';
import 'package:medrecords/features/people/application/active_person.dart';
import 'package:medrecords/features/people/domain/patient_identity.dart';
import 'package:medrecords/features/people/domain/person.dart';
import 'package:medrecords/features/people/domain/person_repository.dart';
import 'package:medrecords/features/processing/application/cloud_consent_preference.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/domain/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/verification/field_verification.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/medical_info_extractor.dart';
import 'package:medrecords/features/processing/domain/medicine_name_matcher.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/settings/application/developer_settings.dart';
import 'package:medrecords/features/documents/presentation/read_text_screen.dart';

import 'package:medrecords/l10n/l10n.dart';

import '../fixtures/multi_document_scan.dart';
import '../helpers/field_finders.dart';
import '../helpers/memory_secret_store.dart';
import 'ui_flow_test.dart' show FakePersonRepository;

// Synthetic test data only. Never put real patient information in tests.

const _hash = 'synthetic-hash-0001';

/// Labelled date/doctor + one lab row; no hospital line anywhere.
const _labText = '''
SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD
Laboratory Report
Patient: Test Patient
Doctor: Dr. Test Name
Date: 15 Sep 2026
Haemoglobin 13.1 g/dL 12.0 - 15.0
''';

/// [_labText] for the patient [name].
String _labTextFor(String name) => _labText.replaceFirst('Patient: Test Patient', 'Patient: $name');

/// Same layout, but OCR could not read the last letter of the doctor.
const _ocrUnclearDoctorText = '''
SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD
Laboratory Report
Patient: Test Patient
Doctor: Dr. Aru?
Date: 15 Sep 2026
Haemoglobin 13.1 g/dL 12.0 - 15.0
''';

/// Appointment slip with a labelled time.
const _appointmentText = '''
SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD
Sampletown Clinic
Appointment Confirmation
Patient: Test Patient
Doctor: Dr. Test Name
Appointment date: 25/03/2030
Time: 10:30 AM
Token No: 17
''';

// ------------------------------------------------------------------ fakes

/// PickedDocument has only a private constructor, so tests obtain one the
/// way the app does: through DocumentPicker.pick with a fake file_picker
/// platform. (See report: a @visibleForTesting constructor would be simpler.)
final class _FakePlatformFile extends PlatformFile {
  _FakePlatformFile(this._path);

  final String _path;

  @override
  String get name => _path.split('/').last;

  @override
  Uri get uri => Uri.file(_path, windows: false);

  @override
  String? get path => _path;

  @override
  get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => 0;

  @override
  Future<int?> length() async => 0;

  @override
  Future<Uint8List> readAsBytes() async => Uint8List(0);

  @override
  Stream<Uint8List> readAsByteStream() => const Stream.empty();
}

class _FakeFilePickerPlatform extends FilePickerPlatform {
  String nextPath = '/synthetic/test_scan.jpg';

  @override
  Future<List<PlatformFile>> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => [_FakePlatformFile(nextPath)];

  @override
  Future<void> clearTemporaryFiles() async {}
}

/// Never touches the file system or plugins on dispose.
class _NoDiscardPicker extends DocumentPicker {
  const _NoDiscardPicker();

  @override
  Future<void> discard(PickedDocument? document) async {}
}

class _FakeExtractor implements DocumentTextExtractor {
  _FakeExtractor({this.text = '', this.method = ExtractionMethod.pdfText, this.error, this.pages});

  final String text;

  /// Page texts of a multi-page file (joined the way the app joins them).
  final List<String>? pages;
  final ExtractionMethod method;
  final Object? error;
  int calls = 0;

  @override
  Future<TextExtractionResult> extract(
    String path,
    DocumentFileKind kind, {
    void Function(String status)? onProgress,
  }) async {
    calls++;
    if (error != null) throw error!;
    if (pages case final pages?) {
      final joined = joinPages(pages);
      return TextExtractionResult(
        text: joined.text,
        method: method,
        pageCount: pages.length,
        pageStartLines: joined.pageStartLines,
      );
    }
    return TextExtractionResult(text: text, method: method, pageCount: 1);
  }
}

class _CapturingRepository implements DocumentRepository {
  _CapturingRepository({this.duplicate, List<MedicalDocument>? copies}) : copies = copies ?? [?duplicate];

  final MedicalDocument? duplicate;

  /// Saved documents with the same file ([findAllByContentHash]).
  final List<MedicalDocument> copies;

  /// What [findNearDuplicates] returns; its calls are kept.
  List<MedicalDocument> near = const [];
  final nearLookups = <({int? personId, DocumentType type, DateTime? date})>[];
  final imports = <NewDocumentMetadata>[];
  final updates = <NewDocumentMetadata>[];

  /// Every import is refused as a duplicate (saved meanwhile elsewhere).
  bool refuseAsDuplicate = false;

  /// Thrown by every import (a failing save).
  Object? importError;

  /// Imports wait for this (a slow save).
  Completer<void>? importGate;
  final hashLookups = <String>[];

  @override
  Stream<List<MedicalDocument>> watchAll() => Stream.value(const []);

  @override
  Stream<List<MedicalDocument>> watchSummaries({PersonFilter person = PersonFilter.all}) => Stream.value(const []);

  @override
  Stream<bool> watchHasAny() => Stream.value(false);

  @override
  Future<Set<int>> idsWithExtractedTextContaining(String term, {PersonFilter person = PersonFilter.all}) async =>
      const {};

  @override
  Future<MedicalDocument?> findById(int id) async => null;

  @override
  Future<MedicalDocument?> findOwned(int id, PersonFilter owner) async => null;

  @override
  Future<void> assignPerson(int documentId, int? personId, {IdentityResolution? identity}) => throw UnimplementedError();

  @override
  Future<MedicalDocument> updateDocument(MedicalDocument document, NewDocumentMetadata metadata) async {
    updates.add(metadata);
    return document;
  }

  @override
  Future<MedicalDocument?> findByContentHash(String contentHash) async {
    hashLookups.add(contentHash);
    return duplicate;
  }

  @override
  Future<List<MedicalDocument>> findAllByContentHash(String contentHash) async {
    hashLookups.add(contentHash);
    return List.of(copies);
  }

  @override
  Future<List<MedicalDocument>> findNearDuplicates({
    required int? personId,
    required DocumentType type,
    required DateTime? documentDate,
    required String? text,
  }) async {
    nearLookups.add((personId: personId, type: type, date: documentDate));
    return near;
  }

  @override
  Future<MedicalDocument> importDocument({required String sourcePath, required NewDocumentMetadata metadata}) async {
    if (importGate case final gate?) await gate.future;
    if (importError case final error?) throw error;
    if (refuseAsDuplicate) {
      throw const DuplicateDocumentException(existingId: 7, existingPersonId: null, samePerson: false);
    }
    imports.add(metadata);
    return MedicalDocument(
      id: imports.length,
      type: metadata.type,
      title: metadata.title,
      fileRef: 'ref-${imports.length}.jpg',
      fileKind: DocumentFileKind.image,
      createdAt: DateTime(2026, 10, 2),
    );
  }

  @override
  Future<Uint8List> readOriginal(MedicalDocument document) async => Uint8List(0);

  @override
  Future<void> delete(MedicalDocument document) async {}
}

/// Fake app cloud AI service; records what would have been sent.
class _FakeCloudReader implements CloudDocumentReader {
  _FakeCloudReader({this.fail = false});

  final bool fail;
  final texts = <String>[];
  final images = <(int, String)>[];

  static const reply = <String, Object?>{
    'document_type': {'status': 'FOUND', 'value': 'lab_report'},
    'doctor': {'status': 'FOUND', 'value': 'Dr. Test Name', 'evidence': 'Doctor: Dr. Test Name'},
    'hospital': {'status': 'FOUND', 'value': 'Cloud Test Clinic', 'evidence': 'Cloud Test Clinic'},
  };

  @override
  Future<CloudReadResult> readText(String text) async {
    texts.add(text);
    if (fail) throw const LlmException('Cloud AI is busy. Please try again in a few minutes');
    return const CloudReadResult(provider: 'gemini', model: 'gemini-test-flash', reply: reply);
  }

  @override
  Future<CloudReadResult> readImage(Uint8List bytes, String mimeType) async {
    images.add((bytes.length, mimeType));
    if (fail) throw const LlmException('Cloud AI is busy. Please try again in a few minutes');
    return CloudReadResult(provider: 'claude', model: 'claude-test-vision', reply: imageReply ?? reply);
  }

  /// Reply for image input (defaults to [reply]).
  Map<String, Object?>? imageReply;

  /// Provider reported for the consent text (null = unknown).
  String? provider;
  int providerCalls = 0;

  @override
  Future<CloudReadResult> readImages(List<CloudPage> pages) async {
    images.add((pages.length, 'pages'));
    if (fail) throw const LlmException('Cloud AI is busy. Please try again in a few minutes');
    return CloudReadResult(provider: 'gemini', model: 'gemini-test-pages', reply: imageReply ?? reply);
  }

  @override
  Future<String?> providerName() async {
    providerCalls++;
    return provider;
  }
}

/// Rule-first verification fake: a suggestion for the unclear doctor, the
/// missing hospital found; records what was asked.
class _FakeFieldVerifier implements FieldVerifier {
  final asked = <String>[];

  @override
  Future<FieldVerificationReply> verifyFields(FieldVerificationRequest request, {List<CloudPage> images = const []}) async {
    asked.addAll(request.fields.map((f) => f.fieldName));
    return FieldVerificationReply(provider: 'gemini', model: 'gemini-test-verify', results: [
      for (final f in request.fields)
        if (f.fieldName == 'doc.doctor')
          FieldVerificationResult(
              fieldName: f.fieldName,
              decision: VerificationDecision.correctionSuggested,
              existingValue: f.existingValue,
              suggestedValue: 'Dr. Arun')
        else if (f.fieldName == 'doc.hospital')
          FieldVerificationResult(
              fieldName: f.fieldName, decision: VerificationDecision.missingValueFound, suggestedValue: 'Synthetic Clinic'),
    ]);
  }
}

// ---------------------------------------------------------------- harness

class _Harness {
  _Harness(this.repo, this.extractor);
  final _CapturingRepository repo;
  final _FakeExtractor extractor;
  Object? popResult = #notPopped;
}

Future<_Harness> _pumpReview(
  WidgetTester tester, {
  required _FakeExtractor extractor,
  MedicalDocument? duplicate,
  CloudDocumentReader? cloudReader,
  FieldVerifier? fieldVerifier,
  PersonRepository? people,
  double textScale = 1,
  Size size = const Size(900, 4000),
  bool settle = true,
  CloudConsentPreference? cloudConsent,
  Locale? locale,
  PersonFilter? initialPerson,
  ActivePerson? activePerson,
  DeveloperSettings? developer,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  if (locale != null) {
    setCurrentLocale(locale);
    addTearDown(() => setCurrentLocale(AppLanguages.english));
  }
  addTearDown(tester.view.reset);

  final picked = await const _NoDiscardPicker().pick(DocumentSource.image);
  expect(picked, isNotNull);
  expect(picked!.kind, DocumentFileKind.image);

  final repo = _CapturingRepository(duplicate: duplicate);
  final harness = _Harness(repo, extractor);
  final processing = DocumentProcessingService(
    textExtractor: extractor,
    documents: repo,
    fingerprinter: (_) async => _hash,
    cloudReader: cloudReader,
    fieldVerifier: fieldVerifier,
    cloudConsent: cloudConsent,
    readFile: (_) async => Uint8List.fromList(const [9, 9, 9]),
  );

  await tester.pumpWidget(
    AppScope(
      documents: repo,
      search: LocalDocumentSearch(repo),
      processing: processing,
      picker: const _NoDiscardPicker(),
      people: people,
      activePerson: activePerson,
      developer: developer,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        supportedLocales: AppLanguages.supported,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  harness.popResult = await Navigator.of(context)
                      .push<bool>(MaterialPageRoute(builder: (_) => ReviewDocumentScreen(document: picked, initialPerson: initialPerson)));
                },
                child: const Text('Open review'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open review'));
  // Push transition, then the post-frame processing callback. While the
  // duplicate dialog is open the progress spinner keeps animating, so
  // pumpAndSettle would never settle: pump fixed durations instead.
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  if (duplicate == null && settle) await tester.pumpAndSettle();
  return harness;
}

/// The column/frame wrapping the field labelled [label] (with its status note).
Finder _frameOf(String label) => find
    .ancestor(of: find.ancestor(of: fieldLabelled(label, type: TextFormField), matching: find.byType(LabelAbove)).first, matching: find.byType(Column))
    .first;

/// The section card whose heading is [title].
Finder _section(String title) => find.ancestor(
      of: find.text(title),
      matching: find.byWidgetPredicate((w) => w.runtimeType.toString() == '_SectionCard'),
    );

/// Opens the banner's "Details" (how the document was read).
Future<void> _openDetails(WidgetTester tester) async {
  await tester.tap(find.text('Details'));
  await tester.pumpAndSettle();
}

/// "Yes, (name)" on the card that asks before a matching member is used.
Future<void> _confirmOwner(WidgetTester tester, String name) async {
  expect(find.byKey(const ValueKey('ownerConfirmCard')), findsOneWidget);
  await tester.tap(find.text('Yes, $name'));
  await tester.pumpAndSettle();
  expect(find.byKey(const ValueKey('ownerConfirmCard')), findsNothing);
}

Future<void> _tapSave(WidgetTester tester) async {
  await tester.tap(find.text('Save Record'));
  await tester.pumpAndSettle();
}

void main() {
  late FilePickerPlatform originalPlatform;

  setUpAll(() {
    originalPlatform = FilePickerPlatform.instance;
    FilePickerPlatform.instance = _FakeFilePickerPlatform();
  });

  tearDownAll(() => FilePickerPlatform.instance = originalPlatform);

  group('reference information (section classifier)', () {
    const ckdText = '''
SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD
Laboratory Report
Patient: Test Patient
Date: 15 Sep 2026
Test Name Result Unit Bio. Ref. Interval
Haemoglobin 13.1 g/dL 12.0 - 15.0
eGFR 88.10 mL/min/1.73m2 >60
G1 Normal or high >=90
G2 Mildly decreased 60-89
G3a Mildly to moderately decreased 45-59
G3b Moderately to severely decreased 30-44
G4 Severely decreased 15-29
G5 Kidney failure <15
''';

    testWidgets('a sure table is shown as reference information and saved apart from results', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: ckdText));
      expect(find.text('Reference information on this report'), findsWidgets);
      // Nothing to check for it: it is kept as reference by default.
      expect(find.text('Keep as reference'), findsNothing);
      // A table with no measured result: nothing to move.
      final mine = find.widgetWithText(TextButton, 'These are my results');
      await tester.ensureVisible(mine);
      expect(tester.widget<TextButton>(mine).onPressed, isNull);
      await _tapSave(tester);
      final saved = h.repo.imports.single;
      expect(saved.labResults.map((r) => r.testName), isNot(contains(startsWith('G'))));
      expect(saved.labResults.map((r) => r.testName), containsAll(['Haemoglobin', 'eGFR']));
      expect(saved.referenceSections.single.body, contains('G5 Kidney failure <15'));
    });

    // The layout of a real kidney report's text layer (synthetic values).
    const gfrText = '''
SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD
Laboratory Report
Patient: Test Patient
Date: 15 Sep 2026
Test Name Result Unit Bio. Ref. Interval Method
CREATININE 0.68 mg/dL 0.5-1 Jaffe
eGFR - ESTIMATED GLOMERULAR
FILTRATION RATE
91.20 mL/min/1.73m² >60 CKD-EPI Formula
Comment:
This table shows prognosis of chronic kidney disease (CKD) by eGFR:
GFR Category Description GFR Range (mL/min/1.73 m²)
G1 & G2 Normal ≥ 60
G3a Mildly to moderately decreased 45–59
G3b Moderately to severely decreased 30-44
G4 Severely decreased 15-29
G5 Kidney failure < 15
''';

    testWidgets('the GFR table is shown as a table at 360dp 1.6x and saved apart from results', (tester) async {
      final h = await _pumpReview(tester,
          extractor: _FakeExtractor(text: gfrText), size: const Size(360, 9000), textScale: 1.6);
      final table = find.byKey(const ValueKey('reference-table'));
      expect(table, findsOneWidget);
      expect(find.descendant(of: table, matching: find.text('Range (mL/min/1.73 m²)')), findsOneWidget);
      expect(find.descendant(of: table, matching: find.text('Mildly to moderately decreased')), findsOneWidget);
      expect(find.descendant(of: table, matching: find.text('45–59')), findsOneWidget);
      expect(find.text('Keep as reference'), findsNothing, reason: 'read completely: nothing to check');
      expect(tester.takeException(), isNull);
      await _tapSave(tester);
      final saved = h.repo.imports.single;
      expect(saved.labResults.map((r) => r.testName), isNot(contains(startsWith('G'))));
      final egfr = saved.labResults.singleWhere((r) => r.testName.startsWith('eGFR'));
      expect((egfr.value, egfr.unit), ('91.20', 'mL/min/1.73m²'));
      expect(saved.referenceSections.single.body, contains('G3a Mildly to moderately decreased 45–59'));
    });

    testWidgets('an unclear GFR table (OCR "2" for "≥") must be kept as reference before saving', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: gfrText.replaceFirst('≥ 60', '2 60')));
      await tester.tap(find.text('Save Record'));
      await tester.pump();
      expect(h.repo.imports, isEmpty, reason: 'the unclear table must be checked first');
      await tester.pumpAndSettle();
      expect(find.text('Some lines of this table could not be read clearly. Check it against the original.'), findsWidgets);
      final keep = find.text('Keep as reference');
      await tester.ensureVisible(keep);
      await tester.tap(keep);
      await tester.pumpAndSettle();
      await _tapSave(tester);
      expect(h.repo.imports.single.referenceSections.single.body, contains('G1 & G2 Normal 2 60'));
    });

    testWidgets('a probable table counts as pending until kept as reference', (tester) async {
      const text = '''
SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD
Laboratory Report
Patient: Test Patient
Date: 15 Sep 2026
Haemoglobin 13.1 g/dL 12.0 - 15.0


G1 >=90
G2 60-89
''';
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: text));
      await tester.tap(find.text('Save Record'));
      await tester.pump();
      expect(h.repo.imports, isEmpty, reason: 'the probable table must be checked first');
      await tester.pumpAndSettle();
      final keep = find.text('Keep as reference');
      expect(keep, findsOneWidget);
      await tester.ensureVisible(keep);
      await tester.tap(keep);
      await tester.pumpAndSettle();
      // Any row flagged as maybe from the table: move it to reference.
      while (find.text('Move to reference information').evaluate().isNotEmpty) {
        await tester.ensureVisible(find.text('Move to reference information').first);
        await tester.tap(find.text('Move to reference information').first);
        await tester.pumpAndSettle();
      }
      await _tapSave(tester);
      final saved = h.repo.imports.single;
      expect(saved.referenceSections, hasLength(1));
      expect(saved.labResults.map((r) => r.testName), ['Haemoglobin']);
    });

    testWidgets('"These are my results" moves only measured rows, to be checked', (tester) async {
      final repo = _CapturingRepository();
      final existing = MedicalDocument(
        id: 7,
        type: DocumentType.labReport,
        title: 'Synthetic panel',
        documentDate: DateTime(2026, 9, 15),
        fileRef: '7.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: DateTime(2026, 9, 15),
        labResults: const [LabResult(testName: 'CREATININE', value: '0.72', unit: 'mg/dL')],
        referenceSections: const [
          ReferenceSection(body: 'Haemoglobin 13.2 g/dL 13-17\nG1 Normal or high >=90\nG2 Mildly decreased 60-89', page: 2),
        ],
      );
      tester.view.physicalSize = const Size(900, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(AppScope(
        documents: repo,
        search: LocalDocumentSearch(repo),
        child: MaterialApp(
          theme: AppTheme.light(),
          supportedLocales: AppLanguages.supported,
          localizationsDelegates: appLocalizationsDelegates,
          home: ReviewDocumentScreen.edit(existing: existing),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Reference information on this report'), findsWidgets);
      final mine = find.widgetWithText(TextButton, 'These are my results');
      await tester.ensureVisible(mine);
      await tester.tap(mine);
      await tester.pumpAndSettle();
      expect(find.text('These are my results'), findsNothing, reason: 'the section is gone');
      // The moved row needs checking before saving.
      await tester.tap(find.text('Save changes'));
      await tester.pump();
      expect(repo.updates, isEmpty);
      await tester.pumpAndSettle();
      final confirm = find.text('Confirm');
      await tester.ensureVisible(confirm.first);
      await tester.tap(confirm.first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      final saved = repo.updates.single;
      expect(saved.labResults.map((r) => r.testName), ['CREATININE', 'Haemoglobin']);
      final moved = saved.labResults.last;
      expect((moved.value, moved.unit, moved.referenceRange, moved.page), ('13.2', 'g/dL', '13-17', 2));
      expect(saved.referenceSections, isEmpty);
    });
  });

  testWidgets('appointment slip: next visit date and time are read and saved', (tester) async {
    final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _appointmentText));
    expect(find.text('Visit time'), findsOneWidget);
    expect(find.text('10:30 AM'), findsOneWidget);
    await _tapSave(tester);
    final saved = h.repo.imports.single;
    expect(saved.followUpDate, DateTime(2030, 3, 25));
    expect(saved.followUpTime, '10:30');
  });

  testWidgets('a visit time without AM/PM is highlighted until confirmed', (tester) async {
    final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _appointmentText.replaceAll('10:30 AM', '4:30')));
    expect(find.text('4:30 AM'), findsOneWidget);
    await tester.tap(find.text('Save Record'));
    await tester.pump();
    expect(h.repo.imports, isEmpty, reason: 'the uncertain time must be confirmed first');
  });

  testWidgets('save file only: no unconfirmed details are stored', (tester) async {
    final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
    await tester.ensureVisible(find.text('Save file only, add details later'));
    await tester.tap(find.text('Save file only, add details later'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save file only'));
    await tester.pumpAndSettle();

    final m = h.repo.imports.single;
    expect(m.doctor, isNull);
    expect(m.patientName, isNull);
    expect(m.documentDate, isNull);
    expect(m.labResults, isEmpty);
    expect(m.extractedText, isNotNull, reason: 'kept for search');
  });

  testWidgets('source button shows the document line a value came from', (tester) async {
    await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
    await tester.tap(find.byTooltip('Show where "Patient name" is in the document'));
    await tester.pumpAndSettle();
    expect(find.text('Where "Patient name" comes from'), findsOneWidget);
    expect(find.text('Line 3 of the document text'), findsOneWidget);
    expect(find.textContaining('Patient: Test Patient', findRichText: true), findsOneWidget);
  });

  testWidgets('doctor role comes from the document label; no speculative warning', (tester) async {
    final h = await _pumpReview(
      tester,
      extractor: _FakeExtractor(text: _labText.replaceFirst('Doctor: Dr. Test Name', 'Ref Doctor : Dr.TEST')),
    );
    expect(
      find.descendant(of: _frameOf('Doctor / Referring doctor'), matching: find.text('Found in document')),
      findsOneWidget,
    );
    expect(find.text('Source label: Ref Doctor'), findsOneWidget);
    expect(find.textContaining('may be the person who signed'), findsNothing);

    await _tapSave(tester);
    final m = h.repo.imports.single;
    expect(m.doctor, 'Dr.TEST');
    expect(m.doctorRole, 'Referring doctor');
    expect(m.doctorSourceLabel, 'Ref Doctor');
  });

  testWidgets('a status chip sits with its own field, well clear of the next label', (tester) async {
    await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
    final frame = _frameOf('Hospital / Clinic');
    final box = tester.getRect(find.descendant(of: frame, matching: find.byType(InputDecorator)).first);
    final chip = tester.getRect(find.descendant(of: frame, matching: find.text('Not found in document')));
    final next = tester.getRect(find.text('Hospital / Lab location'));
    final toOwnBox = chip.top - box.bottom;
    final toNextLabel = next.top - chip.bottom;
    expect(toOwnBox, greaterThanOrEqualTo(0));
    expect(toNextLabel, greaterThanOrEqualTo(toOwnBox * 2), reason: 'chip groups with its own box, not the next field');
  });

  testWidgets('found and missing values: missing hospital is saved as NULL', (tester) async {
    final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));

    expect(find.text('Review Medical Record'), findsOneWidget);
    expect(find.text('Please verify the extracted information before saving.'), findsOneWidget);
    await _openDetails(tester);
    expect(find.textContaining('Read from the PDF text.'), findsOneWidget);
    expect(find.textContaining('Details suggested by built-in rules.'), findsOneWidget);
    expect(find.textContaining('to check'), findsNothing);
    expect(find.text('Next'), findsNothing);

    expect(find.descendant(of: _frameOf('Doctor'), matching: find.text('Found in document')), findsOneWidget);
    expect(
      find.descendant(of: _frameOf('Hospital / Clinic'), matching: find.text('Not found in document')),
      findsOneWidget,
    );
    expect(find.descendant(of: _frameOf('Doctor'), matching: find.text('Dr. Test Name')), findsOneWidget);
    // Lab row shown because the type was recognised as a lab report.
    expect(find.text('Test results'), findsOneWidget);
    expect(find.text('Haemoglobin'), findsOneWidget);

    await _tapSave(tester);

    expect(h.repo.imports, hasLength(1));
    final m = h.repo.imports.single;
    expect(m.type, DocumentType.labReport);
    expect(m.doctor, 'Dr. Test Name');
    expect(m.hospital, isNull, reason: 'missing value must be NULL, not placeholder text');
    expect(m.documentDate, DateTime(2026, 9, 15));
    expect(m.patientName, 'Test Patient');
    expect(m.extractionSource, ExtractionSource.pdfText);
    expect(m.contentHash, _hash);
    expect(m.extractedText, _labText);
    expect(m.labResults.map((t) => (t.testName, t.value, t.unit, t.referenceRange)), [
      ('Haemoglobin', '13.1', 'g/dL', '12.0 - 15.0'),
    ]);
    // No "Not specified" placeholder leaks into any saved text field.
    for (final v in [m.doctor, m.hospital, m.patientName, m.department, m.diagnosis, m.notes]) {
      expect(v, isNot('Not specified'));
    }
    expect(h.popResult, isTrue);
  });

  testWidgets('uncertain OCR value blocks Save until confirmed, then saved exactly as read', (tester) async {
    final h = await _pumpReview(
      tester,
      extractor: _FakeExtractor(text: _ocrUnclearDoctorText, method: ExtractionMethod.ocr),
    );

    final doctorFrame = _frameOf('Doctor');
    expect(find.descendant(of: doctorFrame, matching: find.text('Check this')), findsOneWidget);
    expect(find.descendant(of: doctorFrame, matching: find.text('Found in document')), findsNothing);
    expect(find.text('1 item to check'), findsOneWidget);
    await _openDetails(tester);
    expect(find.textContaining('Read with on-device text recognition (OCR).'), findsOneWidget);

    await _tapSave(tester);
    expect(find.text('Please confirm or correct the highlighted item before saving.'), findsOneWidget);
    expect(h.repo.imports, isEmpty);

    await tester.tap(find.descendant(of: doctorFrame, matching: find.widgetWithText(TextButton, 'Confirm')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: _frameOf('Doctor'), matching: find.text('Confirmed by you')), findsOneWidget);
    expect(find.descendant(of: _frameOf('Doctor'), matching: find.text('Check this')), findsNothing);
    expect(find.textContaining('to check'), findsNothing);

    await _tapSave(tester);
    expect(h.repo.imports, hasLength(1));
    expect(h.repo.imports.single.doctor, 'Dr. Aru?', reason: 'never auto-corrected');
    expect(h.repo.imports.single.extractionSource, ExtractionSource.ocr);
    expect(h.popResult, isTrue);
  });

  testWidgets('extraction failure falls back to manual entry', (tester) async {
    final h = await _pumpReview(tester, extractor: _FakeExtractor(error: Exception('synthetic OCR failure')));

    expect(find.textContaining('Could not automatically extract information.'), findsOneWidget);
    // Nothing was extracted, so no field claims a status.
    expect(find.text('Found in document'), findsNothing);

    // With nothing extracted the type is "Other / Needs review" and must be
    // confirmed (or changed) by the user like any other uncertain value.
    expect(find.text('1 item to check'), findsOneWidget);

    await tester.enterText(fieldLabelled('Title', type: TextFormField), 'Test Clinic Visit');
    await tester.pumpAndSettle();
    await _tapSave(tester);
    expect(find.text('Please confirm or correct the highlighted item before saving.'), findsOneWidget);
    expect(h.repo.imports, isEmpty);

    await tester.tap(find.widgetWithText(TextButton, 'Keep as Other'));
    await tester.pumpAndSettle();
    await _tapSave(tester);

    expect(h.repo.imports, hasLength(1));
    final m = h.repo.imports.single;
    expect(m.title, 'Test Clinic Visit');
    expect(m.extractionSource, ExtractionSource.manual);
    expect(m.extractedText, isNull);
    expect(m.doctor, isNull);
    expect(m.hospital, isNull);
    expect(m.documentDate, isNull);
    expect(m.contentHash, _hash);
    expect(h.popResult, isTrue);
  });

  testWidgets('extraction failure does not claim values are "Not found in document"', (tester) async {
    await _pumpReview(tester, extractor: _FakeExtractor(error: Exception('synthetic OCR failure')));
    // Nothing was read, so the app cannot know the doctor/hospital/date are
    // absent from the document. Currently every field says they are.
    expect(find.text('Not found in document'), findsNothing);
  });

  group('layout', () {
    testWidgets('fields are grouped into section cards', (tester) async {
      await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labText),
        people: FakePersonRepository(),
      );

      void expectIn(String section, List<String> labels) {
        expect(_section(section), findsOneWidget, reason: section);
        for (final label in labels) {
          expect(find.descendant(of: _section(section), matching: find.text(label)), findsWidgets,
              reason: '$label in $section');
        }
      }

      expectIn('Document', ['Type', 'Title', 'Date / Collection date', 'Report date']);
      // New records show the family member at the top, set from the
      // printed name (no family here: Unassigned, patient not confirmed).
      expect(find.byKey(const ValueKey('reviewForPerson')), findsOneWidget);
      expect(find.byKey(const ValueKey('autoOwnerNote')), findsOneWidget);
      expectIn('Patient', ['Patient name', 'Age', 'Gender']);
      // Hospital identifiers are never read or kept (v19).
      expect(find.text('UHID / MR number'), findsNothing);
      expect(find.text('Visit ID'), findsNothing);
      expectIn('Doctor & hospital', ['Doctor', 'Hospital / Clinic', 'Hospital / Lab location', 'Department']);
      expectIn('Test results', ['Haemoglobin']);
      expectIn('Notes & next visit',
          ['Diagnosis (only if written in the document)', 'Next doctor visit (follow-up date)', 'Follow-up instructions', 'Notes']);
      // The doctor's role line sits with the doctor.
      expect(
        find.descendant(of: _section('Doctor & hospital'), matching: find.textContaining(RegExp('Source label|Role not specified'))),
        findsOneWidget,
      );
      expect(find.text('View original'), findsOneWidget);
    });

    testWidgets('no family member picker when the app has no people', (tester) async {
      await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      expect(find.text('Family member'), findsNothing);
    });

    testWidgets('large text (1.6x) on a narrow phone does not overflow', (tester) async {
      await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _ocrUnclearDoctorText, method: ExtractionMethod.ocr),
        people: FakePersonRepository(),
        textScale: 1.6,
        size: const Size(360, 5000),
      );
      expect(tester.takeException(), isNull);
      await _openDetails(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('1 item to check'), findsOneWidget);
    });
  });

  group('kind of date (v18)', () {
    final collected = _labText.replaceFirst('Date: 15 Sep 2026', 'Collected on: 15 Sep 2026');

    Future<void> pickDay(WidgetTester tester, String day) async {
      await tester.tap(find.text('15 September 2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(day));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    testWidgets('the printed label is shown and saved with the date', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: collected));
      expect(find.text('Collection date (as printed)'), findsOneWidget);
      expect(find.text('Kind of date'), findsOneWidget);
      await _tapSave(tester);
      final m = h.repo.imports.single;
      expect(m.documentDate, DateTime(2026, 9, 15));
      expect(m.documentDateKind, DocumentDateKind.collection);
    });

    testWidgets('a plain "Date:" is the date on the document', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      expect(find.text('Date on document (as printed)'), findsOneWidget);
      await _tapSave(tester);
      expect(h.repo.imports.single.documentDateKind, DocumentDateKind.issue);
    });

    testWidgets('keeping the same day keeps the kind', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: collected));
      await pickDay(tester, '15');
      expect(find.text('Collection date (as printed)'), findsOneWidget);
      await _tapSave(tester);
      expect(h.repo.imports.single.documentDateKind, DocumentDateKind.collection);
    });

    testWidgets('changing the date by hand clears the kind', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: collected));
      await pickDay(tester, '20');
      expect(find.text('Collection date (as printed)'), findsNothing);
      await _tapSave(tester);
      final m = h.repo.imports.single;
      expect(m.documentDate, DateTime(2026, 9, 20));
      expect(m.documentDateKind, isNull);
    });

    testWidgets('after changing the date the user may choose a kind', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: collected));
      await pickDay(tester, '20');
      await tester.ensureVisible(find.byType(DropdownButtonFormField<DocumentDateKind?>));
      await tester.tap(find.byType(DropdownButtonFormField<DocumentDateKind?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report date').last);
      await tester.pumpAndSettle();
      expect(find.text('Report date (as printed)'), findsNothing, reason: 'chosen, not printed');
      await _tapSave(tester);
      expect(h.repo.imports.single.documentDateKind, DocumentDateKind.report);
    });

    testWidgets('clearing the date clears the kind and hides the choice', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: collected));
      await tester.tap(find.byTooltip('Clear Date / Collection date'));
      await tester.pumpAndSettle();
      expect(find.text('Kind of date'), findsNothing);
      await _tapSave(tester);
      final m = h.repo.imports.single;
      expect(m.documentDate, isNull);
      expect(m.documentDateKind, isNull);
    });

    for (final tamil in [false, true]) {
      testWidgets('${tamil ? 'Tamil' : 'English'} at 360dp, 1.6x text: date kind fits', (tester) async {
        await _pumpReview(
          tester,
          extractor: _FakeExtractor(text: collected),
          textScale: 1.6,
          size: const Size(360, 5000),
          locale: tamil ? AppLanguages.tamil : AppLanguages.english,
        );
        expect(tester.takeException(), isNull);
        final l = currentL10n;
        expect(find.text(l.rvDateKindAsPrinted(l.recKindCollection)), findsOneWidget);
        final dropdown = find.byType(DropdownButtonFormField<DocumentDateKind?>);
        expect(tester.getSize(dropdown).height, greaterThanOrEqualTo(48));
        await tester.ensureVisible(dropdown);
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(l.recKindConsultation).last, findsOneWidget);
      });
    }
  });

  group('family member', () {
    final people = [
      Person(id: 1, name: 'Test Parent', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
      Person(id: 2, name: 'Test Self', relation: 'Me', createdAt: DateTime(2026, 1, 2)),
    ];

    // Changed: the matching member used to be assigned silently; now the
    // card asks first and "Yes" assigns.
    testWidgets('import with everyone shown: asked first, then "Change" opens the picker', (tester) async {
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labTextFor('Test Parent')),
        people: FakePersonRepository(List.of(people)),
      );
      expect(find.text('Who is this for?'), findsNothing, reason: 'the card asks instead');
      expect(find.text('Family member'), findsNothing, reason: 'shown at the top, not in Patient');
      expect(find.text('This report is for Test Parent. Save it under Test Parent (Mother)?'), findsOneWidget);
      expect(find.text('For: Test Parent'), findsNothing, reason: 'not assigned until answered');
      await _confirmOwner(tester, 'Test Parent');
      expect(find.text('For: Test Parent'), findsOneWidget);
      expect(find.text('Assigned to Test Parent — name on document: Test Parent'), findsOneWidget);

      // "Change" opens the picker; choosing the same member keeps it.
      await tester.tap(find.descendant(of: find.byKey(const ValueKey('autoOwnerNote')), matching: find.text('Change')));
      await tester.pumpAndSettle();
      expect(find.text('Whose record is this?'), findsOneWidget);
      await tester.tap(find.text('Test Parent (Mother)'));
      await tester.pumpAndSettle();
      expect(find.text('For: Test Parent'), findsOneWidget);

      await _tapSave(tester);
      expect(h.repo.imports.single.personId, 1);
    });

    testWidgets('import with a person active: preselected as "For: …"', (tester) async {
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labTextFor('Test Self')),
        people: FakePersonRepository(List.of(people)),
        initialPerson: const PersonFilter.person(2),
      );
      // The printed name matches: asked first (the active person is no evidence).
      await _confirmOwner(tester, 'Test Self');
      expect(find.text('For: Test Self'), findsOneWidget);
      expect(find.text('Who is this for?'), findsNothing);
      await _tapSave(tester);
      expect(h.repo.imports.single.personId, 2);
    });

    testWidgets('import: a new person can be added from the "not confirmed" note', (tester) async {
      final repo = FakePersonRepository(List.of(people));
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labTextFor('Test Child')), people: repo);
      expect(find.text('For: Unassigned'), findsOneWidget);
      expect(find.byKey(const ValueKey('ownerConfirmCard')), findsNothing, reason: 'no member matches');

      await tester.tap(find.text('Add family member'));
      await tester.pumpAndSettle();
      // Never prefilled: neither the name from the document nor a relation.
      expect(tester.widget<TextField>(fieldLabelled('Name')).controller!.text, isEmpty);
      expect(tester.widget<TextField>(fieldLabelled('Relation (optional)')).controller!.text, isEmpty);
      await tester.enterText(fieldLabelled('Name'), 'Test Child');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      // Then the user chooses them (the new member is listed first).
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Test Child')));
      await tester.pumpAndSettle();
      expect(find.text('For: Test Child'), findsOneWidget);

      final child = repo.people.singleWhere((p) => p.name == 'Test Child');
      await _tapSave(tester);
      expect(h.repo.imports.single.personId, child.id);
    });

    testWidgets('import: a name that matches nobody is saved Unassigned, not confirmed', (tester) async {
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labText),
        people: FakePersonRepository(List.of(people)),
        initialPerson: PersonFilter.unassigned,
      );
      expect(find.text('Who is this for?'), findsNothing);
      expect(find.text('For: Unassigned'), findsOneWidget);
      expect(find.text('Saved as Unassigned — patient not confirmed (name on document: Test Patient)'), findsOneWidget);
      await _tapSave(tester);
      expect(h.repo.imports.single.personId, isNull);
      expect(h.repo.imports.single.identity?.decision, IdentityDecision.autoUnassigned);
    });

    Future<_CapturingRepository> pumpEdit(WidgetTester tester, MedicalDocument existing) async {
      tester.view.physicalSize = const Size(900, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _CapturingRepository();
      await tester.pumpWidget(AppScope(
        documents: repo,
        search: LocalDocumentSearch(repo),
        picker: const _NoDiscardPicker(),
        people: FakePersonRepository(List.of(people)),
        child: MaterialApp(theme: AppTheme.light(), home: ReviewDocumentScreen.edit(existing: existing)),
      ));
      await tester.pumpAndSettle();
      return repo;
    }

    final saved = MedicalDocument(
      id: 9,
      type: DocumentType.labReport,
      title: 'Synthetic panel',
      documentDate: DateTime(2026, 9, 1),
      fileRef: 'saved.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 9, 1),
      personId: 1,
    );

    testWidgets('edit: pre-selects the saved person and keeps it', (tester) async {
      final repo = await pumpEdit(tester, saved);
      expect(find.descendant(of: _section('Patient'), matching: find.text('Test Parent (Mother)')), findsOneWidget);
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(repo.updates.single.personId, 1);
    });

    testWidgets('edit: the person can be changed to unassigned', (tester) async {
      final repo = await pumpEdit(tester, saved);
      await tester.tap(fieldLabelled('Family member', type: InputDecorator));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(ListTile), matching: find.text('Unassigned')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(repo.updates.single.personId, isNull);
    });
  });

  group('when Save can be pressed', () {
    PrimaryButton saveButton(WidgetTester tester) =>
        tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, 'Save Record'));
    const reasonBar = ValueKey('saveBlockedReason');

    testWidgets('all required values valid: saves', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      expect(find.byKey(reasonBar), findsNothing);
      expect(saveButton(tester).onPressed, isNotNull);
      await _tapSave(tester);
      expect(h.repo.imports.single.doctor, 'Dr. Test Name');
      expect(h.popResult, isTrue);
    });

    testWidgets('optional values "Not found in document" never hold Save back', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      expect(find.text('Not found in document'), findsWidgets);
      await _tapSave(tester);
      final saved = h.repo.imports.single;
      expect(saved.diagnosis, isNull);
      expect(saved.notes, isNull);
      expect(saved.followUpDate, isNull);
      expect(saved.followUpInstructions, isNull);
    });

    testWidgets('no family members + a printed name: Unassigned (not confirmed), Save enabled', (tester) async {
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labTextFor('Sample Printed Name')),
        people: FakePersonRepository([]),
      );
      expect(find.text('Who is this for?'), findsNothing);
      expect(find.text('For: Unassigned'), findsOneWidget);
      expect(find.text('Saved as Unassigned — patient not confirmed (name on document: Sample Printed Name)'),
          findsOneWidget);
      expect(find.text('Choose person'), findsOneWidget);
      expect(find.text('Add family member'), findsOneWidget);
      expect(saveButton(tester).onPressed, isNotNull);
      expect(find.byKey(reasonBar), findsNothing);

      await _tapSave(tester);
      final saved = h.repo.imports.single;
      expect(saved.personId, isNull);
      expect(saved.identity?.decision, IdentityDecision.autoUnassigned);
      expect(saved.patientName, 'Sample Printed Name');
    });

    testWidgets('no family members: a member can be added and chosen', (tester) async {
      final people = FakePersonRepository([]);
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labTextFor('Sample Printed Name')),
        people: people,
      );
      await tester.tap(find.text('Add family member'));
      await tester.pumpAndSettle();
      await tester.enterText(fieldLabelled('Name'), 'Sample Printed Name');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Sample Printed Name')));
      await tester.pumpAndSettle();
      expect(find.text('For: Sample Printed Name'), findsOneWidget);
      await _tapSave(tester);
      expect(h.repo.imports.single.personId, people.people.single.id);
    });

    testWidgets('an active person that no longer exists is not kept: Unassigned', (tester) async {
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labTextFor('Sample Printed Name')),
        people: FakePersonRepository([]),
        initialPerson: const PersonFilter.person(41),
      );
      expect(find.text('For: Unassigned'), findsOneWidget);
      await _tapSave(tester);
      expect(h.repo.imports.single.personId, isNull);
    });

    testWidgets('unresolved identity: "Show me" goes back to the choice', (tester) async {
      await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labText),
        people: FakePersonRepository([Person(id: 1, name: 'Test Parent', createdAt: DateTime(2026, 1, 1))]),
        size: const Size(900, 900),
      );
      // The user picks a member the document does not name.
      await tester.tap(find.byKey(const ValueKey('reviewForPerson')));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Test Parent')));
      await tester.pumpAndSettle();
      final scroll = tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView).first).controller!;
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(0));
      await tester.tap(find.descendant(of: find.byKey(reasonBar), matching: find.text('Show me')));
      await tester.pumpAndSettle();
      expect(scroll.offset, 0);
      expect(find.byKey(const ValueKey('identityMismatch')), findsOneWidget);
    });

    testWidgets('uncertain items: the reason says how many to confirm; nothing saved', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _ocrUnclearDoctorText));
      expect(find.text('1 item to check'), findsOneWidget);
      await tester.tap(find.text('Save Record'));
      await tester.pump();
      expect(find.text('Please confirm or correct the highlighted item before saving.'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(h.repo.imports, isEmpty);
    });

    testWidgets('the repository fails: an error is shown and Save works again', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      h.repo.importError = Exception('synthetic database failure');
      await _tapSave(tester);
      expect(find.text('Unable to import this file.'), findsOneWidget);
      expect(find.text('The record was not saved. Please try again.'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancel')));
      await tester.pumpAndSettle();
      expect(saveButton(tester).onPressed, isNotNull);
      expect(saveButton(tester).loading, isFalse);

      h.repo.importError = const FileSystemException('synthetic disk full');
      await _tapSave(tester);
      expect(find.textContaining('Check free space'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancel')));
      await tester.pumpAndSettle();

      h.repo.importError = null;
      await _tapSave(tester);
      expect(h.repo.imports, hasLength(1));
      expect(h.popResult, isTrue);
    });

    testWidgets('the repository refuses on identity: the reason is shown, Save usable again', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      h.repo.importError = const IdentityNotResolvedException(IdentityStatus.unverified);
      await tester.tap(find.text('Save Record'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Check whose record this is before saving.'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(saveButton(tester).onPressed, isNotNull);
      expect(h.popResult, #notPopped);
    });

    testWidgets('a double tap saves once', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      final gate = Completer<void>();
      h.repo.importGate = gate;
      await tester.tap(find.text('Save Record'));
      await tester.tap(find.text('Save Record'), warnIfMissed: false);
      await tester.pump();
      await tester.tap(find.byType(PrimaryButton), warnIfMissed: false);
      await tester.pump();
      gate.complete();
      await tester.pumpAndSettle();
      expect(h.repo.imports, hasLength(1));
    });

    testWidgets('reopening a saved record shows its values', (tester) async {
      tester.view.physicalSize = const Size(900, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _CapturingRepository();
      final saved = MedicalDocument(
        id: 12,
        type: DocumentType.doctorVisit,
        title: 'Synthetic visit',
        documentDate: DateTime(2026, 9, 1),
        doctor: 'Dr. Sample Doctor',
        diagnosis: 'Synthetic diagnosis text',
        notes: 'Synthetic note text',
        followUpInstructions: 'Synthetic follow-up text',
        fileRef: 'saved.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: DateTime(2026, 9, 1),
      );
      await tester.pumpWidget(AppScope(
        documents: repo,
        search: LocalDocumentSearch(repo),
        picker: const _NoDiscardPicker(),
        child: MaterialApp(theme: AppTheme.light(), home: ReviewDocumentScreen.edit(existing: saved)),
      ));
      await tester.pumpAndSettle();
      for (final v in ['Dr. Sample Doctor', 'Synthetic diagnosis text', 'Synthetic note text', 'Synthetic follow-up text']) {
        expect(find.text(v), findsOneWidget, reason: v);
      }
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      final m = repo.updates.single;
      expect(m.diagnosis, 'Synthetic diagnosis text');
      expect(m.notes, 'Synthetic note text');
      expect(m.followUpInstructions, 'Synthetic follow-up text');
    });

    testWidgets('Tamil and English at 360dp, 1.6x text: the reason line fits', (tester) async {
      for (final locale in [AppLanguages.english, const Locale('ta')]) {
        await _pumpReview(
          tester,
          extractor: _FakeExtractor(text: _ocrUnclearDoctorText),
          people: FakePersonRepository([Person(id: 1, name: 'Test Parent', createdAt: DateTime(2026, 1, 1))]),
          size: const Size(360, 6000),
          textScale: 1.6,
          locale: locale,
        );
        expect(find.byKey(const ValueKey('autoOwnerNote')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$locale note');
        await tester.tap(find.byKey(const ValueKey('reviewForPerson')));
        await tester.pumpAndSettle();
        await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Test Parent')));
        await tester.pumpAndSettle();
        expect(find.byKey(reasonBar), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$locale');
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('patient identity', () {
    // Synthetic family: the document names "MRS TESTA"; the active person
    // is "Sample Mother".
    List<Person> family() => [
          Person(id: 1, name: 'Sample Mother', relation: 'Mother', createdAt: DateTime(2026, 1, 1)),
          Person(id: 2, name: 'Sample Son', relation: 'Son', createdAt: DateTime(2026, 1, 2)),
          Person(id: 3, name: 'Testa', createdAt: DateTime(2026, 1, 3)),
        ];
    final testaText = _labTextFor('MRS TESTA');
    final noNameText = _labText.replaceFirst('Patient: Test Patient\n', '');

    /// The document names Testa; the user explicitly picks Sample Mother
    /// (the app itself assigns by the printed name only).
    Future<_Harness> pumpMismatch(WidgetTester tester, {FakePersonRepository? people, Size? size, double textScale = 1, Locale? locale}) async {
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: testaText),
        people: people ?? FakePersonRepository(family()),
        initialPerson: const PersonFilter.person(1),
        size: size ?? const Size(900, 4000),
        textScale: textScale,
        locale: locale,
      );
      // Testa is proposed: "Choose another person" opens the picker (without
      // Testa in the family nobody is proposed: the "For" row opens it).
      final card = find.byKey(const ValueKey('ownerConfirmCard'));
      await tester.tap(card.evaluate().isEmpty
          ? find.byKey(const ValueKey('reviewForPerson'))
          : find.descendant(of: card, matching: find.byType(SecondaryButton)));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Sample Mother (Mother)')));
      await tester.pumpAndSettle();
      return h;
    }

    PrimaryButton saveButton(WidgetTester tester) =>
        tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, 'Save Record'));

    testWidgets('mismatch: warning card, both names, Save disabled, no "save anyway"', (tester) async {
      final h = await pumpMismatch(tester);
      expect(find.byKey(const ValueKey('identityMismatch')), findsOneWidget);
      expect(find.text('Patient name mismatch'), findsOneWidget);
      expect(find.textContaining('Name on document: '), findsOneWidget);
      expect(find.textContaining('TESTA'), findsWidgets);
      expect(find.text('Selected: Sample Mother (Mother)'), findsOneWidget);
      expect(saveButton(tester).onPressed, isNull);
      expect(find.textContaining('Save anyway'), findsNothing);
      for (final label in ['Assign to another family member', 'Add family member', 'Cancel import', 'Keep it for Sample Mother anyway']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // "Save file only" is held back too.
      final fileOnly = find.widgetWithText(TextButton, 'Save file only (add details later)');
      if (fileOnly.evaluate().isNotEmpty) expect(tester.widget<TextButton>(fileOnly).onPressed, isNull);
      expect(h.repo.imports, isEmpty);
    });

    testWidgets('choose another patient: matching members first with "Name matches"; the check runs again',
        (tester) async {
      final h = await pumpMismatch(tester);
      await tester.tap(find.text('Assign to another family member'));
      await tester.pumpAndSettle();
      final tiles = find.descendant(of: find.byType(BottomSheet), matching: find.byType(ListTile));
      expect(find.descendant(of: tiles.first, matching: find.text('Testa')), findsOneWidget, reason: 'candidate first');
      expect(find.text('Name matches'), findsOneWidget);
      await tester.tap(find.text('Testa'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('identityMismatch')), findsNothing);
      expect(find.byKey(const ValueKey('identityMatch')), findsOneWidget);
      expect(find.text('For: Testa'), findsOneWidget);
      await _tapSave(tester);
      final saved = h.repo.imports.single;
      expect(saved.personId, 3);
      expect(saved.identity?.decision, IdentityDecision.verifiedMatch);
      expect(saved.identity?.personId, 3);
    });

    testWidgets('choosing another member who also mismatches keeps Save disabled', (tester) async {
      final h = await pumpMismatch(tester);
      await tester.tap(find.text('Assign to another family member'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sample Son (Son)'));
      await tester.pumpAndSettle();
      expect(find.text('Selected: Sample Son (Son)'), findsOneWidget);
      expect(saveButton(tester).onPressed, isNull);
      expect(h.repo.imports, isEmpty);
    });

    testWidgets('add family member: the name field starts empty; then the user chooses them', (tester) async {
      final people = FakePersonRepository(family().where((p) => p.id != 3).toList());
      final h = await pumpMismatch(tester, people: people);
      await tester.tap(find.text('Add family member'));
      await tester.pumpAndSettle();
      final name = fieldLabelled('Name');
      expect(tester.widget<TextField>(name).controller!.text, isEmpty, reason: 'never prefilled from the document');
      await tester.enterText(name, 'Testa');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      // Not assigned by itself: the picker asks.
      expect(find.text('Whose record is this?'), findsOneWidget);
      expect(saveButton(tester).onPressed, isNull);
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Testa')));
      await tester.pumpAndSettle();
      await _tapSave(tester);
      final added = people.people.singleWhere((p) => p.name == 'Testa');
      expect(h.repo.imports.single.personId, added.id);
    });

    testWidgets('cancel import discards: nothing saved', (tester) async {
      final h = await pumpMismatch(tester);
      await tester.tap(find.text('Cancel import'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(h.popResult, isFalse);
      expect(find.byType(ReviewDocumentScreen), findsNothing);
      expect(h.repo.imports, isEmpty);
    });

    testWidgets('confirm despite mismatch takes two explicit steps', (tester) async {
      final h = await pumpMismatch(tester);
      await tester.tap(find.text('Keep it for Sample Mother anyway'));
      await tester.pumpAndSettle();
      expect(find.text('Save under Sample Mother?'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancel')));
      await tester.pumpAndSettle();
      expect(saveButton(tester).onPressed, isNull, reason: 'backing out changes nothing');

      await tester.tap(find.text('Keep it for Sample Mother anyway'));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Yes, it is Sample Mother's record"));
      await tester.pumpAndSettle();
      expect(find.text("You confirmed this is Sample Mother's record."), findsOneWidget);
      expect(saveButton(tester).onPressed, isNotNull);
      await _tapSave(tester);
      final saved = h.repo.imports.single;
      expect(saved.personId, 1);
      expect(saved.identity?.decision, IdentityDecision.userConfirmedDespiteMismatch);
      expect(saved.identity?.documentName, contains('TESTA'));
    });

    testWidgets('editing the name field to the profile name does not clear the mismatch', (tester) async {
      final h = await pumpMismatch(tester);
      await tester.enterText(fieldLabelled('Patient name', type: TextFormField), 'Sample Mother');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('identityMismatch')), findsOneWidget);
      expect(saveButton(tester).onPressed, isNull);
      expect(h.repo.imports, isEmpty);
    });

    // Changed: was "assigned automatically"; now assigned after "Yes".
    testWidgets('match: assigned after "Yes"; the note shows the name on the document', (tester) async {
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labTextFor('Smt. Testa')),
        people: FakePersonRepository(family()),
        initialPerson: const PersonFilter.person(3),
      );
      expect(find.text('This report is for Smt. Testa. Save it under Testa?'), findsOneWidget);
      await _confirmOwner(tester, 'Testa');
      expect(find.text('Assigned to Testa — name on document: Smt. Testa'), findsOneWidget);
      expect(find.byKey(const ValueKey('identityMatch')), findsNothing, reason: 'the note already says it');
      await _tapSave(tester);
      expect(h.repo.imports.single.personId, 3);
      expect(h.repo.imports.single.identity?.decision, IdentityDecision.verifiedMatch);
    });

    testWidgets('no name on the document: Unassigned automatically, the active person is not used', (tester) async {
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: noNameText),
        people: FakePersonRepository(family()),
        initialPerson: const PersonFilter.person(1),
      );
      expect(find.text('For: Unassigned'), findsOneWidget);
      expect(find.text('Saved as Unassigned — patient not confirmed (no name found)'), findsOneWidget);
      expect(saveButton(tester).onPressed, isNotNull);
      await _tapSave(tester);
      final saved = h.repo.imports.single;
      expect(saved.personId, isNull);
      expect(saved.identity?.decision, IdentityDecision.autoUnassigned);
    });

    testWidgets('no name on the document: a person chosen by the user is saved for them', (tester) async {
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: noNameText),
        people: FakePersonRepository(family()),
      );
      await tester.tap(find.text('Choose person'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sample Mother (Mother)'));
      await tester.pumpAndSettle();
      expect(find.text('For: Sample Mother'), findsOneWidget);
      expect(find.byKey(const ValueKey('autoOwnerNote')), findsNothing);
      await _tapSave(tester);
      final saved = h.repo.imports.single;
      expect(saved.personId, 1);
      expect(saved.identity?.decision, IdentityDecision.userChoseOtherPerson);
    });

    group('automatic assignment from the printed name', () {
      List<Person> lalithaFamily() => [
            Person(id: 1, name: 'Sample Son', relation: 'Son', createdAt: DateTime(2026, 1, 1)),
            Person(id: 2, name: 'Lalitha', relation: 'Mother', createdAt: DateTime(2026, 1, 2)),
          ];

      // Changed: was assigned silently; now after "Yes, Lalitha".
      testWidgets('one member matches (active person is someone else): "Yes" assigns them; active unchanged',
          (tester) async {
        final active = ActivePerson.inMemory();
        await active.select(const PersonFilter.person(1));
        final h = await _pumpReview(
          tester,
          extractor: _FakeExtractor(text: _labTextFor('LALITHA')),
          people: FakePersonRepository(lalithaFamily()),
          initialPerson: const PersonFilter.person(1),
          activePerson: active,
        );
        await _confirmOwner(tester, 'Lalitha');
        expect(find.text('For: Lalitha'), findsOneWidget);
        expect(find.text('Assigned to Lalitha — name on document: LALITHA'), findsOneWidget);
        expect(find.byKey(const ValueKey('identityMismatch')), findsNothing);
        expect(saveButton(tester).onPressed, isNotNull);
        await _tapSave(tester);
        final saved = h.repo.imports.single;
        expect(saved.personId, 2);
        expect(saved.identity?.decision, IdentityDecision.verifiedMatch);
        expect(saved.identity?.personId, 2);
        expect(active.value, const PersonFilter.person(1), reason: 'the app-wide active person never changes');
      });

      for (final printed in ['Mrs. LALITHA', 'K. Lalitha', 'Smt. K. LALITHA']) {
        testWidgets('title / initial variants: "$printed" -> Lalitha', (tester) async {
          final h = await _pumpReview(
            tester,
            extractor: _FakeExtractor(text: _labTextFor(printed)),
            people: FakePersonRepository(lalithaFamily()),
          );
          await _confirmOwner(tester, 'Lalitha');
          expect(find.text('For: Lalitha'), findsOneWidget);
          await _tapSave(tester);
          expect(h.repo.imports.single.personId, 2);
          expect(h.repo.imports.single.identity?.decision, IdentityDecision.verifiedMatch);
        });
      }

      testWidgets('uncertain OCR name: Unassigned, never guessed', (tester) async {
        final h = await _pumpReview(
          tester,
          extractor: _FakeExtractor(text: _labTextFor('Lalitha?'), method: ExtractionMethod.ocr),
          people: FakePersonRepository(lalithaFamily()),
          initialPerson: const PersonFilter.person(2),
        );
        expect(find.text('For: Unassigned'), findsOneWidget);
        expect(find.byKey(const ValueKey('autoOwnerNote')), findsOneWidget);
        expect(find.byKey(const ValueKey('saveBlockedReason')), findsNothing, reason: 'whose record never blocks');
        final confirm = find.descendant(of: _frameOf('Patient name'), matching: find.widgetWithText(TextButton, 'Confirm'));
        expect(confirm, findsOneWidget, reason: 'the name was read with doubt');
        await tester.ensureVisible(confirm);
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(find.text('For: Unassigned'), findsOneWidget, reason: 'confirming the field does not assign anyone');
        await _tapSave(tester);
        expect(h.repo.imports.single.personId, isNull);
        expect(h.repo.imports.single.identity?.decision, IdentityDecision.autoUnassigned);
      });

      testWidgets('one member matches: confirm card; Save and Save file only held back until "Yes"', (tester) async {
        final h = await _pumpReview(
          tester,
          extractor: _FakeExtractor(text: _labTextFor('Mrs. LALITHA')),
          people: FakePersonRepository(lalithaFamily()),
        );
        expect(find.text('This report is for Mrs. LALITHA. Save it under Lalitha (Mother)?'), findsOneWidget);
        expect(find.text('Choose another person'), findsOneWidget);
        expect(find.byKey(const ValueKey('autoOwnerNote')), findsNothing);
        expect(saveButton(tester).onPressed, isNull);
        final fileOnly = find.widgetWithText(TextButton, 'Save file only (add details later)');
        if (fileOnly.evaluate().isNotEmpty) expect(tester.widget<TextButton>(fileOnly).onPressed, isNull);
        final bar = find.byKey(const ValueKey('saveBlockedReason'));
        expect(find.descendant(of: bar, matching: find.text('Confirm who this record is for')), findsOneWidget);
        expect(find.descendant(of: bar, matching: find.text('Show me')), findsOneWidget);
        expect(h.repo.imports, isEmpty);

        await _confirmOwner(tester, 'Lalitha');
        expect(find.byKey(const ValueKey('saveBlockedReason')), findsNothing);
        expect(saveButton(tester).onPressed, isNotNull);
        await _tapSave(tester);
        final saved = h.repo.imports.single;
        expect(saved.personId, 2);
        expect(saved.identity?.decision, IdentityDecision.verifiedMatch);
      });

      testWidgets('"Choose another person": the picker decides (here Unassigned); cancelling keeps asking',
          (tester) async {
        final h = await _pumpReview(
          tester,
          extractor: _FakeExtractor(text: _labTextFor('Lalitha')),
          people: FakePersonRepository(lalithaFamily()),
        );
        await tester.tap(find.text('Choose another person'));
        await tester.pumpAndSettle();
        final tiles = find.descendant(of: find.byType(BottomSheet), matching: find.byType(ListTile));
        expect(find.descendant(of: tiles.at(0), matching: find.text('Lalitha (Mother)')), findsOneWidget);
        await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Cancel')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('ownerConfirmCard')), findsOneWidget, reason: 'still unanswered');
        expect(saveButton(tester).onPressed, isNull);

        await tester.tap(find.text('Choose another person'));
        await tester.pumpAndSettle();
        await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Unassigned')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('ownerConfirmCard')), findsNothing);
        expect(find.text('For: Unassigned'), findsOneWidget);
        await _tapSave(tester);
        expect(h.repo.imports.single.personId, isNull);
        expect(h.repo.imports.single.identity?.decision, IdentityDecision.userChoseOtherPerson);
      });

      testWidgets('two members with the same name: Unassigned; both offered first in the picker', (tester) async {
        final h = await _pumpReview(
          tester,
          extractor: _FakeExtractor(text: _labTextFor('Lalitha')),
          people: FakePersonRepository([
            ...lalithaFamily(),
            Person(id: 3, name: 'Lalitha', relation: 'Aunt', createdAt: DateTime(2026, 1, 3)),
          ]),
        );
        expect(find.text('For: Unassigned'), findsOneWidget);
        expect(find.byKey(const ValueKey('ownerConfirmCard')), findsNothing, reason: 'ambiguous: nobody proposed');
        expect(find.text('Saved as Unassigned — patient not confirmed (name on document: Lalitha)'), findsOneWidget);
        expect(saveButton(tester).onPressed, isNotNull);

        await tester.tap(find.text('Choose person'));
        await tester.pumpAndSettle();
        final tiles = find.descendant(of: find.byType(BottomSheet), matching: find.byType(ListTile));
        expect(find.descendant(of: tiles.at(0), matching: find.text('Lalitha (Mother)')), findsOneWidget);
        expect(find.descendant(of: tiles.at(1), matching: find.text('Lalitha (Aunt)')), findsOneWidget);
        expect(find.text('Name matches'), findsNWidgets(2));
        await tester.tap(find.text('Lalitha (Aunt)'));
        await tester.pumpAndSettle();
        await _tapSave(tester);
        expect(h.repo.imports.single.personId, 3);
        expect(h.repo.imports.single.identity?.decision, IdentityDecision.verifiedMatch);
      });

      testWidgets('the user picks a member the name does not match: confirm despite mismatch is still needed',
          (tester) async {
        final h = await _pumpReview(
          tester,
          extractor: _FakeExtractor(text: _labTextFor('Mrs. LALITHA')),
          people: FakePersonRepository(lalithaFamily()),
        );
        await tester.tap(find.text('Choose another person'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sample Son (Son)'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('identityMismatch')), findsOneWidget);
        expect(saveButton(tester).onPressed, isNull);
        await tester.tap(find.text('Keep it for Sample Son anyway'));
        await tester.pumpAndSettle();
        await tester.tap(find.text("Yes, it is Sample Son's record"));
        await tester.pumpAndSettle();
        await _tapSave(tester);
        expect(h.repo.imports.single.personId, 1);
        expect(h.repo.imports.single.identity?.decision, IdentityDecision.userConfirmedDespiteMismatch);
      });

      testWidgets('Tamil and English at 360dp, 1.6x text: the confirm card, reason line and note fit', (tester) async {
        for (final locale in [AppLanguages.english, const Locale('ta')]) {
          for (final name in ['Lalitha', 'Unknown Sample']) {
            await _pumpReview(
              tester,
              extractor: _FakeExtractor(text: _labTextFor(name)),
              people: FakePersonRepository(lalithaFamily()),
              size: const Size(360, 6000),
              textScale: 1.6,
              locale: locale,
            );
            if (name == 'Lalitha') {
              expect(find.byKey(const ValueKey('ownerConfirmCard')), findsOneWidget);
              expect(find.byKey(const ValueKey('saveBlockedReason')), findsOneWidget);
              expect(tester.takeException(), isNull, reason: '$locale card');
              await tester.tap(find.text(locale == AppLanguages.english ? 'Yes, Lalitha' : 'ஆம், Lalitha'));
              await tester.pumpAndSettle();
            }
            expect(find.byKey(const ValueKey('autoOwnerNote')), findsOneWidget);
            expect(tester.takeException(), isNull, reason: '$locale $name');
            await tester.pumpWidget(const SizedBox());
          }
        }
      });
    });

    testWidgets('Tamil and English at 360dp, 1.6x text: the mismatch card fits', (tester) async {
      for (final locale in [AppLanguages.english, const Locale('ta')]) {
        await pumpMismatch(tester, size: const Size(360, 6000), textScale: 1.6, locale: locale);
        expect(find.byKey(const ValueKey('identityMismatch')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$locale');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('edit: moving to a person the record does not name needs the confirmation', (tester) async {
      tester.view.physicalSize = const Size(900, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _CapturingRepository();
      final existing = MedicalDocument(
        id: 7,
        type: DocumentType.labReport,
        title: 'Synthetic panel',
        patientName: 'MRS TESTA',
        fileRef: 'saved.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: DateTime(2026, 9, 1),
        personId: 3,
      );
      await tester.pumpWidget(AppScope(
        documents: repo,
        search: LocalDocumentSearch(repo),
        picker: const _NoDiscardPicker(),
        people: FakePersonRepository(family()),
        child: MaterialApp(theme: AppTheme.light(), home: ReviewDocumentScreen.edit(existing: existing)),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('identityMismatch')), findsNothing, reason: 'nothing changed yet');

      await tester.tap(fieldLabelled('Family member', type: InputDecorator));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sample Mother (Mother)'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('identityMismatch')), findsOneWidget);
      final save = find.widgetWithText(PrimaryButton, 'Save changes');
      expect(tester.widget<PrimaryButton>(save).onPressed, isNull);

      await tester.tap(find.text('Keep it for Sample Mother anyway'));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Yes, it is Sample Mother's record"));
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(repo.updates.single.personId, 1);
      expect(repo.updates.single.identity?.decision, IdentityDecision.userConfirmedDespiteMismatch);
    });
  });

  group('items to check', () {
    testWidgets('Next scrolls to the item, focuses its Confirm button; the bar goes when all are confirmed',
        (tester) async {
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _ocrUnclearDoctorText, method: ExtractionMethod.ocr),
        size: const Size(400, 720),
      );
      expect(find.text('1 item to check'), findsOneWidget);

      final screen = tester.getRect(find.byType(Scaffold).last);
      final bar = tester.getRect(find.text('1 item to check'));
      final confirm = find.descendant(of: _frameOf('Doctor'), matching: find.widgetWithText(TextButton, 'Confirm'));
      // Below the fold at first.
      expect(tester.getRect(confirm).top, greaterThan(bar.top));

      await tester.tap(find.text('Next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final r = tester.getRect(confirm);
      expect(r.top, greaterThanOrEqualTo(screen.top));
      expect(r.bottom, lessThan(bar.top), reason: 'scrolled into view above the sticky bar');
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'Check: Doctor');

      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.textContaining('to check'), findsNothing);
      expect(find.text('Next'), findsNothing);
      expect(h.repo.imports, isEmpty, reason: 'confirming never saves');
    });

    testWidgets('Next visits each item in turn', (tester) async {
      await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: '', method: ExtractionMethod.ocr),
        cloudReader: _FakeCloudReader(),
      );
      await tester.tap(find.text('Read handwriting with cloud AI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();

      final labels = <String?>[];
      final count = int.parse(
          (tester.widget<Text>(find.textContaining('items to check')).data!).split(' ').first);
      expect(count, greaterThan(1));
      for (var i = 0; i < count; i++) {
        await tester.tap(find.text('Next'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        labels.add(FocusManager.instance.primaryFocus?.debugLabel);
      }
      expect(labels.toSet(), hasLength(count), reason: 'each pending item once: $labels');
    });
  });

  group('duplicate detection', () {
    final existing = MedicalDocument(
      id: 7,
      type: DocumentType.labReport,
      title: 'Synthetic Earlier Report',
      documentDate: DateTime(2026, 9, 1),
      fileRef: 'existing.jpg',
      fileKind: DocumentFileKind.image,
      createdAt: DateTime(2026, 9, 1),
    );

    testWidgets('Cancel closes the review without importing', (tester) async {
      final extractor = _FakeExtractor(text: _labText);
      final h = await _pumpReview(tester, extractor: extractor, duplicate: existing);

      expect(h.repo.hashLookups, [_hash]);
      expect(find.text('This document may already be saved'), findsOneWidget);
      expect(find.textContaining('Synthetic Earlier Report'), findsOneWidget);
      expect(find.text('Open saved record'), findsOneWidget);
      expect(find.text('Add anyway'), findsOneWidget);

      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      expect(find.text('This document may already be saved'), findsNothing);
      expect(find.text('Review Medical Record'), findsNothing);
      expect(h.popResult, isFalse);
      expect(h.repo.imports, isEmpty);
      expect(extractor.calls, 0, reason: 'no processing after cancelling');
    });

    testWidgets('an unassigned copy counts as the same person: saving another unassigned copy is blocked',
        (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText), duplicate: existing);
      await tester.tap(find.text('Add anyway'));
      await tester.pumpAndSettle();
      await _tapSave(tester);
      expect(find.text('Already saved'), findsOneWidget);
      expect(h.repo.imports, isEmpty);
    });

    testWidgets('Import Anyway continues to review and saves', (tester) async {
      // Saved for someone else (not unassigned like this new copy).
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labText),
        duplicate: MedicalDocument(
          id: 7,
          type: DocumentType.labReport,
          title: 'Synthetic Earlier Report',
          documentDate: DateTime(2026, 9, 1),
          fileRef: 'existing.jpg',
          fileKind: DocumentFileKind.image,
          createdAt: DateTime(2026, 9, 1),
          personId: 3,
        ),
      );

      await tester.tap(find.text('Add anyway'));
      await tester.pumpAndSettle();

      expect(find.text('Please verify the extracted information before saving.'), findsOneWidget);
      await _tapSave(tester);
      expect(h.repo.imports, hasLength(1));
      expect(h.repo.imports.single.contentHash, _hash);
    });

    testWidgets('refused again as a duplicate on retry: a message, never a silent no-op', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      h.repo.refuseAsDuplicate = true;
      await _tapSave(tester);
      expect(find.text('The record was not saved. Please try again.'), findsOneWidget);
      expect(h.repo.imports, isEmpty);
      expect(h.popResult, #notPopped);
    });
  });

  group('extraction review (v21)', () {
    const kft = """
SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD
Laboratory Report
Patient: Test Patient
Doctor: Dr. Test Name
Date: 15 Sep 2026
BUN 1.0 mg/dL 7 - 20
Creatinine 15 mg/dL 0.6 - 1.2
""";
    const farHb = """
SYNTHETIC TEST DATA - NOT A REAL MEDICAL RECORD
Laboratory Report
Patient: Test Patient
Doctor: Dr. Test Name
Date: 15 Sep 2026
Haemoglobin 131 g/dL 12.0 - 15.0
""";

    testWidgets('swapped rows are corrected automatically, saved with the reading, and can be undone', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: kft, method: ExtractionMethod.ocr));
      expect(find.text('Corrected automatically'), findsNWidgets(2));
      expect(find.textContaining('looked swapped'), findsNWidgets(2));
      expect(find.textContaining('to check'), findsNothing, reason: 'an evidence-backed fix needs no confirmation');
      // Technical detail stays folded away.
      expect(find.text('local_verifier:swapped_rows'), findsNothing);

      // Undo the first one: the value as read comes back.
      await tester.ensureVisible(find.text('Undo').first);
      await tester.tap(find.text('Undo').first);
      await tester.pumpAndSettle();
      expect(find.text('Corrected automatically'), findsOneWidget);

      await _tapSave(tester);
      final m = h.repo.imports.single;
      expect(m.labResults.map((l) => (l.testName, l.value)), [('BUN', '1.0'), ('Creatinine', '1.0')]);
      final bun = m.fieldReviews.firstWhere((r) => r.fieldKey == 'lab:bun#0.value');
      expect((bun.status, bun.originalValue, bun.suggestedValue, bun.finalValue, bun.userAction),
          (FieldReviewStatus.userVerified, '1.0', '15', '1.0', FieldReviewAction.rejectedSuggestion));
      final cr = m.fieldReviews.firstWhere((r) => r.fieldKey == 'lab:creatinine#0.value');
      expect((cr.status, cr.originalValue, cr.finalValue, cr.userAction, cr.method),
          (FieldReviewStatus.autoCorrected, '15', '1.0', null, 'local_verifier:swapped_rows'));
    });

    testWidgets('a wrong value can be left unresolved: saved apart, never with the results', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: farHb, method: ExtractionMethod.ocr));
      expect(find.textContaining('very far from the printed range'), findsOneWidget);
      expect(find.text('1 item to check'), findsOneWidget);
      await _tapSave(tester);
      expect(h.repo.imports, isEmpty, reason: 'still blocked until decided');

      await tester.ensureVisible(find.text('Leave unresolved'));
      await tester.tap(find.text('Leave unresolved'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Left unresolved.'), findsOneWidget);
      expect(find.textContaining('to check'), findsNothing);

      await _tapSave(tester);
      final m = h.repo.imports.single;
      expect(m.labResults, isEmpty);
      expect(m.unresolvedLabResults.map((l) => (l.testName, l.value)), [('Haemoglobin', '131')]);
      final r = m.fieldReviews.single;
      expect((r.fieldKey, r.status, r.originalValue, r.finalValue, r.userAction, r.reason),
          ('lab:haemoglobin#0.value', FieldReviewStatus.needsReview, '131', null, FieldReviewAction.leftUnresolved, 'far_outside_range'));
    });

    testWidgets('a manual correction is saved as changed by the user, with the value as read', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: farHb, method: ExtractionMethod.ocr));
      final result = fieldLabelled('Result *', type: TextFormField);
      await tester.enterText(result, '13.1');
      await tester.pumpAndSettle();
      await _tapSave(tester);
      final m = h.repo.imports.single;
      expect(m.labResults.single.value, '13.1');
      final r = m.fieldReviews.single;
      expect((r.status, r.originalValue, r.finalValue, r.userAction),
          (FieldReviewStatus.userCorrected, '131', '13.1', FieldReviewAction.edited));
      expect(r.decidedAt, isNotNull);
    });

    testWidgets('identity values cannot be left unresolved', (tester) async {
      await _pumpReview(tester, extractor: _FakeExtractor(text: _ocrUnclearDoctorText, method: ExtractionMethod.ocr));
      expect(find.text('1 item to check'), findsOneWidget);
      expect(find.text('Leave unresolved'), findsNothing);
    });

    testWidgets('a value read by cloud AI and kept by the user is an accepted suggestion, never verified on its own',
        (tester) async {
      final cloud = _FakeCloudReader();
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labText, method: ExtractionMethod.ocr),
        cloudReader: cloud,
      );
      await tester.ensureVisible(find.text('Read handwriting with cloud AI'));
      await tester.tap(find.text('Read handwriting with cloud AI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();
      expect(h.repo.imports, isEmpty, reason: 'never applied or saved automatically');
      // The user confirms each value (and keeps the document type).
      for (var i = 0; i < 40; i++) {
        final confirm = find.widgetWithText(TextButton, 'Confirm');
        if (confirm.evaluate().isEmpty) break;
        await tester.ensureVisible(confirm.first);
        await tester.tap(confirm.first);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Keep as Lab Report'));
      await tester.tap(find.text('Keep as Lab Report'));
      await tester.pumpAndSettle();
      await _tapSave(tester);
      final m = h.repo.imports.single;
      final hospital = m.fieldReviews.firstWhere((r) => r.fieldKey == 'doc.hospital');
      expect((hospital.status, hospital.originalValue, hospital.suggestedValue, hospital.suggestionSource, hospital.userAction),
          (FieldReviewStatus.userCorrected, null, 'Cloud Test Clinic', SuggestionSource.cloud, FieldReviewAction.acceptedSuggestion));
      final doctor = m.fieldReviews.firstWhere((r) => r.fieldKey == 'doc.doctor');
      expect((doctor.status, doctor.userAction), (FieldReviewStatus.userVerified, FieldReviewAction.confirmed),
          reason: 'same as read on this phone: confirmed by the user');
    });
    testWidgets('edit: an unresolved row is still to check; settling it and changing a saved value are logged',
        (tester) async {
      tester.view.physicalSize = const Size(900, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _CapturingRepository();
      final existing = MedicalDocument(
        id: 11,
        type: DocumentType.labReport,
        title: 'Synthetic panel',
        documentDate: DateTime(2026, 9, 1),
        fileRef: 'saved.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: DateTime(2026, 9, 1),
        labResults: const [LabResult(testName: 'Hb', value: '13.1', unit: 'g/dL')],
        unresolvedLabResults: const [LabResult(testName: 'Sodium', value: '138', unit: 'mmol/L')],
        fieldReviews: const [
          FieldReview(
            fieldKey: 'lab:sodium#0.value',
            status: FieldReviewStatus.conflicting,
            originalValue: '138',
            suggestedValue: '133',
            suggestionSource: SuggestionSource.cloud,
            userAction: FieldReviewAction.leftUnresolved,
          ),
        ],
      );
      await tester.pumpWidget(AppScope(
        documents: repo,
        search: LocalDocumentSearch(repo),
        picker: const _NoDiscardPicker(),
        people: FakePersonRepository(const []),
        child: MaterialApp(theme: AppTheme.light(), home: ReviewDocumentScreen.edit(existing: existing)),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('Left unresolved.'), findsOneWidget);
      expect(find.textContaining('to check'), findsNothing);

      await tester.ensureVisible(find.text('Check now'));
      await tester.tap(find.text('Check now'));
      await tester.pumpAndSettle();
      expect(find.text('1 item to check'), findsOneWidget);
      final confirm = find.widgetWithText(TextButton, 'Confirm');
      await tester.ensureVisible(confirm.first);
      await tester.tap(confirm.first);
      await tester.pumpAndSettle();

      await tester.enterText(fieldLabelled('Result *', type: TextFormField).first, '13.4');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      final m = repo.updates.single;
      expect(m.labResults.map((l) => (l.testName, l.value)), [('Hb', '13.4'), ('Sodium', '138')]);
      expect(m.unresolvedLabResults, isEmpty);
      final na = m.fieldReviews.firstWhere((r) => r.fieldKey == 'lab:sodium#0.value');
      expect((na.status, na.originalValue, na.finalValue, na.userAction),
          (FieldReviewStatus.userVerified, '138', '138', FieldReviewAction.rejectedSuggestion));
      final hb = m.fieldReviews.firstWhere((r) => r.fieldKey == 'lab:hb#0.value');
      expect((hb.status, hb.originalValue, hb.finalValue, hb.userAction),
          (FieldReviewStatus.userCorrected, '13.1', '13.4', FieldReviewAction.edited));
    });

    testWidgets('review states fit at 360dp with large text, in Tamil', (tester) async {
      await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: kft, method: ExtractionMethod.ocr),
        size: const Size(360, 6000),
        textScale: 1.6,
        locale: const Locale('ta'),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('தானாகத் திருத்தப்பட்டது'), findsNWidgets(2));
      await tester.ensureVisible(find.text('தொழில்நுட்ப விவரங்கள்').first);
      await tester.tap(find.text('தொழில்நுட்ப விவரங்கள்').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('local_verifier:swapped_rows'), findsOneWidget);
    });

    testWidgets('edit: a note left unresolved comes back to check and, confirmed, is saved', (tester) async {
      tester.view.physicalSize = const Size(900, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _CapturingRepository();
      final existing = MedicalDocument(
        id: 12,
        type: DocumentType.labReport,
        title: 'Synthetic panel',
        documentDate: DateTime(2026, 9, 1),
        fileRef: 'saved2.pdf',
        fileKind: DocumentFileKind.pdf,
        createdAt: DateTime(2026, 9, 1),
        labResults: const [LabResult(testName: 'Hb', value: '13.1', unit: 'g/dL')],
        fieldReviews: const [
          FieldReview(
            fieldKey: 'doc.notes',
            status: FieldReviewStatus.unreadable,
            originalValue: 'Synthetic note',
            userAction: FieldReviewAction.leftUnresolved,
          ),
        ],
      );
      await tester.pumpWidget(AppScope(
        documents: repo,
        search: LocalDocumentSearch(repo),
        picker: const _NoDiscardPicker(),
        people: FakePersonRepository(const []),
        child: MaterialApp(theme: AppTheme.light(), home: ReviewDocumentScreen.edit(existing: existing)),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('Left unresolved.'), findsOneWidget);
      await tester.ensureVisible(find.text('Check now'));
      await tester.tap(find.text('Check now'));
      await tester.pumpAndSettle();
      expect(find.text('1 item to check'), findsOneWidget);
      final confirm = find.widgetWithText(TextButton, 'Confirm');
      await tester.ensureVisible(confirm.first);
      await tester.tap(confirm.first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      final m = repo.updates.single;
      expect(m.notes, 'Synthetic note');
      final r = m.fieldReviews.single;
      expect((r.fieldKey, r.status, r.userAction, r.finalValue),
          ('doc.notes', FieldReviewStatus.userVerified, FieldReviewAction.confirmed, 'Synthetic note'));
    });

  });

  group('Rule-first verification by cloud AI', () {
    for (final locale in const [Locale('en'), Locale('ta')]) {
      testWidgets('only unsure / missing values are sent; suggestions wait for the user (${locale.languageCode}, 360 dp, 1.6x)',
          (tester) async {
        final verifier = _FakeFieldVerifier();
        final h = await _pumpReview(
          tester,
          extractor: _FakeExtractor(text: _ocrUnclearDoctorText, method: ExtractionMethod.ocr),
          cloudReader: _FakeCloudReader(),
          fieldVerifier: verifier,
          size: const Size(360, 9000),
          textScale: 1.6,
          locale: locale,
        );
        final l = lookupAppLocalizations(locale);
        final read = find.text(l.rvReadHandwriting);
        await tester.ensureVisible(read);
        await tester.tap(read);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.cloudConsentSendPhoto));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(verifier.asked, containsAll(['doc.doctor', 'doc.hospital']));
        expect(verifier.asked, isNot(contains('doc.patientName')), reason: 'read reliably on the phone');
        // The phone's doctor stays; cloud AI's reading is offered beside it.
        expect(find.textContaining('Dr. Arun'), findsWidgets);
        // The missing hospital is a suggestion, not a value.
        final card = find.byKey(const ValueKey('suggest:hospital'));
        expect(card, findsOneWidget);
        expect(find.descendant(of: card, matching: find.text(l.rfFoundTitle)), findsOneWidget);
        expect(h.repo.imports, isEmpty);
        final accept = find.descendant(of: card, matching: find.text(l.rfAccept));
        await tester.ensureVisible(accept);
        await tester.tap(accept);
        await tester.pumpAndSettle();
        expect(card, findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets("accepting a found value and keeping the phone reading are saved as the user's choices", (tester) async {
      final verifier = _FakeFieldVerifier();
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _ocrUnclearDoctorText, method: ExtractionMethod.ocr),
        cloudReader: _FakeCloudReader(),
        fieldVerifier: verifier,
      );
      await tester.ensureVisible(find.text('Read handwriting with cloud AI'));
      await tester.tap(find.text('Read handwriting with cloud AI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();
      final accept = find.descendant(of: find.byKey(const ValueKey('suggest:hospital')), matching: find.text('Accept'));
      await tester.ensureVisible(accept);
      await tester.tap(accept);
      await tester.pumpAndSettle();
      // Doctor: keep what the phone read ("Use this" on the first reading).
      final useThis = find.widgetWithText(TextButton, 'Use this');
      await tester.ensureVisible(useThis.first);
      await tester.tap(useThis.first);
      await tester.pumpAndSettle();
      for (var i = 0; i < 40; i++) {
        final confirm = find.widgetWithText(TextButton, 'Confirm');
        if (confirm.evaluate().isEmpty) break;
        await tester.ensureVisible(confirm.first);
        await tester.tap(confirm.first);
        await tester.pumpAndSettle();
      }
      if (find.text('Keep as Lab Report').evaluate().isNotEmpty) {
        await tester.ensureVisible(find.text('Keep as Lab Report'));
        await tester.tap(find.text('Keep as Lab Report'));
        await tester.pumpAndSettle();
      }
      await _tapSave(tester);
      final m = h.repo.imports.single;
      expect(m.hospital, 'Synthetic Clinic');
      expect(m.doctor, 'Dr. Aru?', reason: 'the phone reading the user kept');
      final hospital = m.fieldReviews.firstWhere((r) => r.fieldKey == 'doc.hospital');
      expect((hospital.status, hospital.originalValue, hospital.suggestedValue, hospital.userAction),
          (FieldReviewStatus.userCorrected, null, 'Synthetic Clinic', FieldReviewAction.acceptedSuggestion));
      final doctor = m.fieldReviews.firstWhere((r) => r.fieldKey == 'doc.doctor');
      expect((doctor.suggestedValue, doctor.userAction), ('Dr. Arun', FieldReviewAction.rejectedSuggestion));
    });
  });

  group('Read with cloud AI', () {
    Future<void> tapReadWithCloud(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Read handwriting with cloud AI'));
      await tester.tap(find.text('Read handwriting with cloud AI'));
      await tester.pumpAndSettle();
    }

    testWidgets('not offered when this build has no cloud service', (tester) async {
      await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      expect(find.text('Read handwriting with cloud AI'), findsNothing);
      expect(find.textContaining('Read with cloud AI?'), findsNothing);
      expect(find.textContaining('Try cloud AI'), findsNothing);
    });

    testWidgets('declining consent sends nothing and keeps the rules values', (tester) async {
      final cloud = _FakeCloudReader();
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labText),
        cloudReader: cloud,
      );
      expect(find.text('Read handwriting with cloud AI'), findsOneWidget, reason: 'a photo, and the hospital is missing');
      expect(find.textContaining('This looks handwritten or scanned'), findsOneWidget);

      await tapReadWithCloud(tester);
      // A photo is always sent as the photo (OCR misses handwriting).
      expect(find.text('Send this photo to cloud AI?'), findsOneWidget);
      expect(find.textContaining('AI provider chosen by the app owner'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Cancel')));
      await tester.pumpAndSettle();

      expect(cloud.texts, isEmpty);
      expect(cloud.images, isEmpty);
      await _openDetails(tester);
      expect(find.textContaining('Details suggested by built-in rules.'), findsOneWidget);
      expect(h.repo.imports, isEmpty);
    });

    testWidgets('a photo with readable printed text is still sent as the photo', (tester) async {
      final cloud = _FakeCloudReader();
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labText, method: ExtractionMethod.ocr),
        cloudReader: cloud,
      );

      await tapReadWithCloud(tester);
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();

      expect(cloud.images, hasLength(1));
      expect(cloud.texts, isEmpty, reason: 'OCR text can look fine while missing the handwriting');
      expect(find.text('Found in document'), findsNothing, reason: 'nothing read from a photo is FOUND');
      expect(h.repo.imports, isEmpty, reason: 'never saved automatically');
    });

    testWidgets('photo without readable text: consent names the photo; every value must be confirmed', (tester) async {
      final cloud = _FakeCloudReader();
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: '', method: ExtractionMethod.ocr),
        cloudReader: cloud,
      );

      await tapReadWithCloud(tester);
      expect(find.text('Send this photo to cloud AI?'), findsOneWidget);
      expect(find.textContaining('the photo of this document itself'), findsOneWidget);
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();

      expect(cloud.images, [(3, 'image/jpeg')]);
      expect(cloud.texts, isEmpty);
      await _openDetails(tester);
      expect(find.textContaining('Details read by cloud AI (claude-test-vision) from the photo'), findsOneWidget);
      expect(find.text('Cloud Test Clinic'), findsOneWidget, reason: 'kept for the user to check');
      expect(find.text('Found in document'), findsNothing, reason: 'nothing read from a photo is FOUND');
      expect(find.textContaining('Read from the photo by cloud AI.'), findsWidgets);
      expect(find.textContaining('items to check'), findsOneWidget);

      await _tapSave(tester);
      expect(h.repo.imports, isEmpty, reason: 'Save is blocked until each value is confirmed');
    });

    testWidgets('a cloud error shows a friendly message and keeps the current values', (tester) async {
      final cloud = _FakeCloudReader(fail: true);
      await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _labText),
        cloudReader: cloud,
      );

      await tapReadWithCloud(tester);
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();

      expect(find.text('Cloud AI could not read this document.'), findsOneWidget);
      expect(find.textContaining('busy'), findsOneWidget);
      expect(find.textContaining('Your current suggestions are unchanged.'), findsOneWidget);
    });
  });

  group('Read handwriting with cloud AI', () {
    const button = 'Read handwriting with cloud AI';
    Future<void> tapRead(WidgetTester tester) async {
      await tester.ensureVisible(find.text(button));
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
    }

    Map<String, Object?> rx({Object? doctorBox, List<Map<String, Object?>> medicines = const []}) => {
          'document_type': {'status': 'FOUND', 'value': 'prescription'},
          'doctor': {
            'status': 'FOUND',
            'value': 'Dr. Test Name',
            'evidence': 'Dr. Test Name',
            'evidence_box': ?doctorBox,
          },
          'medicines': medicines,
        };

    testWidgets('consent sheet names what is sent and to whom; asked again each time by default', (tester) async {
      final cloud = _FakeCloudReader()..provider = 'gemini';
      final consent = CloudConsentPreference.memory();
      await _pumpReview(tester, extractor: _FakeExtractor(text: _labText), cloudReader: cloud, cloudConsent: consent);
      expect(find.text(button), findsOneWidget);
      expect(find.text('Nothing is sent unless you agree on the next screen.'), findsOneWidget);

      await tapRead(tester);
      expect(find.text('Send this photo to cloud AI?'), findsOneWidget);
      expect(find.textContaining('the photo of this document itself'), findsOneWidget);
      expect(find.textContaining("your app's server"), findsOneWidget);
      expect(find.textContaining('Google Gemini'), findsOneWidget);
      expect(find.textContaining('The server does not store it.'), findsOneWidget);
      expect(find.text('Always ask'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text('Cancel')));
      await tester.pumpAndSettle();
      expect(cloud.images, isEmpty, reason: 'Cancel sends nothing');

      await tapRead(tester);
      expect(find.text('Send this photo to cloud AI?'), findsOneWidget, reason: 'asked again');
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();
      expect(cloud.images, hasLength(1));
      expect(consent.askEveryTime, isTrue, reason: 'default stays "Always ask"');
    });

    testWidgets('"Don\'t ask again" is remembered: the next document is sent on the button tap', (tester) async {
      final consent = CloudConsentPreference.memory();
      final cloud = _FakeCloudReader();
      await _pumpReview(tester, extractor: _FakeExtractor(text: _labText), cloudReader: cloud, cloudConsent: consent);
      await tapRead(tester);
      expect(find.textContaining('AI provider chosen by the app owner'), findsOneWidget, reason: 'provider unknown');
      await tester.tap(find.text("Don't ask again on this phone"));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();
      expect(cloud.images, hasLength(1));
      expect(consent.askEveryTime, isFalse);

      // Another document, same phone.
      await tester.pumpWidget(const SizedBox.shrink());
      final cloud2 = _FakeCloudReader();
      await _pumpReview(tester, extractor: _FakeExtractor(text: _labText), cloudReader: cloud2, cloudConsent: consent);
      expect(find.textContaining('Tapping the button sends the page pictures'), findsOneWidget);
      await tapRead(tester);
      expect(find.byType(BottomSheet), findsNothing);
      expect(cloud2.images, hasLength(1), reason: 'sent on the explicit button tap');
    });

    testWidgets('"From the document" crop only for a value with a valid box', (tester) async {
      final cloud = _FakeCloudReader()
        ..imageReply = rx(doctorBox: {'page': 1, 'box': [100, 50, 500, 100]});
      await _pumpReview(tester, extractor: _FakeExtractor(text: _labText), cloudReader: cloud);
      expect(find.text('From the document:'), findsNothing, reason: 'nothing read from images yet');
      await tapRead(tester);
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();
      expect(find.text('Dr. Test Name'), findsOneWidget);
      expect(find.text('From the document:'), findsOneWidget);
      expect(find.text('Found in document'), findsNothing, reason: 'still UNCERTAIN until confirmed');

      for (final bad in [
        {'page': 2, 'box': [100, 50, 500, 100]},
        {'page': 1, 'box': [0, 0, 1000, 1000]},
        {'page': 1, 'box': [500, 50, 100, 100]},
        null,
      ]) {
        await tester.pumpWidget(const SizedBox.shrink());
        final c = _FakeCloudReader()..imageReply = rx(doctorBox: bad);
        await _pumpReview(tester, extractor: _FakeExtractor(text: _labText), cloudReader: c);
        await tapRead(tester);
        await tester.tap(find.text('Send photo'));
        await tester.pumpAndSettle();
        expect(find.text('Dr. Test Name'), findsOneWidget);
        expect(find.text('From the document:'), findsNothing, reason: '$bad');
      }
    });

    testWidgets('"Did you mean ...?" under an uncertain medicine name; tapping fills it but does not confirm', (tester) async {
      final cloud = _FakeCloudReader()
        ..imageReply = rx(medicines: [
          {'name': 'Mucolile SR', 'frequency': '1-0-1', 'evidence': 'Mucolile SR 1-0-1', 'status': 'UNCERTAIN'},
          {'name': 'Paracetamol', 'frequency': '1-0-1', 'evidence': 'Paracetamol 1-0-1', 'status': 'UNCERTAIN'},
        ]);
      // The bundled list (read from the asset file directly in tests).
      ReviewDocumentScreen.debugMedicineNames =
          MedicineNameMatcher.fromListText(File(MedicineNameMatcher.assetPath).readAsStringSync());
      addTearDown(() => ReviewDocumentScreen.debugMedicineNames = null);
      await _pumpReview(tester, extractor: _FakeExtractor(text: _labText), cloudReader: cloud);
      await tapRead(tester);
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();

      final chip = find.text('Did you mean Mucolite SR?');
      expect(chip, findsOneWidget);
      expect(find.textContaining('Did you mean'), findsOneWidget, reason: 'nothing for a listed name');
      final pendingBefore = find.textContaining('items to check').evaluate().single.widget as Text;
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextFormField, 'Mucolite SR'), findsOneWidget);
      expect(find.textContaining('Did you mean'), findsNothing);
      final pendingAfter = find.textContaining('items to check').evaluate().single.widget as Text;
      expect(pendingAfter.data, pendingBefore.data, reason: 'applying a suggestion does not confirm the row');
    });
  });

  group('leaving without saving', () {
    const discardTitle = 'Discard this record?';

    Future<void> tapClose(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
    }

    Future<void> systemBack(WidgetTester tester) async {
      await tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
      await tester.pumpAndSettle();
    }

    testWidgets('close (X) after reading asks first; Keep editing stays', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      await tapClose(tester);
      expect(find.text(discardTitle), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsNothing);
      expect(find.text('Review Medical Record'), findsOneWidget);
      expect(h.popResult, #notPopped);
    });

    testWidgets('system Back after reading asks first; Discard closes without saving', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      await systemBack(tester);
      expect(find.text(discardTitle), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Review Medical Record'), findsNothing);
      expect(h.popResult, isFalse);
      expect(h.repo.imports, isEmpty);
    });

    testWidgets('the Cancel button asks the same question', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: _labText));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel').first.hitTestable());
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(h.popResult, isFalse);
    });

    testWidgets('nothing read and nothing typed: closes without asking', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: ''));
      await tapClose(tester);
      expect(find.text(discardTitle), findsNothing);
      expect(h.popResult, isFalse);
    });

    testWidgets('a value typed into an empty form is protected', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: ''));
      await tester.enterText(fieldLabelled('Doctor', type: TextFormField), 'Dr. Test Name');
      await tester.pumpAndSettle();
      await systemBack(tester);
      expect(find.text(discardTitle), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(h.popResult, #notPopped);
    });

    testWidgets('while the document is still being read, Cancel stops without asking', (tester) async {
      final gate = Completer<void>();
      final h = await _pumpReview(tester, extractor: _GatedExtractor(gate.future), settle: false);
      expect(find.text('Review Medical Record'), findsOneWidget);
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(discardTitle), findsNothing);
      expect(h.popResult, isFalse);
      gate.complete();
      await tester.pumpAndSettle();
    });

    final saved = MedicalDocument(
      id: 9,
      type: DocumentType.labReport,
      title: 'Synthetic panel',
      documentDate: DateTime(2026, 9, 1),
      fileRef: 'saved.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 9, 1),
    );

    Future<_Harness> pumpEdit(WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _CapturingRepository();
      final h = _Harness(repo, _FakeExtractor());
      await tester.pumpWidget(AppScope(
        documents: repo,
        search: LocalDocumentSearch(repo),
        picker: const _NoDiscardPicker(),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => h.popResult = await Navigator.of(context)
                  .push<bool>(MaterialPageRoute(builder: (_) => ReviewDocumentScreen.edit(existing: saved))),
              child: const Text('Open edit'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open edit'));
      await tester.pumpAndSettle();
      return h;
    }

    testWidgets('edit: unchanged record closes without asking', (tester) async {
      final h = await pumpEdit(tester);
      await systemBack(tester);
      expect(find.text(discardTitle), findsNothing);
      expect(h.popResult, isFalse);
    });

    testWidgets('edit: a changed field asks first; Discard keeps the saved record unchanged', (tester) async {
      final h = await pumpEdit(tester);
      await tester.enterText(fieldLabelled('Doctor', type: TextFormField), 'Dr. Test Name');
      await tester.pumpAndSettle();
      await tapClose(tester);
      expect(find.text(discardTitle), findsOneWidget);
      expect(find.text('Your changes will not be saved.'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(h.popResult, isFalse);
      expect(h.repo.updates, isEmpty);
    });
  });

  group('several documents in one PDF', () {
    const hint =
        'This PDF may contain several documents. You can save it as one record, or add the pages separately later.';

    testWidgets('a scan of separate documents shows the hint and asks to check the type', (tester) async {
      await _pumpReview(tester, extractor: _FakeExtractor(pages: multiDocPages, method: ExtractionMethod.ocr));
      expect(find.text(hint), findsOneWidget);
      expect(
        find.textContaining('This file seems to contain more than one document (prescription, consultation record)',
            findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Keep as Prescription'), findsOneWidget);
      expect(find.textContaining(RuleBasedMedicalExtractor.severalHospitalsReason, findRichText: true), findsOneWidget);
    });

    testWidgets('a single document shows no hint', (tester) async {
      await _pumpReview(tester, extractor: _FakeExtractor(pages: const [_labText, 'Page two of the same report']));
      expect(find.text(hint), findsNothing);
    });
  });

  for (final scale in [1.0, 1.6]) {
    testWidgets('review screen in Tamil at 360 dp, text ${scale}x: no overflow', (tester) async {
      await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: _ocrUnclearDoctorText, method: ExtractionMethod.ocr),
        size: const Size(360, 6000),
        textScale: scale,
        locale: AppLanguages.tamil,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('மருத்துவப் பதிவைச் சரிபார்'), findsOneWidget);
      expect(find.text('பதிவைச் சேமி'), findsOneWidget);
      expect(find.text('பரிசோதனை முடிவுகள்'), findsOneWidget);
      // Values read from the document stay as written.
      expect(find.text('Haemoglobin'), findsOneWidget);
      // The "Check this" chip and the pending bar are in Tamil.
      expect(find.text('சரிபாருங்கள்'), findsWidgets);
      expect(find.textContaining('சரிபார்க்க'), findsWidgets);
    });
  }

  group('discharge summary (v19)', () {
    final cardio = File('test/fixtures/synthetic_text/2024-06-24_discharge_summary_cardiology.txt').readAsStringSync();

    Future<void> chooseType(WidgetTester tester, String from, String to) async {
      await tester.ensureVisible(find.text(from).first);
      await tester.tap(find.text(from).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(to).last);
      await tester.pumpAndSettle();
    }

    testWidgets('sections follow the type picker; entered values survive a wrong and corrected type', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: cardio));
      expect(find.text('Clinical summary'), findsOneWidget);
      expect(find.text('Diagnoses'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'LBBB'), findsOneWidget);
      expect(find.text('Diagnosis (only if written in the document)'), findsNothing, reason: 'shown as a list');
      await tester.enterText(find.widgetWithText(TextFormField, 'CCU'), 'CCU 2');
      await tester.pump();

      await chooseType(tester, 'Discharge Summary', 'Prescription');
      expect(find.text('Clinical summary'), findsNothing);
      expect(find.text('Diagnoses'), findsNothing);
      expect(find.text('Diagnosis (only if written in the document)'), findsOneWidget);

      await chooseType(tester, 'Prescription', 'Discharge Summary');
      expect(find.text('Clinical summary'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'CCU 2'), findsOneWidget, reason: 'the edit is kept');
      expect(find.widgetWithText(TextFormField, 'LBBB'), findsOneWidget);

      await tester.ensureVisible(find.text('Save Record'));
      await _tapSave(tester);
      final m = h.repo.imports.single;
      expect(m.type, DocumentType.dischargeSummary);
      expect(m.discharge!.ward, 'CCU 2');
      expect(m.discharge!.admissionDate, DateTime(2024, 6, 20));
      expect(m.discharge!.dischargeDate, DateTime(2024, 6, 24));
      expect([for (final i in m.discharge!.items) if (i.kind == DischargeItemKind.diagnosis) i.text],
          ['Coronary artery disease', 'LBBB', 'Type 2 diabetes mellitus', 'Hypertension']);
      expect(m.diagnosis, 'Coronary artery disease\nLBBB\nType 2 diabetes mellitus\nHypertension');
      expect(m.doctor, 'Dr. Synthia Rao');
    });

    testWidgets('another type saves no discharge details', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: cardio));
      await chooseType(tester, 'Discharge Summary', 'Other');
      await tester.ensureVisible(find.text('Save Record'));
      await _tapSave(tester);
      expect(h.repo.imports.single.discharge, isNull);
    });

    testWidgets('list items can be added and removed; missing optional parts do not block saving', (tester) async {
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: 'Testville Hospital\nDISCHARGE SUMMARY\nPatient Name: Synthetic Person\n'
            'DOA: 13.02.2026\nDOD: 15.02.2026\nDiagnosis: Viral fever'),
      );
      expect(find.text('Clinical summary'), findsOneWidget);
      await tester.ensureVisible(find.text('Add procedure'));
      await tester.tap(find.text('Add procedure'));
      await tester.pumpAndSettle();
      // The label sits above its box: the field in the same column.
      await tester.enterText(
          find.descendant(
              of: find.ancestor(of: find.text('As written').last, matching: find.byType(Column)).first,
              matching: find.byType(TextFormField)),
          'Synthetic procedure');
      await tester.ensureVisible(find.text('Add instruction'));
      await tester.tap(find.text('Add instruction'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove Instruction 1'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Record'));
      await _tapSave(tester);
      final d = h.repo.imports.single.discharge!;
      expect(d.items.map((i) => (i.kind, i.text)), [
        (DischargeItemKind.diagnosis, 'Viral fever'),
        (DischargeItemKind.procedure, 'Synthetic procedure'),
      ]);
      expect((d.ward, d.vitals), (null, null));
    });

    testWidgets('reading again with cloud AI keeps what the person edited or confirmed', (tester) async {
      final cloud = _FakeCloudReader()
        ..imageReply = const {
          'document_type': {'status': 'FOUND', 'value': 'discharge_summary'},
          'hospital': {'status': 'FOUND', 'value': 'Cloud Test Clinic', 'evidence': 'Cloud Test Clinic'},
          'department': {'status': 'FOUND', 'value': 'Cloud Department', 'evidence': 'Cloud Department'},
        };
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: cardio, method: ExtractionMethod.ocr),
        cloudReader: cloud,
      );
      await tester.enterText(find.widgetWithText(TextFormField, 'CCU'), 'CCU (edited)');
      await tester.enterText(find.widgetWithText(TextFormField, 'Cardiology'), 'Cardiology (edited)');
      await tester.enterText(find.widgetWithText(TextFormField, 'LBBB'), 'LBBB (edited)');
      await tester.pump();

      await tester.ensureVisible(find.text('Read handwriting with cloud AI'));
      await tester.tap(find.text('Read handwriting with cloud AI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();
      expect(cloud.images, hasLength(1));

      expect(find.widgetWithText(TextFormField, 'Cardiology (edited)'), findsOneWidget, reason: 'edited: kept');
      expect(find.widgetWithText(TextFormField, 'Cloud Department'), findsNothing);
      expect(find.widgetWithText(TextFormField, 'CCU (edited)'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'LBBB (edited)'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Cloud Test Clinic'), findsOneWidget, reason: 'untouched: newly read');
      expect(h.repo.imports, isEmpty, reason: 'never saved automatically');
    });

    for (final (name, locale) in [('English', AppLanguages.english), ('Tamil', AppLanguages.tamil)]) {
      testWidgets('$name: 360 dp wide at 1.6x text does not overflow', (tester) async {
        await _pumpReview(
          tester,
          extractor: _FakeExtractor(text: cardio, method: ExtractionMethod.ocr),
          textScale: 1.6,
          size: const Size(360, 12000),
          locale: locale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('other details found', () {
    const text = 'SYNTHETIC TEST DATA\nTestvale Chest Hospital Empowering Every Breath\n'
        '12 Sample Salai, Fictional Nagar, TN - 603100 Ph: 044 2222 3333\nPRESCRIPTION Caring for Life\n'
        'Patient Name: Synthetic Person\nDate: 25/03/2026\nHOSP NO: 0900123456\nUHID: SYN-UHID-1\n'
        'Blood Group: B+\nAllergies: NKDA\nRx\nTab Paracetamol 500 mg 1-0-1 x 3 days\n';

    for (final (name, locale) in [('English', AppLanguages.english), ('Tamil', AppLanguages.tamil)]) {
      testWidgets('$name at 360dp, 1.6x: shown and saved; excluded values never shown', (tester) async {
        final h = await _pumpReview(
          tester,
          extractor: _FakeExtractor(text: text),
          textScale: 1.6,
          size: const Size(360, 9000),
          locale: locale,
        );
        expect(tester.takeException(), isNull);
        final l = currentL10n;
        expect(find.text(l.odOtherDetails), findsWidgets);
        expect(find.widgetWithText(TextFormField, 'B+'), findsOneWidget);
        expect(find.widgetWithText(TextFormField, 'NKDA'), findsOneWidget);
        for (final hidden in ['0900123456', 'SYN-UHID-1', 'Empowering', 'Caring for Life', '2222']) {
          expect(find.textContaining(hidden), findsNothing, reason: hidden);
        }
        expect(find.widgetWithText(TextFormField, 'Testvale Chest Hospital'), findsOneWidget);
        final add = find.text(l.odAdd);
        await tester.ensureVisible(add);
        expect(tester.getSize(find.ancestor(of: add, matching: find.bySubtype<ButtonStyleButton>()).first).height,
            greaterThanOrEqualTo(48));
        await tester.ensureVisible(find.text(l.rvSaveRecord));
        await tester.tap(find.text(l.rvSaveRecord));
        await tester.pumpAndSettle();
        final m = h.repo.imports.single;
        expect(m.otherDetails.map((o) => (o.label, o.value)), [('Blood Group', 'B+'), ('Allergies', 'NKDA')]);
        expect(m.title, isNot(contains('Caring')));
        expect(m.hospital, 'Testvale Chest Hospital');
      });
    }

    testWidgets('a detail can be removed before saving', (tester) async {
      final h = await _pumpReview(tester, extractor: _FakeExtractor(text: text));
      await tester.ensureVisible(find.byTooltip('Remove Blood Group'));
      await tester.tap(find.byTooltip('Remove Blood Group'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Record'));
      await _tapSave(tester);
      expect(h.repo.imports.single.otherDetails.map((o) => o.label), ['Allergies']);
    });

    testWidgets('reading again with cloud AI keeps the edited other details', (tester) async {
      final cloud = _FakeCloudReader()
        ..imageReply = const {
          'document_type': {'status': 'FOUND', 'value': 'prescription'},
          'hospital': {'status': 'FOUND', 'value': 'Cloud Test Clinic', 'evidence': 'Cloud Test Clinic'},
        };
      final h = await _pumpReview(
        tester,
        extractor: _FakeExtractor(text: text, method: ExtractionMethod.ocr),
        cloudReader: cloud,
      );
      await tester.enterText(find.widgetWithText(TextFormField, 'NKDA'), 'Penicillin');
      await tester.pump();
      await tester.ensureVisible(find.text('Read handwriting with cloud AI'));
      await tester.tap(find.text('Read handwriting with cloud AI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send photo'));
      await tester.pumpAndSettle();
      expect(cloud.images, hasLength(1));
      expect(find.widgetWithText(TextFormField, 'Penicillin'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'B+'), findsOneWidget);
      expect(find.textContaining('0900123456'), findsNothing);
      expect(h.repo.imports, isEmpty);
    });
  });

  group('developer options: Show read text', () {
    Future<DeveloperSettings> developer({required bool on}) async {
      final store = MemorySecretStore();
      if (on) store.values[DeveloperSettings.key] = 'true';
      final settings = DeveloperSettings(store);
      await settings.load();
      return settings;
    }

    testWidgets('off: the Details expander has no "Show read text"', (tester) async {
      await _pumpReview(tester, extractor: _FakeExtractor(text: _labText), developer: await developer(on: false));
      await _openDetails(tester);
      expect(find.text('Show read text'), findsNothing);
    });

    testWidgets('on: Details opens the raw text exactly as the extractor read it', (tester) async {
      await _pumpReview(
        tester,
        extractor: _FakeExtractor(pages: [_labText, 'Page two line'], method: ExtractionMethod.ocr),
        developer: await developer(on: true),
      );
      await _openDetails(tester);
      await tester.tap(find.text('Show read text'));
      await tester.pumpAndSettle();
      expect(find.byType(ReadTextScreen), findsOneWidget);
      expect(find.textContaining('Developer view'), findsOneWidget);
      expect(find.text('Method: OCR'), findsOneWidget);
      expect(find.text('Doctor: Dr. Test Name'), findsOneWidget);
      expect(find.text('Page two line'), findsOneWidget);
      expect(find.text('Page 1'), findsOneWidget);
      expect(find.text('Page 2'), findsOneWidget);
    });
  });
}

/// Reading that finishes only when [gate] completes.
class _GatedExtractor extends _FakeExtractor {
  _GatedExtractor(this.gate);

  final Future<void> gate;

  @override
  Future<TextExtractionResult> extract(
    String path,
    DocumentFileKind kind, {
    void Function(String status)? onProgress,
  }) async {
    await gate;
    return const TextExtractionResult(text: _labText, method: ExtractionMethod.pdfText, pageCount: 1);
  }
}
