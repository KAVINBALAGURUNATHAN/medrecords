import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A form field with its label on its own line above the box, clear of the
/// border. The app's form style: a floating label cut into the outlined
/// border looked cramped between stacked fields, so inputs carry no
/// `labelText` and are wrapped in this instead.
///
/// The label stays a plain [Text], so screen readers read it before the field.
class LabelAbove extends StatelessWidget {
  const LabelAbove({super.key, required this.label, required this.child, this.top = 12});

  final String label;
  final Widget child;

  /// Space above the label; pass 0 where the caller already spaces fields.
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 6),
            child,
          ],
        ),
      );
}
