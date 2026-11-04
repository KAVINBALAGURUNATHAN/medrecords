import 'package:flutter/material.dart';

import '../../../core/config/app_info.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../l10n/l10n.dart';
import '../application/cloud_check_settings.dart';

/// Shows [CloudCheckConsentScreen] until the person agrees, then [child].
/// Only in builds with the cloud service ([cloudAvailable]); there is no
/// way to turn the check off, so there is nothing else to choose.
class CloudCheckConsentGate extends StatelessWidget {
  const CloudCheckConsentGate({
    super.key,
    required this.settings,
    required this.cloudAvailable,
    required this.isUpdate,
    required this.child,
  });

  final CloudCheckSettings settings;
  final bool cloudAvailable;

  /// The app was already set up before this version: "New: ..." title.
  final bool isUpdate;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!cloudAvailable) return child;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) =>
          settings.agreed ? child : CloudCheckConsentScreen(isUpdate: isUpdate, onAgree: settings.agree),
    );
  }
}

/// The cloud check explained, once: when pages are sent, what is sent,
/// the free Gemini tier's data use, and that cloud AI can be wrong.
/// "Agree and continue" is the only way on (records the consent version
/// and time).
class CloudCheckConsentScreen extends StatefulWidget {
  const CloudCheckConsentScreen({super.key, required this.isUpdate, required this.onAgree});

  final bool isUpdate;
  final Future<void> Function() onAgree;

  @override
  State<CloudCheckConsentScreen> createState() => _CloudCheckConsentScreenState();
}

class _CloudCheckConsentScreenState extends State<CloudCheckConsentScreen> {
  bool _saving = false;

  Future<void> _agree() async {
    if (_saving) return;
    setState(() => _saving = true);
    await widget.onAgree();
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final points = [
      (AppIcons.help, l.cvConsentWhen),
      (AppIcons.cloudUpload, l.cvConsentWhat),
      (AppIcons.privacyTip, l.cvConsentFreeTier),
      (AppIcons.warning, l.cvConsentLimits),
      (AppIcons.lock, l.cvConsentStored),
    ];
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: ExcludeSemantics(
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: AppColors.lightBlue,
                              borderRadius: BorderRadius.circular(AppTheme.radius),
                            ),
                            child: const Icon(AppIcons.cloud, size: 36, color: AppColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Semantics(
                        header: true,
                        child: Text(
                          widget.isUpdate ? l.cvConsentUpdateTitle : l.cvConsentTitle,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(l.cvConsentIntro(AppInfo.name), style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 16),
                      for (final (icon, text) in points)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ExcludeSemantics(child: Icon(icon, size: 22, color: AppColors.primary)),
                              const SizedBox(width: 12),
                              Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: PrimaryButton(
                  key: const ValueKey('cloudCheckAgree'),
                  label: l.cvConsentAgree,
                  loading: _saving,
                  onPressed: _agree,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
