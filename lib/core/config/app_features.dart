/// Build-time feature switches. Compile-time constants, so a disabled
/// feature's code paths are dropped from the build.
abstract final class AppFeatures {
  /// Hybrid extraction with the local model (rules + on-device AI, every
  /// value checked against the document). OFF by default: on the held-out
  /// benchmark (test_messy/REPORT_COMPARISON_heldout.md) it added more wrong
  /// values than the rules alone and took about a minute per document.
  /// Enable with --dart-define=ON_DEVICE_AI=true.
  static const onDeviceAi = bool.fromEnvironment('ON_DEVICE_AI');

  /// Optional per-document "Try cloud AI". OFF by default: production
  /// extraction stays local. Enable with --dart-define=CLOUD_AI=true.
  static const cloudAi = bool.fromEnvironment('CLOUD_AI');
}
