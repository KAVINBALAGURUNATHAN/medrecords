import 'package:flutter/material.dart';

import '../../../core/config/app_info.dart';
import '../../../core/theme/app_theme.dart';
import 'privacy_policy_screen.dart';

/// Settings → About & privacy: privacy policy, version, open-source licences.
class AboutSection extends StatelessWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
            title: const Text('Privacy policy'),
            subtitle: const Text('What the app stores, and where'),
            trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
            onTap: () =>
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen())),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.description_outlined, color: AppColors.primary),
            title: const Text('Open-source licences'),
            trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
            onTap: () => showLicensePage(
              context: context,
              applicationName: AppInfo.name,
              applicationVersion: AppInfo.displayVersion,
            ),
          ),
          const Divider(height: 1),
          const ListTile(
            leading: Icon(Icons.info_outline, color: AppColors.primary),
            title: Text(AppInfo.name),
            subtitle: Text('Version ${AppInfo.version}'),
          ),
        ],
      ),
    );
  }
}
