import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/document_viewer_screen.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/person_widgets.dart';
import '../domain/appointment.dart';
import '../domain/appointment_prefill.dart';

/// Create or edit an appointment. Nothing about the source document is
/// changed. The reminder is off unless the user turns it on.
class AppointmentFormScreen extends StatefulWidget {
  /// A new appointment, optionally pre-filled from a document.
  const AppointmentFormScreen.create({super.key, this.prefill, this.sourceDocument, this.personId})
      : existing = null,
        startWithReminder = false;

  /// Edit [existing]. [startWithReminder] opens it with the reminder
  /// switched on ("Set reminder"); nothing is saved until Save.
  const AppointmentFormScreen.edit({super.key, required Appointment this.existing, this.startWithReminder = false})
      : prefill = null,
        sourceDocument = null,
        personId = null;

  final Appointment? existing;
  final AppointmentPrefill? prefill;

  /// The document [prefill] came from (for "View original document").
  final MedicalDocument? sourceDocument;

  /// Family member for a manual appointment (e.g. the selected filter).
  final int? personId;

  final bool startWithReminder;

  @override
  State<AppointmentFormScreen> createState() => _AppointmentFormScreenState();
}

String _hhmm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay? _timeOfDay(String? hhmm) {
  final t = parseClockTime(hhmm);
  return t == null ? null : TimeOfDay(hour: t.hour, minute: t.minute);
}

class _AppointmentFormScreenState extends State<AppointmentFormScreen> {
  late final Appointment? _existing = widget.existing;
  late final AppointmentPrefill? _prefill = widget.prefill;

  late DateTime? _date = _existing?.date ?? _prefill?.date;
  late bool _dateSuggested = _existing == null && (_prefill?.dateSuggested ?? false);
  late String? _time = _existing?.time ?? _prefill?.time;
  late final _doctor = TextEditingController(text: _existing?.doctor ?? _prefill?.doctor ?? '');
  late final _hospital = TextEditingController(text: _existing?.hospital ?? _prefill?.hospital ?? '');
  late final _notes = TextEditingController(text: _existing?.notes ?? _prefill?.notes ?? '');
  late int? _personId = _existing?.personId ?? _prefill?.personId ?? widget.personId;
  late final int? _sourceId = _existing?.sourceDocumentId ?? _prefill?.sourceDocumentId;
  late final String? _sourceLabel = _existing?.sourceDocumentLabel ?? _prefill?.sourceDocumentLabel;

  late bool _reminderOn = (_existing?.reminderEnabled ?? false) || widget.startWithReminder;
  late ReminderOffset _offset = _existing?.reminderOffset ?? ReminderOffset.dayBefore;
  late String? _reminderTime = _existing?.reminderTime;
  late DateTime? _reminderAt = _existing?.reminderAt;

