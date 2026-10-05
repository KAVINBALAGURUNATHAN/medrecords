/// Build information recorded in backups. Keep [version] equal to the
/// `version:` in pubspec.yaml (a test checks this).
abstract final class AppInfo {
  static const version = '1.0.0+1';

  /// The app's public name. The Play Store name is not decided yet: change
  /// it here only. New user-facing text that names the app uses this.
  static const name = 'MedRecords';

  /// Where privacy questions go.
  // TODO(release): replace with the real privacy contact before publishing.
  static const privacyContact = 'privacy@example.com';

  /// Version without the build number, for display ("1.0.0").
  static String get displayVersion => version.split('+').first;
}
