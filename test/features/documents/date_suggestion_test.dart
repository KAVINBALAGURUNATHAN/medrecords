import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/database/app_database.dart';
import 'package:medrecords/core/storage/local_document_file_store.dart';
import 'package:medrecords/features/documents/data/drift_document_repository.dart';
import 'package:medrecords/features/documents/domain/date_suggestion.dart';
import 'package:medrecords/features/documents/domain/document_type.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medical_document.dart';
import 'package:medrecords/features/documents/domain/verification_status.dart';
import 'package:medrecords/features/processing/application/document_reading_consent.dart';
import 'package:medrecords/features/processing/application/document_reading_job.dart';
import 'package:medrecords/features/processing/domain/cloud_document_reader.dart';
import 'package:medrecords/features/processing/domain/instruction_reading.dart';
import 'package:medrecords/features/processing/domain/text_extraction.dart';
import 'package:medrecords/features/processing/domain/type_and_date_reading.dart';
import 'package:medrecords/features/processing/domain/verification/independent_pages.dart';

/// Synthetic data only.
final _fakePdf = Uint8List.fromList('%PDF-1.4 synthetic test document'.codeUnits);

Map<String, Object?> _reply({Object? date, Object? suggestion}) => {
      'document_type': const {'status': 'FOUND', 'value': 'prescription'},
      'document_date': date ?? const {'status': 'UNCERTAIN', 'value': null, 'evidence': null},
      'date_label': const {'status': 'UNCERTAIN', 'value': null},
      'patient_name': const {'status': 'UNCERTAIN', 'value': null},
      'date_suggestion': suggestion,
    };

const _handwritten = {'value': '2025-11-25', 'evidence': '25/11/25', 'label': 'Date/Time', 'handwritten': true};

class _Reader implements TypeDateReader {
  Map<String, Object?> reply = _reply(suggestion: _handwritten);
  int calls = 0;

  @override
  Future<CloudReadResult> readTypeAndDate(List<CloudPage> pages) async {
    calls++;
    return CloudReadResult(provider: 'test', model: 'test', reply: reply);
  }
}

class _Pages implements RedactedPageSource {
  @override
  Future<List<RedactedPage>> prepare({
    required String path,
    required DocumentFileKind kind,
    List<String> morePaths = const [],
    required TextExtractionResult extraction,
  }) async =>
      [RedactedPage(CloudPage(Uint8List.fromList([1, 2, 3]), 'image/jpeg'), masks: 0, ocrRows: 0)];
}

