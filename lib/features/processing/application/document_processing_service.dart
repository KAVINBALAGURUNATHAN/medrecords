import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../../core/security/app_logger.dart';
import '../../documents/domain/document_repository.dart';
import '../../documents/domain/medical_details.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/domain/document_type.dart';
import '../domain/reconciliation_service.dart';
import '../../documents/domain/field_review.dart';
import '../domain/cloud_document_reader.dart';
import 'cloud_consent_preference.dart';
import '../domain/document_classifier.dart';
import '../domain/evidence_box.dart';
import '../domain/medicine_cross_check.dart';
import '../domain/record_checks.dart';
import '../domain/section_classifier.dart';
import '../domain/page_image_renderer.dart';
import '../domain/hybrid_medical_extractor.dart';
import '../domain/extracted_record.dart';
import '../domain/llm_client.dart';
import '../domain/llm_medical_extractor.dart';
import '../domain/medical_info_extractor.dart';
import '../domain/structured_llm_medical_extractor.dart';
import '../domain/text_extraction.dart';
import '../domain/debug/extraction_json.dart';
import '../domain/debug/field_provenance.dart';
import '../domain/debug/hybrid_debug.dart';
import '../domain/verification/field_verification.dart';
import '../domain/verification/rule_first.dart';
import '../domain/verification/gemini_full_reading.dart';
import '../domain/verification/independent_pages.dart';
import '../domain/verification/independent_reading.dart';
import '../domain/verification/independent_reconciliation.dart';
import 'package:crypto/crypto.dart' as crypto;
import '../../../l10n/l10n.dart';

enum ProcessingStage {
  importing,
  extractingText,
  analyzing,
  preparing,
  ready;

  /// "Importing…" in the user's language.
  String get label => switch (this) {
    importing => currentL10n.rvStageImporting,
    extractingText => currentL10n.rvStageExtractingText,
    analyzing => currentL10n.rvStageAnalyzing,
    preparing => currentL10n.rvStagePreparing,
    ready => currentL10n.rvStageReady,
  };
}

/// Why automatic extraction did not (fully) work. The user can always
/// continue and enter the details manually.
enum ProcessingProblem {
  /// Not a readable PDF (damaged, password-protected, not really a PDF).
  unreadable,

  /// The PDF has no pages.
  empty,

  /// Text extraction/OCR ran but produced no text.
  noText,

  /// The OCR engine failed (or is unavailable on this platform).
  ocrFailed,

  /// Text was read but could not be analysed.
  extractionFailed,
}

/// What "Read with cloud AI" would send for a document.
enum CloudInput {
  /// Only the text already extracted on the phone; every value the cloud
  /// returns is checked against that text.
  text,

  /// The photo itself (the text was missing or too poor to use); every
  /// value comes back UNCERTAIN for the user to check.
  image,

  /// Whole rendered pages of a scanned (image-only) PDF, or of a PDF whose
  /// text misses most details (handwriting likely); at most
  /// [maxCloudPages]. Every value comes back UNCERTAIN.
  pages;

  /// Page images are sent (photo or rendered pages), not text.
  bool get sendsImages => this != text;
}

class ProcessingOutcome {
  const ProcessingOutcome({
    required this.record,
    this.extraction,
    this.problem,
    this.engine,
    this.aiFallbackReason,
    this.rejectedAiValues = 0,
    this.truncated = false,
    this.decisions = const {},
    this.cloudModel,
    this.cloudInput,
    this.cloudPages = const [],
    this.evidence = EvidenceIndex.empty,
    this.reviews = const {},
    this.missing = const [],
    this.debugRuns = const [],
    this.ruleFirst,
  });

  /// Rule-first verification by cloud AI: what was sent and decided.
  /// Null when the cloud was not used this way.
  final RuleFirstOutcome? ruleFirst;

  /// DEVELOPER ONLY: the extraction runs that led to this outcome (the
  /// phone reading, then each cloud reading), recorded while developer
  /// options are on; empty otherwise. Saved with the record.
  final List<DebugRun> debugRuns;

  /// Review drafts from reconciliation, by field key: whitelisted
  /// automatic corrections (already applied to [record], with the value as
  /// read) and every value the user has to check. Saved with the record.
  final Map<String, FieldReview> reviews;

  /// Required information not found (field keys); shown only.
  final List<String> missing;

  /// Raw, unverified extraction. Empty when [problem] is set.
  final ExtractedRecord record;
  final TextExtractionResult? extraction;
  final ProcessingProblem? problem;

  /// What produced [record]; null when nothing could be extracted.
  final ExtractionEngine? engine;

  /// Set when an AI model was tried but the rules were used instead
  /// (safe, non-medical text).
  final String? aiFallbackReason;

  /// AI values discarded because they were not written in the document.
  final int rejectedAiValues;

  /// The document was longer than the AI model's input limit.
  final bool truncated;

  /// Hybrid only: where each value came from and how it was checked. For
  /// debugging; holds no medical values and is not shown to users.
  final Map<String, FieldDecision> decisions;

  /// Cloud only: the model the app's cloud AI service used, as it reported
  /// it (e.g. "gemini-3.8-flash"). Shown in the review banner; not saved.
  final String? cloudModel;

  /// Cloud only: what was sent (the extracted text, the photo or pages).
  final CloudInput? cloudInput;

  /// Cloud image input only: the images that were sent, in page order. In
  /// memory only, for the review screen's "From the document" crops.
  final List<CloudPage> cloudPages;

  /// Cloud image input only: where values were read on [cloudPages].
  final EvidenceIndex evidence;

  /// The same outcome with the cloud check applied (record and review
  /// drafts from CloudCheckReconciler).
  ProcessingOutcome withCloudCheck(ExtractedRecord record, Map<String, FieldReview> reviews) => ProcessingOutcome(
        record: record,
        extraction: extraction,
        problem: problem,
        engine: engine,
        aiFallbackReason: aiFallbackReason,
        rejectedAiValues: rejectedAiValues,
        truncated: truncated,
        decisions: decisions,
        cloudModel: cloudModel,
        cloudInput: cloudInput,
        cloudPages: cloudPages,
        evidence: evidence,
        reviews: reviews,
        missing: missing,
        debugRuns: debugRuns,
        ruleFirst: ruleFirst,
      );

  /// The same outcome with one more developer run.
  ProcessingOutcome withDebugRun(DebugRun? run) => run == null
      ? this
      : ProcessingOutcome(
          record: record,
          extraction: extraction,
          problem: problem,
          engine: engine,
          aiFallbackReason: aiFallbackReason,
          rejectedAiValues: rejectedAiValues,
          truncated: truncated,
          decisions: decisions,
          cloudModel: cloudModel,
          cloudInput: cloudInput,
          cloudPages: cloudPages,
          evidence: evidence,
          reviews: reviews,
          missing: missing,
          debugRuns: [...debugRuns, run],
          ruleFirst: ruleFirst,
        );

