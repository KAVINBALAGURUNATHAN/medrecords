import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/app_scope.dart';
import 'package:medrecords/core/config/app_features.dart';
import 'package:medrecords/core/theme/app_theme.dart';
import 'package:medrecords/core/utils/app_clock.dart';
import 'package:medrecords/features/documents/data/document_picker.dart';
import 'package:medrecords/features/documents/data/local_document_search.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_reading_records.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/verification_status.dart';
import 'package:medrecords/features/processing/application/document_processing_service.dart';
import 'package:medrecords/features/processing/application/document_reading_consent.dart';
import 'package:medrecords/features/processing/application/document_reading_job.dart';
import 'package:medrecords/features/processing/domain/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/processing/domain/type_and_date_reading.dart';
import 'package:medrecords/features/processing/domain/verification/independent_pages.dart';
import 'package:medrecords/features/timeline/presentation/timeline_screen.dart';
import 'package:medrecords/l10n/l10n.dart';

import 'ui_flow_test.dart' show FakePicker, FakeRepository;

/// A reply as the backend sends it, with values that must never be kept
/// (synthetic).
Map<String, Object?> _reply({
  Object? type = const {'status': 'FOUND', 'value': 'lab_report'},
  Object? date = const {'status': 'FOUND', 'value': '2026-03-12', 'evidence': 'Collected on: 12/03/2026'},
  Object? label = const {'status': 'FOUND', 'value': 'Collected on', 'evidence': 'Collected on'},
}) =>
    {
      'document_type': type,
      'document_date': date,
      'date_label': label,
      'patient': {'status': 'FOUND', 'value': 'Synthetic Patient', 'evidence': 'Name: Synthetic Patient'},
      'doctor': {'status': 'FOUND', 'value': 'Dr. Synthetic', 'evidence': 'Dr. Synthetic'},
      'hospital': {'status': 'FOUND', 'value': 'Synthetic Hospital', 'evidence': 'Synthetic Hospital'},
      'lab_results': [
        {'test_name': 'Haemoglobin', 'value': '13.1', 'unit': 'g/dL', 'evidence': 'Haemoglobin 13.1', 'status': 'FOUND'},
      ],
      'medicines': const [],
    };

final _today = DateTime(2026, 10, 2);

MedicalDocument _waiting(int id, {DocumentType type = DocumentType.other, DateTime? date}) => MedicalDocument(
      id: id,
      type: type,
      title: type.label,
      fileRef: 'doc_$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 9, 30),
      documentDate: date,
      verificationStatus: DocumentVerificationStatus.pending,
    );

MedicalDocument _withOwner(MedicalDocument d, int personId) => MedicalDocument(
      id: d.id,
      type: d.type,
      title: d.title,
      fileRef: d.fileRef,
      fileKind: d.fileKind,
      createdAt: d.createdAt,
      personId: personId,
      verificationStatus: d.verificationStatus,
    );

class _Reader implements TypeDateReader {
  Map<String, Object?> reply = _reply();
  Object? error;
  int calls = 0;
  final sent = <int>[];

  @override
  Future<CloudReadResult> readTypeAndDate(List<CloudPage> pages) async {
    calls++;
    sent.add(pages.length);
    if (error case final e?) throw e;
    return CloudReadResult(provider: 'test', model: 'test', reply: reply);
  }
}

class _Redact implements RedactedPageSource {
  final paths = <String>[];
  int pages = 1;

  @override
  Future<List<RedactedPage>> prepare({
    required String path,
    required DocumentFileKind kind,
    List<String> morePaths = const [],
    required TextExtractionResult extraction,
  }) async {
    paths.addAll([path, ...morePaths]);
    return [
      for (var i = 0; i < pages; i++)
        RedactedPage(CloudPage(Uint8List.fromList([1, 2, 3]), 'image/jpeg'), masks: 0, ocrRows: 0),
    ];
  }
}

/// Saved records for the job, in memory; [saveTypeAndDate] follows the
/// repository's rules and lets the list hear the change.
class _Records extends FakeRepository implements DocumentReadingRecords {
  _Records(super.docs);

