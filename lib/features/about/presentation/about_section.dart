import 'package:flutter/material.dart';

import '../../../core/config/app_info.dart';
import '../../../core/theme/app_theme.dart';
import 'privacy_policy_screen.dart';
import '../../../l10n/l10n.dart';

/// Settings → About & privacy: privacy policy, version, open-source licences.
class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(AppIcons.privacyTip, color: AppColors.primary),
            title: Text(l.aboutPrivacyPolicy),
            subtitle: Text(l.aboutPrivacySubtitle),
            trailing: const Icon(AppIcons.chevronRight, color: AppColors.primary),
            onTap: () =>
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen())),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(AppIcons.description, color: AppColors.primary),
            title: Text(l.aboutLicences),
            trailing: const Icon(AppIcons.chevronRight, color: AppColors.primary),
            onTap: () => showLicensePage(
              context: context,
              applicationName: AppInfo.name,
              applicationVersion: AppInfo.displayVersion,
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(AppIcons.info, color: AppColors.primary),
            title: const Text(AppInfo.name),
            subtitle: Text(l.aboutVersion(AppInfo.version)),
          ),
        ],
      ),
    );
  }
}