  ProcessingOutcome withAi(
    LlmExtraction x,
    ExtractionEngine engine, {
    String? cloudModel,
    CloudInput? cloudInput,
    List<CloudPage> cloudPages = const [],
    EvidenceIndex evidence = EvidenceIndex.empty,
    Map<String, FieldDecision> decisions = const {},
  }) =>
      withAiReconciled(
        x,
        reconcileAi(x, cloudInput),
        engine,
        cloudModel: cloudModel,
        cloudInput: cloudInput,
        cloudPages: cloudPages,
        evidence: evidence,
        decisions: decisions,
      );

  /// Local reconciliation of a cloud reading [x] (see [withAi]).
  ReconciledRecord reconcileAi(LlmExtraction x, CloudInput? cloudInput) => const ReconciliationService().reconcile(
        x.record,
        extraction: cloudInput == CloudInput.text ? extraction : null,
        method: cloudInput == CloudInput.text ? 'hybrid' : 'cloudAi',
        readBefore: cloudInput == CloudInput.text ? null : record,
      );

  ProcessingOutcome withAiReconciled(
    LlmExtraction x,
    ReconciledRecord reconciled,
    ExtractionEngine engine, {
    String? cloudModel,
    CloudInput? cloudInput,
    List<CloudPage> cloudPages = const [],
    EvidenceIndex evidence = EvidenceIndex.empty,
    Map<String, FieldDecision> decisions = const {},
  }) {
    return ProcessingOutcome(
      record: reconciled.record,
      reviews: reconciled.reviews,
      missing: reconciled.missing,
      extraction: extraction,
      engine: engine,
      rejectedAiValues: x.rejectedValues,
      truncated: x.truncated,
      cloudModel: cloudModel,
      cloudInput: cloudInput,
      cloudPages: cloudPages,
      evidence: evidence,
      decisions: decisions,
      debugRuns: debugRuns,
    );
  }

  /// How the information will be labelled once verified and saved.
  ExtractionSource get source => switch (extraction?.method) {
    _ when problem != null || record.fieldCount == 0 => ExtractionSource.manual,
    ExtractionMethod.pdfText => ExtractionSource.pdfText,
    ExtractionMethod.ocr => ExtractionSource.ocr,
    null => ExtractionSource.manual,
  };

  /// OCR text that looks unreliable overall.
  bool get poorQuality =>
      extraction?.method == ExtractionMethod.ocr && !extraction!.isEmpty && extraction!.quality < 0.6;
}

/// Orchestrates: fingerprint -> duplicate check -> text/OCR -> classify ->
/// extract. Has no UI code and never saves anything: saving happens only
/// after the user verifies the result.
class DocumentProcessingService {
  DocumentProcessingService({
    required this.textExtractor,
    required this.documents,
    required this.fingerprinter,
    this.classifier = const DocumentClassifier(),
    this.infoExtractor = const RuleBasedMedicalExtractor(),
    this.cloudReader,
    this.pageRenderer,
    CloudConsentPreference? cloudConsent,
    Future<Uint8List> Function(String path)? readFile,
    HybridDebugLogger? debugLogger,
    FieldVerifier? fieldVerifier,
    CloudVerificationMode Function()? verificationMode,
    this.redactedPages,
  }) : verificationMode = verificationMode ?? (() => CloudVerificationMode.targeted),
       _fieldVerifier = fieldVerifier, // ignore: prefer_initializing_formals
       _readFile = readFile ?? ((path) => File(path).readAsBytes()),
       cloudConsent = cloudConsent ?? CloudConsentPreference.memory(),
       debug = debugLogger ?? HybridDebugLogger.off();

  /// DEVELOPER ONLY: records each run stage by stage while the hidden
  /// developer options are on (see HybridDebugLogger); off otherwise.
  final HybridDebugLogger debug;

  final FieldVerifier? _fieldVerifier;

  /// Independent reading: every original page with identifiers blacked out.
  /// When set, "Read with cloud AI" on a phone reading is the independent
  /// reader, which never sees the phone's values.
  final RedactedPageSource? redactedPages;

  /// Targeted (only what the phone is unsure of or missed; production) or
  /// full (also cloud AI's own reading of every field; developer mode).
  final CloudVerificationMode Function() verificationMode;

  final _fullCache = <String, CloudReadResult>{};

  /// Rule-first verification (POST /v1/verify_fields): the given verifier,
  /// or the cloud reader when it can verify fields.
  FieldVerifier? get fieldVerifier => _fieldVerifier ?? (cloudReader is FieldVerifier ? cloudReader as FieldVerifier : null);

  /// Replies by request (fields, evidence and images) and pipeline
  /// version: the same check is never sent twice in a session.
  final _verifyCache = <String, FieldVerificationReply>{};

  /// "Read with cloud AI" verifies the rules' reading field by field
  /// (rule-first) whenever the phone produced one; a reading with nothing
  /// to protect (no text, unreadable text, no values) still gets a full
  /// cloud reading, every value of it to check.
  static bool ruleFirstApplies(ProcessingOutcome o) =>
      o.problem == null &&
      o.engine == ExtractionEngine.rules &&
      o.record.fieldCount > 0 &&
      o.extraction != null &&
      !o.extraction!.isEmpty &&
      !o.poorQuality;

  /// DEVELOPER ONLY: the last cloud reading that failed, with the stages
  /// it got through; saved with the record by the review screen.
  DebugRun? lastFailedCloudRun;

  final DocumentTextExtractor textExtractor;
  final DocumentRepository documents;
  final Future<String> Function(String path) fingerprinter;
  final DocumentClassifier classifier;
  final RuleBasedMedicalExtractor infoExtractor;

  /// The app's cloud AI service. Used ONLY through [analyzeWithCloud],
  /// which the UI calls after the user has given consent for that specific
  /// document. Null when the build has no cloud reading.
  final CloudDocumentReader? cloudReader;

  /// Renders PDF pages for [CloudInput.pages]; null = page images are
  /// never sent (scanned PDFs then have nothing to send).
  final PageImageRenderer? pageRenderer;

  /// "Always ask" / "Don't ask again" for sending page images.
  final CloudConsentPreference cloudConsent;

  /// Reads the original file (photo) for [CloudInput.image].
  final Future<Uint8List> Function(String path) _readFile;

  bool get cloudAvailable => cloudReader != null;

  /// What [analyzeWithCloud] would send for [previous], or null when there
  /// is nothing it can send. Usable printed text is preferred because every
  /// value can then be checked against it. Images are sent when the text
  /// cannot be trusted to hold the details: a photo always; a PDF when it
  /// is a scan (OCR text or no text) or its text misses most details
  /// ([handwritingLikely]): then its whole pages, rendered.
  CloudInput? cloudInputFor(ProcessingOutcome previous, DocumentFileKind kind) {
    // A photo is always sent as the photo: on-phone OCR reads the printed
    // form but not handwriting, so its text can look fine while missing the
    // part that matters (doctor's notes, medicines).
    if (kind == DocumentFileKind.image) return CloudInput.image;
    if (previous.problem == ProcessingProblem.unreadable || previous.problem == ProcessingProblem.empty) return null;
    if (pageRenderer != null && handwritingLikely(previous, kind)) return CloudInput.pages;
    final extraction = previous.extraction;
    final hasText = extraction != null && !extraction.isEmpty;
    return hasText ? CloudInput.text : null;
  }

