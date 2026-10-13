import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../documents/domain/follow_up.dart';
import '../../documents/domain/medical_document.dart';
import '../../../l10n/l10n.dart';
import '../../translate/presentation/translation_widgets.dart';
import '../domain/appointment.dart';
import 'appointment_flows.dart';

/// Shown for an interval follow-up ("Review after 4 weeks") on a document
/// whose date is not known: no date can be suggested.
String get suggestionUnavailableText => currentL10n.docSuggestionUnavailable;

/// The lines that describe a document's follow-up, e.g.
/// ("Next visit: 10 October 2026, 10:30 AM", null) or
/// ("Review after 4 weeks", "Suggested: 13 October 2026").
({String main, String? suggested, String? basis, bool check, bool missing}) followUpLines(MedicalDocument doc) {
  final info = doc.followUp;
  final text = doc.followUpInstructions?.trim();
  final written = text == null || text.isEmpty ? null : text;
  switch (info.kind) {
    case FollowUpKind.exactDate when doc.followUpDate != null:
      final t = normalizeClockTime(doc.followUpTime);
      final when = t == null ? formatLongDate(doc.followUpDate!) : '${formatLongDate(doc.followUpDate!)}, ${formatClockTime12(t)}';
      return (main: currentL10n.docNextVisit(when), suggested: null, basis: null, check: false, missing: false);
    case FollowUpKind.interval when info.hasInterval:
      final s = suggestedFollowUpDate(info, doc.documentDate);
      return (
        main: intervalSentence(info),
        // Never counted from the import date.
        suggested: s != null
            ? currentL10n.docSuggestedDate(formatLongDate(s))
            : doc.documentDate == null
                ? suggestionUnavailableText
                : null,
        basis: s == null ? null : suggestionBasis(info, doc.documentDate!),
        check: false,
        missing: false,
      );
    case FollowUpKind.conditional || FollowUpKind.none when written != null:
      return (main: written, suggested: null, basis: null, check: false, missing: false);
    case FollowUpKind.uncertain when written != null:
      return (main: written, suggested: null, basis: null, check: true, missing: false);
    default:
      return (main: currentL10n.notSpecified, suggested: null, basis: null, check: false, missing: true);
  }
}

/// "Follow-up" on the record details screen: what the document says, and
/// [Schedule appointment] (or the appointment already scheduled from it).
/// Never changes the document and never creates anything by itself.
class FollowUpSection extends StatefulWidget {
  const FollowUpSection({super.key, required this.document});

  final MedicalDocument document;

  @override
  State<FollowUpSection> createState() => _FollowUpSectionState();
}

class _FollowUpSectionState extends State<FollowUpSection> {
  Stream<List<Appointment>>? _appointments;
  bool _resolved = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_resolved) {
      _appointments = AppScope.of(context).appointments?.watchAll();
      _resolved = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final doc = widget.document;
    final lines = followUpLines(doc);
    final info = doc.followUp;
    final instructions = doc.followUpInstructions?.trim();
    // The written words, when the main line does not already show them.
    final showWritten = instructions != null &&
        instructions.isNotEmpty &&
        (info.kind == FollowUpKind.exactDate || info.kind == FollowUpKind.interval) &&
        instructions.toLowerCase() != info.intervalText?.toLowerCase();
    final muted = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    // A compact block: small label, the follow-up as the main value, and
    // one action (Schedule, or the appointment already made from it).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(header: true, child: Text(context.l10n.docFollowUp, style: AppTheme.fieldLabel)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                lines.missing ? noFollowUpText : lines.main,
                style: lines.missing
                    ? AppTheme.fieldValue.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary)
                    : AppTheme.fieldValue,
              ),
              if (lines.suggested != null) Text(lines.suggested!, style: theme.textTheme.bodyLarge),
              if (lines.basis != null) Text(lines.basis!, style: muted),
              if (showWritten) Text(context.l10n.docAsWrittenQuoted(instructions), style: muted),
            ],
          ),
        ),
        if (instructions != null && instructions.isNotEmpty) ShowInTamil(text: instructions, document: doc),
        if (lines.check)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Row(
              children: [
                const ExcludeSemantics(child: Icon(Icons.help_outline, size: 18, color: AppColors.errorStrong)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.l10n.docCheckAgainstOriginal,
                    style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong),
                  ),
                ),
              ],
            ),
          ),
        if (_appointments != null)
          StreamBuilder<List<Appointment>>(
            stream: _appointments,
            builder: (context, snap) {
              final mine = (snap.data ?? const <Appointment>[]).where((a) => a.sourceDocumentId == doc.id).toList();
              final shown = mine.where((a) => a.isUpcoming(appNow())).firstOrNull ?? mine.lastOrNull;
              if (shown != null) return _Scheduled(appointment: shown);
              return Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(context.l10n.docScheduleAppointment),
                  onPressed: () => scheduleAppointmentFromDocument(context, doc),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Shown on the record when the document says nothing about a next visit.
String get noFollowUpText => currentL10n.docNoFollowUp;

/// One line for the appointment made from this record, and View.
class _Scheduled extends StatelessWidget {
  const _Scheduled({required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = appointment;
    final time = normalizeClockTime(a.time);
    final when = time == null ? formatLongDate(a.date) : '${formatLongDate(a.date)}, ${formatClockTime12(time)}';
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(child: Icon(Icons.event_available, color: AppColors.primary)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  context.l10n.docAppointmentScheduled(when),
                  style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text),
                ),
              ),
            ],
          ),
          TextButton.icon(
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
            icon: const Icon(Icons.chevron_right),
            iconAlignment: IconAlignment.end,
            label: Text(context.l10n.docViewAppointment),
            onPressed: () => openAppointment(context, a.id),
          ),
        ],
      ),
    );
  }
}
