import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Small all-caps heading above a group of content, e.g. "DOCUMENT INFORMATION".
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
              ExcludeSemantics(child: Icon(icon, size: 18, color: AppColors.textSecondary)),
              const SizedBox(width: AppSpacing.sm),
            ],
            Flexible(
              child: Text(
                text.toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