  /// The document is probably (partly) handwritten or a scan, so its text
  /// on this phone misses details: a photo; a PDF whose text came from OCR
  /// or that has no text; or a PDF text layer that is poor or yields few
  /// details (no medicines on a prescription, or most key fields missing).
  static bool handwritingLikely(ProcessingOutcome o, DocumentFileKind kind) {
    if (kind == DocumentFileKind.image) return true;
    final e = o.extraction;
    if (o.problem == ProcessingProblem.ocrFailed || o.problem == ProcessingProblem.noText) return true;
    if (e == null) return false;
    if (e.isEmpty || e.method == ExtractionMethod.ocr || e.quality < 0.6) return true;
    final r = o.record;
    final type = r.type.value;
    final rx = type == DocumentType.prescription || type == DocumentType.doctorVisit;
    if (rx && r.medicines.isEmpty) return true;
    final missingKeys = [r.date, r.doctor, r.hospital, r.patientName].where((f) => f.isMissing).length;
    return missingKeys >= 3;
  }

  /// How many pages [CloudInput.pages] sends for [previous] (at most
  /// [maxCloudPages]) and how many the document has.
  ({int sent, int total}) cloudPageCount(ProcessingOutcome previous) {
    final total = previous.extraction?.pageCount ?? 1;
    return (sent: total < maxCloudPages ? total : maxCloudPages, total: total);
  }

  /// The AI provider the cloud service uses, for the consent text; null
  /// when unknown. Sends no document data.
  Future<String?> cloudProviderName() async {
    final reader = cloudReader;
    if (reader == null) return null;
    try {
      return await reader.providerName();
    } catch (_) {
      return null;
    }
  }

  /// SHA-256 of the file's bytes.
  Future<String> fingerprint(String path) => fingerprinter(path);

  /// An already-saved document with byte-identical content, if any.
  Future<MedicalDocument?> findDuplicate(String contentHash) => documents.findByContentHash(contentHash);

  /// Every saved copy of a byte-identical file, whoever it belongs to.
  Future<List<MedicalDocument>> findDuplicates(String contentHash) => documents.findAllByContentHash(contentHash);

  /// Reads the text (PDF text or OCR) and suggests details with the
  /// built-in rules. Nothing leaves the phone; cloud reading is separate
  /// ([analyzeWithCloud]).
  Future<ProcessingOutcome> analyze(
    String path,
    DocumentFileKind kind, {
    void Function(ProcessingStage stage, String? detail)? onProgress,
  }) async {
    onProgress?.call(ProcessingStage.extractingText, null);
    final run = debug.start(DebugRunMode.phone);
    run?.record(DebugStage.documentInput, durationMs: 0, input: {'file_kind': kind.name});
    final TextExtractionResult extraction;
    final sw = Stopwatch()..start();
    try {
      extraction = await textExtractor.extract(
        path,
        kind,
        onProgress: (detail) => onProgress?.call(ProcessingStage.extractingText, detail),
      );
    } catch (e) {
      run?.record(DebugStage.ocr, durationMs: sw.elapsedMilliseconds, ok: false, error: DebugRunBuilder.safeError(e));
      final failed = switch (e) {
        UnreadableDocumentException() => _failed(ProcessingProblem.unreadable),
        EmptyDocumentException() => _failed(ProcessingProblem.empty),
        _ => _failed(ProcessingProblem.ocrFailed),
      };
      if (e is! UnreadableDocumentException && e is! EmptyDocumentException) AppLogger.error('text_extraction', e);
      return failed.withDebugRun(run?.build(inputKind: _inputKind(kind, null), status: 'failed'));
    }
    if (run != null) recordOcr(run, extraction, sw.elapsedMilliseconds);
    return analyzeExtraction(extraction, onProgress: onProgress, debugRun: run, kind: kind);
  }

  /// DEVELOPER ONLY: the OCR / PDF text stage of [run]: the raw text, its
  /// lines with boxes and ML Kit's own line confidence where reported, and
  /// the app's text-quality measure (app-calculated, not a model number).
  static void recordOcr(DebugRunBuilder run, TextExtractionResult e, int ms) {
    run.record(
      DebugStage.ocr,
      durationMs: ms,
      output: {
        'method': e.method.name,
        'pages': e.pageCount,
        'chars': e.text.length,
        'lines': e.text.isEmpty ? 0 : e.text.split('\n').length,
        'layout_rows': e.layout.length,
        'low_confidence_lines': e.lowConfidenceLines.length,
      },
      payload: {
        'text': e.text,
        'low_confidence_lines': e.lowConfidenceLines.toList(),
        'page_start_lines': e.pageStartLines,
        'rows': [
          for (final r in e.layout)
            {
              'page': r.page,
              'text': r.text,
              'confidence': ?r.confidence,
              'lines': [
                for (final l in r.lines)
                  {
                    'text': l.text,
                    'box': [l.left, l.top, l.right, l.bottom],
                    'confidence': ?l.confidence,
                  },
              ],
            },
        ],
      },
      confidence: e.isEmpty ? null : e.quality,
      confidenceKind: e.isEmpty ? null : 'app',
    );
  }

  static String _inputKind(DocumentFileKind? kind, TextExtractionResult? e) => switch (kind) {
        DocumentFileKind.image => (e?.pageCount ?? 1) > 1 ? 'photos' : 'photo',
        _ when e?.method == ExtractionMethod.pdfText => 'pdfText',
        DocumentFileKind.pdf => 'scannedPdf',
        _ => e?.method == ExtractionMethod.ocr ? 'photos' : 'pdfText',
      };

  /// Reads the text of each photo of a multi-page record separately (on
  /// the phone), in order. A page that cannot be read gives an empty
  /// result, so the others still count.
  Future<List<TextExtractionResult>> readPages(
    List<String> paths, {
    void Function(ProcessingStage stage, String? detail)? onProgress,
  }) async {
    final results = <TextExtractionResult>[];
    for (final (i, path) in paths.indexed) {
      onProgress?.call(ProcessingStage.extractingText, currentL10n.pagesReadingPage(i + 1, paths.length));
      try {
        results.add(await textExtractor.extract(path, DocumentFileKind.image));
      } catch (e) {
        AppLogger.error('text_extraction_page', e);
        results.add(const TextExtractionResult(text: '', method: ExtractionMethod.ocr, pageCount: 1));
      }
    }
    return results;
  }

  /// Several pages read separately, as one text: joined with [joinPages] so
  /// every value keeps the page it was read from.
  static TextExtractionResult joinExtractions(List<TextExtractionResult> pages) {
    final joined = joinPages([for (final p in pages) p.text]);
    return TextExtractionResult(
      text: joined.text,
      method: pages.any((p) => p.method == ExtractionMethod.ocr) ? ExtractionMethod.ocr : ExtractionMethod.pdfText,
      pageCount: pages.length,
      lowConfidenceLines: {for (final p in pages) ...p.lowConfidenceLines},
      pageStartLines: joined.pageStartLines,
      layout: [
        for (final (i, p) in pages.indexed)
          for (final r in p.layout) r.onPage(i + 1),
      ],
      pageSizes: {
        for (final (i, p) in pages.indexed) i + 1: ?p.pageSizes[1],
      },
    );
  }

