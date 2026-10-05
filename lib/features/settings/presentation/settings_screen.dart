import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/config/app_features.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../../dev/database_viewer/database_viewer_scope.dart';
import '../../../dev/database_viewer/database_viewer_screen.dart';
import '../../../app_scope.dart';
import '../../about/presentation/about_section.dart';
import '../../medicines/presentation/reminder_settings_section.dart';
import '../../security/presentation/security_scope.dart';
import '../../security/presentation/security_section.dart';
import 'cloud_ai_section.dart';
import 'on_device_ai_section.dart';

/// Only states what the current implementation actually does: records live
/// in app-private storage, backups are disabled (Android: allowBackup=false
/// + data_extraction_rules; iOS: Application Support excluded in
/// AppDelegate), and the only upload path is the optional, per-document,
/// consented "Read with cloud AI" (the extracted text, or the photo when
/// the text is unusable), which exists only in builds with
/// AppFeatures.cloudReadingAvailable. The on-device model is downloaded from
/// Hugging Face only when the user taps Download; documents are never sent.
/// Encryption claims match SecureStartup: SQLCipher database + AES-256-GCM
/// document files, keys in the OS secure store (Keystore-protected on
/// Android, Keychain on iOS); backups are encrypted with the user's
/// password. Nothing beyond that is claimed (no protection on a rooted or
/// compromised device).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const SectionHeader('Privacy'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.phone_android_outlined, color: theme.colorScheme.primary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your records are stored locally on this device.',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Documents and their details are kept in this '
                          'app’s private storage and are encrypted on this '
                          'device: the database with SQLCipher and each '
                          'document file with AES-256, using keys protected by '
                          'the phone’s secure key storage (Android Keystore / '
                          'iOS Keychain). They are excluded from device and '
                          'cloud backups. The app has no account. '
                          '${AppFeatures.cloudReadingAvailable ? 'Nothing is uploaded unless you tap “Read with cloud AI” '
                                    'for a document and agree; then only that document’s extracted text '
                                    '(or its photo, when the text is unusable) is sent to this app’s '
                                    'cloud AI service to be read. The app does not store it.' : 'Nothing is uploaded: reading and organising '
                                    'documents happens entirely on this device.'}'
                          '${AppFeatures.onDeviceAi ? ' The optional on-device AI model is downloaded once '
                                    'from Hugging Face when you choose to; your documents are never sent.' : ''}'
                          ' Backups you create are encrypted with your password; anyone who knows '
                          'the password can open them. Encryption cannot protect records on a rooted, '
                          'jailbroken or otherwise compromised phone.',
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (AppScope.of(context).reminderSettings case final reminders?) ...[
            const SizedBox(height: 32),
            const SectionHeader('Reminders'),
            ReminderSettingsSection(settings: reminders),
          ],
          if (SecurityScope.maybeOf(context) != null) ...[
            const SizedBox(height: 32),
            const SectionHeader('Security'),
            const SecuritySection(),
          ],
          if (AppFeatures.onDeviceAi || AppFeatures.cloudReadingAvailable) ...[
            const SizedBox(height: 32),
            const SectionHeader('AI extraction'),
            if (AppScope.of(context).onDeviceModels case final models?) ...[
              OnDeviceAiSection(manager: models),
              const SizedBox(height: 16),
            ],
            if (AppFeatures.cloudReadingAvailable) const CloudAiSection(),
          ],
          const SizedBox(height: 32),
          const SectionHeader('About & privacy'),
          const AboutSection(),
          // DEVELOPMENT-ONLY entry point. Never shown in release builds.
          if (kDebugMode && DatabaseViewerScope.maybeOf(context) != null) ...[
            const SizedBox(height: 32),
            const SectionHeader('Developer'),
            Card(
              child: ListTile(
                leading: const Icon(Icons.storage_outlined, color: AppColors.primary),
                title: const Text('Database Viewer'),
                subtitle: const Text('Debug builds only'),
                trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
                onTap: () =>
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DatabaseViewerScreen())),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
