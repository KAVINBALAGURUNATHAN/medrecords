import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../documents/domain/follow_up.dart';
import '../../documents/domain/medical_document.dart';
import '../domain/appointment.dart';
import 'appointment_flows.dart';

/// Shown for an interval follow-up ("Review after 4 weeks") on a document
/// whose date is not known: no date can be suggested.
const suggestionUnavailableText = 'Suggested date not available — the document date is not known';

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
      return (main: 'Next visit: $when', suggested: null, basis: null, check: false, missing: false);
    case FollowUpKind.interval when info.hasInterval:
      final s = suggestedFollowUpDate(info, doc.documentDate);
      return (
        main: intervalSentence(info),
        // Never counted from the import date.
        suggested: s != null
            ? 'Suggested: ${formatLongDate(s)}'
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
      return (main: 'Not specified', suggested: null, basis: null, check: false, missing: true);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            lines.main,
            style: theme.textTheme.titleMedium?.copyWith(
              fontStyle: lines.missing ? FontStyle.italic : null,
              color: lines.missing ? AppColors.textSecondary : AppColors.text,
            ),
          ),
        ),
        if (lines.check)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                const ExcludeSemantics(child: Icon(Icons.help_outline, size: 18, color: AppColors.errorStrong)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Check this against the original document.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong),
                  ),
                ),
              ],
            ),
          ),
        if (lines.suggested != null) Text(lines.suggested!, style: theme.textTheme.bodyLarge),
        if (lines.basis != null) Text(lines.basis!, style: muted),
        if (showWritten) ...[
          const SizedBox(height: 4),
          Text('As written: “$instructions”', style: muted),
        ],
        if (_appointments != null)
          StreamBuilder<List<Appointment>>(
            stream: _appointments,
            builder: (context, snap) {
              final mine = (snap.data ?? const <Appointment>[]).where((a) => a.sourceDocumentId == doc.id).toList();
              final shown = mine.where((a) => a.isUpcoming(appNow())).firstOrNull ?? mine.lastOrNull;
              if (shown != null) return _Scheduled(appointment: shown);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    icon: const Icon(Icons.event_available_outlined),
                    label: const Text('Schedule appointment'),
                    onPressed: () => scheduleAppointmentFromDocument(context, doc),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _Scheduled extends StatelessWidget {
  const _Scheduled({required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final a = appointment;
    final details = [
      formatLongDate(a.date),
      a.time == null ? 'Time not set' : formatClockTime12(a.time!),
      if (a.doctor != null && a.doctor!.trim().isNotEmpty) a.doctor!.trim(),
    ].join(' · ');
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const ExcludeSemantics(child: Icon(Icons.event_available, color: AppColors.primary)),
              const SizedBox(width: 8),
              Expanded(child: Text('Appointment scheduled', style: theme.textTheme.titleSmall)),
            ],
          ),
          const SizedBox(height: 4),
          Text(details, style: theme.textTheme.bodyLarge),
          TextButton(onPressed: () => openAppointment(context, a.id), child: const Text('View appointment')),
        ],
      ),
    );
  }
}
