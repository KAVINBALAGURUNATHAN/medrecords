import 'package:flutter/material.dart';

/// A label with its value underneath. Stacked rather than side by side so
/// long values and large text sizes never get squeezed.
///
/// A null or blank [value] shows "Not specified" in a muted style.
class MetadataRow extends StatelessWidget {
  const MetadataRow({super.key, required this.label, required this.value});

  static const notSpecified = 'Not specified';

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = value?.trim();
    final missing = text == null || text.isEmpty;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              missing ? notSpecified : text,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: missing ? theme.colorScheme.onSurfaceVariant : null,
                fontStyle: missing ? FontStyle.italic : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
