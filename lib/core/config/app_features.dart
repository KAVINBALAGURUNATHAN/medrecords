/// Build-time feature switches.
abstract final class AppFeatures {
  /// On-device AI and the optional "Try cloud AI" extraction.
  ///
  /// OFF by default: the app extracts with the built-in rules only and
  /// makes no network requests, until the extraction benchmark
  /// (test_messy/extractor_comparison_test.dart) shows an AI engine is worth
  /// shipping. Turn on for a build with:
  ///   flutter run --dart-define=AI_EXTRACTION=true
  /// A compile-time constant, so builds without it drop the AI code paths.
  static const aiExtraction = bool.fromEnvironment('AI_EXTRACTION');
}
