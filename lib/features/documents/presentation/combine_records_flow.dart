import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../l10n/l10n.dart';
import '../../people/domain/person.dart';
import '../domain/document_pages.dart';
import 'widgets/document_card.dart' show DocumentTypeIcon;
import '../domain/medical_document.dart';

/// Whether this build can combine records (the app's repository can).
bool canCombineRecords(BuildContext context) => AppScope.of(context).documents is DocumentPagesRepository;

/// "Combine with another record": the user picks another record of the
/// same person, sees both in a confirmation, and only then are the pages of
/// that record appended to [target] (see
/// DocumentPagesRepository.combineRecords). Records are never combined
/// automatically. Returns the combined record, or null when nothing changed.
Future<MedicalDocument?> combineRecordsFlow(BuildContext context, MedicalDocument target) async {
  final scope = AppScope.of(context);
  final repo = scope.documents;
  if (repo is! DocumentPagesRepository) return null;
  final pages = repo as DocumentPagesRepository;
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final List<MedicalDocument> candidates;
  try {
    candidates = [
      for (final d in await repo.watchSummaries(person: PersonFilter.forDocument(target)).first)
        if (d.id != target.id && d.personId == target.personId) d,
    ];
  } catch (e) {
    AppLogger.error('combine_candidates', e);
    messenger.showSnackBar(SnackBar(content: Text(l.combineFailed)));
    return null;
  }
  if (!context.mounted) return null;
  if (candidates.isEmpty) {
    messenger.showSnackBar(SnackBar(content: Text(l.combineNone)));
    return null;
  }
  final other = await showModalBottomSheet<MedicalDocument>(
    context: context,
    isScrollControlled: true,
    sheetAnimationStyle: AppMotion.sheetStyle,
    builder: (context) => SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Semantics(
              header: true,
              child: Text(context.l10n.combinePickTitle, style: Theme.of(context).textTheme.titleLarge),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.combinePickHint,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            for (final d in candidates)
              ListTile(
                contentPadding: EdgeInsets.zero,
                minTileHeight: 56,
                leading: Icon(d.type.icon, color: AppColors.primary),
                title: Text(d.type.displayTitle(d.title)),
                subtitle: Text(_describe(context, d)),
                onTap: () => Navigator.pop(context, d),
              ),
          ],
        ),
      ),
    ),
  );
  if (other == null || !context.mounted) return null;
  final ok = await showConfirmationDialog(
    context,
    title: l.combineConfirmTitle,
    message: '${l.combineConfirmKept}: ${target.type.displayTitle(target.title)} (${_describe(context, target)})\n'
        '${l.combineConfirmAdded}: ${other.type.displayTitle(other.title)} (${_describe(context, other)})\n\n'
        '${l.combineConfirmBody}',
    confirmLabel: l.combineButton,
    destructive: true,
  );
  if (!ok || !context.mounted) return null;
  try {
    final combined = await pages.combineRecords(targetId: target.id, otherId: other.id);
    messenger.showSnackBar(SnackBar(content: Text(currentL10n.combineDone)));
    return combined;
  } catch (e) {
    AppLogger.error('combine_records', e);
    messenger.showSnackBar(SnackBar(content: Text(currentL10n.combineFailed)));
    return null;
  }
}

String _describe(BuildContext context, MedicalDocument d) => [
      d.type.displayLabel,
      if (d.documentDate case final date?) formatShortDate(date),
      context.l10n.pagesCount(d.pageCount),
    ].join(' · ');
