import 'package:flutter/material.dart';

import '../../../core/security/secure_startup.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';

/// Shown instead of the app when the encrypted records cannot be opened.
/// Nothing was deleted; the message says so.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.kind, required this.onRetry});

  final StartupFailureKind kind;
  final VoidCallback onRetry;

  String get _message => switch (kind) {
        StartupFailureKind.migrationFailed =>
          'Your records could not be converted to the new encrypted format. '
              'They were kept exactly as they were. Make sure the phone has free storage space, then try again.',
        StartupFailureKind.keyStoreUnavailable =>
          'The phone’s secure key storage could not be read. Unlock the phone and try again; '
              'restarting the phone can also help.',
        StartupFailureKind.keyMissing =>
          'The key that protects your records is no longer available on this phone, so they cannot be opened. '
              'They have not been deleted. If you have a backup, you can restore it after reinstalling the app.',
        StartupFailureKind.openFailed =>
          'Your records could not be opened. They have not been deleted. Please try again.',
      };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medical Records',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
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
                          'Records could not be opened',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _message,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 32),
                        if (kind != StartupFailureKind.keyMissing)
                          SizedBox(
                            width: double.infinity,
                            child: PrimaryButton(label: 'Try again', icon: Icons.refresh, onPressed: onRetry),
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
