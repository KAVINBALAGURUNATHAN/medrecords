import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/document_date_kind.dart';
import 'package:medrecords/features/documents/domain/document_reading_records.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/verification_status.dart';
import 'package:medrecords/features/processing/application/document_reading_consent.dart';
import 'package:medrecords/features/processing/application/document_reading_job.dart';
import 'package:medrecords/features/processing/domain/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/full_reading_records.dart';
import 'package:medrecords/features/processing/domain/instruction_reading.dart';
import 'package:medrecords/features/processing/domain/llm_client.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/processing/domain/verification/independent_pages.dart';

/// Background full reading. Synthetic data only.

Map<String, Object?> _med(String name, {String? frequency, String context = 'new', int page = 1, String? state}) => {
      'state': state ?? 'FOUND',
      'name': name,
      'strength': null,
      'frequency': frequency,
      'duration': null,
      'route': null,
      'context': context,
      'page': page,
      'evidence': '$name ${frequency ?? ''}'.trim(),
      'needs_review': false,
    };

Map<String, Object?> _reply({
  List<Map<String, Object?>> medicines = const [],
  Map<String, Object?>? followUp,
  List<Map<String, Object?>> instructions = const [],
  List<Map<String, Object?>> precautions = const [],
}) =>
    {
      'medicines': medicines,
      'follow_up': followUp ?? {'required': 'NOT_MENTIONED'},
      'instructions': instructions,
      'return_precautions': precautions,
    };

MedicalDocument _read(int id) => MedicalDocument(
      id: id,
      type: DocumentType.dischargeSummary,
      title: 'Discharge Summary',
      fileRef: 'doc_$id.pdf',
      fileKind: DocumentFileKind.pdf,
      createdAt: DateTime(2026, 9, 30),
      extractionEngine: ExtractionEngine.cloudAi,
      verificationStatus: DocumentVerificationStatus.cloudChecked,
    );

class _Records implements DocumentReadingRecords, FullReadingRecords {
  _Records(this.docs);

  final List<MedicalDocument> docs;
  final saved = <int, List<DocumentFinding>>{};
  final savedPages = <int, int>{};
  final states = <int, ReadingRunState>{};
  final attempts = <int, int>{};
  final statesSeen = <ReadingRunState>[];

  @override
  Future<List<MedicalDocument>> awaitingReading() async => const [];

  @override
  Future<MedicalDocument?> findById(int id) async => docs.where((d) => d.id == id).firstOrNull;

  @override
  Future<Uint8List> readPage(DocumentPage page) async => Uint8List.fromList([9, 9, 9]);

  @override
  Future<void> saveTypeAndDate(int documentId,
          {DocumentType? type, DateTime? date, DocumentDateKind? dateKind, String? patientName}) async =>
      fail('the full reading never saves type or date');

  @override
  Future<List<MedicalDocument>> awaitingFullReading({required int maxAttempts}) async => [
        for (final d in docs)
          if (states[d.id] != ReadingRunState.done && (attempts[d.id] ?? 0) < maxAttempts) d,
      ];

  @override
  Future<void> markReadingProcessing(int documentId) async {
    states[documentId] = ReadingRunState.processing;
    statesSeen.add(ReadingRunState.processing);
  }

  @override
  Future<void> saveFindings(int documentId, List<DocumentFinding> findings, {required int pages, String? model}) async {
    saved[documentId] = findings;
    savedPages[documentId] = pages;
    states[documentId] = ReadingRunState.done;
  }

  @override
  Future<void> markReadingFailed(int documentId, String errorCode) async {
    states[documentId] = ReadingRunState.failed;
    attempts[documentId] = (attempts[documentId] ?? 0) + 1;
  }

  @override
  Future<ReadingRunState?> readingStateOf(int documentId) async => states[documentId];

  @override
  Future<List<DocumentFinding>> findingsOf(int documentId) async => saved[documentId] ?? const [];
}

class _Pages implements RedactedPageSource {
  _Pages(this.count);
  int count;