  final saves = <(int, DocumentType?, DateTime?, DocumentDateKind?)>[];
  final savedNames = <String?>[];
  final imported = <NewDocumentMetadata>[];
  final _changed = StreamController<void>.broadcast();

  @override
  Stream<List<MedicalDocument>> watchAll() async* {
    yield List.of(docs);
    await for (final _ in _changed.stream) {
      yield List.of(docs);
    }
  }

  @override
  Future<MedicalDocument> importDocument({required String sourcePath, required NewDocumentMetadata metadata}) async {
    imported.add(metadata);
    final d = _waiting(100 + imported.length);
    docs.add(d);
    _changed.add(null);
    return d;
  }

  @override
  Future<List<MedicalDocument>> awaitingReading() async => [for (final d in docs) if (DocumentReadingJob.waiting(d)) d];

  @override
  Future<Uint8List> readPage(DocumentPage page) async => Uint8List.fromList([9, 9, 9]);

  @override
  Future<void> saveTypeAndDate(
    int documentId, {
    DocumentType? type,
    DateTime? date,
    DocumentDateKind? dateKind,
    String? patientName,
  }) async {
    saves.add((documentId, type, date, dateKind));
    savedNames.add(patientName);
    final i = docs.indexWhere((d) => d.id == documentId);
    final d = docs[i];
    final setType = type != null && d.type == DocumentType.other;
    docs[i] = MedicalDocument(
      id: d.id,
      type: setType ? type : d.type,
      title: setType ? type.label : d.title,
      fileRef: d.fileRef,
      fileKind: d.fileKind,
      createdAt: d.createdAt,
      documentDate: d.documentDate ?? date,
      documentDateKind: d.documentDate == null ? dateKind : d.documentDateKind,
      extractionEngine: ExtractionEngine.cloudAi,
      verificationStatus: DocumentVerificationStatus.cloudChecked,
      // As the repository: the name only when none is stored; the person
      // is never changed by reading.
      personId: d.personId,
      patientName: d.patientName ?? patientName,
    );
    _changed.add(null);
  }
}

