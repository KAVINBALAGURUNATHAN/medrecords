import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../backup/presentation/backup_restore_screen.dart';
import '../application/app_lock_controller.dart';
import 'security_scope.dart';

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
              leading: const Icon(Icons.settings_backup_restore_outlined, color: AppColors.primary),
              title: const Text('Backup & restore'),
              subtitle: const Text('Encrypted with a password you choose'),
              trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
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
  void snack(String text) => ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text)));
  switch (result) {
    case EnableLockResult.enabled:
    case EnableLockResult.cancelled:
      break;
    case EnableLockResult.noDeviceLock:
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Set up a screen lock first'),
          content: const Text(
            'App lock uses your phone’s own fingerprint, face unlock, PIN, pattern or password. '
            'This phone has none set up, so app lock was not turned on.\n\n'
            'Add a screen lock in your phone’s Settings, then try again.',
          ),
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
        ),
      );
    case EnableLockResult.lockedOut:
      snack('Too many attempts. Try again in a moment.');
    case EnableLockResult.error:
      snack('App lock could not be turned on. Please try again.');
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
                  secondary: const Icon(Icons.lock_outline, color: AppColors.primary),
                  title: const Text('App lock'),
                  subtitle: const Text('Unlock with your fingerprint, face, or phone PIN / pattern'),
                  value: c.enabled,
                  onChanged: _busy || c.authenticating ? null : _toggle,
                ),
                if (c.enabled) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text('Lock again after leaving the app', style: theme.textTheme.titleSmall),
                  ),
                  RadioGroup<LockDelay>(
                    groupValue: c.delay,
                    onChanged: (d) {
                      if (d != null) c.setDelay(d);
                    },
                    child: Column(
                      children: [
                        for (final d in LockDelay.values)
                          RadioListTile<LockDelay>(value: d, title: Text(d.label), dense: true),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Hide in recent apps'),
                    subtitle: Text(
                      defaultTargetPlatform == TargetPlatform.iOS
                          ? 'Covers the app in the app switcher. Screenshots are not blocked on iPhone.'
                          : 'Shows a blank preview in recent apps and blocks screenshots.',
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
