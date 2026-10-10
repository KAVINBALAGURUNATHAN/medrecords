import 'package:flutter/material.dart';

import '../../../core/security/secure_startup.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../l10n/l10n.dart';

/// Shown instead of the app when the encrypted records cannot be opened.
/// Nothing was deleted; the message says so.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.kind, required this.onRetry});

  final StartupFailureKind kind;
  final VoidCallback onRetry;

  String _message(AppLocalizations l) => switch (kind) {
        StartupFailureKind.migrationFailed => l.startupMigrationFailed,
        StartupFailureKind.keyStoreUnavailable => l.startupKeyStoreUnavailable,
        StartupFailureKind.keyMissing => l.startupKeyMissing,
        StartupFailureKind.openFailed => l.startupOpenFailed,
      };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // The language setting may not be loaded yet; English until it is.
      locale: Locale(currentL10n.localeName),
      supportedLocales: AppLanguages.supported,
      localizationsDelegates: appLocalizationsDelegates,
      home: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: const BoxDecoration(color: AppColors.lightBlue, shape: BoxShape.circle),
                          child: const Icon(Icons.shield_outlined, size: 48, color: AppColors.primary),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          context.l10n.startupErrorTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _message(context.l10n),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 32),
                        if (kind != StartupFailureKind.keyMissing)
                          SizedBox(
                            width: double.infinity,
                            child: PrimaryButton(label: context.l10n.tryAgainLower, icon: Icons.refresh, onPressed: onRetry),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
