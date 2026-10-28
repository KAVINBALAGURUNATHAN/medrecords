import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/config/app_info.dart';
import '../../../core/theme/app_theme.dart';
import '../../settings/application/developer_settings.dart';
import 'privacy_policy_screen.dart';
import '../../../l10n/l10n.dart';

/// Settings → About & privacy: privacy policy, version, open-source licences.
/// Tapping the version row 7 times turns the hidden developer options on
/// or off.
class AboutSection extends StatefulWidget {
  const AboutSection({super.key});

  @override
  State<AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends State<AboutSection> {
  int _versionTaps = 0;

  Future<void> _onVersionTap() async {
    final developer = AppScope.of(context).developer;
    if (developer == null) return;
    if (++_versionTaps < DeveloperSettings.tapsToToggle) return;
    _versionTaps = 0;
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    final on = await developer.toggle();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(on ? l.devModeOn : l.devModeOff)));
  }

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
            key: const ValueKey('aboutVersion'),
            leading: const Icon(AppIcons.info, color: AppColors.primary),
            onTap: AppScope.of(context).developer == null ? null : _onVersionTap,
            title: const Text(AppInfo.name),
            subtitle: Text(l.aboutVersion(AppInfo.version)),
          ),
        ],
      ),
    );
  }
}
