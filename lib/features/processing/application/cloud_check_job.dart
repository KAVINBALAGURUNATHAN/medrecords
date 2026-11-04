import 'dart:io';

import '../../../core/security/app_logger.dart';
import '../../../core/utils/app_clock.dart';
import '../../documents/domain/cloud_check_records.dart';
import '../../documents/domain/field_review.dart';
import '../../documents/domain/medical_document.dart';
import '../data/page_image_set.dart';
import '../domain/page_verification.dart';
import '../domain/page_verification_store.dart';
import '../domain/saved_record.dart';
import '../domain/text_extraction.dart';
import 'document_processing_service.dart';
import 'page_verification_service.dart';

/// Finishes cloud checks of saved records in the background (after Skip,
/// a time-out, a rate limit, no network, or the app being closed during a
/// check). Run at start and when the app returns to the foreground.
///
/// Saved values are NEVER changed: what cloud AI reads differently is
/// saved as a value to check (a suggestion on the record). A lab row with
/// such a value stays out of Test Results and charts until the person
/// settles it. A failing page is retried on later runs and given up after
/// [PageVerificationService.maxRuns] runs (then "cloud check didn't
/// finish"; values stay as checked on the phone).
class CloudCheckJob {
  CloudCheckJob({
    required this.service,
    required this.store,
    required this.records,
    required this.textExtractor,
    required this.tempDir,
  });

  final PageVerificationService service;
  final PageVerificationStore store;
  final CloudCheckRecords records;
  final DocumentTextExtractor textExtractor;
  final Future<Directory> Function() tempDir;

  /// Time per record in the background (no one is waiting on screen).
  static const budget = Duration(seconds: 90);

  bool _running = false;

  /// Returns how many records were worked on. Never runs twice at once.
  Future<int> run() async {
    if (_running) return 0;
    _running = true;
    try {
      await store.resetRunning();
      if (!service.available) return 0;
      final pending = await store.pending();
      final byDoc = <int, List<StoredPageCheck>>{};
      for (final p in pending) {
        byDoc.putIfAbsent(p.documentId, () => []).add(p);
      }
      var n = 0;
      for (final MapEntry(key: id, value: pages) in byDoc.entries) {
        try {
          await _checkSaved(id, pages);
          n++;
        } catch (e) {
          AppLogger.error('cloud_check_job', e);
        }
      }
      return n;
    } finally {
      _running = false;
    }
  }

  Future<void> _checkSaved(int id, List<StoredPageCheck> pending) async {
    final doc = await records.findById(id);
    if (doc == null) return;
    final files = <PageFile>[];
    for (final p in doc.allPages) {
      files.add(PageFile.bytes(await records.readPage(p), p.kind));
    }
    final extraction = await _read(files);
    if (extraction == null) return;
    for (final p in pending) {
      await store.markRunning(id, p.page, p.scope);
    }
    final set = FilePageImageSet(files);
    final CloudCheckRun run;
    try {
      run = await service.checkRecord(
        extraction: extraction,
        record: savedRecordOf(doc),
        reviews: {for (final r in doc.fieldReviews) r.fieldKey: r},
        pages: set,
        budget: budget,
        beforeReview: false,
        onlyPages: {for (final p in pending) p.page},
      );
    } finally {
      await set.close();
    }
    final done = {for (final f in run.finished) f.plan.page};
    for (final f in run.finished) {
      await store.saveResult(
        documentId: id,
        page: f.plan.page,
        pageHash: f.hash,
        scope: f.plan.signature,
        mode: run.mode,
        result: f.check,
        model: f.model,
      );
    }
    // Pending rows not finished in this run: one more attempt counted.
    for (final p in pending.where((p) => !done.contains(p.page))) {
      final refused = run.failed.any((f) => f.plan.page == p.page);
      await store.markFailed(
        id,
        p.page,
        p.scope,
        refused ? VerificationFailure.rejected : VerificationFailure.timeout,
        giveUp: refused || p.attempts + 1 >= PageVerificationService.maxRuns,
      );
    }
    if (run.result case final result?) {
      final saved = {for (final r in doc.fieldReviews) r.fieldKey: r};
      final changed = [
        for (final r in result.reviews.values)
          if (r.method == 'cloud_check' && saved[r.fieldKey]?.userAction == null && !_same(saved[r.fieldKey], r)) r,
      ];
      await records.saveFieldReviews(id, changed);
      // Lab rows with a value to check leave Test Results until settled.
      final rows = <String, bool>{};
      for (final r in changed) {
        if (!FieldKeys.isLab(r.fieldKey) || !r.status.isOpen) continue;
        rows[r.fieldKey.substring(0, r.fieldKey.lastIndexOf('.'))] = false;
      }
      if (rows.isNotEmpty) await records.setLabRowsApproved(id, rows);
    }
    final all = await store.ofDocument(id);
    final status = all.any((p) => p.status == PageCheckState.pending || p.status == PageCheckState.running)
        ? DocumentVerificationStatus.pending
        : all.isNotEmpty && all.every((p) => p.done)
            ? DocumentVerificationStatus.cloudChecked
            : DocumentVerificationStatus.failed;
    await records.setVerificationStatus(id, status, at: status == DocumentVerificationStatus.pending ? null : appNow());
    AppLogger.event('cloud_check_job.record status=${status.dbValue} pages=${pending.length} finished=${done.length}');
  }

  static bool _same(FieldReview? a, FieldReview b) =>
      a != null && a.status == b.status && a.suggestedValue == b.suggestedValue && a.finalValue == b.finalValue;

  /// The record's text read again on the phone (OCR layout is never
  /// saved). Files are written to the app's temp folder only for OCR and
  /// deleted right after.
  Future<TextExtractionResult?> _read(List<PageFile> files) async {
    final dir = await tempDir();
    final results = <TextExtractionResult>[];
    for (final (i, f) in files.indexed) {
      final ext = f.kind == DocumentFileKind.pdf ? 'pdf' : 'jpg';
      final file = File('${dir.path}${Platform.pathSeparator}check_${appNow().microsecondsSinceEpoch}_$i.$ext');
      try {
        await file.writeAsBytes(f.bytes!, flush: true);
        results.add(await textExtractor.extract(file.path, f.kind));
      } catch (e) {
        AppLogger.error('cloud_check_job_read', e);
        return null;
      } finally {
        try {
          if (await file.exists()) await file.delete();
        } catch (e) {
          AppLogger.error('cloud_check_job_temp', e);
        }
      }
    }
    if (results.isEmpty) return null;
    return results.length == 1 ? results.single : DocumentProcessingService.joinExtractions(results);
  }
}
