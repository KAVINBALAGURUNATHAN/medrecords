import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../../documents/domain/document_reading_records.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/domain/verification_status.dart';
import '../domain/cloud_document_reader.dart';
import '../domain/full_reading_records.dart';
import '../domain/instruction_reading.dart';
import '../domain/text_extraction.dart';
import '../domain/type_and_date_reading.dart';
import '../domain/verification/independent_pages.dart';
import 'document_reading_consent.dart';

/// What a record's card says while its type and date are being read.
enum DocumentReadingState { reading, retryLater }

/// Reads the type and date of file-only records in the background, through
/// the app's cloud AI service: right after an upload, at start and when the
/// app comes back. Only once the person agreed ([DocumentReadingConsent]).
///
/// The first pages go as they are, nothing blacked out ([RedactedPageSource],
/// PlainPageSource in the app; the user's choice, 2026-11-08); the
/// decrypted copies are written to the temp folder for that only and deleted
/// straight after. ONLY the type and the date are kept
/// ([typeAndDateFromReply]); the rest of the reply is dropped. A failure
/// stores nothing: the record keeps waiting and is tried again later
/// (backoff within a session, and again on the next start).
///
/// Then, for records whose type and date were read, the FULL reading
/// ([fullRecords], [instructionReader], [fullPages]): every page (at most
/// [maxFullPages]) in batches of [instructionBatchPages], for medicines,
/// follow-up, instructions and return precautions. Those findings are
/// stored internally only (DocumentFindings) and are never turned into
/// reminders or appointments; nothing about them is shown on the card. A
/// failure stores only the run's state and is retried like the first step.
class DocumentReadingJob extends ChangeNotifier {
  DocumentReadingJob({
    required this.records,
    required this.reader,
    required this.redactedPages,
    required this.consent,
    required this.tempDir,
    this.fullRecords,
    this.instructionReader,
    this.fullPages,
    @visibleForTesting Timer Function(Duration delay, void Function() callback)? startTimer,
  }) : _startTimer = startTimer ?? Timer.new;

  final DocumentReadingRecords records;
  final TypeDateReader? reader;
  final RedactedPageSource? redactedPages;
  final DocumentReadingConsent consent;
  final Future<Directory> Function() tempDir;

  /// The full reading; off when any of the three is null.
  final FullReadingRecords? fullRecords;
  final InstructionReader? instructionReader;
  final RedactedPageSource? fullPages;

  /// Pages read in the full reading (a longer record: its first pages).
  static const maxFullPages = 20;

  /// Pages per /v1/instructions request (the service takes six).
  static const instructionBatchPages = 6;

  /// Failed full readings stored across sessions before a record is left.
  static const maxFullAttempts = 8;

  /// Pages sent per record: the type and date are on the first pages, and
  /// fewer pages answer much faster.
  static const maxPages = 2;

  /// Tries within one session; the next start tries again.
  static const maxTries = 4;

  final _reading = <int>{};
  final _tries = <int, int>{};
  final _notBefore = <int, DateTime>{};
  final _fullTries = <int, int>{};
  final _fullNotBefore = <int, DateTime>{};
  bool _running = false;
  final Timer Function(Duration delay, void Function() callback) _startTimer;
  Timer? _retry;
  bool _disposed = false;
  bool _again = false;

  /// Reading can happen: a cloud service in this build and consent given.
  bool get active => reader != null && redactedPages != null && consent.agreed;

  bool get _fullActive => consent.agreed && fullRecords != null && instructionReader != null && fullPages != null;

  /// Null when the card has nothing to say (read, not waiting, or inactive).
  DocumentReadingState? stateOf(MedicalDocument doc) {
    if (!active || !waiting(doc)) return null;
    if (_reading.contains(doc.id)) return DocumentReadingState.reading;
    return (_tries[doc.id] ?? 0) > 0 ? DocumentReadingState.retryLater : DocumentReadingState.reading;
  }

  /// Uploaded file-only and not read yet.
  static bool waiting(MedicalDocument doc) =>
      doc.verificationStatus == DocumentVerificationStatus.pending && doc.extractionEngine == null;

  /// Returns how many records were read. Never runs twice at once: a call
  /// while running makes the running one look again when it finishes.
  Future<int> run() async {
    if (_running) {
      _again = true;
      return 0;
    }
    _running = true;
    var n = 0;
    try {
      do {
        _again = false;
        if (!active) return n;
        final now = appNow();
        for (final doc in await records.awaitingReading()) {
          if (!active) break;
          if ((_tries[doc.id] ?? 0) >= maxTries) continue;
          if (_notBefore[doc.id]?.isAfter(now) ?? false) continue;
          if (await _readOne(doc)) n++;
        }
        if (_fullActive) {
          final at = appNow();
          for (final doc in await fullRecords!.awaitingFullReading(maxAttempts: maxFullAttempts)) {
            if (!_fullActive) break;
            if ((_fullTries[doc.id] ?? 0) >= maxTries) continue;
            if (_fullNotBefore[doc.id]?.isAfter(at) ?? false) continue;
            await _readFull(doc);
          }
        }
      } while (_again);
      return n;
    } finally {
      _running = false;
      _scheduleRetry();
    }
  }

