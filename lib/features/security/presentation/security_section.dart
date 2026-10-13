import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../backup/presentation/backup_restore_screen.dart';
import '../application/app_lock_controller.dart';
import 'security_scope.dart';
import '../../../l10n/l10n.dart';
import '../../../core/widgets/motion.dart';

/// Settings → Security: app lock and Backup & restore.
class SecuritySection extends StatelessWidget {
  const SecuritySection({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = SecurityScope.maybeOf(context);
    final lock = scope?.lock;
    final backup = scope?.backup;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lock != null) _AppLockCard(controller: lock),
        if (lock != null && backup != null) const SizedBox(height: 16),
        if (backup != null)
          Card(
            child: ListTile(
              leading: const Icon(AppIcons.settingsBackupRestore, color: AppColors.primary),
              title: Text(context.l10n.secBackupTitle),
              subtitle: Text(context.l10n.secBackupSubtitle),
              trailing: const Icon(AppIcons.chevronRight, color: AppColors.primary),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => BackupRestoreScreen(actions: backup))),
            ),
          ),
      ],
    );
  }
}

/// The app lock setup flow: asks for the device lock, then explains any
/// problem (no screen lock, too many attempts). Used by Settings and by
/// onboarding. Returns the result once the user has seen any message.
Future<EnableLockResult> turnOnAppLock(BuildContext context, AppLockController controller) async {
  final result = await controller.enable();
  if (!context.mounted) return result;
  final l = context.l10n;
  void snack(String text) => ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text)));
  switch (result) {
    case EnableLockResult.enabled:
    case EnableLockResult.cancelled:
      break;
    case EnableLockResult.noDeviceLock:
      await showAppDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.secNoScreenLockTitle),
          content: Text(l.secNoScreenLockBody),
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.ok))],
        ),
      );
    case EnableLockResult.lockedOut:
      snack(l.secTooManyAttempts);
    case EnableLockResult.error:
      snack(l.secEnableFailed);
  }
  return result;
}

class _AppLockCard extends StatefulWidget {
  const _AppLockCard({required this.controller});

  final AppLockController controller;

  @override
  State<_AppLockCard> createState() => _AppLockCardState();
}

class _AppLockCardState extends State<_AppLockCard> {
  bool _busy = false;

  Future<void> _toggle(bool on) async {
    setState(() => _busy = true);
    try {
      if (!on) {
        await widget.controller.disable();
        return;
      }
      await turnOnAppLock(context, widget.controller);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        return Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  secondary: const Icon(AppIcons.lock, color: AppColors.primary),
                  title: Text(l.secAppLock),
                  subtitle: Text(l.secAppLockSubtitle),
                  value: c.enabled,
                  onChanged: _busy || c.authenticating ? null : _toggle,
                ),
                if (c.enabled) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(l.secLockAgain, style: theme.textTheme.titleSmall),
                  ),
                  RadioGroup<LockDelay>(
                    groupValue: c.delay,
                    onChanged: (d) {
                      if (d != null) c.setDelay(d);
                    },
                    child: Column(
                      children: [
                        for (final d in LockDelay.values)
                          RadioListTile<LockDelay>(value: d, title: Text(d.labelIn(l)), dense: true),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: Text(l.secHideRecents),
                    subtitle: Text(
                      defaultTargetPlatform == TargetPlatform.iOS ? l.secHideRecentsIos : l.secHideRecentsAndroid,
                    ),
                    value: c.hideInRecents,
                    onChanged: c.setHideInRecents,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
