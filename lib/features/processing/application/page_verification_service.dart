import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../../../core/security/app_logger.dart';
import '../../documents/domain/field_review.dart';
import '../../documents/domain/hospital_identifiers.dart';
import '../data/image_quality_probe.dart';
import '../domain/extracted_record.dart';
import '../domain/page_quality.dart';
import '../domain/page_verification.dart';
import '../domain/page_verification_store.dart';
import '../domain/reconciliation_service.dart';
import '../domain/text_extraction.dart';
import '../domain/verification_planner.dart';

/// A finished page check, to store once the record is saved.
class FinishedPageCheck {
  const FinishedPageCheck({required this.plan, required this.hash, required this.check, required this.model});

  final PagePlan plan;
  final String hash;
  final PageCheck check;
  final String model;
}

/// A page still to check (skipped, timed out, rate-limited, offline).
class PendingPageCheck {
  const PendingPageCheck({required this.plan, required this.hash});

  final PagePlan plan;
  final String hash;
}

/// What the cloud check did for one record.
class CloudCheckRun {
  const CloudCheckRun({
    required this.status,
    this.result,
    this.finished = const [],
    this.pending = const [],
    this.failed = const [],
    this.mode = VerificationMode.balanced,
    this.pagesPlanned = 0,
  });

  /// Nothing was sent (PDF text, nothing doubtful, no cloud service).
  const CloudCheckRun.nothingSent(this.status)
      : result = null,
        finished = const [],
        pending = const [],
        failed = const [],
        mode = VerificationMode.balanced,
        pagesPlanned = 0;

  final DocumentVerificationStatus status;

  /// The record and review drafts with the finished checks applied; null
  /// when no check finished.
  final CloudCheckResult? result;
  final List<FinishedPageCheck> finished;
  final List<PendingPageCheck> pending;

  /// Pages that will not be retried (the service refused them).
  final List<PendingPageCheck> failed;
  final VerificationMode mode;
  final int pagesPlanned;
}

/// The cloud check of one record: assess pages on the phone, plan (by
/// mode), reuse cached results, send the rest (retries with backoff within
/// a time budget), reconcile. Never logs content: only counts and
/// value-free codes.
class PageVerificationService {
  PageVerificationService({
    required this.verifier,
    required this.store,
    required this.mode,
    this.maxAttempts = 3,
    Future<void> Function(Duration)? delay,
    Random? random,
  })  : _delay = delay ?? Future<void>.delayed,
        _random = random ?? Random();

  /// Null when this build has no cloud service: records are marked
  /// "cloud check unavailable", never "checked".
  final PageVerifier? verifier;
  final PageVerificationStore store;
  final VerificationMode Function() mode;

  /// Attempts per run (rate limits, timeouts, network).
  final int maxAttempts;

  /// After this many failed runs a page is given up (failed).
  static const maxRuns = 4;

  /// Time limit of the check before the review screen.
  static const inlineBudget = Duration(seconds: 12);

  final Future<void> Function(Duration) _delay;
  final Random _random;

  bool get available => verifier != null;

