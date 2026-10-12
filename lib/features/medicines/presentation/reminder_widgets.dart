import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../domain/dose_time.dart';
import '../../../l10n/l10n.dart';

/// "8:00 AM" or "08:00", following the phone's 12/24-hour setting.
String formatDoseTime(BuildContext context, DoseTime t) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay(hour: t.hour, minute: t.minute),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// "29 May 2026, 9:00 AM"
String formatDueAt(BuildContext context, DateTime d) =>
    '${formatLongDate(d, locale: context.l10n.localeName)}, ${formatDoseTime(context, DoseTime(d.hour, d.minute))}';

/// A light-blue note marking values that are only suggestions.
class SuggestionNote extends StatelessWidget {
  const SuggestionNote({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: Icon(Icons.info_outline, color: AppColors.primary)),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

/// A labelled value that opens a picker when tapped. Drawn as an outlined
/// box with a visible "Change" so it clearly looks tappable (56dp tall).
class DateRow extends StatelessWidget {
  const DateRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
    this.clearLabel,
    this.icon = Icons.event_outlined,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  /// Tooltip of the clear button; "Clear" when null.
  final String? clearLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(12);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: AppColors.card,
              shape: RoundedRectangleBorder(borderRadius: radius, side: const BorderSide(color: AppColors.border)),
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: Semantics(
                  button: true,
                  label: context.l10n.medDateRowSemantics(label, value),
                  excludeSemantics: true,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      child: Row(
                        children: [
                          Icon(icon, color: AppColors.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(label, style: theme.textTheme.labelMedium?.copyWith(color: AppColors.textSecondary)),
                                Text(
                                  value,
                                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            context.l10n.change,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (onClear != null)
            IconButton(tooltip: clearLabel ?? context.l10n.medClear, icon: const Icon(Icons.close), onPressed: onClear),
        ],
      ),
    );
  }
}
