import '../../../core/config/app_features.dart';
import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/metadata_row.dart';
import '../../../core/widgets/states.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../documents/presentation/document_viewer_screen.dart';
import '../../people/domain/person.dart';
import '../../../l10n/l10n.dart';
import '../../records/presentation/visit_flows.dart';
import '../domain/appointment.dart';
import '../domain/appointment_date_origin.dart';
import '../domain/appointment_prefill.dart' show sourceDocumentLabel, suggestionBasisOf;
import '../../medicines/presentation/findings_review.dart';
import 'appointment_form_screen.dart';

/// One appointment: every field, its source document, Edit, reminder and
/// Delete. Follows changes (an edit shows straight away).
class AppointmentDetailsScreen extends StatefulWidget {
  const AppointmentDetailsScreen({super.key, required this.appointmentId});

  final int appointmentId;

  @override
  State<AppointmentDetailsScreen> createState() => _AppointmentDetailsScreenState();
}

class _AppointmentDetailsScreenState extends State<AppointmentDetailsScreen> {
  Stream<Appointment?>? _appointment;
  Stream<List<Person>>? _people;
  Future<MedicalDocument?>? _source;
  int? _sourceId;
  int? _sourcePersonId;
  bool _deleting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _appointment ??= scope.appointments
        ?.watchAll()
        .map((all) => all.where((a) => a.id == widget.appointmentId).firstOrNull);
    _people ??= scope.people?.watchAll().asBroadcastStream();
  }

  /// The visit's source record, only while it belongs to the visit's
  /// person (the link is hidden otherwise: never another person's record).
  Future<MedicalDocument?> _sourceFor(int? id, int? personId) {
    if (id != _sourceId || personId != _sourcePersonId || _source == null) {
      _sourceId = id;
      _sourcePersonId = personId;
      _source = id == null
          ? Future.value(null)
          : AppScope.of(context).documents.findOwned(id, PersonFilter.ofOwner(personId));
    }
    return _source!;
  }

  void _edit(Appointment a, {bool reminder = false}) => Navigator.of(context).push<Appointment>(
        MaterialPageRoute(builder: (_) => AppointmentFormScreen.edit(existing: a, startWithReminder: reminder)),
      );

  Future<void> _delete(Appointment a) async {
    final l = context.l10n;
    final confirmed = await showConfirmationDialog(
      context,
      title: l.apptDeleteTitle,
      message: a.reminderEnabled ? l.apptDeleteWithReminder : l.apptDeleteMessage,
      confirmLabel: l.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final repo = AppScope.of(context).appointments;
    if (repo == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _deleting = true);
    try {
      // Its notification is cancelled by the reminder sync, which follows
      // the saved appointments.
      await repo.delete(a.id);
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l.apptDeleted)));
    } catch (e) {
      AppLogger.error('appointment_delete', e);
      if (!mounted) return;
      setState(() => _deleting = false);
      messenger.showSnackBar(SnackBar(content: Text(l.apptDeleteFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Appointment?>(
      stream: _appointment,
      builder: (context, snap) {
        final a = snap.data;
        if (snap.hasError) {
          return Scaffold(appBar: AppBar(), body: ErrorState(message: context.l10n.apptLoadOneError));
        }
        if (a == null) {
          return Scaffold(
            appBar: AppBar(title: Text(context.l10n.apptSingle)),
            body: snap.connectionState == ConnectionState.waiting
                ? const LoadingState()
                : EmptyState(
                    icon: AppIcons.eventBusy,
                    title: context.l10n.apptNotFound,
                    message: context.l10n.apptMaybeDeleted,
                  ),
          );
        }
        return _scaffold(context, a);
      },
    );
  }

  Widget _scaffold(BuildContext context, Appointment a) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final draft = a.toDraft();
    final time = a.time;
    // Each action once: Edit in the app bar, Delete in the ⋮ menu, and the
    // reminder (the one main action) in its own row.
    final fields = <Widget>[
      if (_has(a.doctor)) MetadataRow(label: l.apptDoctor, value: a.doctor),
      if (_has(a.hospital)) MetadataRow(label: l.apptHospital, value: a.hospital),
      if (_people != null)
        StreamBuilder<List<Person>>(
          stream: _people,
          builder: (context, snap) => MetadataRow(
            label: l.peopleFamilyMember,
            value: a.personId == null
                ? l.peopleUnassigned
                : snap.data?.where((p) => p.id == a.personId).firstOrNull?.displayName,
          ),
        ),
      if (_has(a.notes)) MetadataRow(label: l.apptNotes, value: a.notes),
    ];
    return Scaffold(
      backgroundColor: AppColors.card,
      appBar: AppBar(
        backgroundColor: AppColors.card,
        title: Text(l.apptSingle),
        actions: [
          Tooltip(
            message: l.apptEdit,
            excludeFromSemantics: true,
            child: TextButton.icon(
              onPressed: _deleting ? null : () => _edit(a),
              icon: const Icon(AppIcons.edit),
              label: Text(l.edit),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: l.apptMoreOptions,
            enabled: !_deleting,
            icon: const Icon(AppIcons.moreVert, color: AppColors.primary),
            onSelected: (_) => _delete(a),
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    const Icon(AppIcons.delete, color: AppColors.errorStrong),
                    const SizedBox(width: AppSpacing.md),
                    Flexible(child: Text(l.apptDeleteAction, style: const TextStyle(color: AppColors.errorStrong))),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, AppSpacing.xxl),
        children: [
          if (relativeFutureDay(a.date) case final rel?)
            Text(rel, style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
          Semantics(
            header: true,
            child: Text(
              formatLongDate(a.date),
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            time == null ? l.apptTimeNotSet : formatClockTime12(time),
            style: time == null
                ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary)
                : theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          for (final (i, f) in fields.indexed) ...[if (i > 0) const Divider(), f],
          if (fields.isNotEmpty) const Divider(),
          const SizedBox(height: AppSpacing.sm),
          _reminder(context, a, draft),
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          _sourceBlock(context, a),
          if (AppScope.of(context).hospitalVisits != null && !AppFeatures.fileOnlyRecords) ...[
            const SizedBox(height: AppSpacing.sm),
            RecordVisitSection(
              key: ValueKey('visitSection-appt-${a.id}-${a.personId}-${a.hospitalVisitId}'),
              target: VisitTarget.appointment(a.id, personId: a.personId, hospitalId: a.hospitalId, date: a.date),
            ),
          ],
        ],
      ),
    );
  }

  /// "Reminder: 1 day before, 9:00 AM" with Change, or the main button
  /// "Set reminder" when there is none.
  Widget _reminder(BuildContext context, Appointment a, AppointmentDraft draft) {
    final l = context.l10n;
    if (!a.reminderEnabled) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.apptNoReminderSet, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: l.apptSetReminder,
            icon: AppIcons.alarmAdd,
            onPressed: _deleting ? null : () => _edit(a, reminder: true),
          ),
        ],
      );
    }
    return Row(
      children: [
        const ExcludeSemantics(child: Icon(AppIcons.alarmOn, color: AppColors.primary)),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            reminderSummary(draft, l10n: l),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text),
          ),
        ),
        TextButton(
          onPressed: _deleting ? null : () => _edit(a, reminder: true),
          child: Semantics(label: l.apptChangeReminder, excludeSemantics: true, child: Text(l.change)),
        ),
      ],
    );
  }

  Widget _sourceBlock(BuildContext context, Appointment a) {
    final theme = Theme.of(context);
    final l = context.l10n;
    final muted = theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary);
    if (a.sourceDocumentId == null) {
      final origin = a.sourceDocumentDeleted ? dateOriginLine(a.dateOrigin, l10n: l) : null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a.sourceDocumentDeleted ? l.apptSourceDeleted : l.apptAddedByYou, style: muted),
          if (origin != null) Text(origin, style: muted),
        ],
      );
    }
    return FutureBuilder<MedicalDocument?>(
      future: _sourceFor(a.sourceDocumentId, a.personId),
      builder: (context, snap) {
        final doc = snap.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // "Linked record: Prescription — date not specified" (the
            // document as it is now), then where the APPOINTMENT date came
            // from: a linked record does not mean the date is from it.
            Text(
              linkedRecordLine(doc != null ? sourceDocumentLabel(doc) : a.sourceDocumentLabel ?? '', l10n: l),
              style: AppTheme.fieldValue,
            ),
            if (dateOriginLine(a.dateOrigin, basis: suggestionBasisOf(doc), l10n: l) case final origin?) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(origin, style: muted),
            ],
            // Scheduled from a confirmed reading: the record and page.
            if (doc != null && a.sourceFindingId != null) FindingSourceLink(document: doc, page: a.sourcePage),
            if (doc != null)
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => DocumentDetailsScreen(document: doc))),
                    child: Text(l.apptOpenRecord),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => DocumentViewerScreen(document: doc))),
                    child: Text(l.apptViewOriginal),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }
}

bool _has(String? s) => s != null && s.trim().isNotEmpty;
