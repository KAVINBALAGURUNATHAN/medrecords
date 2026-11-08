/// Build-time feature switches. Compile-time constants, so a disabled
/// feature's code paths are dropped from the build.
abstract final class AppFeatures {
  /// The app stores and shows original files only: nothing is read on upload,
  /// and values read from or typed into a record are not shown. Stored data is
  /// left as it is. Not a compile-time constant: test/flutter_test_config.dart
  /// turns it off so the retained reading code stays tested.
  static bool fileOnlyRecords = true;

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
