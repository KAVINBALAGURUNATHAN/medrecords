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
import '../domain/appointment.dart';
import '../domain/appointment_prefill.dart' show sourceDocumentLabel;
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

  Future<MedicalDocument?> _sourceFor(int? id) {
    if (id != _sourceId || _source == null) {
      _sourceId = id;
      _source = id == null ? Future.value(null) : AppScope.of(context).documents.findById(id);
    }
    return _source!;
  }

  void _edit(Appointment a, {bool reminder = false}) => Navigator.of(context).push<Appointment>(
        MaterialPageRoute(builder: (_) => AppointmentFormScreen.edit(existing: a, startWithReminder: reminder)),
      );

  Future<void> _delete(Appointment a) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Delete this appointment?',
      message: a.reminderEnabled
          ? 'The appointment and its reminder will be removed. Your records are not changed.'
          : 'The appointment will be removed. Your records are not changed.',
      confirmLabel: 'Delete',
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
      messenger.showSnackBar(const SnackBar(content: Text('Appointment deleted.')));
    } catch (e) {
      AppLogger.error('appointment_delete', e);
      if (!mounted) return;
      setState(() => _deleting = false);
      messenger.showSnackBar(const SnackBar(content: Text('Unable to delete. Please try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Appointment?>(
      stream: _appointment,
      builder: (context, snap) {
        final a = snap.data;
        if (snap.hasError) {
          return Scaffold(appBar: AppBar(), body: const ErrorState(message: 'Unable to load this appointment.'));
        }
        if (a == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Appointment')),
            body: snap.connectionState == ConnectionState.waiting
                ? const LoadingState()
                : const EmptyState(
                    icon: Icons.event_busy_outlined,
                    title: 'Appointment not found',
                    message: 'It may have been deleted.',
                  ),
          );
        }
        return _scaffold(context, a);
      },
    );
  }

  Widget _scaffold(BuildContext context, Appointment a) {
    final theme = Theme.of(context);
    final draft = a.toDraft();
    final time = a.time;
    // Each action once: Edit in the app bar, Delete in the ⋮ menu, and the
    // reminder (the one main action) in its own row.
    final fields = <Widget>[
      if (_has(a.doctor)) MetadataRow(label: 'Doctor', value: a.doctor),
      if (_has(a.hospital)) MetadataRow(label: 'Hospital / clinic', value: a.hospital),
      if (_people != null)
        StreamBuilder<List<Person>>(
          stream: _people,
          builder: (context, snap) => MetadataRow(
            label: 'Family member',
            value: a.personId == null
                ? 'Unassigned'
                : snap.data?.where((p) => p.id == a.personId).firstOrNull?.displayName,
          ),
        ),
      if (_has(a.notes)) MetadataRow(label: 'Notes', value: a.notes),
    ];
    return Scaffold(
      backgroundColor: AppColors.card,
      appBar: AppBar(
        backgroundColor: AppColors.card,
        title: const Text('Appointment'),
        actions: [
          Tooltip(
            message: 'Edit appointment',
            excludeFromSemantics: true,
            child: TextButton.icon(
              onPressed: _deleting ? null : () => _edit(a),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit'),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'More options',
            enabled: !_deleting,
            icon: const Icon(Icons.more_vert, color: AppColors.primary),
            onSelected: (_) => _delete(a),
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: AppColors.errorStrong),
                    SizedBox(width: AppSpacing.md),
                    Flexible(child: Text('Delete appointment', style: TextStyle(color: AppColors.errorStrong))),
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
            time == null ? 'Time not set' : formatClockTime12(time),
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
        ],
      ),
    );
  }

  /// "Reminder: 1 day before, 9:00 AM" with Change, or the main button
  /// "Set reminder" when there is none.
  Widget _reminder(BuildContext context, Appointment a, AppointmentDraft draft) {
    if (!a.reminderEnabled) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('No reminder set', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: 'Set reminder',
            icon: Icons.alarm_add_outlined,
            onPressed: _deleting ? null : () => _edit(a, reminder: true),
          ),
        ],
      );
    }
    return Row(
      children: [
        const ExcludeSemantics(child: Icon(Icons.alarm_on, color: AppColors.primary)),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            reminderSummary(draft),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text),
          ),
        ),
        TextButton(
          onPressed: _deleting ? null : () => _edit(a, reminder: true),
          child: Semantics(label: 'Change reminder', excludeSemantics: true, child: const Text('Change')),
        ),
      ],
    );
  }

  Widget _sourceBlock(BuildContext context, Appointment a) {
    final theme = Theme.of(context);
    if (a.sourceDocumentId == null) {
      return Text(
        a.sourceDocumentDeleted ? 'Source document deleted' : 'Added by you (no source document)',
        style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
      );
    }
    return FutureBuilder<MedicalDocument?>(
      future: _sourceFor(a.sourceDocumentId),
      builder: (context, snap) {
        final doc = snap.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Source document', style: AppTheme.fieldLabel),
            const SizedBox(height: AppSpacing.xs),
            // The document as it is now ("Prescription — date not
            // specified" until its date is known).
            Text(
              doc != null ? sourceDocumentLabel(doc) : a.sourceDocumentLabel ?? '',
              style: AppTheme.fieldValue,
            ),
            if (doc != null)
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => DocumentDetailsScreen(document: doc))),
                    child: const Text('Open record'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => DocumentViewerScreen(document: doc))),
                    child: const Text('View original document'),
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
