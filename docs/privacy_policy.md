# MedRecords privacy policy

<!-- The app name is not final: keep it equal to AppInfo.name
     (lib/core/config/app_info.dart). This is the same policy as the in-app
     screen (lib/features/about/domain/privacy_policy.dart) for the default
     release build; update both together. -->

Last updated 4 November 2026

## In short

MedRecords keeps your family's medical records on this phone. There is no account, no advertising and no analytics. We (the developer) cannot see your records.

## What is stored, and where

Documents you add (photos, PDFs, files shared from other apps), the details you or the app fill in (dates, doctors, tests, medicines), family members, emergency cards, reminders and the doses you mark as taken or skipped are stored only in this app's private storage on this phone.

The database is encrypted with SQLCipher and every document file with AES-256-GCM. The keys are protected by the phone's secure key storage (Android Keystore, iOS Keychain).

Records are excluded from the phone's automatic device and cloud backups. Encryption cannot protect records on a rooted, jailbroken or otherwise compromised phone.

## How documents are read

Text is read from documents on the phone: PDF text directly, and photos with on-device text recognition. The app then suggests details for you to check.

Cloud reading is not available in this version: no document leaves the phone to be read.

### Builds with the cloud check

Some builds (not the default one) include a cloud check. After you agree at setup, pages are sent to the developer's server to be checked by Google Gemini: pages the phone found hard to read, and pages of lab reports, prescriptions and discharge summaries. What is sent: the page photo and the text the phone read from it. Lines with hospital identifiers are blacked out where the phone finds them; other details on the page, such as names, may still be visible. The server currently uses Google's free Gemini tier: Google may use what is sent to improve its products, and people at Google may review it. You can also tap "Read with cloud AI" for a document to have that document read in the cloud. The server does not store the documents it receives and does not log their content. Cloud AI can make mistakes: for important values its reading is only a suggestion for you to confirm.

## Tamil translation

When the app is in Tamil, you can tap "Show in Tamil" under text from a document. The first time, and only after you agree, the phone downloads a Tamil language model from Google ML Kit (about 30 MB). Translation then happens on the phone: the text of your records is not sent anywhere. Medicine and test names, numbers, doses and dates are kept as written, the original text is always shown, and translations are kept only in memory until the app closes. You can delete the model in Settings → Language.

## Backups

Backups are made only when you ask. A backup is a single .mrbak file encrypted with a password you choose (Argon2id and AES-256-GCM). You choose where it goes: saved on the phone or shared to an app or location you pick. Anyone with the file and the password can open it; the developer cannot recover a forgotten password.

## App lock

App lock is optional and off by default. It uses the phone's own fingerprint, face, PIN or pattern. The app never sees or stores them. It can also hide the app in recent apps and block screenshots on Android.

## Notifications

Reminders are shown as phone notifications, which can appear on the lock screen. Medicine names are hidden in notifications by default; you can choose to show them in Settings.

Medicine reminders have Taken and Skip buttons. A tap on them while the app is closed is kept in the phone’s secure storage (only which reminder and when, no names) until the app next opens.

## Sharing

The app shares something only when you tap Share: for example a doctor summary PDF, an emergency card or a backup file. You choose who receives it through your phone's share menu.

## No tracking

The app contains no advertising, analytics or crash-reporting services, and keeps no logs in released versions.

## Not medical advice

MedRecords stores and organises what your documents say. It does not diagnose or give medical advice. Always check with your doctor.

## Deleting your data

Deleting a record removes it and its file from the phone. Uninstalling the app deletes all records stored in it. Backup files you saved elsewhere stay where you put them.

## Children

Parents and carers can keep records for their children. All of it stays on the phone as described above.

## Permissions (Android)

The app does not ask for camera, storage, location or contacts permissions. Photos and files come from the phone's own camera and file pickers, which give the app only what you choose.

| Permission | Why |
|---|---|
| Internet (`android.permission.INTERNET`) | Used once to download the Tamil translation model, only after you agree, and in builds that offer cloud reading to send one document for cloud reading after you choose it. Your records are never uploaded otherwise. |
| View network connections (`android.permission.ACCESS_NETWORK_STATE`) | Added by Google’s ML Kit libraries (text recognition and translation), which can check whether the phone is online, for example before downloading the Tamil model. The app itself does not use it. |
| Fingerprint / face unlock (`android.permission.USE_BIOMETRIC`) | For the optional app lock. The phone checks your fingerprint, face, PIN or pattern; the app never sees or stores them. |
| Fingerprint unlock (older Android) (`android.permission.USE_FINGERPRINT`) | Added by Android’s biometric library: fingerprint unlock for the optional app lock on older Android versions. The phone checks your fingerprint; the app never sees or stores it. |
| Notifications (`android.permission.POST_NOTIFICATIONS`) | For medicine and follow-up reminders you set up. You can refuse it; reminders are then only listed in the app. |
| Run at startup (`android.permission.RECEIVE_BOOT_COMPLETED`) | Puts your reminders back after the phone restarts. Nothing else runs at startup. |
| Full-screen alerts (`android.permission.USE_FULL_SCREEN_INTENT`) | Only for the optional medicine alarm mode (off by default): a medicine reminder shows on the full screen and rings until you tap Taken or Skip. Asked for only when you turn alarm mode on. Nothing from your records is shown before you unlock the phone. |
| Vibration (`android.permission.VIBRATE`) | Added by the notifications library so a reminder can vibrate. |

## Contact

Questions about privacy: privacy@example.com <!-- TODO: real contact, same as AppInfo.privacyContact -->. If this policy changes, the new version will be in the app and at the same web address.
