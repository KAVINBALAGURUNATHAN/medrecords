import '../../../core/config/app_features.dart';
import '../../../core/config/app_info.dart';
import '../../../core/utils/date_format.dart';
import '../../../l10n/l10n.dart';

/// An Android permission the app's installed manifest contains, and why.
class AppPermission {
  const AppPermission(this.name, this.label, this.reason);

  /// e.g. android.permission.INTERNET
  final String name;
  final String label;
  final String reason;
}

/// Every permission in the installed app. Keep in sync with
/// android/app/src/main/AndroidManifest.xml (a test checks every declared
/// permission is listed here) and with permissions added by libraries.
/// Labels and reasons are in the app's language.
List<AppPermission> get androidPermissions {
  final l = currentL10n;
  return [
    // Reasons from l10n_parts/translate_*.arb: they also mention the
    // one-time Tamil translation model download.
    AppPermission('android.permission.INTERNET', l.permInternetLabel, l.permInternetReasonTr),
    AppPermission('android.permission.ACCESS_NETWORK_STATE', l.permNetworkLabel, l.permNetworkReasonTr),
    AppPermission('android.permission.USE_BIOMETRIC', l.permBiometricLabel, l.permBiometricReason),
    AppPermission('android.permission.USE_FINGERPRINT', l.permFingerprintLabel, l.permFingerprintReason),
    AppPermission('android.permission.POST_NOTIFICATIONS', l.permNotificationsLabel, l.permNotificationsReason),
    AppPermission('android.permission.RECEIVE_BOOT_COMPLETED', l.permBootLabel, l.permBootReason),
    AppPermission('android.permission.USE_FULL_SCREEN_INTENT', l.permFullScreenLabel, l.permFullScreenReason),
    AppPermission('android.permission.VIBRATE', l.permVibrateLabel, l.permVibrateReason),
  ];
}

class PolicySection {
  const PolicySection(this.title, this.paragraphs);

  final String title;
  final List<String> paragraphs;
}

/// Date of the current policy text.
final privacyPolicyUpdatedDate = DateTime(2026, 10, 13);

/// "13 October 2026" (Tamil month names in Tamil).
String get privacyPolicyUpdated => formatLongDate(privacyPolicyUpdatedDate);

/// The privacy policy, true for this build, in the app's language (Tamil
/// in-app only; docs/privacy_policy.md stays English). Each statement is
/// based on the code: secure_startup.dart (SQLCipher + AES-256-GCM files,
/// keys in Keystore/Keychain), backup_container.dart (.mrbak, Argon2id +
/// AES-256-GCM), notification_plan.dart (names hidden by default),
/// AppFeatures (cloud reading is off unless the build enables it), backend/
/// (stateless, no storage, no content in logs), AppLogger (no logging in
/// release). docs/privacy_policy.md is the same policy for the default
/// build; update both together.
List<PolicySection> privacyPolicy({
  bool cloudReading = AppFeatures.cloudReadingAvailable,
  AppLocalizations? l10n,
}) {
  final l = l10n ?? currentL10n;
  return [
    PolicySection(l.ppShortTitle, [l.ppShort1(AppInfo.name)]),
    PolicySection(l.ppStoredTitle, [l.ppStored1, l.ppStored2, l.ppStored3]),
    PolicySection(l.ppReadingTitle, [l.ppReading1, if (cloudReading) l.ppReadingCloud else l.ppReadingNoCloud]),
    PolicySection(l.ppTranslateTitle, [l.ppTranslate1]),
    PolicySection(l.ppBackupsTitle, [l.ppBackups1]),
    PolicySection(l.ppLockTitle, [l.ppLock1]),
    PolicySection(l.ppNotificationsTitle, [l.ppNotifications1, l.ppNotifications2]),
    PolicySection(l.ppSharingTitle, [l.ppSharing1]),
    PolicySection(l.ppTrackingTitle, [l.ppTracking1]),
    PolicySection(l.ppAdviceTitle, [l.ppAdvice1(AppInfo.name)]),
    PolicySection(l.ppDeletingTitle, [l.ppDeleting1]),
    PolicySection(l.ppChildrenTitle, [l.ppChildren1]),
    PolicySection(l.ppContactTitle, [l.ppContact1(AppInfo.privacyContact)]),
  ];
}
