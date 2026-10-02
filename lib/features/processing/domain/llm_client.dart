/// A text-generation model used for structured extraction.
///
/// Implementations: on-device (runs on the phone, nothing leaves it) and
/// cloud (sends the document TEXT to a provider; only ever called after the
/// user consents for that specific document).
///
/// Implementations must never log prompts or responses: they contain
/// medical information.
abstract interface class LlmClient {
  /// Shown to the user, e.g. "On-device AI (Gemma 3 1B)".
  String get displayName;

  /// True when calling [complete] sends data off the device.
  bool get isCloud;

  /// Rough upper bound on prompt size the model handles well, in characters.
  /// Longer documents are trimmed before prompting.
  int get maxInputChars;

  /// Whether the model can be used right now (model downloaded, API key
  /// configured, platform supported). Must not throw.
  Future<bool> isAvailable();

  /// Returns the model's raw text reply. Throws [LlmUnavailableException]
  /// when the model cannot be used, [LlmException] for other failures.
  Future<String> complete({
    required String system,
    required String prompt,
    int maxOutputTokens = 2048,
  });
}

class LlmException implements Exception {
  const LlmException(this.message);

  /// Safe, non-medical description (never includes document text).
  final String message;

  @override
  String toString() => 'LlmException($message)';
}

class LlmUnavailableException extends LlmException {
  const LlmUnavailableException(super.message);

  @override
  String toString() => 'LlmUnavailableException($message)';
}