  /// Classifies and extracts already-read text (one file, or the joined
  /// pages of a multi-page record) with the built-in rules.
  Future<ProcessingOutcome> analyzeExtraction(
    TextExtractionResult extraction, {
    void Function(ProcessingStage stage, String? detail)? onProgress,
    DebugRunBuilder? debugRun,
    DocumentFileKind? kind,
  }) async {
    // Developer runs: pages read one by one arrive here already joined.
    var run = debugRun;
    if (run == null) {
      run = debug.start(DebugRunMode.phone);
      if (run != null) {
        run.record(DebugStage.documentInput, durationMs: 0, input: {'pages': extraction.pageCount});
        recordOcr(run, extraction, 0);
      }
    }
    final inputKind = _inputKind(kind, extraction);
    if (extraction.isEmpty) {
      return ProcessingOutcome(
        record: const ExtractedRecord.empty(),
        extraction: extraction,
        problem: ProcessingProblem.noText,
      ).withDebugRun(run?.build(inputKind: inputKind, status: 'failed'));
    }

    // Built-in rules.
    final sw = Stopwatch()..start();
    try {
      onProgress?.call(ProcessingStage.analyzing, null);
      final classification = classifier.classify(extraction.text);

      onProgress?.call(ProcessingStage.preparing, null);
      final raw = infoExtractor.extractRecord(extraction.text, classification, context: _context(extraction));
      run?.record(
        DebugStage.ruleExtraction,
        durationMs: sw.elapsedMilliseconds,
        input: {'chars': extraction.text.length},
        output: {
          'type': raw.type.value?.name,
          'classifier_confident': classification.confident,
          'fields': raw.fieldCount,
          'uncertain': raw.uncertainCount,
          'labs': raw.labResults.length,
          'medicines': raw.medicines.length,
          'discharge_items': raw.discharge.items.length,
        },
        payload: {
          'classification': {
            'type': classification.type.name,
            'confident': classification.confident,
            'scores': {for (final e in classification.scores.entries) e.key.name: e.value},
          },
          'record': ExtractionJson.serialise('rules', raw, classification: classification),
        },
      );
      sw.reset();
      // Independent local checks; only whitelisted, evidence-backed
      // corrections are applied, each with a review entry.
      final reconciled = const ReconciliationService().reconcile(raw, extraction: extraction);
      final record = reconciled.record;
      if (run != null) {
        recordVerification(run, reconciled, sw.elapsedMilliseconds);
        run.record(
          DebugStage.finalExtraction,
          durationMs: 0,
          output: {'fields': record.fieldCount, 'uncertain': record.uncertainCount},
          payload: ExtractionJson.serialise('final', record, classification: classification),
        );
      }
      onProgress?.call(ProcessingStage.ready, null);
      // Only counts are logged; never the text or values.
      AppLogger.event('document_analyzed engine=rules fields=${record.fieldCount} uncertain=${record.uncertainCount}');
      return ProcessingOutcome(
        record: record,
        extraction: extraction,
        engine: ExtractionEngine.rules,
        reviews: reconciled.reviews,
        missing: reconciled.missing,
      ).withDebugRun(run?.build(
        documentType: record.type.value?.name,
        inputKind: inputKind,
        fields: const ReconciliationAuditor().audit(
          rules: raw,
          finalRecord: record,
          reviews: reconciled.reviews,
          findings: reconciled.findings,
        ),
        finalJson: jsonEncode(ExtractionJson.serialise('final', record, classification: classification)),
      ));
    } catch (e) {
      AppLogger.error('information_extraction', e);
      run?.record(DebugStage.ruleExtraction, durationMs: sw.elapsedMilliseconds, ok: false, error: DebugRunBuilder.safeError(e));
      return ProcessingOutcome(
        record: const ExtractedRecord.empty(),
        extraction: extraction,
        problem: ProcessingProblem.extractionFailed,
      ).withDebugRun(run?.build(inputKind: inputKind, status: 'failed'));
    }
  }

  /// DEVELOPER ONLY: the local verifier's stage: what it corrected,
  /// flagged or found missing, and why.
  static void recordVerification(DebugRunBuilder run, ReconciledRecord reconciled, int ms) {
    final f = reconciled.findings;
    int count(FieldReviewStatus s) => f.where((x) => x.status == s).length;
    run.record(
      DebugStage.localVerification,
      durationMs: ms,
      output: {
        'corrected': count(FieldReviewStatus.autoCorrected),
        'flagged': count(FieldReviewStatus.needsReview),
        'not_found': count(FieldReviewStatus.notFound),
        'reviews': reconciled.reviews.length,
      },
      payload: {
        'findings': [
          for (final x in f)
            {
              'field': x.fieldKey,
              'status': x.status.dbValue,
              'rule': x.rule,
              'part': ?x.part,
              'original': ?x.original,
              'corrected': ?x.corrected,
              'evidence': ?x.evidence,
              'page': ?x.page,
            },
        ],
        'reviews': {
          for (final e in reconciled.reviews.entries)
            e.key: {
              'status': e.value.status.dbValue,
              'reason': e.value.reason,
              'method': e.value.method,
              'original': e.value.originalValue,
              'suggested': e.value.suggestedValue,
            },
        },
      },
    );
  }

