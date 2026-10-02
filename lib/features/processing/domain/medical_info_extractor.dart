import 'extracted_record.dart';

export 'rule_based_medical_extractor.dart';

/// Turns a document's text into a FOUND / MISSING / UNCERTAIN record.
///
/// Implementations:
/// - [RuleBasedMedicalExtractor]: built-in rules (production default).
/// - `StructuredLlmMedicalExtractor`: an LLM reading the same text, with
///   every value grounded in that text. Used with an on-device model
///   (`LocalLLMMedicalExtractor`) or, in the benchmark only, Gemini.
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
  const ExtractorOutput({required this.record, this.rejectedValues = 0, this.truncated = false, this.rawReply});

  final ExtractedRecord record;

  /// Values discarded because they are not written in the document.
  final int rejectedValues;

  /// The text was longer than the model's input limit and was trimmed.
  final bool truncated;

  /// The model's raw reply, for the benchmark report only. Contains medical
  /// data: never log it.
  final String? rawReply;
}

/// What the text came from, used to decide how much to trust it.
class ExtractionContext {
  const ExtractionContext({this.fromOcr = false, this.ocrQuality = 1, this.lowConfidenceLines = const {}});

  final bool fromOcr;

  /// TextExtractionResult.quality (share of word-like tokens).
  final double ocrQuality;

  /// Lines the OCR engine reported low confidence for.
  final Set<String> lowConfidenceLines;
}
