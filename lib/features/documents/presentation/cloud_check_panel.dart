import 'package:flutter/material.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../domain/cloud_check_records.dart';
import '../domain/field_review.dart';
import '../domain/medical_document.dart';
import '../domain/verification_status.dart';

/// The cloud check on a saved record: its state in honest words ("checked
/// by cloud AI", "pending", "unavailable"; never "verified correct") and
/// the values cloud AI read differently after the record was saved, each
/// with "Use cloud reading" / "Keep saved value". Saved values change
/// only through these buttons.
class CloudCheckPanel extends StatelessWidget {
  const CloudCheckPanel({super.key, required this.doc, required this.records, required this.onChanged});

  final MedicalDocument doc;
  final CloudCheckRecords? records;
  final VoidCallback onChanged;

  static Iterable<FieldReview> openOf(MedicalDocument d) => d.fieldReviews.where((r) =>
      r.method == 'cloud_check' &&
      r.suggestionSource == SuggestionSource.cloud &&
      r.status.isOpen &&
      r.userAction == null &&
      r.suggestedValue != null);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final status = switch (doc.verificationStatus) {
      DocumentVerificationStatus.cloudChecked => (AppIcons.checkCircle, l.cvStatusCloudChecked),
      DocumentVerificationStatus.pending => (AppIcons.cloud, l.cvStatusPending),
      DocumentVerificationStatus.failed => (AppIcons.cloudOff, l.cvStatusFailed),
      DocumentVerificationStatus.unavailable => (AppIcons.cloudOff, l.cvStatusUnavailable),
      DocumentVerificationStatus.locallyChecked => (AppIcons.checkCircle, l.cvStatusLocal),
      DocumentVerificationStatus.notChecked => null,
    };
    final open = openOf(doc).toList();
    if (status == null && open.isEmpty) return const SizedBox.shrink();
    return Padding(
      key: const ValueKey('cloudCheckPanel'),
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status case (final icon, final text))
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
              ],
            ),
          if (open.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(l.cvValuesToCheck(open.length), style: theme.textTheme.titleSmall),
            Text(l.cvValuesToCheckBody, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
            for (final r in open) _Item(review: r, doc: doc, records: records, onChanged: onChanged),
          ],
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.review, required this.doc, required this.records, required this.onChanged});

  final FieldReview review;
  final MedicalDocument doc;
  final CloudCheckRecords? records;
  final VoidCallback onChanged;

  Future<void> _act(BuildContext context, bool use) async {
    final r = records;
    if (r == null) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final done = context.l10n.cvUpdated;
    try {
      if (use) {
        await r.useCloudReading(doc.id, review);
      } else {
        await r.keepSavedValue(doc.id, review);
      }
      messenger?.showSnackBar(SnackBar(content: Text(done)));
      onChanged();
    } catch (e) {
      AppLogger.error('cloud_check_decide', e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final page = review.page ?? 1;
    final line = FieldKeys.isPageFinding(review.fieldKey)
        ? (review.originalValue == null
            ? l.cvMissingItem(page, review.suggestedValue!)
            : l.cvRowDiffersItem(page, review.originalValue!, review.suggestedValue!))
        : '${l.cvSavedValue(review.originalValue ?? '—')}\n${l.cvCloudValue(review.suggestedValue!)}';
    final isMissing = FieldKeys.isPageFinding(review.fieldKey) && review.originalValue == null;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(line),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (!FieldKeys.isPageFinding(review.fieldKey) || isMissing)
                  FilledButton.tonal(
                    key: ValueKey('useCloud:${review.fieldKey}'),
                    onPressed: records == null ? null : () => _act(context, true),
                    child: Text(isMissing ? l.cvAddToNotes : l.cvUseCloudReading),
                  ),
                OutlinedButton(
                  key: ValueKey('keepSaved:${review.fieldKey}'),
                  onPressed: records == null ? null : () => _act(context, false),
                  child: Text(FieldKeys.isPageFinding(review.fieldKey) ? l.cvDismiss : l.cvKeepSaved),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