  /// Retries while the app stays open: one timer for the earliest record
  /// whose wait (1, 4, 16 minutes) is over, at most [maxTries] per session.
  void _scheduleRetry() {
    _retry?.cancel();
    _retry = null;
    if (_disposed || !consent.agreed) return;
    DateTime? next;
    if (active) {
      for (final MapEntry(key: id, value: at) in _notBefore.entries) {
        if ((_tries[id] ?? 0) >= maxTries) continue;
        if (next == null || at.isBefore(next)) next = at;
      }
    }
    if (_fullActive) {
      for (final MapEntry(key: id, value: at) in _fullNotBefore.entries) {
        if ((_fullTries[id] ?? 0) >= maxTries) continue;
        if (next == null || at.isBefore(next)) next = at;
      }
    }
    if (next == null) return;
    final wait = next.difference(appNow());
    _retry = _startTimer(wait.isNegative ? Duration.zero : wait, () {
      _retry = null;
      if (_disposed) return;
      unawaited(run().catchError((Object e) {
        AppLogger.error('document_reading_retry', e);
        return 0;
      }));
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    super.dispose();
  }

  /// The full reading of [doc]: every page up to [maxFullPages], in
  /// batches; the merged findings replace the record's findings. Never
  /// changes the record itself.
  Future<bool> _readFull(MedicalDocument doc) async {
    final store = fullRecords!;
    final dir = await tempDir();
    final files = <File>[];
    try {
      await store.markReadingProcessing(doc.id);
      final pages = doc.allPages.take(maxFullPages).toList();
      for (final (i, p) in pages.indexed) {
        final ext = p.kind == DocumentFileKind.pdf ? 'pdf' : 'jpg';
        final f = File('${dir.path}${Platform.pathSeparator}full_${appNow().microsecondsSinceEpoch}_$i.$ext');
        await f.writeAsBytes(await records.readPage(p), flush: true);
        files.add(f);
      }
      if (files.isEmpty) throw StateError('no pages');
      final prepared = await fullPages!.prepare(
        path: files.first.path,
        kind: pages.first.kind,
        morePaths: [for (final f in files.skip(1)) f.path],
        extraction: TextExtractionResult(text: '', method: ExtractionMethod.ocr, pageCount: files.length),
      );
      final sent = [for (final r in prepared.take(maxFullPages)) r.page];
      if (sent.isEmpty) throw StateError('no pages');
      final replies = <(int, Map<String, Object?>)>[];
      String? model;
      for (final (start, count) in readingBatches(sent.length, batchSize: instructionBatchPages, maxPages: maxFullPages)) {
        final result = await instructionReader!.readInstructions(sent.sublist(start, start + count));
        model ??= result.model;
        replies.add((start, result.reply));
      }
      final findings = mergeInstructionBatches(replies);
      await store.saveFindings(doc.id, findings, pages: sent.length, model: model);
      _fullTries.remove(doc.id);
      _fullNotBefore.remove(doc.id);
      // Counts only; never names, doses, text or images.
      AppLogger.event(
        'document_full_read pages=${sent.length} batches=${replies.length} findings=${findings.length} '
        'review=${findings.where((f) => f.needsReview).length}',
      );
      return true;
    } catch (e) {
      final tries = (_fullTries[doc.id] ?? 0) + 1;
      _fullTries[doc.id] = tries;
      _fullNotBefore[doc.id] = appNow().add(Duration(minutes: 1 << (2 * (tries - 1)))); // 1, 4, 16 min
      AppLogger.error('document_full_read', e);
      try {
        await store.markReadingFailed(doc.id, e.runtimeType.toString());
      } catch (e2) {
        AppLogger.error('document_full_read_state', e2);
      }
      return false;
    } finally {
      for (final f in files) {
        try {
          if (await f.exists()) await f.delete();
        } catch (e) {
          AppLogger.error('document_full_read_temp', e);
        }
      }
    }
  }

  Future<bool> _readOne(MedicalDocument doc) async {
    _reading.add(doc.id);
    notifyListeners();
    final dir = await tempDir();
    final files = <File>[];
    try {
      final pages = doc.allPages.take(maxPages).toList();
      for (final (i, p) in pages.indexed) {
        final ext = p.kind == DocumentFileKind.pdf ? 'pdf' : 'jpg';
        final f = File('${dir.path}${Platform.pathSeparator}read_${appNow().microsecondsSinceEpoch}_$i.$ext');
        await f.writeAsBytes(await records.readPage(p), flush: true);
        files.add(f);
      }
      if (files.isEmpty) throw StateError('no pages');
      final redacted = await redactedPages!.prepare(
        path: files.first.path,
        kind: pages.first.kind,
        morePaths: [for (final f in files.skip(1)) f.path],
        extraction: TextExtractionResult(text: '', method: ExtractionMethod.ocr, pageCount: files.length),
      );
      if (redacted.isEmpty) throw StateError('no pages');
      final result = await reader!.readTypeAndDate([for (final r in redacted.take(maxPages)) r.page]);
      final found = typeAndDateFromReply(result.reply, today: appNow());
      // The printed name is stored for the user to confirm; the record's
      // person is never changed here.
      await records.saveTypeAndDate(
        doc.id,
        type: found.type,
        date: found.date,
        dateKind: found.dateKind,
        patientName: found.patientName,
      );
      _tries.remove(doc.id);
      _notBefore.remove(doc.id);
      // Counts only; never the type, date, name, text or images.
      AppLogger.event(
        'document_type_date_read type=${found.type != null} date=${found.date != null} name=${found.patientName != null}',
      );
      return true;
    } catch (e) {
      final tries = (_tries[doc.id] ?? 0) + 1;
      _tries[doc.id] = tries;
      _notBefore[doc.id] = appNow().add(Duration(minutes: 1 << (2 * (tries - 1)))); // 1, 4, 16 min
      AppLogger.error('document_type_date_read', e);
      return false;
    } finally {
      for (final f in files) {
        try {
          if (await f.exists()) await f.delete();
        } catch (e) {
          AppLogger.error('document_type_date_temp', e);
        }
      }
      _reading.remove(doc.id);
      notifyListeners();
    }
  }
}
