import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Heading above a group of content, e.g. "Test results". Sentence case
/// and bold: easier to read than small letter-spaced capitals.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.icon});

  final String text;

  /// Optional small icon before the text (e.g. settings groups).
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
        child: Row(
          children: [
            if (icon != null) ...[
              ExcludeSemantics(child: Icon(icon, size: 22, color: AppColors.primary)),
              const SizedBox(width: AppSpacing.sm),
            ],
            Flexible(
              child: Text(
                text,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
