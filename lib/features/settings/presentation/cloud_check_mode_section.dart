import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../../processing/application/cloud_check_settings.dart';
import '../../processing/domain/page_verification.dart';

/// Developer option: how much the cloud check sends (Economy / Balanced /
/// High accuracy; default Balanced). Shown only with developer options on.
/// There is deliberately no way to turn the check off.
class CloudCheckModeSection extends StatelessWidget {
  const CloudCheckModeSection({super.key, required this.settings});

  final CloudCheckSettings settings;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String label(VerificationMode m) => switch (m) {
          VerificationMode.economy => l.cvModeEconomy,
          VerificationMode.balanced => l.cvModeBalanced,
          VerificationMode.high => l.cvModeHigh,
        };
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: RadioGroup<VerificationMode>(
            groupValue: settings.mode,
            onChanged: (m) {
              if (m != null) settings.setMode(m);
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  leading: const Icon(AppIcons.developerMode, color: AppColors.primary),
                  title: Text(l.cvDevModeTitle),
                ),
                for (final m in VerificationMode.values)
                  RadioListTile<VerificationMode>(
                    key: ValueKey('cloudCheckMode:${m.dbValue}'),
                    value: m,
                    title: Text(label(m)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