  MedicalDocument? _source;
  Stream<List<Person>>? _people;
  bool _saving = false;
  bool _showDateError = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _people ??= scope.people?.watchAll().asBroadcastStream();
    if (_source == null && _sourceId != null) {
      _source = widget.sourceDocument;
      if (_source == null) _loadSource(scope);
    }
  }

  Future<void> _loadSource(AppScope scope) async {
    try {
      final doc = await scope.documents.findById(_sourceId!);
      if (doc != null && mounted) setState(() => _source = doc);
    } catch (e) {
      AppLogger.error('appointment_source_load', e);
    }
  }

  @override
  void dispose() {
    _doctor.dispose();
    _hospital.dispose();
    _notes.dispose();
    super.dispose();
  }

  AppointmentDraft? get _draft {
    final date = _date;
    if (date == null) return null;
    return AppointmentDraft(
      date: date,
      time: _time,
      doctor: _doctor.text,
      hospital: _hospital.text,
      notes: _notes.text,
      personId: _personId,
      sourceDocumentId: _sourceId,
      sourceDocumentLabel: _sourceLabel,
      reminderEnabled: _reminderOn,
      reminderOffset: _reminderOn ? _offset : null,
      reminderTime: _reminderOn && _offset != ReminderOffset.custom ? _reminderTime : null,
      reminderAt: _reminderOn && _offset == ReminderOffset.custom ? _reminderAt : null,
    );
  }

  Future<void> _pickDate() async {
    final now = appNow();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Appointment date',
    );
    if (picked != null && mounted) {
      setState(() {
        _date = picked;
        _dateSuggested = false;
        _showDateError = false;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _timeOfDay(_time) ?? const TimeOfDay(hour: 10, minute: 0),
      helpText: 'Appointment time',
    );
    if (picked != null && mounted) setState(() => _time = _hhmm(picked));
  }

  Future<void> _pickReminderTime() async {
    final current = _reminderTime ?? defaultReminderTime(_offset, _time);
    final picked = await showTimePicker(
      context: context,
      initialTime: _timeOfDay(current) ?? const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Reminder time',
    );
    if (picked != null && mounted) setState(() => _reminderTime = _hhmm(picked));
  }

  Future<void> _pickCustomReminder() async {
    final base = _reminderAt ?? _draftAlertDefault();
    final day = await showDatePicker(
      context: context,
      initialDate: DateTime(base.year, base.month, base.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Reminder date',
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: base.hour, minute: base.minute),
      helpText: 'Reminder time',
    );
    if (time == null || !mounted) return;
    setState(() => _reminderAt = DateTime(day.year, day.month, day.day, time.hour, time.minute));
  }

  /// The day before at 9:00 (or tomorrow at 9:00 without a date).
  DateTime _draftAlertDefault() {
    final d = _date ?? appNow();
    return DateTime(d.year, d.month, d.day - 1, 9);
  }

  void _setOffset(ReminderOffset o) {
    setState(() {
      _offset = o;
      _reminderTime = null;
      if (o == ReminderOffset.custom) _reminderAt ??= _draftAlertDefault();
    });
  }

  Future<void> _choosePerson() async {
    final repo = AppScope.of(context).people;
    if (repo == null) return;
    final choice = await showPersonPicker(
      context,
      repository: repo,
      current: _personId == null ? PersonFilter.unassigned : PersonFilter.person(_personId!),
    );
    if (choice != null && mounted) setState(() => _personId = choice.personId);
  }

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null) {
      setState(() => _showDateError = true);
      return;
    }
    // Date checks: ask, never change the date.
    final warnings = appointmentDateWarnings(
      draft,
      sourceDocumentDate: _source?.documentDate,
      previousDate: _existing?.date,
    );
    for (final w in warnings) {
      final ok = await showConfirmationDialog(context, title: w.title, message: w.message, confirmLabel: w.confirmLabel);
      if (!ok || !mounted) return;
    }
    final reminderPassed = reminderAlreadyPassed(draft);
    final scope = AppScope.of(context);
    final repo = scope.appointments;
    if (repo == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    try {
      final saved = _existing == null ? await repo.add(draft) : await repo.update(_existing.id, draft);
      var message = _existing == null ? 'Appointment saved.' : 'Changes saved.';
      if (reminderPassed) {
        message = '$message $reminderPassedMessage';
      } else if (saved.reminderEnabled && scope.reminderScheduler != null) {
        final allowed = await scope.reminderScheduler!.requestPermission();
        if (!allowed) {
          message = '$message Notifications are off for this app, so the reminder is only listed here.';
        }
      }
      messenger.showSnackBar(SnackBar(content: Text(message)));
      navigator.pop(saved);
    } catch (e) {
      AppLogger.error('appointment_save', e);
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(const SnackBar(content: Text('Unable to save. Please try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = _date;
    final draft = _draft;
    final alertAt = draft?.reminderAlertAt;
    final passed = draft != null && reminderAlreadyPassed(draft);
    return Scaffold(
      appBar: AppBar(title: Text(_existing == null ? 'New appointment' : 'Edit appointment')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _FieldTile(
            icon: Icons.event_outlined,
            label: 'Date',
            value: date == null ? 'Choose a date' : formatLongDate(date),
            missing: date == null,
            actionLabel: date == null ? 'Choose date' : 'Change date',
            onTap: _pickDate,
          ),
          if (_showDateError)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8),
              child: Text('Choose the appointment date.', style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong)),
            ),
          if (_dateSuggested && _prefill?.suggestionNote != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(12)),
                child: Text(_prefill!.suggestionNote!, style: theme.textTheme.bodyMedium),
              ),
            ),
          _FieldTile(
            icon: Icons.schedule_outlined,
            label: 'Time',
            value: _time == null ? 'Not set' : formatClockTime12(_time!),
            missing: _time == null,
            actionLabel: _time == null ? 'Set time' : 'Change time',
            onTap: _pickTime,
            trailing: _time == null
                ? null
                : TextButton(onPressed: () => setState(() => _time = null), child: const Text('Clear')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _doctor,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Doctor', hintText: 'Not specified'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _hospital,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Hospital / clinic', hintText: 'Not specified'),
          ),
          if (_people != null) ...[
            const SizedBox(height: 12),
            StreamBuilder<List<Person>>(
              stream: _people,
              builder: (context, snap) {
                final name = _personId == null
                    ? 'Unassigned'
                    : snap.data?.where((p) => p.id == _personId).firstOrNull?.displayName ?? '';
                return _FieldTile(
                  icon: Icons.person_outline,
                  label: 'Family member',
                  value: name,
                  missing: _personId == null,
                  actionLabel: 'Change family member',
                  onTap: _choosePerson,
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            minLines: 2,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Notes', hintText: 'Not specified'),
          ),
          if (_sourceLabel != null || _sourceId != null) ...[
            const SizedBox(height: 16),
            _SourceLine(
              label: _source != null ? sourceDocumentLabel(_source!) : _sourceLabel,
              document: _source,
              deleted: _sourceId == null,
            ),
          ],
          const SizedBox(height: 16),
          _reminderSection(theme, alertAt, passed),
        ],
      ),
      // Pinned like the record screen's bar, so Save stays visible however
      // long the form gets (reminder on, large text).
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: PrimaryButton(
              label: 'Save appointment',
              icon: Icons.check,
              loading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ),
        ),
      ),
    );
  }

  Widget _reminderSection(ThemeData theme, DateTime? alertAt, bool passed) {
    final timeText = formatClockTime12(_reminderTime ?? defaultReminderTime(_offset, _time));
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              secondary: Icon(_reminderOn ? Icons.alarm_on : Icons.alarm_off, color: AppColors.primary),
              title: const Text('Reminder'),
              subtitle: Text(_reminderOn ? 'A notification before the appointment' : 'Off'),
              value: _reminderOn,
              onChanged: (v) => setState(() => _reminderOn = v),
            ),
            if (_reminderOn) ...[
              RadioGroup<ReminderOffset>(
                groupValue: _offset,
                onChanged: (o) {
                  if (o != null) _setOffset(o);
                },
                child: Column(
                  children: [
                    for (final o in ReminderOffset.values)
                      RadioListTile<ReminderOffset>(value: o, title: Text(o.label)),
                  ],
                ),
              ),
              if (_offset == ReminderOffset.custom)
                ListTile(
                  minTileHeight: 56,
                  title: Text(_reminderAt == null
                      ? 'Choose date and time'
                      : '${formatLongDate(_reminderAt!)}, ${formatClockTime12(_hhmm(TimeOfDay.fromDateTime(_reminderAt!)))}'),
                  trailing: TextButton(onPressed: _pickCustomReminder, child: const Text('Change')),
                  onTap: _pickCustomReminder,
                )
              else
                ListTile(
                  minTileHeight: 56,
                  title: Text('Reminder time: $timeText'),
                  subtitle: Text(_offset == ReminderOffset.sameDay ? 'On the day of the appointment' : 'The day before'),
                  trailing: TextButton(onPressed: _pickReminderTime, child: const Text('Change')),
                  onTap: _pickReminderTime,
                ),
              if (passed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    reminderPassedMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A labelled value that opens a picker.
class _FieldTile extends StatelessWidget {
  const _FieldTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.actionLabel,
    required this.onTap,
    this.missing = false,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final String actionLabel;
  final VoidCallback onTap;
  final bool missing;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      minTileHeight: 64,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label, style: theme.textTheme.labelLarge?.copyWith(color: AppColors.textSecondary)),
      subtitle: Text(
        value,
        style: theme.textTheme.titleMedium?.copyWith(
          fontStyle: missing ? FontStyle.italic : null,
          color: missing ? AppColors.textSecondary : AppColors.text,
        ),
      ),
      trailing: trailing ?? Icon(Icons.edit_outlined, color: AppColors.primary, semanticLabel: actionLabel),
      onTap: onTap,
    );
  }
}

/// "Source: Prescription — 15 Sep 2026" with [View original document], or
/// "Source document deleted".
class _SourceLine extends StatelessWidget {
  const _SourceLine({required this.label, required this.document, required this.deleted});

  final String? label;
  final MedicalDocument? document;
  final bool deleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final doc = document;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            deleted ? 'Source document deleted' : 'Source: ${label ?? ''}',
            style: theme.textTheme.bodyLarge?.copyWith(fontStyle: deleted ? FontStyle.italic : null),
          ),
          if (doc != null && !deleted)
            TextButton.icon(
              icon: const Icon(Icons.open_in_new),
              label: const Text('View original document'),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DocumentViewerScreen(document: doc))),
            ),
        ],
      ),
    );
  }
}