  /// Reads the document with the app's cloud AI service. Callers MUST have
  /// obtained the user's consent for this document first, naming what
  /// [cloudInputFor] says will be sent (see showCloudConsentDialog); this
  /// method does not ask and is never called by [analyze].
  ///
  /// [CloudInput.text]: only the extracted text is sent, and every returned
  /// value is grounded in it. [CloudInput.image]: the original photo at
  /// [path] is sent and every value comes back UNCERTAIN.
  /// Throws [LlmException] (safe message) on any failure.
  Future<ProcessingOutcome> analyzeWithCloud(
    ProcessingOutcome previous, {
    required String path,
    required DocumentFileKind kind,
    List<String> morePaths = const [],
  }) async {
    final reader = cloudReader;
    if (reader == null) throw const LlmUnavailableException('Cloud AI is not available in this version of the app');
    if (redactedPages case final source? when ruleFirstApplies(previous)) {
      return readIndependently(previous, source: source, path: path, kind: kind, morePaths: morePaths);
    }
    if (fieldVerifier case final v? when ruleFirstApplies(previous)) {
      return verifyWithCloud(previous, verifier: v, path: path, kind: kind, morePaths: morePaths);
    }
    final input = cloudInputFor(previous, kind);
    // Developer run: builds on the phone run's input, OCR, rules and
    // verification stages (copied; that run is not changed).
    final run = debug.start(
      DebugRunMode.hybrid,
      inherit: [
        for (final s in previous.debugRuns.where((r) => r.mode == DebugRunMode.phone).lastOrNull?.stages ??
            const <DebugStageRecord>[])
          if (s.stage.index <= DebugStage.localVerification.index) s,
      ],
    );
    lastFailedCloudRun = null;
    final CloudReadResult result;
    var pages = const <CloudPage>[];
    final sw = Stopwatch()..start();
    Map<String, Object?> sent = {'input': input?.name};
    try {
      switch (input) {
        case null:
          throw LlmException(currentL10n.rvCloudNoContent);
        case CloudInput.text:
          final text = previous.extraction!.text;
          sent = {'input': input.name, 'chars': text.length, 'bytes': utf8.encode(text).length};
          result = await reader.readText(text);
        case CloudInput.image:
          final Uint8List bytes;
          try {
            bytes = await _readFile(path);
          } catch (e) {
            AppLogger.error('cloud_read_photo', e);
            throw LlmException(currentL10n.rvCloudPhotoNotOpened);
          }
          pages = <CloudPage>[CloudPage(bytes, _mimeType(path))];
          // A record made of several photos sends every photo (at most
          // maxCloudPages), in page order.
          for (final more in morePaths.take(maxCloudPages - 1)) {
            try {
              pages.add(CloudPage(await _readFile(more), _mimeType(more)));
            } catch (e) {
              AppLogger.error('cloud_read_photo', e);
              throw LlmException(currentL10n.rvCloudPhotoNotOpened);
            }
          }
          sent = _sentImages(input, pages);
          result = pages.length == 1
              ? await reader.readImage(bytes, pages.single.mimeType)
              : await reader.readImages(pages);
        case CloudInput.pages:
          final List<Uint8List> rendered;
          try {
            rendered = await pageRenderer!.renderJpegPages(path);
          } catch (e) {
            AppLogger.error('cloud_render_pages', e);
            throw LlmException(currentL10n.rvCloudPdfNotPrepared);
          }
          if (rendered.isEmpty) throw LlmException(currentL10n.rvCloudPdfNotPrepared);
          pages = [for (final r in rendered) CloudPage(r, 'image/jpeg')];
          sent = _sentImages(input, pages);
          result = await reader.readImages(pages);
      }
    } catch (e) {
      if (run != null) {
        run.record(DebugStage.geminiInvocation,
            durationMs: sw.elapsedMilliseconds, ok: false, error: DebugRunBuilder.safeError(e), input: sent);
        lastFailedCloudRun = run.build(inputKind: _inputKind(kind, previous.extraction), status: 'failed');
      }
      rethrow;
    }
    run?.record(
      DebugStage.geminiInvocation,
      durationMs: sw.elapsedMilliseconds,
      input: sent,
      output: {'provider': result.provider, 'model': result.model, 'token_usage': 'not reported by the service'},
    );
    final c = combineWithCloud(previous, result, input, pages: pages, debugRun: run);
    // Counts only; never the text, photo or values.
    AppLogger.event(
      'document_analyzed engine=cloudAi input=${input.name} pages=${pages.length} fields=${c.extraction.record.fieldCount} '
      'uncertain=${c.extraction.record.uncertainCount} rejected=${c.extraction.rejectedValues} '
      'boxes=${c.outcome.evidence.fields.length}',
    );
    return c.outcome.withDebugRun(run?.build(
      documentType: c.outcome.record.type.value?.name,
      inputKind: _inputKind(kind, previous.extraction),
      model: result.model,
      fields: c.provenance,
      finalJson: jsonEncode(ExtractionJson.serialise('final', c.outcome.record, classification: c.classification)),
    ));
  }

