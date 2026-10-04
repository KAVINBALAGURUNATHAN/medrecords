/// Build-time feature switches. Compile-time constants, so a disabled
/// feature's code paths are dropped from the build.
abstract final class AppFeatures {
  /// Hybrid extraction with the local model (rules + on-device AI, every
  /// value checked against the document). OFF by default: on the held-out
  /// benchmark (test_messy/REPORT_COMPARISON_heldout.md) it added more wrong
  /// values than the rules alone and took about a minute per document.
  /// Enable with --dart-define=ON_DEVICE_AI=true.
  static const onDeviceAi = bool.fromEnvironment('ON_DEVICE_AI');

  /// Optional per-document "Read with cloud AI". OFF by default: production
  /// extraction stays local. Enable with --dart-define=CLOUD_AI=true (and
  /// set [cloudBackendUrl]).
  static const cloudAi = bool.fromEnvironment('CLOUD_AI');

  /// Base URL of the app's cloud AI service, e.g. https://api.example.com
  /// (the app calls {url}/v1/extract). --dart-define=CLOUD_BACKEND_URL=...
  /// The service chooses the AI provider and model; the app never does.
  static const cloudBackendUrl = String.fromEnvironment('CLOUD_BACKEND_URL');

  /// Identifies this app to the cloud AI service (not a provider API key).
  /// --dart-define=CLOUD_APP_TOKEN=... Never logged.
  static const cloudAppToken = String.fromEnvironment('CLOUD_APP_TOKEN');

  /// Cloud reading can be offered: enabled AND a service URL is configured.
  static const cloudReadingAvailable = cloudAi && cloudBackendUrl != '';
}