  @override
  Future<List<RedactedPage>> prepare({
    required String path,
    required DocumentFileKind kind,
    List<String> morePaths = const [],
    required TextExtractionResult extraction,
  }) async =>
      [
        for (var i = 0; i < count; i++)
          RedactedPage(CloudPage(Uint8List.fromList([i]), 'image/jpeg'), masks: 0, ocrRows: 0),
      ];
}

class _Instructions implements InstructionReader {
  _Instructions(this.replies);

  /// One reply per batch, in order; the last is repeated.
  final List<Map<String, Object?>> replies;
  final sent = <List<int>>[];
  Object? error;

  @override
  Future<CloudReadResult> readInstructions(List<CloudPage> pages) async {
    sent.add([for (final p in pages) p.bytes.single]);
    if (error case final e?) throw e;
    final i = sent.length - 1;
    return CloudReadResult(provider: 'test', model: 'fake-model', reply: replies[i < replies.length ? i : replies.length - 1]);
  }
}

class _NoTypeDate implements TypeDateReader {
  @override
  Future<CloudReadResult> readTypeAndDate(List<CloudPage> pages) async => fail('nothing waits for type and date');
}

void main() {
  group('reply mapping', () {
    test('states, context and page are kept; nothing is invented', () {
      final f = findingsFromReply(
        _reply(
          medicines: [
            _med('Synthocillin', frequency: '1-0-1'),
            _med('Oldamine', context: 'historical', page: 2),
            _med('Mystery', context: 'sometimes', state: 'MAYBE'),
            {'state': 'FOUND', 'name': ' ', 'evidence': 'x'},
          ],
          instructions: [
            {'state': 'FOUND', 'kind': 'wound_care', 'text': 'Keep dry', 'page': 1, 'evidence': 'Keep dry'},
            {'state': 'FOUND', 'kind': 'yoga', 'text': 'Walk', 'page': 1, 'evidence': 'Walk', 'needs_review': true},
          ],
          precautions: [
            {'state': 'UNCLEAR', 'text': 'fever', 'page': 1, 'evidence': 'if fever'},
          ],
        ),
      );
      final meds = f.where((x) => x.kind == FindingKind.medicine).toList();
      expect(meds.map((m) => m.name), ['Synthocillin', 'Oldamine', 'Mystery']);
      expect(meds[0].frequency, '1-0-1');
      expect((meds[1].context, meds[1].frequency, meds[1].page), (MedicineContext.historical, null, 2));
      expect((meds[2].state, meds[2].context), (FindingState.unclear, MedicineContext.unknown));
      final follow = f.singleWhere((x) => x.kind == FindingKind.followUp);
      expect((follow.state, follow.followUpRequired), (FindingState.notMentioned, FindingState.notMentioned));
      expect(f.where((x) => x.kind == FindingKind.woundCare).single.text, 'Keep dry');
      final other = f.singleWhere((x) => x.kind == FindingKind.otherInstruction);
      expect((other.needsReview, other.reviewReason), (true, ReviewReason.ambiguous));
      expect(f.singleWhere((x) => x.kind == FindingKind.returnPrecaution).state, FindingState.unclear);
    });

    test('a follow-up said to be found without printed evidence is unclear', () {
      final f = findingsFromReply(_reply(followUp: {'required': 'FOUND', 'department': 'X'}));
      expect(f.single.state, FindingState.unclear);
    });

    test('14 pages are 3 batches; 25 pages are capped at 20', () {
      expect(readingBatches(14), [(0, 6), (6, 6), (12, 2)]);
      expect(readingBatches(1), [(0, 1)]);
      expect(readingBatches(7), [(0, 6), (6, 1)]);
      expect(readingBatches(25), [(0, 6), (6, 6), (12, 6), (18, 2)]);
    });

    test('merging shifts pages, flags a medicine read differently and conflicting follow-ups', () {
      final merged = mergeInstructionBatches([
        (0, _reply(medicines: [_med('Synthocillin', frequency: '1-0-1', page: 2)], followUp: {
          'required': 'FOUND', 'timing': 'after 1 week', 'page': 3, 'evidence': 'review after 1 week',
        })),
        (6, _reply(medicines: [_med('synthocillin', frequency: '0-0-1', page: 1), _med('Calmex', page: 4)], followUp: {
          'required': 'FOUND', 'timing': 'after 2 weeks', 'page': 1, 'evidence': 'review after 2 weeks',
        })),
      ]);
      final meds = merged.where((f) => f.kind == FindingKind.medicine).toList();
      expect(meds.map((m) => (m.name, m.page, m.needsReview)), [
        ('Synthocillin', 2, true),
        ('synthocillin', 7, true),
        ('Calmex', 10, false),
      ]);
      expect(meds.first.reviewReason, ReviewReason.conflict);
      final follow = merged.where((f) => f.kind == FindingKind.followUp).toList();
      expect(follow.map((f) => (f.page, f.needsReview, f.reviewReason)), [(3, true, ReviewReason.conflict), (7, true, ReviewReason.conflict)]);
    });

    test('no batch mentions a follow-up: one Not mentioned (never "not needed")', () {
      final merged = mergeInstructionBatches([(0, _reply()), (6, _reply())]);
      final follow = merged.where((f) => f.kind == FindingKind.followUp).toList();
      expect(follow.single.state, FindingState.notMentioned);
    });
  });

  group('the background job', () {
    late Directory tmp;
    setUp(() async => tmp = await Directory.systemTemp.createTemp('full_reading_test'));
    tearDown(() async => tmp.delete(recursive: true));

    DocumentReadingJob job(_Records records, _Instructions reader, _Pages pages, {bool agreed = true}) => DocumentReadingJob(
          records: records,
          reader: _NoTypeDate(),
          redactedPages: _Pages(1),
          consent: DocumentReadingConsent.memory(agreed: agreed),
          tempDir: () async => tmp,
          fullRecords: records,
          instructionReader: reader,
          fullPages: pages,
          startTimer: (_, _) => Timer(const Duration(days: 1), () {}),
        );

    test('14 pages go in 3 requests and the findings keep the record page numbers', () async {
      final records = _Records([_read(1)]);
      final reader = _Instructions([
        _reply(medicines: [_med('Alpha', page: 6)]),
        _reply(medicines: [_med('Beta', page: 1)]),
        _reply(medicines: [_med('Gamma', page: 2)]),
      ]);
      final j = job(records, reader, _Pages(14));
      await j.run();
      j.dispose();
      expect(reader.sent.map((b) => b.length), [6, 6, 2]);
      expect(reader.sent[1].first, 6); // the 7th page starts the second batch
      final meds = records.saved[1]!.where((f) => f.kind == FindingKind.medicine).toList();
      expect(meds.map((m) => (m.name, m.page)), [('Alpha', 6), ('Beta', 7), ('Gamma', 14)]);
      expect(records.savedPages[1], 14);
      expect(records.statesSeen, [ReadingRunState.processing]);
      expect(records.states[1], ReadingRunState.done);
      // Temp copies are gone.
      expect(tmp.listSync(), isEmpty);
    });

    test('a record of more than 20 pages: its first 20 are read', () async {
      final records = _Records([_read(1)]);
      final reader = _Instructions([_reply()]);
      final j = job(records, reader, _Pages(25));
      await j.run();
      j.dispose();
      expect(reader.sent.map((b) => b.length), [6, 6, 6, 2]);
      expect(records.savedPages[1], 20);
    });

    test('a failure stores no findings; the run is failed and tried again', () async {
      final records = _Records([_read(1)]);
      final reader = _Instructions([_reply()])..error = const LlmException('unavailable');
      final j = job(records, reader, _Pages(3));
      await j.run();
      expect(records.saved, isEmpty);
      expect(records.states[1], ReadingRunState.failed);
      expect(await records.awaitingFullReading(maxAttempts: DocumentReadingJob.maxFullAttempts), hasLength(1));
      j.dispose();
    });

    test('nothing is read without consent', () async {
      final records = _Records([_read(1)]);
      final reader = _Instructions([_reply()]);
      final j = job(records, reader, _Pages(3), agreed: false);
      await j.run();
      j.dispose();
      expect(reader.sent, isEmpty);
      expect(records.states, isEmpty);
    });
  });
}
