import 'package:flutter/material.dart';

import '../../../core/config/app_info.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../domain/privacy_policy.dart';
import '../../../l10n/l10n.dart';

/// The privacy policy in plain language, true for this build.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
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
      appBar: AppBar(title: Text(l.aboutPrivacyPolicy)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Text(l.ppTitle(AppInfo.name), style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(l.ppLastUpdated(formatLongDate(privacyPolicyUpdatedDate, locale: l.localeName)), style: muted),
            for (final section in privacyPolicy(l10n: l)) ...[
              heading(section.title),
              for (final p in section.paragraphs)
                Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(p, style: body)),
            ],
            heading(l.ppPermissionsHeading),
            Text(l.ppPermissionsIntro, style: body),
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
