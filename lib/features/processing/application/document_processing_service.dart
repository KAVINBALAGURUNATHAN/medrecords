import 'dart:async';

import '../../../core/security/app_logger.dart';
import '../../documents/domain/document_repository.dart';
import '../../documents/domain/medical_details.dart';
import '../../documents/domain/medical_document.dart';
import '../domain/document_classifier.dart';
import '../domain/extracted_record.dart';
import '../domain/hybrid_medical_extractor.dart';
import '../domain/llm_client.dart';
import '../domain/llm_medical_extractor.dart';
import '../domain/medical_info_extractor.dart';
import '../domain/structured_llm_medical_extractor.dart';
import '../domain/text_extraction.dart';

enum ProcessingStage {
  importing('Importing…'),
  extractingText('Extracting text…'),
  analyzing('Analyzing document…'),
  preparing('Preparing record…'),
  ready('Ready for review');

  const ProcessingStage(this.label);
  final String label;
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
  });

  /// Raw, unverified extraction. Empty when [problem] is set.
  final ExtractedRecord record;
  final TextExtractionResult? extraction;
  final ProcessingProblem? problem;

  /// What produced [record]; null when nothing could be extracted.
  final ExtractionEngine? engine;

  /// Set when an AI model was tried but the rules were used instead
  /// (safe, non-medical text, e.g. "On-device AI is not installed").
  final String? aiFallbackReason;

  /// AI values discarded because they were not written in the document.
  final int rejectedAiValues;

  /// The document was longer than the AI model's input limit.
  final bool truncated;

  /// Hybrid only: where each value came from and how it was checked. For
  /// debugging; holds no medical values and is not shown to users.
  final Map<String, FieldDecision> decisions;

  ProcessingOutcome withAi(LlmExtraction x, ExtractionEngine engine) => ProcessingOutcome(
    record: x.record,
    extraction: extraction,
    engine: engine,
    rejectedAiValues: x.rejectedValues,
    truncated: x.truncated,
  );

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
    this.onDeviceLlm,
    this.cloudLlm,
    this.llmExtractor = const LlmMedicalExtractor(),
  });

  final DocumentTextExtractor textExtractor;
  final DocumentRepository documents;
  final Future<String> Function(String path) fingerprinter;
  final DocumentClassifier classifier;
  final RuleBasedMedicalExtractor infoExtractor;

  /// Used automatically when available (nothing leaves the phone).
  final LlmClient? onDeviceLlm;

  /// Used ONLY through [analyzeWithCloud], which the UI calls after the
  /// user has given consent for that specific document.
  final LlmClient? cloudLlm;
  final LlmMedicalExtractor llmExtractor;

  Future<bool> cloudAvailable() async => cloudLlm != null && await cloudLlm!.isAvailable();

  /// SHA-256 of the file's bytes.
  Future<String> fingerprint(String path) => fingerprinter(path);

  /// An already-saved document with byte-identical content, if any.
  Future<MedicalDocument?> findDuplicate(String contentHash) => documents.findByContentHash(contentHash);

  /// Completed by [skipAi] while the on-device AI is reading.
  Completer<void>? _skipAi;

  /// Stop waiting for the on-device AI and use the built-in rules now.
  void skipAi() {
    final skip = _skipAi;
    if (skip != null && !skip.isCompleted) skip.complete();
  }

  /// [onAiStarted] is called when the on-device AI starts reading (the
  /// slow part), so the UI can show a timer and a "use rules now" option.
  Future<ProcessingOutcome> analyze(
    String path,
    DocumentFileKind kind, {
    void Function(ProcessingStage stage, String? detail)? onProgress,
    void Function()? onAiStarted,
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

    if (extraction.isEmpty) {
      return ProcessingOutcome(
        record: const ExtractedRecord.empty(),
        extraction: extraction,
        problem: ProcessingProblem.noText,
      );
    }

    // 1. Hybrid (rules + on-device AI, merged and checked against the
    //    text), when the model is installed. The hybrid itself falls back
    //    to the rules if the model fails; any other failure does too.
    String? fallbackReason;
    final llm = onDeviceLlm;
    if (llm != null) {
      try {
        if (await llm.isAvailable()) {
          onProgress?.call(ProcessingStage.analyzing, 'Reading with built-in rules and on-device AI…');
          final skip = _skipAi = Completer<void>();
          final hybrid = HybridMedicalExtractor(
            rules: infoExtractor,
            llm: LocalLLMMedicalExtractor(llm),
            classifier: classifier,
            skipLlm: skip.future,
          );
          onAiStarted?.call();
          final ExtractorOutput x;
          try {
            x = await hybrid.extract(extraction.text, context: _context(extraction));
          } finally {
            _skipAi = null;
          }
          onProgress?.call(ProcessingStage.ready, null);
          final usedAi = x.fallbackReason == null;
          AppLogger.event(
            'document_analyzed engine=${usedAi ? 'hybrid' : 'rules'} fields=${x.record.fieldCount} '
            'uncertain=${x.record.uncertainCount} rejected=${x.rejectedValues}',
          );
          return ProcessingOutcome(
            record: x.record,
            extraction: extraction,
            engine: usedAi ? ExtractionEngine.hybrid : ExtractionEngine.rules,
            aiFallbackReason: x.fallbackReason,
            rejectedAiValues: x.rejectedValues,
            truncated: x.truncated,
            decisions: x.decisions,
          );
        }
        fallbackReason = 'On-device AI is not installed, so built-in rules were used.';
      } catch (e) {
        AppLogger.error('hybrid_extraction', e);
        fallbackReason = 'On-device AI could not read this document, so built-in rules were used.';
      }
    }

    // 2. Built-in rules.
    try {
      onProgress?.call(ProcessingStage.analyzing, null);
      final classification = classifier.classify(extraction.text);

      onProgress?.call(ProcessingStage.preparing, null);
      final record = infoExtractor.extractRecord(extraction.text, classification, context: _context(extraction));
      onProgress?.call(ProcessingStage.ready, null);
      // Only counts are logged; never the text or values.
      AppLogger.event('document_analyzed engine=rules fields=${record.fieldCount} uncertain=${record.uncertainCount}');
      return ProcessingOutcome(
        record: record,
        extraction: extraction,
        engine: ExtractionEngine.rules,
        aiFallbackReason: fallbackReason,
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

  /// Re-reads already extracted text with the cloud model. Callers MUST
  /// have obtained the user's consent for this document first (see
  /// showCloudConsentDialog); this method does not ask. Only the extracted
  /// text is sent, never the original file. Throws [LlmException].
  Future<ProcessingOutcome> analyzeWithCloud(ProcessingOutcome previous) async {
    final client = cloudLlm;
    final extraction = previous.extraction;
    if (client == null || !await client.isAvailable()) {
      throw const LlmUnavailableException('Cloud AI is not set up');
    }
    if (extraction == null || extraction.isEmpty) {
      throw const LlmException('No text to send');
    }
    final x = await llmExtractor.extract(extraction.text, client, context: _context(extraction));
    AppLogger.event(
      'document_analyzed engine=cloudAi fields=${x.record.fieldCount} '
      'uncertain=${x.record.uncertainCount} rejected=${x.rejectedValues}',
    );
    return previous.withAi(x, ExtractionEngine.cloudAi);
  }

  static ExtractionContext _context(TextExtractionResult e) => ExtractionContext(
    fromOcr: e.method == ExtractionMethod.ocr,
    ocrQuality: e.quality,
    lowConfidenceLines: e.lowConfidenceLines,
  );

  static ProcessingOutcome _failed(ProcessingProblem problem) =>
      ProcessingOutcome(record: const ExtractedRecord.empty(), problem: problem);
}