  /// INDEPENDENT READING ("Read with cloud AI" on a phone reading). Every
  /// original page goes, identifiers blacked out, in batches of six; the
  /// phone's values never do. Cloud AI's reply is compared with the phone's
  /// in app code ([IndependentReconciler]): a value the phone read is never
  /// replaced. A failure throws [LlmException] and changes nothing.
  Future<ProcessingOutcome> readIndependently(
    ProcessingOutcome previous, {
    required RedactedPageSource source,
    required String path,
    required DocumentFileKind kind,
    List<String> morePaths = const [],
  }) async {
    final reader = cloudReader!;
    final extraction = previous.extraction!;
    final run = debug.start(
      DebugRunMode.hybrid,
      inherit: [
        for (final s in previous.debugRuns.where((r) => r.mode == DebugRunMode.phone).lastOrNull?.stages ??
            const <DebugStageRecord>[])
          if (s.stage.index <= DebugStage.localVerification.index) s,
      ],
    );
    lastFailedCloudRun = null;
    final List<RedactedPage> redacted;
    try {
      redacted = await source.prepare(path: path, kind: kind, morePaths: morePaths, extraction: extraction);
      if (redacted.isEmpty) throw StateError('no pages');
    } catch (e) {
      AppLogger.error('cloud_redact_pages', e);
      throw LlmException(kind == DocumentFileKind.image ? currentL10n.rvCloudPhotoNotOpened : currentL10n.rvCloudPdfNotPrepared);
    }
    final pages = [for (final r in redacted) r.page];
    final batches = inBatches(pages);
    final sent = <String, Object?>{
      'mode': 'independent',
      'phone_values_sent': false,
      'pages': pages.length,
      'batches': batches.length,
      'bytes': pages.fold<int>(0, (n, p) => n + p.bytes.length),
      'identifier_boxes_blacked_out': redacted.fold<int>(0, (n, r) => n + r.masks),
    };
    final sw = Stopwatch()..start();
    final replies = <Map<String, Object?>>[];
    final firstPages = <int>[];
    var model = '';
    var provider = '';
    try {
      var next = 1;
      for (final b in batches) {
        final key = crypto.sha256
            .convert(utf8.encode(['independent', for (final p in b) crypto.sha256.convert(p.bytes).toString()].join('|')))
            .toString();
        final r = _fullCache[key] ?? await reader.readImages(b);
        _fullCache[key] = r;
        replies.add(r.reply);
        firstPages.add(next);
        next += b.length;
        model = r.model;
        provider = r.provider;
      }
    } catch (e) {
      if (run != null) {
        run.record(DebugStage.geminiInvocation,
            durationMs: sw.elapsedMilliseconds, ok: false, error: DebugRunBuilder.safeError(e), input: sent);
        lastFailedCloudRun = run.build(inputKind: _inputKind(kind, extraction), status: 'failed');
      }
      rethrow;
    }
    final raw = IndependentReplyMerger.merge(replies, firstPages);
    final reading = IndependentReplyCleaner.clean(raw);
    final done = IndependentReconciler(previous.record, extraction, reading).reconcile(previousReviews: previous.reviews);
    final outcome = ProcessingOutcome(
      record: done.reconciled,
      reviews: done.rule.reviews,
      missing: previous.missing,
      extraction: extraction,
      engine: ExtractionEngine.cloudAi,
      cloudModel: model.isEmpty ? null : model,
      cloudInput: kind == DocumentFileKind.image ? CloudInput.image : CloudInput.pages,
      cloudPages: pages,
      debugRuns: previous.debugRuns,
      ruleFirst: done.rule,
    );
    AppLogger.event(
      'document_read_independently pages=${pages.length} agree=${done.count(FieldAgreement.agreement)} '
      'conflict=${done.count(FieldAgreement.conflict)} discovered=${done.count(FieldAgreement.geminiOnly)}',
    );
    if (run == null) return outcome;
    run.record(
      DebugStage.geminiInvocation,
      durationMs: sw.elapsedMilliseconds,
      input: sent,
      output: {'provider': provider, 'model': model},
      payload: {
        'endpoint': '/v1/extract',
        'phone_values_sent': false,
        'system_prompt': StructuredLlmMedicalExtractor.systemPrompt,
        'schema': StructuredLlmMedicalExtractor.schemaDescription,
        'pages': [
          for (final (i, r) in redacted.indexed)
            {
              'page': i + 1,
              'bytes': r.page.bytes.length,
              'sha256': crypto.sha256.convert(r.page.bytes).toString(),
              'identifier_boxes_blacked_out': r.masks,
              'ocr_rows_searched': r.ocrRows,
            },
        ],
      },
    );
    run.record(DebugStage.geminiResponse, durationMs: 0, output: {'batches': replies.length}, payload: raw);
    // A failed transcript only loses the audit.
    Map<String, Object?>? audit;
    if (reader is TranscriptReader) {
      final t = reader as TranscriptReader;
      final tw = Stopwatch()..start();
      try {
        final merged = <Object?>[];
        var next = 0;
        for (final b in batches) {
          final r = await t.transcribe(b);
          for (final p in (r.reply['pages'] as List? ?? const [])) {
            if (p is Map) merged.add({...p, 'page': ((p['page'] as num?)?.toInt() ?? 1) + next});
          }
          next += b.length;
        }
        audit = CompletenessAudit.audit({'pages': merged}, [
          for (final v in flattenRecord(done.reconciled).values) ?v.value,
          for (final f in done.fields) ?f.gemini,
          for (final e in reading.excluded) e.field.value,
        ]);
        run.record(DebugStage.geminiInvocation,
            durationMs: tw.elapsedMilliseconds, input: {'mode': 'transcript', 'pages': pages.length}, output: {'lines': audit['lines_total']});
      } catch (e) {
        run.record(DebugStage.geminiInvocation,
            durationMs: tw.elapsedMilliseconds, ok: false, error: DebugRunBuilder.safeError(e), input: {'mode': 'transcript'});
      }
    }
    final classification = const DocumentClassifier().classify(extraction.text);
    run.record(
      DebugStage.reconciliation,
      durationMs: 0,
      output: {
        'merge': 'independent',
        for (final a in FieldAgreement.values) a.name: done.count(a),
        'auto_added': done.countAction(ReconcileAction.autoAdded),
        'to_check': done.countAction(ReconcileAction.needsUser),
      },
      payload: {
        'phone': ExtractionJson.serialise('phone', previous.record),
        'cleaned': reading.cleaned,
        'cleanup_log': [for (final e in reading.log) e.toJson()],
        'removed_rows': reading.removedRows,
        'discoveries': [for (final d in reading.discoveries) d.toJson()],
        'excluded': [
          for (final e in reading.excluded) {'field': e.field.toJson(), 'reason': e.reason},
        ],
        'fields': [for (final f in done.fields) f.toJson()],
        'completeness_audit': ?audit,
        'gemini_as_read': ExtractionJson.serialise('gemini', done.gemini),
      },
    );
    final shown = withoutPendingSuggestions(outcome.record);
    run.record(
      DebugStage.finalExtraction,
      durationMs: 0,
      output: {'fields': outcome.record.fieldCount, 'uncertain': outcome.record.uncertainCount},
      payload: ExtractionJson.serialise('final', shown, classification: classification),
    );
    final byKey = {for (final f in done.fields) f.key: f};
    return outcome.withDebugRun(run.build(
      documentType: outcome.record.type.value?.name,
      inputKind: _inputKind(kind, extraction),
      model: model,
      fields: [
        for (final p in const ReconciliationAuditor().audit(
          rules: previous.record,
          gemini: done.gemini,
          finalRecord: outcome.record,
          reviews: outcome.reviews,
        ))
          byKey[p.fieldKey] == null
              ? p
              : FieldProvenance(
                  fieldKey: p.fieldKey,
                  rule: p.rule,
                  verifier: p.verifier,
                  gemini: p.gemini,
                  finalValue: p.finalValue,
                  selectedSource: p.selectedSource,
                  change: p.change,
                  decision: '${byKey[p.fieldKey]!.agreement.name} / ${byKey[p.fieldKey]!.action.name}',
                  reason: byKey[p.fieldKey]!.reason,
                  issues: p.issues,
                  history: p.history,
                ),
      ],
      finalJson: jsonEncode(ExtractionJson.serialise('final', shown, classification: classification)),
    ));
  }