  /// Checks a record that is being imported, before review, within
  /// [budget]. Pages not finished in time come back as [CloudCheckRun.pending]
  /// (to be stored with the record and finished later).
  Future<CloudCheckRun> checkRecord({
    required TextExtractionResult extraction,
    required ExtractedRecord record,
    required Map<String, FieldReview> reviews,
    required PageImageSet pages,
    Duration budget = inlineBudget,
    bool beforeReview = true,
    Set<int>? onlyPages,
    VerificationCancel? cancel,
    void Function(int pages)? onPlanned,
  }) async {
    if (extraction.method == ExtractionMethod.pdfText) {
      return const CloudCheckRun.nothingSent(DocumentVerificationStatus.locallyChecked);
    }
    if (extraction.isEmpty) return const CloudCheckRun.nothingSent(DocumentVerificationStatus.locallyChecked);
    final v = verifier;
    if (v == null) return const CloudCheckRun.nothingSent(DocumentVerificationStatus.unavailable);
    final watch = Stopwatch()..start();
    final m = mode();

    // 1. Prepare and assess pages on the phone.
    final rowsByPage = <int, List<LayoutRow>>{};
    for (final r in extraction.layout) {
      rowsByPage.putIfAbsent(r.page, () => []).add(r);
    }
    final pageCount = min(extraction.pagesProcessed ?? extraction.pageCount, await pages.pageCount());
    final prepared = <int, PreparedPage>{};
    final hashes = <int, String>{};
    final quality = <int, PageQualityReport>{};
    final sizes = <int, OcrImageSize>{};
    for (var p = 1; p <= min(pageCount, maxCloudPagesPrepared); p++) {
      final loaded = await pages.load(p);
      if (loaded == null) continue;
      final rows = rowsByPage[p] ?? const <LayoutRow>[];
      final page = await ImageQualityProbe.prepare(
        loaded.source,
        textBoxes: [for (final r in rows) ?_pixelBox(r.lines)],
        masks: identifierMasks(rows),
      );
      if (page == null) continue;
      prepared[p] = page;
      hashes[p] = loaded.hash;
      sizes[p] = OcrImageSize(page.width.toDouble(), page.height.toDouble());
      quality[p] = PageQualityAssessor.assess(
        page: p,
        rows: rows,
        imageWidth: page.width.toDouble(),
        imageHeight: page.height.toDouble(),
        measures: page.measures,
      );
    }

    // 2. Plan.
    var plan = VerificationPlanner.plan(
      mode: m,
      extraction: extraction,
      record: record,
      reviews: reviews,
      quality: quality,
      sizes: sizes,
    );
    final planned = [
      for (final p in plan.pages)
        if (prepared.containsKey(p.page) && (onlyPages == null || onlyPages.contains(p.page))) p,
    ];
    AppLogger.event(
      'cloud_check.planned mode=${m.dbValue} pages=${planned.length} skipped=${plan.pagesNotChecked} '
      'issues=${quality.values.expand((q) => q.issues).map((i) => i.code).toSet().join(',')}',
    );
    if (planned.isEmpty) return CloudCheckRun.nothingSent(DocumentVerificationStatus.locallyChecked);
    onPlanned?.call(planned.length);
    final ocrRows = {for (final p in planned) p.page: rowRefs(p.page, rowsByPage[p.page] ?? const [], sizes[p.page]!)};

    // 3. Cached results (same page content, pipeline version and scope).
    final finished = <FinishedPageCheck>[];
    final toSend = <PagePlan>[];
    for (final p in planned) {
      final hit = await store.cached(pageHash: hashes[p.page]!, scope: p.signature);
      if (hit?.result case final r?) {
        finished.add(FinishedPageCheck(plan: p, hash: hashes[p.page]!, check: _renumbered(r, p.page), model: hit!.model ?? ''));
      } else {
        toSend.add(p);
      }
    }

    // 4. Send the rest, in batches, within the budget.
    final pending = <PendingPageCheck>[];
    final failed = <PendingPageCheck>[];
    for (final batch in _batches(toSend, prepared)) {
      final inputs = [
        for (final p in batch) PageVerificationInput(plan: p, jpeg: prepared[p.page]!.jpeg, rows: ocrRows[p.page]!),
      ];
      final remaining = budget - watch.elapsed;
      final outcome = await _send(v, inputs, remaining, cancel);
      switch (outcome) {
        case (final VerifyReply reply, null):
          for (final p in batch) {
            final check = reply.pages.where((c) => c.page == p.page).firstOrNull;
            if (check == null) {
              failed.add(PendingPageCheck(plan: p, hash: hashes[p.page]!));
            } else {
              finished.add(FinishedPageCheck(plan: p, hash: hashes[p.page]!, check: check, model: reply.model));
            }
          }
        case (_, final VerificationFailure f):
          final list = f.retryable || f == VerificationFailure.cancelled ? pending : failed;
          list.addAll([for (final p in batch) PendingPageCheck(plan: p, hash: hashes[p.page]!)]);
      }
    }

    // 5. Reconcile what finished.
    plan = VerificationPlan(pages: [for (final f in finished) f.plan]);
    final result = finished.isEmpty
        ? null
        : CloudCheckReconciler.apply(
            record,
            reviews,
            plans: plan.pages,
            checks: [for (final f in finished) f.check],
            ocrRows: ocrRows,
            beforeReview: beforeReview,
          );
    final status = pending.isNotEmpty
        ? DocumentVerificationStatus.pending
        : finished.isEmpty
            ? DocumentVerificationStatus.failed
            : DocumentVerificationStatus.cloudChecked;
    AppLogger.event(
      'cloud_check.done status=${status.dbValue} finished=${finished.length} pending=${pending.length} '
      'failed=${failed.length} open=${result?.open.length ?? 0} ms=${watch.elapsedMilliseconds}',
    );
    return CloudCheckRun(
      status: status,
      result: result,
      finished: finished,
      pending: pending,
      failed: failed,
      mode: m,
      pagesPlanned: planned.length,
    );
  }

  /// Pages prepared on the phone per record (the service takes 6).
  static const maxCloudPagesPrepared = 6;

  /// Stores a run for record [documentId] once it is saved: finished pages
  /// as cache, unfinished pages queued for the background job.
  Future<void> recordRun(int documentId, CloudCheckRun run) async {
    for (final f in run.finished) {
      await store.saveResult(
        documentId: documentId,
        page: f.plan.page,
        pageHash: f.hash,
        scope: f.plan.signature,
        mode: run.mode,
        result: f.check,
        model: f.model,
        targetsJson: jsonEncode(f.plan.targetsJson()),
      );
    }
    for (final p in [...run.pending, ...run.failed]) {
      await store.enqueue(
        documentId: documentId,
        page: p.plan.page,
        pageHash: p.hash,
        scope: p.plan.signature,
        mode: run.mode,
        targetsJson: jsonEncode(p.plan.targetsJson()),
      );
    }
    for (final p in run.failed) {
      await store.markFailed(documentId, p.plan.page, p.plan.signature, VerificationFailure.rejected, giveUp: true);
    }
  }

