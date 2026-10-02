/// Build-time feature switches. Compile-time constants, so a disabled
/// feature's code paths are dropped from the build.
abstract final class AppFeatures {
  /// Hybrid extraction with the local model (rules + on-device AI, every
  /// value checked against the document). ON by default; the model is an
  /// optional download in Settings and documents never leave the phone.
  /// Disable with --dart-define=ON_DEVICE_AI=false.
  static const onDeviceAi = bool.fromEnvironment('ON_DEVICE_AI', defaultValue: true);

  /// Optional per-document "Try cloud AI". OFF by default: production
  /// extraction stays local. Enable with --dart-define=CLOUD_AI=true.
  static const cloudAi = bool.fromEnvironment('CLOUD_AI');
}