void main() {
  late Directory tmp;
  late AppDatabase db;
  late DriftDocumentRepository repo;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('date_suggestion_test');
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftDocumentRepository(db, LocalDocumentFileStore(Directory('${tmp.path}/store')));
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  /// A file-only upload, waiting to be read ([read]: already read, no date).
  Future<int> upload(String name, {bool read = false}) async {
    final f = File('${tmp.path}/$name.pdf')..writeAsBytesSync([..._fakePdf, ...name.codeUnits]);
    final d = await repo.importDocument(
      sourcePath: f.path,
      metadata: NewDocumentMetadata(
        type: DocumentType.other,
        title: DocumentType.other.label,
        extractionSource: ExtractionSource.manual,
        verificationStatus: DocumentVerificationStatus.pending,
      ),
    );
    if (read) await repo.saveTypeAndDate(d.id, type: DocumentType.prescription);
    return d.id;
  }

  DocumentReadingJob job(_Reader reader) => DocumentReadingJob(
        records: repo,
        reader: reader,
        redactedPages: _Pages(),
        consent: DocumentReadingConsent.memory(agreed: true),
        tempDir: () async => tmp,
        dateSuggestions: repo,
        startTimer: (_, _) => _NoTimer(),
      );

  Future<DateTime?> dateOf(int id) async => (await repo.findById(id))!.documentDate;
  Future<Map<int, DateSuggestion>> pending() => repo.watchDateSuggestions().first;

  test('the reply mapping keeps a suggestion only without a read date', () {
    final today = DateTime(2026, 11, 8);
    final s = typeAndDateFromReply(_reply(suggestion: _handwritten), today: today);
    expect((s.date, s.suggestedDate, s.suggestionEvidence, s.suggestionHandwritten),
        (null, DateTime(2025, 11, 25), '25/11/25', true));
    // Ambiguous (no value) or in the future: nothing to suggest.
    expect(typeAndDateFromReply(_reply(suggestion: {'value': null, 'evidence': '05/06/24'}), today: today).suggestedDate, isNull);
    expect(typeAndDateFromReply(_reply(suggestion: {'value': '2027-01-01', 'evidence': '1/1/27'}), today: today).suggestedDate,
        isNull);
    final found = typeAndDateFromReply(
      _reply(date: const {'status': 'FOUND', 'value': '2026-03-12', 'evidence': 'Date: 12/03/2026'}, suggestion: _handwritten),
      today: today,
    );
    expect((found.date, found.suggestedDate), (DateTime(2026, 3, 12), null));
  });

  test('a new upload gets a pending suggestion and NO date until the user answers', () async {
    final id = await upload('a');
    await job(_Reader()).run();
    expect(await dateOf(id), isNull);
    final s = (await pending())[id]!;
    expect((s.date, s.evidence, s.handwritten), (DateTime(2025, 11, 25), '25/11/25', true));
  });

  test('Yes sets the record date; Change sets the chosen one; Not known keeps it unknown', () async {
    final yes = await upload('y'), change = await upload('c'), unknown = await upload('u');
    await job(_Reader()).run();
    final p = await pending();

    await repo.confirmDateSuggestion(p[yes]!.id, p[yes]!.date);
    expect(await dateOf(yes), DateTime(2025, 11, 25));

    await repo.confirmDateSuggestion(p[change]!.id, DateTime(2025, 11, 24));
    expect(await dateOf(change), DateTime(2025, 11, 24));

    await repo.dismissDateSuggestion(p[unknown]!.id);
    expect(await dateOf(unknown), isNull);
    expect(await pending(), isEmpty);
    // The written text stays with the answered suggestion.
    final rows = await (db.select(db.documentFindings)..where((f) => f.documentId.equals(change))).get();
    expect((rows.single.evidenceText, rows.single.reviewStatus), ('25/11/25', 'confirmed'));
  });

  test('records read before suggestions existed are read once; no suggestion leaves a marker', () async {
    final withDate = await upload('w', read: true);
    final none = await upload('n', read: true);
    expect([for (final d in await repo.awaitingDateSuggestion()) d.id], [withDate, none]);

    // First record: a date to suggest; second: nothing written.
    var call = 0;
    final j = DocumentReadingJob(
      records: repo,
      reader: _SwitchingReader(() => call++ == 0 ? _reply(suggestion: _handwritten) : _reply()),
      redactedPages: _Pages(),
      consent: DocumentReadingConsent.memory(agreed: true),
      tempDir: () async => tmp,
      dateSuggestions: repo,
      startTimer: (_, _) => _NoTimer(),
    );
    await j.run();
    expect(call, 2);
    expect((await pending()).keys, [withDate]);
    expect(await dateOf(none), isNull);
    expect(await repo.awaitingDateSuggestion(), isEmpty);
    // A second run reads nothing again.
    await j.run();
    expect(call, 2);
  });

  test('the type and date of an already read record are left alone by the one-time read', () async {
    final id = await upload('k', read: true);
    final reader = _Reader()
      ..reply = _reply(date: const {'status': 'FOUND', 'value': '2026-03-12', 'evidence': 'Date: 12/03/2026'});
    await job(reader).run();
    // Read for sure this time, but still only suggested.
    expect(await dateOf(id), isNull);
    expect((await pending())[id]!.date, DateTime(2026, 3, 12));
    expect((await repo.findById(id))!.type, DocumentType.prescription);
  });

  test('the review list never shows a date suggestion, and a re-read keeps the answer', () async {
    final id = await upload('r');
    await job(_Reader()).run();
    expect(await repo.watchPendingReview().first, isEmpty);
    final s = (await pending())[id]!;

    // A full reading replaces its own pending findings, never the date suggestion.
    await repo.saveFindings(id, const [
      DocumentFinding(kind: FindingKind.medicine, state: FindingState.found, name: 'Synthocillin', evidenceText: 'Synthocillin'),
    ], pages: 1);
    expect((await pending())[id]!.id, s.id);

    await repo.dismissDateSuggestion(s.id);
    await repo.saveFindings(id, const [], pages: 1);
    // A later suggestion for the same record does not undo the answer.
    await repo.saveDateSuggestion(id, date: DateTime(2025, 1, 1), evidence: '1/1/25');
    expect(await pending(), isEmpty);
    final rows = await (db.select(db.documentFindings)..where((f) => f.kind.equals(documentDateFindingKind))).get();
    expect(rows.single.reviewStatus, 'dismissed');
  });

  test('a record that has a date never gets a suggestion', () async {
    final id = await upload('d');
    await repo.saveTypeAndDate(id, date: DateTime(2026, 1, 2));
    await repo.saveDateSuggestion(id, date: DateTime(2025, 11, 25), evidence: '25/11/25');
    expect(await pending(), isEmpty);
    expect(await repo.awaitingDateSuggestion(), isEmpty);
  });
}

class _SwitchingReader implements TypeDateReader {
  _SwitchingReader(this.next);
  final Map<String, Object?> Function() next;

  @override
  Future<CloudReadResult> readTypeAndDate(List<CloudPage> pages) async =>
      CloudReadResult(provider: 'test', model: 'test', reply: next());
}

class _NoTimer implements Timer {
  @override
  void cancel() {}
  @override
  bool get isActive => false;
  @override
  int get tick => 0;
}