  /// RULE-FIRST VERIFICATION (kept for builds without [redactedPages]).
  /// ("Read with cloud AI" on a phone reading).
  /// Only fields the phone is unsure about or did not find are sent, with
  /// the lines around them (and, for photos and scans, the page images,
  /// since OCR itself may be wrong). Each answer becomes a suggestion next
  /// to the phone's value; nothing is replaced (see RuleFirstVerification).
  /// A failure or malformed reply throws [LlmException] and changes nothing.
  Future<ProcessingOutcome> verifyWithCloud(
    ProcessingOutcome previous, {
    required FieldVerifier verifier,
    required String path,
    required DocumentFileKind kind,
    List<String> morePaths = const [],
  }) async {
    final extraction = previous.extraction!;
    final rf = RuleFirstVerification(previous.record, extraction);
    final request = rf.request();
    final run = debug.start(
      DebugRunMode.hybrid,
      inherit: [
        for (final s in previous.debugRuns.where((r) => r.mode == DebugRunMode.phone).lastOrNull?.stages ??
            const <DebugStageRecord>[])
          if (s.stage.index <= DebugStage.localVerification.index) s,
      ],
    );
    lastFailedCloudRun = null;
    // Photos and scans: the page images go along (OCR may be wrong).
    var pages = const <CloudPage>[];
    CloudInput input = CloudInput.text;
    final full = verificationMode() == CloudVerificationMode.full;
    if (!request.isEmpty || full) {
      if (kind == DocumentFileKind.image) {
        input = CloudInput.image;
        try {
          pages = [
            for (final p in [path, ...morePaths.take(maxCloudPages - 1)]) CloudPage(await _readFile(p), _mimeType(p)),
          ];
        } catch (e) {
          AppLogger.error('cloud_read_photo', e);
          throw LlmException(currentL10n.rvCloudPhotoNotOpened);
        }
      } else if (extraction.method == ExtractionMethod.ocr && pageRenderer != null) {
        input = CloudInput.pages;
        try {
          pages = [for (final r in await pageRenderer!.renderJpegPages(path)) CloudPage(r, 'image/jpeg')];
        } catch (e) {
          AppLogger.error('cloud_render_pages', e);
          throw LlmException(currentL10n.rvCloudPdfNotPrepared);
        }
      }
    }
    final sent = <String, Object?>{
      'mode': 'rule_first',
      'fields': request.fields.length,
      'keys': [for (final f in request.fields) '${f.fieldName} (${f.reason})'],
      'reliable_not_sent': rf.assessments.where((a) => a.need == VerificationNeed.reliable).length,
      'source_chars': request.fields.fold<int>(0, (n, f) => n + f.sourceText.length),
      'images': pages.length,
      'bytes': pages.fold<int>(0, (n, p) => n + p.bytes.length),
    };
    // Full mode: cloud AI's own reading of every field, at the same time.
    // A failure here only loses the second opinion; nothing changes.
    String? fullError;
    CloudReadResult? fullResult;
    final fullSw = Stopwatch()..start();
    Future<void> readFull() async {
      final reader = cloudReader;
      if (!full || reader == null) return;
      final key = crypto.sha256
          .convert(utf8.encode([
            'full',
            if (pages.isEmpty) extraction.text,
            for (final p in pages) crypto.sha256.convert(p.bytes).toString(),
          ].join('|')))
          .toString();
      try {
        fullResult = _fullCache[key] ??
            (pages.isEmpty
                ? await reader.readText(extraction.text)
                : pages.length == 1
                    ? await reader.readImage(pages.single.bytes, pages.single.mimeType)
                    : await reader.readImages(pages));
        _fullCache[key] = fullResult!;
      } catch (e) {
        fullError = DebugRunBuilder.safeError(e);
      }
      fullSw.stop();
    }

    final fullDone = readFull();
    final FieldVerificationReply reply;
    final sw = Stopwatch()..start();
    var cached = false;
    if (request.isEmpty) {
      reply = const FieldVerificationReply(provider: '', model: '', results: []);
    } else {
      final key = crypto.sha256
          .convert(utf8.encode([
            RuleFirstVerification.pipelineVersion,
            request.signature,
            for (final p in pages) crypto.sha256.convert(p.bytes).toString(),
          ].join('|')))
          .toString();
      final hit = _verifyCache[key];
      cached = hit != null;
      try {
        reply = hit ?? await verifier.verifyFields(request, images: pages);
      } catch (e) {
        if (run != null) {
          run.record(DebugStage.geminiInvocation,
              durationMs: sw.elapsedMilliseconds, ok: false, error: DebugRunBuilder.safeError(e), input: sent,
              payload: {'request': request.toJson()});
          lastFailedCloudRun = run.build(inputKind: _inputKind(kind, extraction), status: 'failed');
        }
        rethrow;
      }
      _verifyCache[key] = reply;
    }
    run?.record(
      DebugStage.geminiInvocation,
      durationMs: sw.elapsedMilliseconds,
      input: sent,
      output: {
        'provider': reply.provider,
        'model': reply.model,
        'cached': cached,
        'token_usage': 'not reported by the service',
      },
      payload: {'request': request.toJson()},
    );
    run?.record(
      DebugStage.geminiResponse,
      durationMs: 0,
      output: {
        'results': reply.results.length,
        for (final d in VerificationDecision.values) d.wire: reply.results.where((r) => r.decision == d).length,
        'confidence': 'model-reported, never used as proof',
      },
      payload: {'results': [for (final r in reply.results) r.toJson()]},
    );
    await fullDone;
    final geminiFull = fullResult == null ? null : GeminiFullReading.toRecord(fullResult!.reply);
    if (full) {
      run?.record(
        DebugStage.geminiInvocation,
        durationMs: fullSw.elapsedMilliseconds,
        ok: fullError == null,
        error: fullError,
        input: {'mode': 'full_extraction', 'images': pages.length, 'chars': pages.isEmpty ? extraction.text.length : 0},
        output: {if (fullResult != null) 'model': fullResult!.model},
      );
      if (fullResult != null) {
        run?.record(DebugStage.geminiResponse, durationMs: 0, output: {'mode': 'full_extraction'}, payload: fullResult!.reply);
      }
    }
    sw.reset();
    final applied = rf.apply(reply, previousReviews: previous.reviews, gemini: geminiFull);
    final outcome = ProcessingOutcome(
      record: applied.record,
      reviews: applied.reviews,
      missing: previous.missing,
      extraction: extraction,
      engine: ExtractionEngine.cloudAi,
      cloudModel: reply.model.isEmpty ? null : reply.model,
      cloudInput: input,
      cloudPages: pages,
      debugRuns: previous.debugRuns,
      ruleFirst: applied,
    );
    AppLogger.event(
      'document_verified sent=${request.fields.length} confirmed=${applied.count(VerificationDecision.confirmed)} '
      'suggested=${applied.count(VerificationDecision.correctionSuggested)} '
      'found=${applied.count(VerificationDecision.missingValueFound)} images=${pages.length}',
    );
    if (run == null) return outcome;
    final classification = const DocumentClassifier().classify(extraction.text);
    run.record(
      DebugStage.reconciliation,
      durationMs: sw.elapsedMilliseconds,
      output: {
        'merge': 'rule_first',
        'sent': request.fields.length,
        for (final d in VerificationDecision.values) d.wire: applied.count(d),
      },
      payload: {
        'decisions': {for (final e in applied.decisions.entries) e.key: e.value.wire},
        'added_by_gemini_full_reading': applied.addedByGemini,
        'reliable_agrees': applied.reliableAgrees,
        'reliable_but_gemini_differs': [
          for (final d in applied.reliableDiffers) {'field': d.key, 'rule': d.rule, 'gemini': d.gemini},
        ],
        'gemini_as_read': ExtractionJson.serialise('gemini', acceptAllSuggestions(applied.record)),
      },
    );
    run.record(
      DebugStage.finalExtraction,
      durationMs: 0,
      output: {'fields': outcome.record.fieldCount, 'uncertain': outcome.record.uncertainCount},
      payload: ExtractionJson.serialise('final', withoutPendingSuggestions(outcome.record), classification: classification),
    );
    return outcome.withDebugRun(run.build(
      documentType: outcome.record.type.value?.name,
      inputKind: _inputKind(kind, extraction),
      model: reply.model,
      fields: const ReconciliationAuditor().audit(
        rules: previous.record,
        gemini: applied.gemini ?? acceptAllSuggestions(applied.record),
        finalRecord: outcome.record,
        reviews: outcome.reviews,
      ),
      finalJson: jsonEncode(ExtractionJson.serialise('final', withoutPendingSuggestions(outcome.record),
          classification: classification)),
    ));
  }

  static Map<String, Object?> _sentImages(CloudInput input, List<CloudPage> pages) => {
        'input': input.name,
        'images': pages.length,
        'bytes': pages.fold<int>(0, (n, p) => n + p.bytes.length),
        'mime': [for (final p in pages) p.mimeType],
      };

