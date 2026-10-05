import 'package:flutter/material.dart';

import '../../../core/config/app_info.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/privacy_policy.dart';

/// The privacy policy in plain language, true for this build.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = theme.textTheme.bodyLarge?.copyWith(height: 1.4);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 8),
          child: Semantics(
            header: true,
            child: Text(text, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy policy')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text('${AppInfo.name} privacy policy', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text('Last updated $privacyPolicyUpdated', style: muted),
            for (final section in privacyPolicy()) ...[
              heading(section.title),
              for (final p in section.paragraphs)
                Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(p, style: body)),
            ],
            heading('Permissions (Android)'),
            Text('The app does not ask for camera, storage, location or contacts permissions. Photos and files '
                'come from the phone’s own camera and file pickers, which give the app only what you choose.',
                style: body),
            const SizedBox(height: 8),
            for (final p in androidPermissions)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.label, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                      Text(p.name, style: muted),
                      const SizedBox(height: 2),
                      Text(p.reason, style: body),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
