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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Appointment'),
        actions: [
          IconButton(
            tooltip: 'Edit appointment',
            icon: const Icon(Icons.edit_outlined),
            color: AppColors.primary,
            onPressed: _deleting ? null : () => _edit(a),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Semantics(
            header: true,
            child: Text([?relativeFutureDay(a.date), formatLongDate(a.date)].join(' · '), style: theme.textTheme.headlineSmall?.copyWith(color: AppColors.navy)),
          ),
          const SizedBox(height: 4),
          Text(
            a.time == null ? 'Time not set' : formatClockTime12(a.time!),
            style: theme.textTheme.titleMedium?.copyWith(
              fontStyle: a.time == null ? FontStyle.italic : null,
              color: a.time == null ? AppColors.textSecondary : AppColors.text,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MetadataRow(label: 'Doctor', value: a.doctor),
                  const Divider(),
                  MetadataRow(label: 'Hospital / clinic', value: a.hospital),
                  if (_people != null) ...[
                    const Divider(),
                    StreamBuilder<List<Person>>(
                      stream: _people,
                      builder: (context, snap) => MetadataRow(
                        label: 'Family member',
                        value: a.personId == null
                            ? 'Unassigned'
                            : snap.data?.where((p) => p.id == a.personId).firstOrNull?.displayName,
                      ),
                    ),
                  ],
                  const Divider(),
                  MetadataRow(label: 'Notes', value: a.notes),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _sourceCard(context, a),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            child: ListTile(
              minTileHeight: 64,
              leading: Icon(a.reminderEnabled ? Icons.alarm_on : Icons.alarm_off, color: AppColors.primary),
              title: Text(reminderSummary(draft)),
              subtitle: a.reminderEnabled ? null : const Text('No notification will be shown.'),
            ),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: a.reminderEnabled
                ? 'Reminder: ${a.reminderOffset == ReminderOffset.custom ? 'custom' : a.reminderOffset!.label.toLowerCase()}'
                : 'Set reminder',
            icon: a.reminderEnabled ? Icons.alarm_on : Icons.alarm_add_outlined,
            onPressed: _deleting ? null : () => _edit(a, reminder: true),
          ),
          const SizedBox(height: 12),
          SecondaryButton(label: 'Edit', icon: Icons.edit_outlined, onPressed: _deleting ? null : () => _edit(a)),
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'Delete appointment',
            icon: Icons.delete_outline,
            onPressed: _deleting ? null : () => _delete(a),
          ),
        ],
      ),
    );
  }

  Widget _sourceCard(BuildContext context, Appointment a) {
    final theme = Theme.of(context);
    if (a.sourceDocumentId == null) {
      return Text(
        a.sourceDocumentDeleted ? 'Source document deleted' : 'Added by you (no source document)',
        style: theme.textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic, color: AppColors.textSecondary),
      );
    }
    return FutureBuilder<MedicalDocument?>(
      future: _sourceFor(a.sourceDocumentId),
      builder: (context, snap) {
        final doc = snap.data;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The document as it is now ("Prescription — date not
              // specified" until its date is known).
              Text('Source: ${doc != null ? sourceDocumentLabel(doc) : a.sourceDocumentLabel ?? ''}',
                  style: theme.textTheme.bodyLarge),
              if (doc != null)
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.description_outlined),
                      label: const Text('Open record'),
                      onPressed: () => Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => DocumentDetailsScreen(document: doc))),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('View original document'),
                      onPressed: () => Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => DocumentViewerScreen(document: doc))),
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
