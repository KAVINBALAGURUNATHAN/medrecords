import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../l10n/l10n.dart';
import '../domain/date_suggestion.dart';
import '../domain/medical_document.dart';

/// "Date not confirmed — is it 25 Nov 2025?" for a record whose date was
/// written (often by hand) but not read for sure. Yes / Change / Not known;
/// the record's date is set only by the user's answer. Shows nothing when
/// the record has a date or there is no suggestion. Not medical content:
/// it is about the record's own date, so it may sit on the card and the
/// details header (outside the card's tap target).
class DateSuggestionPrompt extends StatefulWidget {
  const DateSuggestionPrompt({super.key, required this.document, this.onChanged, this.padding = EdgeInsets.zero});

  final MedicalDocument document;

  /// The record's date was set (the details screen reloads the record).
  final VoidCallback? onChanged;
  final EdgeInsets padding;

  @override
  State<DateSuggestionPrompt> createState() => _DateSuggestionPromptState();
}

class _DateSuggestionPromptState extends State<DateSuggestionPrompt> {
  DateSuggestionRecords? _store;
  Stream<Map<int, DateSuggestion>>? _suggestions;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = switch (AppScope.of(context).documents) {
      final DateSuggestionRecords r => r,
      _ => null,
    };
    if (!identical(store, _store)) {
      _store = store;
      _suggestions = store?.watchDateSuggestions();
    }
  }

  Future<void> _answer(Future<void> Function(DateSuggestionRecords store) action, String done) async {
    final store = _store;
    if (store == null || _busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.dsSaveFailed;
    setState(() => _busy = true);
    try {
      await action(store);
      messenger.showSnackBar(SnackBar(content: Text(done)));
      widget.onChanged?.call();
    } catch (e) {
      AppLogger.error('date_suggestion_answer', e);
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _change(DateSuggestion s) async {
    final now = appNow();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: s.date.isAfter(today) ? today : s.date,
      firstDate: DateTime(1900),
      lastDate: today,
      helpText: context.l10n.dsPickTitle,
    );
    if (picked == null || !mounted) return;
    await _answer((store) => store.confirmDateSuggestion(s.id, picked), context.l10n.dsSaved);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.document.documentDate != null || _suggestions == null) return const SizedBox.shrink();
    return StreamBuilder<Map<int, DateSuggestion>>(
      stream: _suggestions,
      builder: (context, snapshot) {
        final s = snapshot.data?[widget.document.id];
        if (s == null) return const SizedBox.shrink();
        final l = context.l10n;
        final theme = Theme.of(context);
        final date = formatShortDate(s.date);
        return Padding(
          key: ValueKey('dateSuggestion-${widget.document.id}'),
          padding: widget.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ExcludeSemantics(child: Icon(AppIcons.calendarToday, size: 18, color: AppColors.coral)),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        l.dsPrompt(date),
                        style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.text, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              if (s.evidence case final written?)
                Padding(
                  padding: const EdgeInsets.only(top: 2, left: 26),
                  child: Text(
                    s.handwritten ? l.dsWrittenByHand(written) : l.dsWritten(written),
                    style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  FilledButton.tonal(
                    key: ValueKey('dateYes-${widget.document.id}'),
                    style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                    onPressed: _busy ? null : () => _answer((store) => store.confirmDateSuggestion(s.id, s.date), l.dsSaved),
                    child: Semantics(label: l.dsYesSemantics(date), excludeSemantics: true, child: Text(l.dsYes)),
                  ),
                  OutlinedButton(
                    key: ValueKey('dateChange-${widget.document.id}'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
                    onPressed: _busy ? null : () => _change(s),
                    child: Text(l.dsChange),
                  ),
                  TextButton(
                    key: ValueKey('dateNotKnown-${widget.document.id}'),
                    style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
                    onPressed: _busy ? null : () => _answer((store) => store.dismissDateSuggestion(s.id), l.dsKeptUnknown),
                    child: Text(l.dsNotKnown),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
