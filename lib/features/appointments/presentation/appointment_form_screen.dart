import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/clock_time.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/label_above.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/document_viewer_screen.dart';
import '../../people/domain/person.dart';
import '../../../l10n/l10n.dart';
import '../../records/presentation/hospital_picker.dart';
import '../../people/presentation/person_widgets.dart';
import '../domain/appointment.dart';
import '../domain/appointment_date_origin.dart';
import '../domain/appointment_prefill.dart';
import '../domain/visit_duplicates.dart';
import 'appointment_details_screen.dart';
import 'appointment_flows.dart' show showDuplicateVisitsDialog;

/// Create or edit an appointment. Nothing about the source document is
/// changed. The reminder is off unless the user turns it on.
class AppointmentFormScreen extends StatefulWidget {
  /// A new appointment, optionally pre-filled from a document.
  const AppointmentFormScreen.create({
    super.key,
    this.prefill,
    this.sourceDocument,
    this.personId,
    this.acknowledgedDuplicates = const {},
  })
      : existing = null,
        startWithReminder = false;

  /// Edit [existing]. [startWithReminder] opens it with the reminder
  /// switched on ("Set reminder"); nothing is saved until Save.
  const AppointmentFormScreen.edit({super.key, required Appointment this.existing, this.startWithReminder = false})
      : prefill = null,
        sourceDocument = null,
        personId = null,
        acknowledgedDuplicates = const {};

  final Appointment? existing;
  final AppointmentPrefill? prefill;

  /// The document [prefill] came from (for "View original document").
  final MedicalDocument? sourceDocument;

  /// Family member for a manual appointment (e.g. the selected filter).
  final int? personId;

  /// Visits the user already chose to "Schedule anyway" next to (asked
  /// before the form opened); not warned about again on Save.
  final Set<int> acknowledgedDuplicates;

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

  /// Chosen in the hospital picker; null = filed by the typed name.
  int? _hospitalId;

