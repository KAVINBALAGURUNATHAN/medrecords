import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/motion.dart' show showAppDialog;
import '../../../l10n/l10n.dart';
import '../../documents/domain/medical_document.dart';
import '../domain/appointment.dart';
import '../domain/appointment_prefill.dart';
import '../domain/visit_duplicates.dart';
import 'appointment_details_screen.dart';
import 'appointment_form_screen.dart';

// Entry points shared by the document details screen, the "Set reminders"
// sheet, the Visit Schedule screen and the timeline.

/// [Schedule a visit] from a document's follow-up. Opens the form
/// pre-filled from this document only; the document is not changed and
/// nothing is saved unless the user taps Save. When a visit for this
/// record's person is already scheduled from it, asks first and offers to
/// open that one instead.
Future<Appointment?> scheduleAppointmentFromDocument(BuildContext context, MedicalDocument doc) async {
  final repo = AppScope.of(context).appointments;
  var acknowledged = const <int>{};
  if (repo != null) {
    List<Appointment> linked;
    try {
      linked = visitsLinkedToDocument(doc.id, doc.personId, await repo.watchAll().first);
    } catch (e) {
      AppLogger.error('appointment_linked_check', e);
      linked = const [];
    }
    if (linked.isNotEmpty) {
      if (!context.mounted) return null;
      final l = context.l10n;
      final choice = await showDuplicateVisitsDialog(
        context,
        title: l.apptAlreadyLinkedTitle,
        message: l.apptAlreadyLinkedMessage,
        matches: linked,
      );
      if (!context.mounted) return null;
      switch (choice) {
        case null:
          return null;
        case DuplicateVisitChoice(:final open?):
          await openAppointment(context, open.id);
          return null;
        case DuplicateVisitChoice():
          // "Schedule anyway": not asked again about these on Save.
          acknowledged = {for (final a in linked) a.id};
      }
    }
  }
  if (!context.mounted) return null;
  return Navigator.of(context).push<Appointment>(MaterialPageRoute(
    builder: (_) => AppointmentFormScreen.create(
      prefill: appointmentPrefillFrom(doc),
      sourceDocument: doc,
      acknowledgedDuplicates: acknowledged,
    ),
  ));
}

/// [Schedule a visit] without a document.
Future<Appointment?> createManualAppointment(BuildContext context, {int? personId}) =>
    Navigator.of(context).push<Appointment>(MaterialPageRoute(
      builder: (_) => AppointmentFormScreen.create(personId: personId),
    ));

Future<void> openAppointment(BuildContext context, int appointmentId) =>
    Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => AppointmentDetailsScreen(appointmentId: appointmentId),
    ));

/// What the user chose in [showDuplicateVisitsDialog]: [open] an existing
/// visit, or (with [open] null) schedule the new one anyway.
class DuplicateVisitChoice {
  const DuplicateVisitChoice.open(Appointment this.open);
  const DuplicateVisitChoice.scheduleAnyway() : open = null;

  final Appointment? open;
}

/// "This visit may already be scheduled": lists [matches] with [Open
/// existing] and [Schedule anyway]. Null when dismissed (nothing saved).
/// Only warns: nothing is merged or deleted.
Future<DuplicateVisitChoice?> showDuplicateVisitsDialog(
  BuildContext context, {
  required String title,
  required String message,
  required List<Appointment> matches,
}) {
  return showAppDialog<DuplicateVisitChoice>(
    context: context,
    builder: (context) {
      final l = context.l10n;
      final theme = Theme.of(context);
      return AlertDialog(
        title: Text(title),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(message, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 8),
            for (final a in matches)
              ListTile(
                key: ValueKey('duplicateVisit-${a.id}'),
                contentPadding: EdgeInsets.zero,
                title: Text(_when(a, l)),
                subtitle: _who(a) == null ? null : Text(_who(a)!),
                onTap: () => Navigator.of(context).pop(DuplicateVisitChoice.open(a)),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(const DuplicateVisitChoice.scheduleAnyway()),
            child: Text(l.apptDupScheduleAnyway),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(DuplicateVisitChoice.open(matches.first)),
            child: Text(l.apptDupOpenExisting),
          ),
        ],
      );
    },
  );
}

String _when(Appointment a, AppLocalizations l) {
  final t = normalizeClockTime(a.time);
  return t == null ? '${formatLongDate(a.date)} · ${l.apptTimeNotSet}' : '${formatLongDate(a.date)} · ${formatClockTime12(t, l10n: l)}';
}

String? _who(Appointment a) {
  final parts = [
    for (final s in [a.doctor, a.hospital])
      if (s != null && s.trim().isNotEmpty) s.trim(),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}