  /// Everything "Read with cloud AI" does with a reply, after the call:
  /// grounding, the field-by-field merge with the rules' reading,
  /// medicine cross-check and local reconciliation. Pure; used by
  /// [analyzeWithCloud] and the PC benchmark runner, so both do the same.
  static CloudCombination combineWithCloud(
    ProcessingOutcome previous,
    CloudReadResult result,
    CloudInput input, {
    List<CloudPage> pages = const [],
    DebugRunBuilder? debugRun,
  }) {
    final run = debugRun;
    run?.record(
      DebugStage.geminiResponse,
      durationMs: 0,
      output: _replySummary(result.reply),
      payload: {'provider': result.provider, 'model': result.model, 'reply': result.reply},
    );
    final sw = Stopwatch()..start();
    LlmExtraction x;
    ExtractedRecord cloudRecord;
    var evidence = EvidenceIndex.empty;
    var decisions = const <String, FieldDecision>{};
    final extraction = previous.extraction;
    switch (input) {
      case CloudInput.text:
        final text = extraction!.text;
        final cloud = LlmMedicalExtractor.ground(
          StructuredLlmMedicalExtractor.toGroundingShape(result.reply),
          text,
          context: _context(extraction),
        );
        cloudRecord = cloud.record;
        // Rules + cloud AI, merged field by field (HybridMedicalExtractor):
        // agreement is FOUND, a disagreement is decided by the text or left
        // to the user, and no unwritten AI value is ever shown.
        if (previous.engine == ExtractionEngine.rules && previous.problem == null) {
          final merged = HybridMedicalExtractor.merge(
            text,
            previous.record,
            cloud.record,
            context: _context(extraction),
            llmRejected: cloud.rejectedValues,
          );
          decisions = merged.decisions;
          x = LlmExtraction(record: merged.record, rejectedValues: merged.rejectedValues, truncated: cloud.truncated);
        } else {
          x = cloud;
        }
        // The same medicine on two pages (e.g. a table and the notes).
        x = LlmExtraction(
          record: x.record.copyWith(medicines: MedicineCrossCheck.apply(x.record.medicines)),
          rejectedValues: x.rejectedValues,
          truncated: x.truncated,
        );
      case CloudInput.image:
      case CloudInput.pages:
        evidence = EvidenceIndex.fromReply(result.reply, pageCount: pages.isEmpty ? 1 : pages.length);
        x = fromImages(result.reply, evidence);
        cloudRecord = x.record;
    }
    final reconciled = previous.reconcileAi(x, input);
    final outcome = previous.withAiReconciled(
      x,
      reconciled,
      ExtractionEngine.cloudAi,
      cloudModel: result.model,
      cloudInput: input,
      cloudPages: pages,
      evidence: evidence,
      decisions: decisions,
    );
    final classification = extraction == null || extraction.isEmpty
        ? null
        : const DocumentClassifier().classify(extraction.text);
    final provenance = const ReconciliationAuditor().audit(
      rules: previous.record,
      gemini: cloudRecord,
      finalRecord: outcome.record,
      decisions: decisions,
      reviews: outcome.reviews,
      findings: reconciled.findings,
    );
    if (run != null) {
      run.record(
        DebugStage.reconciliation,
        durationMs: sw.elapsedMilliseconds,
        output: {
          'merge': input == CloudInput.text ? 'field_by_field' : 'image',
          'rejected': x.rejectedValues,
          'uncertain': outcome.record.uncertainCount,
          'reviews': outcome.reviews.length,
          'conflicts': provenance.where((p) => p.isConflict).length,
        },
        payload: {
          'gemini_as_read': ExtractionJson.serialise('gemini', cloudRecord),
          'decisions': {for (final e in decisions.entries) e.key: e.value.toString()},
          'reviews': {
            for (final e in outcome.reviews.entries)
              e.key: {
                'status': e.value.status.dbValue,
                'reason': e.value.reason,
                'original': e.value.originalValue,
                'suggested': e.value.suggestedValue,
                'source': e.value.suggestionSource?.dbValue,
              },
          },
        },
      );
      run.record(
        DebugStage.finalExtraction,
        durationMs: 0,
        output: {'fields': outcome.record.fieldCount, 'uncertain': outcome.record.uncertainCount},
        payload: ExtractionJson.serialise('final', outcome.record, classification: classification),
      );
    }
    return CloudCombination(
      outcome: outcome,
      extraction: x,
      cloudRecord: cloudRecord,
      provenance: provenance,
      classification: classification,
    );
  }

  /// Value-free shape of a cloud reply: how many fields have each status.
  static Map<String, Object?> _replySummary(Map<String, Object?> reply) {
    var found = 0, uncertain = 0, missing = 0;
    for (final v in reply.values) {
      if (v is Map && v['status'] is String) {
        switch ('${v['status']}'.toUpperCase()) {
          case 'FOUND':
            found++;
          case 'UNCERTAIN':
            uncertain++;
          default:
            missing++;
        }
      }
    }
    return {
      'keys': reply.length,
      'found': found,
      'uncertain': uncertain,
      'missing': missing,
      'medicines': (reply['medicines'] as List?)?.length ?? 0,
      'lab_results': (reply['lab_results'] as List?)?.length ?? 0,
      'imaging': reply['imaging'] != null,
      'discharge': reply['discharge'] != null,
      'confidence': 'not reported by the model',
    };
  }

  /// A reply read from page images: every value UNCERTAIN (there is no
  /// text to check against), medicines tagged with the page their box is
  /// on, and a medicine written on two pages cross-checked.
  static LlmExtraction fromImages(Map<String, Object?> reply, EvidenceIndex evidence) {
    final x = LlmMedicalExtractor.groundUnverified(StructuredLlmMedicalExtractor.toGroundingShape(reply));
    final used = <String, int>{};
    final meds = <ExtractedItem<Medicine>>[];
    for (final item in x.record.medicines) {
      final key = EvidenceIndex.nameKey(item.value.name);
      final boxes = evidence.medicines[key];
      final n = used[key] = (used[key] ?? 0) + 1;
      final box = boxes == null || boxes.isEmpty ? null : boxes[(n - 1).clamp(0, boxes.length - 1)];
      meds.add(
        box == null ? item : item.withValue(item.value.withPage(box.page), uncertainReason: item.uncertainReason),
      );
    }
    // No text to classify sections: a row that reads like a reference table
    // entry ("G3a" / "45-59") says so instead of the generic reason.
    final labs = [
      for (final item in x.record.labResults)
        SectionClassifier.looksLikeReferenceEntry(item.value)
            ? ExtractedItem(item.value, uncertainReason: RecordChecks.maybeReferenceTableReason)
            : item,
    ];
    return LlmExtraction(
      record: x.record.copyWith(labResults: labs, medicines: MedicineCrossCheck.apply(meds)),
      rejectedValues: x.rejectedValues,
      truncated: x.truncated,
    );
  }

  static String _mimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  static ExtractionContext _context(TextExtractionResult e) => ExtractionContext(
    fromOcr: e.method == ExtractionMethod.ocr,
    ocrQuality: e.quality,
    lowConfidenceLines: e.lowConfidenceLines,
    pageStartLines: e.pageStartLines,
  );

  static ProcessingOutcome _failed(ProcessingProblem problem) =>
      ProcessingOutcome(record: const ExtractedRecord.empty(), problem: problem);
}

/// What [DocumentProcessingService.combineWithCloud] produced.
class CloudCombination {
  const CloudCombination({
    required this.outcome,
    required this.extraction,
    required this.cloudRecord,
    required this.provenance,
    this.classification,
  });

  /// What the review screen shows.
  final ProcessingOutcome outcome;

  /// The merged reading before local reconciliation.
  final LlmExtraction extraction;

  /// The cloud's reading on its own, as the app understood it (grounded
  /// for text; unverified for images), before merging.
  final ExtractedRecord cloudRecord;
  final List<FieldProvenance> provenance;
  final Classification? classification;
}