  /// Where the date came from; it becomes "chosen by you" as soon as the
  /// user picks another day than the one the form started with.
  late final DateTime? _initialDate = _existing?.date ?? _prefill?.date;
  late final AppointmentDateOrigin? _initialOrigin = _existing != null ? _existing.dateOrigin : _prefill?.dateOrigin;
  late AppointmentDateOrigin? _dateOrigin = _initialOrigin;
  late bool _morningOf = _existing?.reminderMorningOf ?? false;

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
      dateOrigin: _dateOrigin,
      reminderMorningOf: _reminderOn && _offset != ReminderOffset.sameDay && _morningOf,
      hospitalId: _hospitalId,
      sourceFindingId: _prefill?.sourceFindingId,
      sourcePage: _prefill?.sourcePage,
    );
  }

  Future<void> _pickDate() async {
    final now = appNow();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: context.l10n.apptDateHelp,
    );
    if (picked != null && mounted) {
      setState(() {
        _date = picked;
        _dateSuggested = false;
        final initial = _initialDate;
        _dateOrigin = initial != null && dateOnly(initial) == dateOnly(picked) ? _initialOrigin : AppointmentDateOrigin.user;
        if (_dateOrigin == AppointmentDateOrigin.documentSuggested) _dateSuggested = true;
        _showDateError = false;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _timeOfDay(_time) ?? const TimeOfDay(hour: 10, minute: 0),
      helpText: context.l10n.apptTimeHelp,
    );
    if (picked != null && mounted) setState(() => _time = _hhmm(picked));
  }

  Future<void> _pickReminderTime() async {
    final current = _reminderTime ?? defaultReminderTime(_offset, _time);
    final picked = await showTimePicker(
      context: context,
      initialTime: _timeOfDay(current) ?? const TimeOfDay(hour: 9, minute: 0),
      helpText: context.l10n.apptReminderTimeHelp,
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
      helpText: context.l10n.apptReminderDateHelp,
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: base.hour, minute: base.minute),
      helpText: context.l10n.apptReminderTimeHelp,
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
    final l = context.l10n;
    final warnings = appointmentDateWarnings(
      draft,
      sourceDocumentDate: _source?.documentDate,
      previousDate: _existing?.date,
      l10n: l,
    );
    for (final w in warnings) {
      final ok = await showConfirmationDialog(context, title: w.title, message: w.message, confirmLabel: w.confirmLabel);
      if (!ok || !mounted) return;
    }
    // Only alerts still to come are scheduled; say exactly that.
    final reminderNote = reminderSaveNote(draft, l10n: l);
    final willNotify = reminderWillNotify(draft);
    final scope = AppScope.of(context);
    final repo = scope.appointments;
    if (repo == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    // A new visit that looks like one already scheduled: warn, never merge.
    if (_existing == null) {
      List<Appointment> matches;
      try {
        matches = likelyDuplicateVisits(draft, await repo.watchAll().first)
            .where((a) => !widget.acknowledgedDuplicates.contains(a.id))
            .toList();
      } catch (e) {
        AppLogger.error('appointment_duplicate_check', e);
        matches = const [];
      }
      if (matches.isNotEmpty) {
        if (!mounted) return;
        final choice = await showDuplicateVisitsDialog(
          context,
          title: l.apptDupTitle,
          message: l.apptDupMessage,
          matches: matches,
        );
        if (choice == null || !mounted) return;
        if (choice.open case final open?) {
          // Leave this form unsaved and show the visit already scheduled.
          navigator.pop();
          navigator.push<void>(MaterialPageRoute(builder: (_) => AppointmentDetailsScreen(appointmentId: open.id)));
          return;
        }
      }
    }
    setState(() => _saving = true);
    try {
      final saved = _existing == null ? await repo.add(draft) : await repo.update(_existing.id, draft);
      var message = _existing == null ? l.apptSaved : l.apptChangesSaved;
      if (reminderNote != null) message = '$message $reminderNote';
      if (willNotify && saved.reminderEnabled && scope.reminderScheduler != null) {
        final allowed = await scope.reminderScheduler!.requestPermission();
        if (!allowed) {
          message = '$message ${l.apptNotificationsOff}';
        }
      }
      messenger.showSnackBar(SnackBar(content: Text(message)));
      navigator.pop(saved);
    } catch (e) {
      AppLogger.error('appointment_save', e);
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(l.apptSaveFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = _date;
    final draft = _draft;
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(_existing == null ? l.apptNew : l.apptEdit)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _FieldTile(
            icon: AppIcons.event,
            label: l.apptDate,
            value: date == null ? l.apptChooseADate : formatLongDate(date),
            missing: date == null,
            actionLabel: date == null ? l.apptChooseDate : l.apptChangeDate,
            onTap: _pickDate,
          ),
          if (_showDateError)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8),
              child: Text(l.apptDateError, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong)),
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
            icon: AppIcons.schedule,
            label: l.apptTime,
            value: _time == null ? l.apptNotSet : formatClockTime12(_time!),
            missing: _time == null,
            actionLabel: _time == null ? l.apptSetTime : l.apptChangeTime,
            onTap: _pickTime,
            trailing: _time == null
                ? null
                : TextButton(onPressed: () => setState(() => _time = null), child: Text(l.apptClear)),
          ),
          const SizedBox(height: 12),
          LabelAbove(
            top: 0,
            label: l.apptDoctor,
            child: TextField(
              controller: _doctor,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(hintText: l.notSpecified),
            ),
          ),
          const SizedBox(height: 12),
          LabelAbove(
            top: 0,
            label: l.apptHospital,
            child: TextField(
              controller: _hospital,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(hintText: l.notSpecified),
            ),
          ),
          if (AppScope.of(context).hospitals != null)
            HospitalPickerField(
              textController: _hospital,
              initialHospitalId: _existing?.hospitalId,
              onChosen: (id) => setState(() => _hospitalId = id),
            ),
          if (_people != null) ...[
            const SizedBox(height: 12),
            StreamBuilder<List<Person>>(
              stream: _people,
              builder: (context, snap) {
                final name = _personId == null
                    ? l.peopleUnassigned
                    : snap.data?.where((p) => p.id == _personId).firstOrNull?.displayName ?? '';
                return _FieldTile(
                  icon: AppIcons.person,
                  label: l.peopleFamilyMember,
                  value: name,
                  missing: _personId == null,
                  actionLabel: l.apptChangePerson,
                  onTap: _choosePerson,
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          LabelAbove(
            top: 0,
            label: l.apptNotes,
            child: TextField(
              controller: _notes,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: l.notSpecified),
            ),
          ),
          if (_sourceLabel != null || _sourceId != null) ...[
            const SizedBox(height: 16),
            _SourceLine(
              label: _source != null ? sourceDocumentLabel(_source!) : _sourceLabel,
              document: _source,
              deleted: _sourceId == null,
              // Only once a date is set: before that nothing came from anywhere.
              origin: date == null ? null : _dateOrigin,
            ),
          ],
          const SizedBox(height: 16),
          _reminderSection(theme, draft),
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
              label: l.apptSave,
              icon: AppIcons.check,
              loading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ),
        ),
      ),
    );
  }

  Widget _reminderSection(ThemeData theme, AppointmentDraft? draft) {
    final l = context.l10n;
    final timeText = formatClockTime12(_reminderTime ?? defaultReminderTime(_offset, _time));
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              secondary: Icon(_reminderOn ? AppIcons.alarmOn : AppIcons.alarmOff, color: AppColors.primary),
              title: Text(l.apptReminder),
              subtitle: Text(_reminderOn ? l.apptReminderOnSubtitle : l.apptOff),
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
                      RadioListTile<ReminderOffset>(value: o, title: Text(o.labelIn(l))),
                  ],
                ),
              ),
              if (_offset == ReminderOffset.custom)
                ListTile(
                  minTileHeight: 56,
                  title: Text(_reminderAt == null
                      ? l.apptChooseDateTime
                      : '${formatLongDate(_reminderAt!)}, ${formatClockTime12(_hhmm(TimeOfDay.fromDateTime(_reminderAt!)))}'),
                  trailing: TextButton(onPressed: _pickCustomReminder, child: Text(l.change)),
                  onTap: _pickCustomReminder,
                )
              else
                ListTile(
                  minTileHeight: 56,
                  title: Text(l.apptReminderTimeIs(timeText)),
                  subtitle: Text(_offset == ReminderOffset.sameDay ? l.apptOnTheDay : l.apptTheDayBefore),
                  trailing: TextButton(onPressed: _pickReminderTime, child: Text(l.change)),
                  onTap: _pickReminderTime,
                ),
              if (_offset != ReminderOffset.sameDay)
                CheckboxListTile(
                  value: _morningOf,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l.apptMorningAlertOption(formatClockTime12(morningAlertTime))),
                  onChanged: (v) => setState(() => _morningOf = v ?? false),
                ),
              if (draft != null) _reminderStatus(theme, draft),
            ],
          ],
        ),
      ),
    );
  }

  /// When each alert fires, or that its time has passed (then nothing is
  /// sent for it), with "Change reminder time" and, for a passed "1 day
  /// before" reminder, a one-tap "Remind on (visit day) at (time) instead".
  Widget _reminderStatus(ThemeData theme, AppointmentDraft draft) {
    final l = context.l10n;
    final statuses = reminderAlertStatuses(draft);
    if (statuses.isEmpty) return const SizedBox.shrink();
    final lines = reminderStatusLines(draft, l10n: l);
    final mainPassed = statuses.any((s) => !s.dayOf && s.passed);
    final suggestion = sameDayReminderSuggestion(draft);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, s) in statuses.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                lines[i],
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: s.passed ? AppColors.errorStrong : AppColors.textSecondary),
              ),
            ),
          if (mainPassed) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(AppIcons.schedule),
                label: Text(l.medChangeReminderTime),
                onPressed: _offset == ReminderOffset.custom ? _pickCustomReminder : _pickReminderTime,
              ),
            ),
            if (suggestion != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => setState(() {
                    _offset = ReminderOffset.sameDay;
                    _reminderTime = _hhmm(TimeOfDay.fromDateTime(suggestion));
                  }),
                  child: Text(l.apptReminderSuggestOnDay(
                    formatLongDate(suggestion, locale: l.localeName),
                    formatClockTime12(_hhmm(TimeOfDay.fromDateTime(suggestion)), l10n: l),
                  )),
                ),
              ),
          ],
        ],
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
          color: missing ? AppColors.textSecondary : AppColors.text,
        ),
      ),
      trailing: trailing ?? Icon(AppIcons.edit, color: AppColors.primary, semanticLabel: actionLabel),
      onTap: onTap,
    );
  }
}

/// "Linked record: Prescription — 15 Sep 2026" with [View original
/// document], or "Source document deleted", then where the date came from
/// ("Date chosen by you"). Never "From: Prescription" alone: the record
/// being linked does not mean the date came from it.
class _SourceLine extends StatelessWidget {
  const _SourceLine({required this.label, required this.document, required this.deleted, this.origin});

  final String? label;
  final MedicalDocument? document;
  final bool deleted;
  final AppointmentDateOrigin? origin;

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
            deleted ? context.l10n.apptSourceDeleted : linkedRecordLine(label ?? '', l10n: context.l10n),
            style: theme.textTheme.bodyLarge?.copyWith(color: deleted ? AppColors.textSecondary : null),
          ),
          if (dateOriginLine(origin, basis: suggestionBasisOf(doc), l10n: context.l10n) case final line?)
            Text(line, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          if (doc != null && !deleted)
            TextButton.icon(
              icon: const Icon(AppIcons.openInNew),
              label: Text(context.l10n.apptViewOriginal),
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DocumentViewerScreen(document: doc))),
            ),
        ],
      ),
    );
  }
}
