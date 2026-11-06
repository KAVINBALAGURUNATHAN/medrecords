import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../l10n/l10n.dart';
import '../domain/field_review.dart';

/// Look of each review state: icon and words always, colour only as an
/// extra (never colour alone).
({IconData icon, Color fg, Color bg, String label}) reviewStateStyle(BuildContext context, FieldReviewStatus s) {
  final l = context.l10n;
  return switch (s) {
    FieldReviewStatus.passed => (
      icon: AppIcons.checkCircle,
      fg: AppColors.primary,
      bg: AppColors.lightBlue,
      label: l.frStatePassed,
    ),
    FieldReviewStatus.userVerified => (
      icon: AppIcons.check,
      fg: AppColors.success,
      bg: AppColors.successSoft,
      label: l.frStateUserVerified,
    ),
    FieldReviewStatus.userCorrected => (
      icon: AppIcons.edit,
      fg: AppColors.success,
      bg: AppColors.successSoft,
      label: l.frStateUserCorrected,
    ),
    FieldReviewStatus.autoCorrected => (
      icon: AppIcons.autoMode,
      fg: AppColors.primary,
      bg: AppColors.lightBlue,
      label: l.frStateAutoCorrected,
    ),
    FieldReviewStatus.needsReview => (
      icon: AppIcons.warning,
      fg: AppColors.amber,
      bg: AppColors.amberSoft,
      label: l.frStateNeedsReview,
    ),
    FieldReviewStatus.conflicting => (
      icon: AppIcons.swapVert,
      fg: AppColors.amber,
      bg: AppColors.amberSoft,
      label: l.frStateConflicting,
    ),
    FieldReviewStatus.unreadable => (
      icon: AppIcons.help,
      fg: AppColors.coral,
      bg: AppColors.coralSoft,
      label: l.frStateUnreadable,
    ),
    FieldReviewStatus.notFound => (
      icon: AppIcons.skipCircle,
      fg: AppColors.textSecondary,
      bg: AppColors.background,
      label: l.frStateNotFound,
    ),
    FieldReviewStatus.geminiVerified => (
      icon: AppIcons.checkCircle,
      fg: AppColors.primary,
      bg: AppColors.lightBlue,
      label: l.frStateGeminiVerified,
    ),
    FieldReviewStatus.verificationFailed => (
      icon: AppIcons.checkCircle,
      fg: AppColors.primary,
      bg: AppColors.lightBlue,
      label: l.frStateVerificationFailed,
    ),
  };
}

/// Small pill naming a value's review state.
class ReviewStateBadge extends StatelessWidget {
  const ReviewStateBadge(this.status, {super.key});

  final FieldReviewStatus status;

  @override
  Widget build(BuildContext context) {
    final s = reviewStateStyle(context, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: s.bg,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(s.icon, size: 14, color: s.fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              s.label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: s.fg, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// The plain message for a value that needs the user.
String reviewMessage(BuildContext context, FieldReviewStatus s) => switch (s) {
  FieldReviewStatus.unreadable => context.l10n.frUnreadable,
  FieldReviewStatus.conflicting => context.l10n.frTwoReadings,
  _ => context.l10n.frCheckValue,
};

/// "Corrected automatically": a short note under a value the local
/// verifier changed, with the details on tap and Undo.
class AutoCorrectedNote extends StatelessWidget {
  const AutoCorrectedNote({super.key, required this.review, required this.message, required this.onUndo});

  final FieldReview review;

  /// What changed, in plain words.
  final String message;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              const ReviewStateBadge(FieldReviewStatus.autoCorrected),
              if (onUndo != null)
                TextButton.icon(icon: const Icon(AppIcons.undo), label: Text(context.l10n.frUndo), onPressed: onUndo),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 4, top: 2),
            child: Text(message, style: small?.copyWith(color: AppColors.text)),
          ),
          ReviewDetails(review: review),
        ],
      ),
    );
  }
}

/// Two readings of one value: each with "Use this". Neither is chosen
/// until the user taps one (or types the value).
class ReadingChoices extends StatelessWidget {
  const ReadingChoices({
    super.key,
    required this.current,
    required this.alternative,
    required this.alternativeSource,
    required this.onUse,
  });

  final String current;
  final String alternative;
  final SuggestionSource? alternativeSource;
  final ValueChanged<String> onUse;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String sourceName(SuggestionSource? s) => s == SuggestionSource.cloud ? l.frSourceCloud : l.frSourceRules;
    final otherSource = alternativeSource ?? SuggestionSource.cloud;
    final firstSource = otherSource == SuggestionSource.cloud ? SuggestionSource.rules : SuggestionSource.cloud;
    // A Wrap, so a long value or a long button label (Tamil at large
    // text) moves the button to its own line instead of overflowing.
    Widget choice(String value, SuggestionSource source) => Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(l.frReadBy(sourceName(source), value), style: Theme.of(context).textTheme.bodyMedium),
        TextButton(
          onPressed: () => onUse(value),
          child: Text(l.frUseThis, semanticsLabel: '${l.frUseThis}: $value'),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [choice(current, firstSource), choice(alternative, otherSource)],
      ),
    );
  }
}

