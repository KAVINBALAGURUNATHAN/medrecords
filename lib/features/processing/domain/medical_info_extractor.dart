import 'extracted_record.dart';

export 'rule_based_medical_extractor.dart';

/// Turns a document's text into a FOUND / MISSING / UNCERTAIN record.
///
/// Implementations:
/// - [RuleBasedMedicalExtractor]: built-in rules (production default).
/// - `StructuredLlmMedicalExtractor`: an LLM reading the same text, with
///   every value grounded in that text. Used for the app's cloud reading
///   (grounding) and, in the benchmarks, with Ollama or Gemini.
///
/// All implementations receive the same text and context, so they can be
/// compared on the same documents and ground truth.
abstract interface class MedicalInfoExtractor {
  /// Short name for reports, e.g. "Rules", "Gemini".
  String get name;

  /// True when [extract] sends the text off the device.
  bool get sendsDataOffDevice;

  /// Never saves anything; the result still has to be reviewed by the user.
  Future<ExtractorOutput> extract(String text, {ExtractionContext context = const ExtractionContext()});
}

/// One extraction result plus what the evidence check did.
class ExtractorOutput {
  const ExtractorOutput({
    required this.record,
    this.rejectedValues = 0,
    this.truncated = false,
    this.rawReply,
    this.decisions = const {},
    this.fallbackReason,
    this.llmFailure,
    this.llmError,
  });

  /// Hybrid only: the LLM's own safe error message (e.g. "Gemini daily
  /// quota used up"), never document content.
  final String? llmError;

  /// Hybrid only: why the LLM part was not used (rules-only result). Lets
  /// the benchmark count malformed replies and timeouts.
  final LlmFailure? llmFailure;

  final ExtractedRecord record;

  /// Values discarded because they are not written in the document.
  final int rejectedValues;

  /// The text was longer than the model's input limit and was trimmed.
  final bool truncated;

  /// The model's raw reply, for the benchmark report only. Contains medical
  /// data: never log it.
  final String? rawReply;

  /// Per field: which extractor the value came from and how it was
  /// validated (hybrid extraction). For debugging and the benchmark; holds
  /// no medical values.
  final Map<String, FieldDecision> decisions;

  /// Set when part of the extraction failed and a fallback was used (safe,
  /// non-medical text).
  final String? fallbackReason;
}

/// Why a hybrid extraction fell back to the rules alone.
enum LlmFailure {
  /// The reply was not valid JSON in the expected shape.
  malformed,

  /// The model did not answer in time.
  timeout,

  /// The reply had nothing usable in it.
  empty,

  /// The user chose not to wait.
  skipped,

  /// Any other error (network, quota, model unavailable).
  error,
}

/// Where a merged value came from.
enum DecisionSource { rules, llm, both, none }

/// How a merged value was checked.
enum DecisionValidation {
  /// Supported by the document text.
  grounded,

  /// Kept, but the user must confirm it.
  uncertain,

  /// Discarded: not supported by the document or the wrong kind of value.
  rejected,

  /// Neither extractor found anything.
  missing,
}

/// Provenance of one merged field. Never contains medical values.
class FieldDecision {
  const FieldDecision(this.source, this.validation, [this.note = '']);

  final DecisionSource source;
  final DecisionValidation validation;

  /// Short, value-free explanation, e.g. "rules and AI agree".
  final String note;

  @override
  String toString() => '${source.name}/${validation.name}${note.isEmpty ? '' : ' ($note)'}';
}

/// What the text came from, used to decide how much to trust it.
class ExtractionContext {
  const ExtractionContext({
    this.fromOcr = false,
    this.ocrQuality = 1,
    this.lowConfidenceLines = const {},
    this.pageStartLines = const [],
  });

  final bool fromOcr;

  /// TextExtractionResult.quality (share of word-like tokens).
  final double ocrQuality;

  /// Lines the OCR engine reported low confidence for.
  final Set<String> lowConfidenceLines;

  /// 1-based line number of the text where each page starts (page 1 first);
  /// empty when unknown. Used only to record which page a value came from.
  final List<int> pageStartLines;
}
