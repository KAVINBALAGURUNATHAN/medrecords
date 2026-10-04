import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../../../core/security/app_logger.dart';
import '../../documents/domain/document_repository.dart';
import '../../documents/domain/medical_details.dart';
import '../../documents/domain/medical_document.dart';
import '../domain/cloud_document_reader.dart';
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

/// What "Read with cloud AI" would send for a document.
enum CloudInput {
  /// Only the text already extracted on the phone; every value the cloud
  /// returns is checked against that text.
  text,

  /// The photo itself (the text was missing or too poor to use); every
  /// value comes back UNCERTAIN for the user to check.
  image,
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

  /// Cloud only: the model the app's cloud AI service used, as it reported
  /// it (e.g. "gemini-3.8-flash"). Shown in the review banner; not saved.
  final String? cloudModel;

  /// Cloud only: what was sent (the extracted text or the photo).
  final CloudInput? cloudInput;

  ProcessingOutcome withAi(
    LlmExtraction x,
    ExtractionEngine engine, {
    String? cloudModel,
    CloudInput? cloudInput,
  }) => ProcessingOutcome(
    record: x.record,
    extraction: extraction,
    engine: engine,
    rejectedAiValues: x.rejectedValues,
    truncated: x.truncated,
    cloudModel: cloudModel,
    cloudInput: cloudInput,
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
    this.cloudReader,
    Future<Uint8List> Function(String path)? readFile,
  }) : _readFile = readFile ?? ((path) => File(path).readAsBytes());

  final DocumentTextExtractor textExtractor;
  final DocumentRepository documents;
  final Future<String> Function(String path) fingerprinter;
  final DocumentClassifier classifier;
  final RuleBasedMedicalExtractor infoExtractor;

  /// Used automatically when available (nothing leaves the phone).
  final LlmClient? onDeviceLlm;

  /// The app's cloud AI service. Used ONLY through [analyzeWithCloud],
  /// which the UI calls after the user has given consent for that specific
  /// document. Null when the build has no cloud reading.
  final CloudDocumentReader? cloudReader;

  /// Reads the original file (photo) for [CloudInput.image].
  final Future<Uint8List> Function(String path) _readFile;

  bool get cloudAvailable => cloudReader != null;

  /// What [analyzeWithCloud] would send for [previous], or null when there
  /// is nothing it can send (e.g. a PDF without any text). Usable text is
  /// preferred because every value can then be checked against it; the
  /// photo is sent only when the text is missing or too poor to use.
  CloudInput? cloudInputFor(ProcessingOutcome previous, DocumentFileKind kind) {
    // A photo is always sent as the photo: on-phone OCR reads the printed
    // form but not handwriting, so its text can look fine while missing the
    // part that matters (doctor's notes, medicines).
    if (kind == DocumentFileKind.image) return CloudInput.image;
    final extraction = previous.extraction;
    final hasText = extraction != null && !extraction.isEmpty;
    return hasText ? CloudInput.text : null;
  }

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
  }) async {
    final reader = cloudReader;
    if (reader == null) throw const LlmUnavailableException('Cloud AI is not available in this version of the app');
    final input = cloudInputFor(previous, kind);
    final LlmExtraction x;
    final CloudReadResult result;
    switch (input) {
      case null:
        throw const LlmException('This document has no text or photo that can be sent');
      case CloudInput.text:
        final extraction = previous.extraction!;
        result = await reader.readText(extraction.text);
        x = LlmMedicalExtractor.ground(
          StructuredLlmMedicalExtractor.toGroundingShape(result.reply),
          extraction.text,
          context: _context(extraction),
        );
      case CloudInput.image:
        final Uint8List bytes;
        try {
          bytes = await _readFile(path);
        } catch (e) {
          AppLogger.error('cloud_read_photo', e);
          throw const LlmException('The photo could not be opened');
        }
        result = await reader.readImage(bytes, _mimeType(path));
        x = LlmMedicalExtractor.groundUnverified(StructuredLlmMedicalExtractor.toGroundingShape(result.reply));
    }
    // Counts only; never the text, photo or values.
    AppLogger.event(
      'document_analyzed engine=cloudAi input=${input.name} fields=${x.record.fieldCount} '
      'uncertain=${x.record.uncertainCount} rejected=${x.rejectedValues}',
    );
    return previous.withAi(x, ExtractionEngine.cloudAi, cloudModel: result.model, cloudInput: input);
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
  );

  static ProcessingOutcome _failed(ProcessingProblem problem) =>
      ProcessingOutcome(record: const ExtractedRecord.empty(), problem: problem);
}
