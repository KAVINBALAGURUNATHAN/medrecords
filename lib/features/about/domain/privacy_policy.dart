import '../../../core/config/app_features.dart';
import '../../../core/config/app_info.dart';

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
const androidPermissions = <AppPermission>[
  AppPermission(
    'android.permission.INTERNET',
    'Internet',
    'Used only in builds that offer cloud reading, to send one document for cloud reading after you '
        'choose it. Your records are never uploaded otherwise.',
  ),
  AppPermission(
    'android.permission.ACCESS_NETWORK_STATE',
    'View network connections',
    'Added by Google’s ML Kit text-recognition library (its data-transport component), which can check '
        'whether the phone is online. The app itself does not use it.',
  ),
  AppPermission(
    'android.permission.USE_BIOMETRIC',
    'Fingerprint / face unlock',
    'For the optional app lock. The phone checks your fingerprint, face, PIN or pattern; the app never '
        'sees or stores them.',
  ),
  AppPermission(
    'android.permission.USE_FINGERPRINT',
    'Fingerprint unlock (older Android)',
    'Added by Android’s biometric library: fingerprint unlock for the optional app lock on older Android '
        'versions. The phone checks your fingerprint; the app never sees or stores it.',
  ),
  AppPermission(
    'android.permission.POST_NOTIFICATIONS',
    'Notifications',
    'For medicine and follow-up reminders you set up. You can refuse it; reminders are then only listed '
        'in the app.',
  ),
  AppPermission(
    'android.permission.RECEIVE_BOOT_COMPLETED',
    'Run at startup',
    'Puts your reminders back after the phone restarts. Nothing else runs at startup.',
  ),
  AppPermission(
    'android.permission.USE_FULL_SCREEN_INTENT',
    'Full-screen alerts',
    'Only for the optional medicine alarm mode (off by default): a medicine reminder shows on the full '
        'screen and rings until you tap Taken or Skip. Asked for only when you turn alarm mode on. Nothing '
        'from your records is shown before you unlock the phone.',
  ),
  AppPermission(
    'android.permission.VIBRATE',
    'Vibration',
    'Added by the notifications library so a reminder can vibrate.',
  ),
];

class PolicySection {
  const PolicySection(this.title, this.paragraphs);

  final String title;
  final List<String> paragraphs;
}

const privacyPolicyUpdated = '8 October 2026';

/// The privacy policy, true for this build. Each statement is based on the
/// code: secure_startup.dart (SQLCipher + AES-256-GCM files, keys in
/// Keystore/Keychain), backup_container.dart (.mrbak, Argon2id +
/// AES-256-GCM), notification_plan.dart (names hidden by default),
/// AppFeatures (cloud reading is off unless the build enables it), backend/ (stateless, no storage, no content in logs),
/// AppLogger (no logging in release). docs/privacy_policy.md is the same
/// policy for the default build; update both together.
List<PolicySection> privacyPolicy({
  bool cloudReading = AppFeatures.cloudReadingAvailable,
}) =>
    [
      const PolicySection('In short', [
        '${AppInfo.name} keeps your family’s medical records on this phone. There is no account, no '
            'advertising and no analytics. We (the developer) cannot see your records.',
      ]),
      const PolicySection('What is stored, and where', [
        'Documents you add (photos, PDFs, files shared from other apps), the details you or the app fill in '
            '(dates, doctors, tests, medicines), family members, emergency cards, reminders and the doses you mark as taken or skipped are stored only '
            'in this app’s private storage on this phone.',
        'The database is encrypted with SQLCipher and every document file with AES-256-GCM. The keys are '
            'protected by the phone’s secure key storage (Android Keystore, iOS Keychain).',
        'Records are excluded from the phone’s automatic device and cloud backups. Encryption cannot '
            'protect records on a rooted, jailbroken or otherwise compromised phone.',
      ]),
      PolicySection('How documents are read', [
        'Text is read from documents on the phone: PDF text directly, and photos with on-device text '
            'recognition. The app then suggests details for you to check.',
        if (cloudReading)
          'Optional cloud reading: only when you tap “Read with cloud AI” for a document and agree, that one '
              'document’s extracted text (or its photo, when the text is unusable) is sent to the developer’s '
              'server, which passes it to an AI provider to be read and returns '
              'the details. The server does not store the document and does not log its content. The AI '
              'provider receives the document under its own terms. Cloud reading is off unless you choose it.'
        else
          'Cloud reading is not available in this version: no document leaves the phone to be read.',
      ]),
      const PolicySection('Backups', [
        'Backups are made only when you ask. A backup is a single .mrbak file encrypted with a password you '
            'choose (Argon2id and AES-256-GCM). You choose where it goes: saved on the phone or shared to an '
            'app or location you pick. Anyone with the file and the password can open it; the developer cannot '
            'recover a forgotten password.',
      ]),
      const PolicySection('App lock', [
        'App lock is optional and off by default. It uses the phone’s own fingerprint, face, PIN or pattern. '
            'The app never sees or stores them. It can also hide the app in recent apps and block screenshots '
            'on Android.',
      ]),
      const PolicySection('Notifications', [
        'Reminders are shown as phone notifications, which can appear on the lock screen. Medicine names are '
            'hidden in notifications by default; you can choose to show them in Settings.',
        'Medicine reminders have Taken and Skip buttons. A tap on them while the app is closed is kept in the '
            'phone’s secure storage (only which reminder and when, no names) until the app next opens.',
      ]),
      const PolicySection('Sharing', [
        'The app shares something only when you tap Share: for example a doctor summary PDF, an emergency card '
            'or a backup file. You choose who receives it through your phone’s share menu.',
      ]),
      const PolicySection('No tracking', [
        'The app contains no advertising, analytics or crash-reporting services, and keeps no logs in '
            'released versions.',
      ]),
      const PolicySection('Not medical advice', [
        '${AppInfo.name} stores and organises what your documents say. It does not diagnose or give medical '
            'advice. Always check with your doctor.',
      ]),
      const PolicySection('Deleting your data', [
        'Deleting a record removes it and its file from the phone. Uninstalling the app deletes all records '
            'stored in it. Backup files you saved elsewhere stay where you put them.',
      ]),
      const PolicySection('Children', [
        'Parents and carers can keep records for their children. All of it stays on the phone as described '
            'above.',
      ]),
      const PolicySection('Contact', [
        'Questions about privacy: ${AppInfo.privacyContact}. If this policy changes, the new version will be '
            'in the app and at the same web address.',
      ]),
    ];
