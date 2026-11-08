import '../../processing/presentation/debug/developer_extraction_section.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/config/app_features.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/icon_well.dart';
import '../../../core/widgets/section_header.dart';
import '../../records/presentation/hospitals_settings_screen.dart';
import '../../../dev/database_viewer/database_viewer_scope.dart';
import '../../../dev/database_viewer/database_viewer_screen.dart';
import '../../../app_scope.dart';
import '../../about/presentation/about_section.dart';
import '../../medicines/presentation/reminder_settings_section.dart';
import '../../security/presentation/security_scope.dart';
import '../../security/presentation/security_section.dart';
import '../../translate/presentation/translation_widgets.dart';
import 'cloud_ai_section.dart';
import 'cloud_check_mode_section.dart';
import 'language_picker.dart';
import '../../../l10n/l10n.dart';

/// Only states what the current implementation actually does: records live
/// in app-private storage, backups are disabled (Android: allowBackup=false
/// + data_extraction_rules; iOS: Application Support excluded in
/// AppDelegate), and the only upload path is the optional, per-document,
/// consented "Read with cloud AI" (the extracted text, or the photo when
/// the text is unusable), which exists only in builds with
/// AppFeatures.cloudReadingAvailable.
/// Encryption claims match SecureStartup: SQLCipher database + AES-256-GCM
/// document files, keys in the OS secure store (Keystore-protected on
/// Android, Keychain on iOS); backups are encrypted with the user's
/// password. Nothing beyond that is claimed (no protection on a rooted or
/// compromised device).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final language = AppScope.of(context).language;
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, AppSpacing.xxl),
        children: [
          // First, so someone who cannot read the current language finds it.
          if (language != null) ...[
            SectionHeader(l.settingsLanguageHeader),
            LanguageTile(settings: language),
            if (AppScope.of(context).translation case final translation?) ...[
              const SizedBox(height: AppSpacing.sm),
              TranslationModelTile(translation: translation),
            ],
            const SizedBox(height: AppSpacing.xxl),
          ],
          if (AppScope.of(context).hospitals != null && !AppFeatures.fileOnlyRecords) ...[
            SectionHeader(l.recHospitalsTitle),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                key: const ValueKey('settingsHospitals'),
                leading: const IconWell(icon: AppIcons.hospitalBuilding),
                title: Text(l.recHospitalsTitle),
                subtitle: Text(l.recHospitalsSubtitle),
                trailing: const Icon(AppIcons.chevronRight, color: AppColors.primary),
                onTap: () =>
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HospitalsSettingsScreen())),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
          SectionHeader(l.settingsPrivacyHeader),
          const _PrivacyCard(),
          if (AppScope.of(context).reminderSettings case final reminders?) ...[
            const SizedBox(height: AppSpacing.xxl),
            SectionHeader(l.settingsRemindersHeader),
            ReminderSettingsSection(settings: reminders),
          ],
          if (SecurityScope.maybeOf(context) != null) ...[
            const SizedBox(height: AppSpacing.xxl),
            SectionHeader(l.settingsSecurityHeader),
            const SecuritySection(),
          ],
          if (AppFeatures.cloudReadingAvailable && AppFeatures.fileOnlyRecords)
            if (AppScope.of(context).documentReading case final job?) ...[
              const SizedBox(height: AppSpacing.xxl),
              SectionHeader(l.settingsCloudHeader),
              ListenableBuilder(
                listenable: job.consent,
                builder: (context, _) => SwitchListTile(
                  key: const ValueKey('documentReadingSwitch'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.foReadSetting),
                  subtitle: Text(l.foReadSettingHint),
                  value: job.consent.agreed,
                  onChanged: (on) => on ? job.consent.agree() : job.consent.decline(),
                ),
              ),
            ],
          if (AppFeatures.cloudReadingAvailable && !AppFeatures.fileOnlyRecords) ...[
            const SizedBox(height: AppSpacing.xxl),
            SectionHeader(l.settingsCloudHeader),
            CloudAiSection(consent: AppScope.of(context).processing?.cloudConsent),
            if ((AppScope.of(context).developer, AppScope.of(context).cloudCheck) case (final dev?, final check?))
              ListenableBuilder(
                listenable: dev,
                builder: (context, _) => dev.enabled
                    ? Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: CloudCheckModeSection(settings: check),
                      )
                    : const SizedBox.shrink(),
              ),
          ],
          if ((AppScope.of(context).developer, AppScope.of(context).debugRuns) case (final dev?, final runs?))
            ListenableBuilder(
              listenable: dev,
              builder: (context, _) => dev.enabled ? DeveloperExtractionSection(store: runs) : const SizedBox.shrink(),
            ),
          const SizedBox(height: AppSpacing.xxl),
          SectionHeader(l.settingsAboutHeader),
          const AboutSection(),
          // DEVELOPMENT-ONLY entry point. Never shown in release builds.
          if (kDebugMode && DatabaseViewerScope.maybeOf(context) != null) ...[
            const SizedBox(height: AppSpacing.xxl),
            const SectionHeader('Developer'), // l10n-ignore: debug builds only
            Card(
              child: ListTile(
                leading: const Icon(AppIcons.storage, color: AppColors.primary),
                title: const Text('Database Viewer'), // l10n-ignore: debug builds only
                subtitle: const Text('Debug builds only'), // l10n-ignore: debug builds only
                trailing: const Icon(AppIcons.chevronRight, color: AppColors.primary),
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

/// What the app does with the records, as short separate statements
/// instead of one long paragraph.
class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  // Short, plain statements; the technical names are in one small line
  // below for anyone who wants them.
  static List<(IconData, String)> _points(AppLocalizations l) => [
        (AppIcons.enhancedEncryption, l.privacyPointEncrypted),
        (AppIcons.cloudOff, l.privacyPointNoBackups),
        (
          AppIcons.upload,
          AppFeatures.cloudReadingAvailable && !AppFeatures.fileOnlyRecords ? l.privacyPointUploadCloud : l.privacyPointUploadNone,
        ),
        (AppIcons.key, l.privacyPointBackupPassword),
        (AppIcons.warning, l.privacyPointRooted),
      ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = theme.textTheme.bodyMedium?.copyWith(color: AppColors.text);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(AppIcons.phone, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    context.l10n.privacyCardTitle,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            for (final (icon, text) in _points(context.l10n))
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(child: Icon(icon, size: 22, color: AppColors.primary)),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: Text(text, style: body)),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            Text(context.l10n.privacyTechnical, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
