import 'dart:async';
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
  });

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
      );

  ProcessingOutcome withAi(
    LlmExtraction x,
    ExtractionEngine engine, {
    String? cloudModel,
    CloudInput? cloudInput,
    List<CloudPage> cloudPages = const [],
    EvidenceIndex evidence = EvidenceIndex.empty,
  }) {
    final reconciled = const ReconciliationService().reconcile(
      x.record,
      extraction: cloudInput == CloudInput.text ? extraction : null,
      method: cloudInput == CloudInput.text ? 'hybrid' : 'cloudAi',
      readBefore: cloudInput == CloudInput.text ? null : record,
    );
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
  }) : _readFile = readFile ?? ((path) => File(path).readAsBytes()),
       cloudConsent = cloudConsent ?? CloudConsentPreference.memory();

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
    final TextExtractionResult extraction;
    try {
      extraction = await textExtractor.extract(
        path,
        kind,
        onProgress: (detail) => onProgress?.call(ProcessingStage.extractingText, detail),
      );
    } on UnreadableDocumentException {
      return _failed(ProcessingProblem.unreadable);
    } on EmptyDocumentException {
      return _failed(ProcessingProblem.empty);
    } catch (e) {
      AppLogger.error('text_extraction', e);
      return _failed(ProcessingProblem.ocrFailed);
    }
    return analyzeExtraction(extraction, onProgress: onProgress);
  }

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
  }) async {
    if (extraction.isEmpty) {
      return ProcessingOutcome(
        record: const ExtractedRecord.empty(),
        extraction: extraction,
        problem: ProcessingProblem.noText,
      );
    }

    // Built-in rules.
    try {
      onProgress?.call(ProcessingStage.analyzing, null);
      final classification = classifier.classify(extraction.text);

      onProgress?.call(ProcessingStage.preparing, null);
      final raw = infoExtractor.extractRecord(extraction.text, classification, context: _context(extraction));
      // Independent local checks; only whitelisted, evidence-backed
      // corrections are applied, each with a review entry.
      final reconciled = const ReconciliationService().reconcile(raw, extraction: extraction);
      final record = reconciled.record;
      onProgress?.call(ProcessingStage.ready, null);
      // Only counts are logged; never the text or values.
      AppLogger.event('document_analyzed engine=rules fields=${record.fieldCount} uncertain=${record.uncertainCount}');
      return ProcessingOutcome(
        record: record,
        extraction: extraction,
        engine: ExtractionEngine.rules,
        reviews: reconciled.reviews,
        missing: reconciled.missing,
      );
    } catch (e) {
      AppLogger.error('information_extraction', e);
      return ProcessingOutcome(
        record: const ExtractedRecord.empty(),
        extraction: extraction,
        problem: ProcessingProblem.extractionFailed,
      );
    }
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
    final input = cloudInputFor(previous, kind);
    LlmExtraction x;
    final CloudReadResult result;
    var pages = const <CloudPage>[];
    var evidence = EvidenceIndex.empty;
    switch (input) {
      case null:
        throw LlmException(currentL10n.rvCloudNoContent);
      case CloudInput.text:
        final extraction = previous.extraction!;
        result = await reader.readText(extraction.text);
        final cloud = LlmMedicalExtractor.ground(
          StructuredLlmMedicalExtractor.toGroundingShape(result.reply),
          extraction.text,
          context: _context(extraction),
        );
        // Rules + cloud AI, merged field by field (HybridMedicalExtractor):
        // agreement is FOUND, a disagreement is decided by the text or left
        // to the user, and no unwritten AI value is ever shown.
        if (previous.engine == ExtractionEngine.rules && previous.problem == null) {
          final merged = HybridMedicalExtractor.merge(
            extraction.text,
            previous.record,
            cloud.record,
            context: _context(extraction),
            llmRejected: cloud.rejectedValues,
          );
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
        result = pages.length == 1
            ? await reader.readImage(bytes, pages.single.mimeType)
            : await reader.readImages(pages);
        evidence = EvidenceIndex.fromReply(result.reply, pageCount: pages.length);
        x = fromImages(result.reply, evidence);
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
        result = await reader.readImages(pages);
        evidence = EvidenceIndex.fromReply(result.reply, pageCount: pages.length);
        x = fromImages(result.reply, evidence);
    }
    // Counts only; never the text, photo or values.
    AppLogger.event(
      'document_analyzed engine=cloudAi input=${input.name} pages=${pages.length} fields=${x.record.fieldCount} '
      'uncertain=${x.record.uncertainCount} rejected=${x.rejectedValues} boxes=${evidence.fields.length}',
    );
    return previous.withAi(
      x,
      ExtractionEngine.cloudAi,
      cloudModel: result.model,
      cloudInput: input,
      cloudPages: pages,
      evidence: evidence,
    );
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