void main() {
  group('what is kept from the reply', () {
    test('a stated type and a printed date, nothing else', () {
      final r = typeAndDateFromReply(_reply(), today: _today);
      expect(r.type, DocumentType.labReport);
      expect(r.date, DateTime(2026, 3, 12));
      expect(r.dateKind, DocumentDateKind.collection);
    });

    test('the printed patient name only when FOUND and not blank', () {
      Map<String, Object?> named(Object? n) => _reply()..['patient_name'] = n;
      expect(typeAndDateFromReply(named({'status': 'FOUND', 'value': '  Asha   Kumar '}), today: _today).patientName,
          'Asha Kumar');
      for (final n in [
        {'status': 'UNCERTAIN', 'value': 'Asha Kumar'},
        {'status': 'FOUND', 'value': '  '},
        {'status': 'FOUND', 'value': null},
        'Asha Kumar',
        null,
      ]) {
        expect(typeAndDateFromReply(named(n), today: _today).patientName, isNull, reason: '$n');
      }
      // The old "patient" field of the full reading is never used.
      expect(typeAndDateFromReply(_reply(), today: _today).patientName, isNull);
    });

    test('an uncertain or "other" type stays Other', () {
      expect(typeAndDateFromReply(_reply(type: {'status': 'UNCERTAIN', 'value': 'prescription'}), today: _today).type,
          isNull);
      expect(typeAndDateFromReply(_reply(type: {'status': 'FOUND', 'value': 'other'}), today: _today).type, isNull);
      expect(typeAndDateFromReply(_reply(type: {'status': 'FOUND', 'value': 'x-ray report'}), today: _today).type, isNull);
      expect(typeAndDateFromReply(_reply(type: null), today: _today).type, isNull);
    });

    test('no printed date, an unsure one, or one without its text: Date not known', () {
      for (final date in [
        {'status': 'MISSING', 'value': null, 'evidence': null},
        {'status': 'UNCERTAIN', 'value': '2026-03-12', 'evidence': '12/03/2026'},
        {'status': 'FOUND', 'value': '2026-03-12', 'evidence': null},
        {'status': 'FOUND', 'value': '2026-03-12', 'evidence': 'March'},
        {'status': 'FOUND', 'value': '12-03-2026', 'evidence': '12/03/2026'},
        {'status': 'FOUND', 'value': '2026-02-30', 'evidence': '30/02/2026'},
        {'status': 'FOUND', 'value': '2026-12-01', 'evidence': '01/12/2026'}, // after today
      ]) {
        expect(typeAndDateFromReply(_reply(date: date), today: _today).date, isNull, reason: '$date');
      }
    });

    test('a discharge summary without a document date takes its printed discharge date', () {
      final reply = _reply(
        type: {'status': 'FOUND', 'value': 'discharge_summary'},
        date: {'status': 'MISSING', 'value': null, 'evidence': null},
      )..['discharge'] = {
          'discharge_date': {'status': 'FOUND', 'value': '2026-06-20', 'evidence': 'Date of discharge: 20.06.2026'},
        };
      final r = typeAndDateFromReply(reply, today: _today);
      expect(r.type, DocumentType.dischargeSummary);
      expect(r.date, DateTime(2026, 6, 20));
      expect(r.dateKind, DocumentDateKind.discharge);
    });
  });

  group('background reading', () {
    late Directory tmp;
    setUp(() async => tmp = await Directory.systemTemp.createTemp('reading_test'));
    tearDown(() async => tmp.delete(recursive: true));

    DocumentReadingJob job(
      _Records records,
      _Reader reader, {
      bool agreed = true,
      _Redact? redact,
      Timer Function(Duration, void Function())? startTimer,
    }) =>
        DocumentReadingJob(
          records: records,
          reader: reader,
          redactedPages: redact ?? _Redact(),
          consent: DocumentReadingConsent.memory(agreed: agreed),
          tempDir: () async => tmp,
          startTimer: startTimer,
        );

    test('sends only the first two pages', () async {
      final records = _Records([_waiting(1)]);
      final reader = _Reader();
      await job(records, reader, redact: _Redact()..pages = 5).run();
      expect(reader.sent, [2]);
    });

    test('a failure is retried by a timer while the app is open, at most four times', () async {
      final records = _Records([_waiting(1)]);
      final reader = _Reader()..error = const LlmException('synthetic');
      final waits = <Duration>[];
      void Function()? fire;
      final start = appNow();
      var now = start;
      debugAppClockOverride = Clock(() => now);
      addTearDown(() => debugAppClockOverride = Clock.fixed(start));
      final j = job(records, reader, startTimer: (d, cb) {
        waits.add(d);
        fire = cb;
        return Timer(const Duration(days: 1), () {});
      });
      addTearDown(j.dispose);
      await j.run();
      expect(waits, [const Duration(minutes: 1)]);
      for (final minutes in [1, 4, 16]) {
        now = now.add(Duration(minutes: minutes));
        final before = waits.length;
        fire!();
        // Done when the next retry is scheduled, or after the last try.
        await _until(() => waits.length > before || reader.calls == 4);
      }
      expect(reader.calls, 4);
      expect(waits, [const Duration(minutes: 1), const Duration(minutes: 4), const Duration(minutes: 16)]);
      expect(j.stateOf(records.docs.single), DocumentReadingState.retryLater);

      reader.error = null;
      expect(await j.run(), 0, reason: 'no more tries this session');
    });

    test('a retry that succeeds stores the type and date and stops the timer', () async {
      final records = _Records([_waiting(1)]);
      final reader = _Reader()..error = const LlmException('synthetic');
      void Function()? fire;
      var timers = 0;
      final start = appNow();
      var now = start;
      debugAppClockOverride = Clock(() => now);
      addTearDown(() => debugAppClockOverride = Clock.fixed(start));
      final j = job(records, reader, startTimer: (d, cb) {
        timers++;
        fire = cb;
        return Timer(const Duration(days: 1), () {});
      });
      addTearDown(j.dispose);
      await j.run();
      reader.error = null;
      now = now.add(const Duration(minutes: 1));
      fire!();
      await _until(() => records.saves.isNotEmpty);
      expect(records.saves.single.$2, DocumentType.labReport);
      expect(timers, 1);
    });

    test('stores only the type and date, and deletes the decrypted copies', () async {
      final records = _Records([_waiting(1)]);
      final reader = _Reader();
      final redact = _Redact();
      expect(await job(records, reader, redact: redact).run(), 1);
      expect(records.saves.single, (1, DocumentType.labReport, DateTime(2026, 3, 12), DocumentDateKind.collection));
      final saved = records.docs.single;
      expect(saved.doctor, isNull);
      expect(saved.hospital, isNull);
      expect(saved.patientName, isNull);
      expect(saved.labResults, isEmpty);
      expect(saved.extractedText, isNull);
      expect(redact.paths, hasLength(1));
      expect(tmp.listSync(), isEmpty, reason: 'decrypted copies are deleted');
    });

    test('a printed name is stored for confirmation; the record stays Unassigned or with its person', () async {
      final records = _Records([_waiting(1), _withOwner(_waiting(2), 7)]);
      final reader = _Reader()..reply = (_reply()..['patient_name'] = {'status': 'FOUND', 'value': 'Asha Kumar'});
      expect(await job(records, reader).run(), 2);
      expect(records.savedNames, ['Asha Kumar', 'Asha Kumar']);
      expect(records.docs[0].patientName, 'Asha Kumar');
      expect(records.docs[0].personId, isNull, reason: 'reading never assigns');
      expect(records.docs[1].personId, 7, reason: 'reading never moves a record');
    });

    test('not sure of anything: marked read, still Other and Date not known', () async {
      final records = _Records([_waiting(1)]);
      final reader = _Reader()
        ..reply = _reply(
          type: {'status': 'UNCERTAIN', 'value': 'other'},
          date: {'status': 'MISSING', 'value': null, 'evidence': null},
        );
      await job(records, reader).run();
      expect(records.saves.single, (1, null, null, null));
      expect(records.docs.single.type, DocumentType.other);
      expect(records.docs.single.documentDate, isNull);
    });

    test('declined, or no cloud service: nothing is sent', () async {
      final records = _Records([_waiting(1)]);
      final reader = _Reader();
      expect(await job(records, reader, agreed: false).run(), 0);
      final noCloud = DocumentReadingJob(
        records: records,
        reader: null,
        redactedPages: null,
        consent: DocumentReadingConsent.memory(agreed: true),
        tempDir: () async => tmp,
      );
      expect(await noCloud.run(), 0);
      expect(reader.calls, 0);
      expect(records.saves, isEmpty);
    });

    test('a failure stores nothing and is tried again later', () async {
      final records = _Records([_waiting(1)]);
      final reader = _Reader()..error = const LlmException('synthetic');
      final j = job(records, reader);
      expect(await j.run(), 0);
      expect(records.saves, isEmpty);
      expect(j.stateOf(records.docs.single), DocumentReadingState.retryLater);
      expect(tmp.listSync(), isEmpty);
      // Backoff: not again straight away.
      await j.run();
      expect(reader.calls, 1);
    });

    test('records already read are not sent again', () async {
      final read = _waiting(1);
      final records = _Records([
        MedicalDocument(
          id: read.id,
          type: DocumentType.prescription,
          title: 'Prescription',
          fileRef: read.fileRef,
          fileKind: read.fileKind,
          createdAt: read.createdAt,
          extractionEngine: ExtractionEngine.cloudAi,
          verificationStatus: DocumentVerificationStatus.cloudChecked,
        ),
      ]);
      final reader = _Reader();
      expect(await job(records, reader).run(), 0);
      expect(reader.calls, 0);
    });
  });

  group('record card', () {
    setUp(() => AppFeatures.fileOnlyRecords = true);
    tearDown(() => AppFeatures.fileOnlyRecords = false);

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<_Records> pump(WidgetTester tester, DocumentReadingJob Function(_Records) job,
        {List<MedicalDocument>? docs, DocumentPicker? picker}) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final records = _Records(docs ?? [_waiting(1)]);
      await tester.pumpWidget(AppScope(
        documents: records,
        search: LocalDocumentSearch(records),
        picker: picker ?? const DocumentPicker(),
        documentReading: job(records),
        processing: DocumentProcessingService(
          textExtractor: _NoExtractor(),
          documents: records,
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
      await settle(tester);
      return records;
    }

    testWidgets('shows "Reading…" and then the type and date read, marked AI-read', (tester) async {
      late DocumentReadingJob j;
      final reader = _Reader();
      final records = await pump(
        tester,
        (r) => j = DocumentReadingJob(
          records: r,
          reader: reader,
          redactedPages: _Redact(),
          consent: DocumentReadingConsent.memory(agreed: true),
          tempDir: () async => Directory.systemTemp,
        ),
      );
      expect(find.text('Other'), findsOneWidget);
      expect(find.text('Date not known'), findsWidgets);
      expect(find.text('Reading type and date… This can take a minute or two.'), findsOneWidget);

      await tester.runAsync(() => j.run());
      await settle(tester);

      expect(records.saves, hasLength(1));
      expect(find.text('Lab Report'), findsOneWidget);
      expect(find.textContaining('12 March 2026'), findsOneWidget);
      expect(find.text('AI-read'), findsOneWidget);
      expect(find.text('Reading type and date… This can take a minute or two.'), findsNothing);
      for (final hidden in ['Synthetic Patient', 'Dr. Synthetic', 'Synthetic Hospital', 'Haemoglobin']) {
        expect(find.textContaining(hidden), findsNothing, reason: hidden);
      }
    });

    testWidgets('declined: no reading status, the card stays Other', (tester) async {
      await pump(
        tester,
        (r) => DocumentReadingJob(
          records: r,
          reader: _Reader(),
          redactedPages: _Redact(),
          consent: DocumentReadingConsent.memory(agreed: false),
          tempDir: () async => Directory.systemTemp,
        ),
      );
      expect(find.text('Other'), findsOneWidget);
      expect(find.text('Reading type and date… This can take a minute or two.'), findsNothing);
    });

    testWidgets('a new upload waits for reading and starts it', (tester) async {
      final picker = FakePicker();
      final reader = _Reader()..error = const LlmException('synthetic'); // keeps it waiting
      final records = await pump(
        tester,
        (r) => DocumentReadingJob(
          records: r,
          reader: reader,
          redactedPages: _Redact(),
          consent: DocumentReadingConsent.memory(agreed: true),
          tempDir: () async => Directory.systemTemp,
        ),
        docs: [
          MedicalDocument(
            id: 1,
            type: DocumentType.prescription,
            title: 'Prescription',
            fileRef: 'read.pdf',
            fileKind: DocumentFileKind.pdf,
            createdAt: DateTime(2026, 9, 1),
            extractionEngine: ExtractionEngine.cloudAi,
            verificationStatus: DocumentVerificationStatus.cloudChecked,
          ),
        ],
        picker: picker,
      );
      await tester.tap(find.byType(FloatingActionButton));
      await settle(tester);
      await tester.tap(find.textContaining('Choose PDF'));
      await tester.pump();
      picker.next.complete(PickedDocument.ownedCopy('/cache/synthetic.pdf', DocumentFileKind.pdf));
      await settle(tester);
      expect(records.imported.single.verificationStatus, DocumentVerificationStatus.pending);
      expect(records.imported.single.type, DocumentType.other);
      expect(records.imported.single.documentDate, isNull);
    });
  });
}

class _NoExtractor implements DocumentTextExtractor {
  @override
  Future<TextExtractionResult> extract(String path, DocumentFileKind kind, {void Function(String status)? onProgress}) =>
      throw StateError('nothing is read on the phone');
}

/// Waits (real time: the job writes and deletes real temp files) until
/// [done], at most two seconds.
Future<void> _until(bool Function() done) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  await Future<void>.delayed(const Duration(milliseconds: 20));
}
