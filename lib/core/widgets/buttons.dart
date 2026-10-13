import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'motion.dart';

/// The main action on a screen. Shows a spinner and [loadingLabel] while
/// [loading], and is disabled meanwhile so it cannot be tapped twice.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.loadingLabel,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final String? loadingLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) =>
      PressScale(enabled: onPressed != null && !loading, child: _button(context));

  Widget _button(BuildContext context) {
    final style = destructive
        ? FilledButton.styleFrom(
            backgroundColor: AppColors.errorStrong,
            foregroundColor: Colors.white,
          )
        : null;
    if (loading) {
      return FilledButton.icon(
        style: style,
        onPressed: null,
        icon: const SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        label: Text(loadingLabel ?? label),
      );
    }
    if (icon == null) {
      return FilledButton(style: style, onPressed: onPressed, child: Text(label));
    }
    return FilledButton.icon(
      style: style,
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => PressScale(enabled: onPressed != null, child: _button());

  Widget _button() {
    if (icon == null) {
      return OutlinedButton(onPressed: onPressed, child: Text(label));
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}