  /// One batch with retries (backoff with jitter; Retry-After honoured)
  /// while time remains. Returns the reply, or why it did not finish.
  Future<(VerifyReply?, VerificationFailure?)> _send(
    PageVerifier v,
    List<PageVerificationInput> inputs,
    Duration budget,
    VerificationCancel? cancel,
  ) async {
    final watch = Stopwatch()..start();
    VerificationFailure last = VerificationFailure.timeout;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      if (cancel?.isCancelled ?? false) return (null, VerificationFailure.cancelled);
      final remaining = budget - watch.elapsed;
      if (remaining <= Duration.zero) return (null, VerificationFailure.timeout);
      final call = VerificationCancel();
      final stopped = Completer<VerifyReply>();
      cancel?.onCancel(() {
        call.cancel();
        if (!stopped.isCompleted) stopped.completeError(const VerificationException(VerificationFailure.cancelled));
      });
      try {
        final reply = await Future.any([v.verify(inputs, cancel: call), stopped.future]).timeout(remaining, onTimeout: () {
          call.cancel();
          throw const VerificationException(VerificationFailure.timeout);
        });
        return (reply, null);
      } on VerificationException catch (e) {
        if (e.failure == VerificationFailure.cancelled) return (null, e.failure);
        last = e.failure;
        if (!e.failure.retryable) return (null, e.failure);
        if (e.failure == VerificationFailure.timeout && budget - watch.elapsed <= Duration.zero) return (null, last);
        if (attempt == maxAttempts) break;
        final wait = backoff(attempt, e.retryAfter);
        if (wait >= budget - watch.elapsed) return (null, last);
        await _delay(wait);
      }
    }
    return (null, last);
  }

  /// 1 s, 2 s, 4 s ... plus up to 250 ms jitter; the service's Retry-After
  /// when longer (at most 30 s).
  Duration backoff(int attempt, Duration? retryAfter) {
    final base = Duration(milliseconds: 1000 * (1 << (attempt - 1)) + _random.nextInt(250));
    if (retryAfter == null) return base;
    final capped = retryAfter > const Duration(seconds: 30) ? const Duration(seconds: 30) : retryAfter;
    return capped > base ? capped : base;
  }

  /// Batches of at most 6 pages and 7.5 MB.
  static List<List<PagePlan>> _batches(List<PagePlan> plans, Map<int, PreparedPage> prepared) {
    const maxBytes = 7 * 1024 * 1024 + 512 * 1024;
    final out = <List<PagePlan>>[];
    var cur = <PagePlan>[];
    var bytes = 0;
    for (final p in plans) {
      final n = prepared[p.page]!.jpeg.length;
      if (cur.isNotEmpty && (cur.length == 6 || bytes + n > maxBytes)) {
        out.add(cur);
        cur = [];
        bytes = 0;
      }
      cur.add(p);
      bytes += n;
    }
    if (cur.isNotEmpty) out.add(cur);
    return out;
  }

  static PageCheck _renumbered(PageCheck c, int page) => c.page == page
      ? c
      : PageCheck(page: page, readability: c.readability, rows: c.rows, missing: c.missing, fields: c.fields, ambiguities: c.ambiguities);

  /// The OCR rows of a page as sent: ids, text, boxes in 0-1000.
  static List<OcrRowRef> rowRefs(int page, List<LayoutRow> rows, OcrImageSize size) => [
        for (final (i, r) in rows.indexed)
          OcrRowRef(
            id: OcrRowRef.idFor(page, i),
            index: i,
            text: redactHospitalIdentifiers(r.text),
            box: PageQualityAssessor.rowBox(r, size.width, size.height),
            confidence: r.confidence,
          ),
      ];

  /// Boxes (source pixels) of OCR lines that hold a hospital identifier:
  /// a labelled identifier on one line, or a label alone on a line plus
  /// the line after it (its value). Blacked out before upload.
  static List<List<double>> identifierMasks(List<LayoutRow> rows) {
    final out = <List<double>>[];
    for (final r in rows) {
      for (final (i, l) in r.lines.indexed) {
        if (redactHospitalIdentifiers(l.text) != l.text) {
          out.add([l.left, l.top, l.right, l.bottom]);
        } else if (isHospitalIdentifierLabel(l.text)) {
          out.add([l.left, l.top, l.right, l.bottom]);
          if (i + 1 < r.lines.length) {
            final n = r.lines[i + 1];
            out.add([n.left, n.top, n.right, n.bottom]);
          }
        }
      }
    }
    return out;
  }

  static List<double>? _pixelBox(List<OcrLine> lines) {
    if (lines.isEmpty) return null;
    return [
      lines.map((l) => l.left).reduce(min),
      lines.map((l) => l.top).reduce(min),
      lines.map((l) => l.right).reduce(max),
      lines.map((l) => l.bottom).reduce(max),
    ];
  }
}
