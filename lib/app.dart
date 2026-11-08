import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/application/onboarding_settings.dart';
import 'features/onboarding/presentation/onboarding_gate.dart';
import 'core/config/app_features.dart';
import 'features/processing/application/cloud_check_settings.dart';
import 'features/processing/application/document_reading_consent.dart';
import 'features/processing/presentation/cloud_check_consent.dart';
import 'features/security/application/app_lock_controller.dart';
import 'features/security/presentation/lock_screen.dart';
import 'features/share_in/presentation/incoming_share_handler.dart';
import 'features/home/presentation/home_shell.dart';
import 'l10n/l10n.dart';

class MedRecordsApp extends StatelessWidget {
  const MedRecordsApp({
    super.key,
    this.lock,
    this.onboarding,
    this.cloudCheck,
    this.readingConsent,
    this.cloudCheckIsUpdate = false,
  });

  /// Optional app lock. It wraps the navigator (MaterialApp.builder), so it
  /// covers every route, including the import flow opened by a share.
  final AppLockController? lock;

  /// First-launch introduction. Null skips it (tests).
  final OnboardingSettings? onboarding;

  /// The cloud check agreement (asked once, after onboarding). Null skips
  /// it (tests, builds without the cloud service).
  final CloudCheckSettings? cloudCheck;
  final bool cloudCheckIsUpdate;

  /// File-only records: "Read type and date with AI?" (asked once, after
  /// onboarding). Null skips it (tests).
  final DocumentReadingConsent? readingConsent;

  @override
  Widget build(BuildContext context) {
    final language = context.dependOnInheritedWidgetOfExactType<AppScope>()?.language;
    if (language == null) return _app(AppLanguages.english);
    // Switching the language rebuilds the whole app at once; no restart.
    return ListenableBuilder(listenable: language, builder: (context, _) => _app(language.locale));
  }

  Widget _app(Locale locale) {
    final lock = this.lock;
    final onboarding = this.onboarding;
    // Records (timeline), Appointments, Medicines and More.
    const shell = IncomingShareHandler(child: HomeShell());
    final check = cloudCheck;
    final reading = readingConsent;
    final home = AppFeatures.fileOnlyRecords
        ? (reading == null
            ? shell
            : DocumentReadingConsentGate(
                consent: reading,
                cloudAvailable: AppFeatures.cloudReadingAvailable,
                child: shell,
              ))
        : check == null
        ? shell
        : CloudCheckConsentGate(
            settings: check,
            cloudAvailable: AppFeatures.cloudReadingAvailable,
            isUpdate: cloudCheckIsUpdate,
            child: shell,
          );
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      builder: lock == null ? null : (context, child) => AppLockGate(controller: lock, child: child!),
      // Files shared from other apps open the import flow on this navigator.
      home: onboarding == null ? home : OnboardingGate(settings: onboarding, child: home),
    );
  }
}
