import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../../l10n/l10n.dart';

/// A label with its value underneath. Stacked rather than side by side so
/// long values and large text sizes never get squeezed. The value is the
/// dominant text ([AppTheme.fieldValue]); the label is small and muted
/// ([AppTheme.fieldLabel]).
///
/// A null or blank [value] shows "Not specified" in plain muted text (never
/// italic). Read-only detail screens usually leave empty optional rows out
/// instead; use this only where a missing value matters (e.g. a date).
class MetadataRow extends StatelessWidget {
  const MetadataRow({super.key, required this.label, required this.value});

  /// The English text (tests); shown in the app's language.
  static const notSpecified = 'Not specified';

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final text = value?.trim();
    final missing = text == null || text.isEmpty;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTheme.fieldLabel),
            const SizedBox(height: AppSpacing.xs),
            Text(
              missing ? context.l10n.notSpecified : text,
              style: missing
                  ? AppTheme.fieldValue.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary)
                  : AppTheme.fieldValue,
            ),
          ],
        ),
      ),
    );
  }
}