/// Note on a value the user left unresolved, with "Check now".
class UnresolvedNote extends StatelessWidget {
  const UnresolvedNote({super.key, required this.onCheckNow});

  final VoidCallback? onCheckNow;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(AppIcons.schedule, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  context.l10n.frLeftUnresolved,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          if (onCheckNow != null) TextButton(onPressed: onCheckNow, child: Text(context.l10n.frCheckNow)),
        ],
      ),
    );
  }
}

/// Technical details of a review, folded away ("Details").
class ReviewDetails extends StatelessWidget {
  const ReviewDetails({super.key, required this.review});

  final FieldReview review;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
    final rows = <(String, String)>[
      if (review.originalValue != null) (l.frDetailOriginal, review.originalValue!),
      if (review.suggestedValue != null)
        (
          l.frDetailSuggested,
          '${review.suggestedValue!} (${review.suggestionSource == SuggestionSource.cloud ? l.frSourceCloud : l.frSourceRules})',
        ),
      if (review.finalValue != null) (l.frDetailFinal, review.finalValue!),
      if (review.evidenceText != null) (l.frDetailEvidence, review.evidenceText!),
      if (review.page != null) (l.frDetailEvidence, l.frDetailPage(review.page!)),
      if (review.reason != null) (l.frDetailReason, review.reason!),
      if (review.method != null) (l.frDetailMethod, review.method!),
      if (review.userAction != null) (l.frDetailAction, actionLabel(context, review.userAction!)),
      if (review.decidedAt != null) (l.frDetailWhen, formatLongDate(review.decidedAt!)),
    ];
    // Its own Material: the tile's ink must not be hidden by a card's box.
    return Material(
      type: MaterialType.transparency,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 4),
          childrenPadding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          dense: true,
          title: Text(l.frDetails, style: Theme.of(context).textTheme.labelLarge),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (k, v) in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$k: ',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: v),
                    ],
                  ),
                  style: small,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String actionLabel(BuildContext context, FieldReviewAction a) => switch (a) {
  FieldReviewAction.confirmed => context.l10n.frActionConfirmed,
  FieldReviewAction.edited => context.l10n.frActionEdited,
  FieldReviewAction.acceptedSuggestion => context.l10n.frActionAccepted,
  FieldReviewAction.rejectedSuggestion => context.l10n.frActionRejected,
  FieldReviewAction.leftUnresolved => context.l10n.frActionLeft,
};

/// A field key in words ("Creatinine: result", "Doctor").
String fieldKeyLabel(BuildContext context, String key, {String Function(String field)? docField}) {
  if (key.startsWith('doc.')) return docField?.call(key.substring(4)) ?? key.substring(4);
  final m = RegExp(r'^lab:([^#]*)#\d+(?:\.(\w+))?$').firstMatch(key);
  if (m == null) return key;
  final test = m.group(1)!.toUpperCase();
  return switch (m.group(2)) {
    'value' => context.l10n.frFieldLabValue(test),
    'unit' => context.l10n.frFieldLabUnit(test),
    _ => context.l10n.frFieldLabRow(test),
  };
}

/// Read-only "Review history" of a saved record: each value that was
/// checked or changed, with what was first read. Folded by default.
class ReviewHistoryCard extends StatelessWidget {
  const ReviewHistoryCard({super.key, required this.reviews, this.docField});

  final List<FieldReview> reviews;
  final String Function(String field)? docField;

  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    return Card(
      key: const ValueKey('reviewHistory'),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: const Icon(AppIcons.history),
          title: Text(l.frReviewHistory),
          subtitle: Text(l.frReviewHistoryHint),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          children: [
            for (final r in reviews)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          fieldKeyLabel(context, r.fieldKey, docField: docField),
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        ReviewStateBadge(r.status),
                      ],
                    ),
                    ReviewDetails(review: r),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A value the phone did not read, found by cloud AI (rule-first
/// verification): shown as a suggestion with Accept / Dismiss. Nothing is
/// filled in until the user accepts it.
class CloudSuggestionCard extends StatelessWidget {
  const CloudSuggestionCard({super.key, required this.value, required this.onAccept, required this.onDismiss});

  final String value;
  final VoidCallback? onAccept;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final small = Theme.of(context).textTheme.bodySmall;
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      padding: const EdgeInsets.fromLTRB(8, 6, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Icon(AppIcons.cloud, size: 16, color: AppColors.amber),
            const SizedBox(width: 6),
            Flexible(
              child: Text(l.rfFoundTitle, style: small?.copyWith(color: AppColors.amber, fontWeight: FontWeight.w600)),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SelectableText(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Text(l.rfFoundReason, style: small?.copyWith(color: AppColors.textSecondary)),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 4,
            children: [
              TextButton(onPressed: onDismiss, child: Text(l.rfDismiss, semanticsLabel: '${l.rfDismiss}: $value')),
              TextButton(onPressed: onAccept, child: Text(l.rfAccept, semanticsLabel: '${l.rfAccept}: $value')),
            ],
          ),
        ],
      ),
    );
  }
}
