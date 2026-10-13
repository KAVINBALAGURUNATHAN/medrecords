import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../../l10n/l10n.dart';
import 'motion.dart';

/// Asks the user to confirm an action. Resolves to true only when the
/// confirm button is tapped; dismissing the dialog counts as cancel.
Future<bool> showConfirmationDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  bool destructive = false,
}) async {
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(message)),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancelLabel ?? context.l10n.cancel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: AppColors.errorStrong,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(64, 48),
                  )
                : FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

/// Tells the user something failed, with an optional retry.
/// Resolves to true if the user chose "Try Again".
Future<bool> showErrorDialog(
  BuildContext context, {
  required String title,
  String? message,
  bool canRetry = true,
}) async {
  final retry = await showAppDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(AppIcons.error,
          color: Theme.of(context).colorScheme.error),
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(canRetry ? context.l10n.cancel : context.l10n.ok),
        ),
        if (canRetry)
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.tryAgain),
          ),
      ],
    ),
  );
  return retry ?? false;
}
