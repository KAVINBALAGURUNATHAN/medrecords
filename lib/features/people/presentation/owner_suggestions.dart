import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format.dart';
import '../../../l10n/l10n.dart';
import '../../documents/domain/document_repository.dart';
import '../application/owner_backfill.dart';
import '../domain/person.dart';

/// "N records may belong to Name · Review" on Records (and the Unassigned
/// view): Unassigned records whose printed name matches one member. Only a
/// suggestion; nothing is assigned until the user confirms each record.
class OwnerSuggestionsBanner extends StatefulWidget {
  const OwnerSuggestionsBanner({super.key});

  @override
  State<OwnerSuggestionsBanner> createState() => _OwnerSuggestionsBannerState();
}

class _OwnerSuggestionsBannerState extends State<OwnerSuggestionsBanner> {
  OwnerBackfill? _backfill;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final backfill = AppScope.of(context).ownerBackfill;
    if (backfill != _backfill) {
      _backfill = backfill;
      // Records saved since the last run (a new import kept Unassigned).
      if (backfill != null) unawaited(backfill.run());
    }
  }

  @override
  Widget build(BuildContext context) {
    final backfill = _backfill;
    if (backfill == null) return const SizedBox.shrink();
    return ValueListenableBuilder<List<OwnerSuggestion>>(
      valueListenable: backfill.suggestions,
      builder: (context, suggestions, _) {
        final byPerson = <int, (Person, int)>{};
        for (final s in suggestions) {
          final (p, n) = byPerson[s.person.id] ?? (s.person, 0);
          byPerson[s.person.id] = (p, n + 1);
        }
        if (byPerson.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final (person, n) in byPerson.values) _card(context, backfill, person, n)],
          ),
        );
      },
    );
  }

  Widget _card(BuildContext context, OwnerBackfill backfill, Person person, int count) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Material(
        key: ValueKey('ownerSuggestionCard-${person.id}'),
        color: AppColors.lightBlue,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: const BorderSide(color: AppColors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ExcludeSemantics(child: Icon(AppIcons.help, size: 20, color: AppColors.primary)),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      l.peopleSuggestCard(count, person.name),
                      style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => OwnerSuggestionsScreen(backfill: backfill, person: person),
                  )),
                  child: Text(l.peopleSuggestReview),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The records that may belong to [person]: title, date and the name on the
/// document, each with "Confirm" (assigned as a verified match) or "Keep
/// unassigned" (not offered again).
class OwnerSuggestionsScreen extends StatelessWidget {
  const OwnerSuggestionsScreen({super.key, required this.backfill, required this.person});

  final OwnerBackfill backfill;
  final Person person;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.peopleSuggestTitle(person.name), maxLines: 2)),
      body: ValueListenableBuilder<List<OwnerSuggestion>>(
        valueListenable: backfill.suggestions,
        builder: (context, all, _) {
          final mine = [for (final s in all) if (s.person.id == person.id) s];
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              Text(l.peopleSuggestHint(person.displayName), style: theme.textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.md),
              if (mine.isEmpty) Text(l.peopleSuggestDone, key: const ValueKey('ownerSuggestionsDone')),
              for (final s in mine) _row(context, s),
            ],
          );
        },
      ),
    );
  }

  Widget _row(BuildContext context, OwnerSuggestion s) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final failed = l.peopleAssignFailed;
    final date = s.date;
    return Card(
      key: ValueKey('ownerSuggestion-${s.documentId}'),
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.title ?? s.documentName, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(date == null ? l.peopleSuggestNoDate : formatShortDate(date), style: theme.textTheme.bodyMedium),
            Text(l.idNameOnDocument(s.documentName), style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                  onPressed: () async {
                    if (!await backfill.confirm(s)) messenger.showSnackBar(SnackBar(content: Text(failed)));
                  },
                  child: Text(l.rvConfirm),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
                  onPressed: () => backfill.dismiss(s),
                  child: Text(l.peopleSuggestKeep),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
