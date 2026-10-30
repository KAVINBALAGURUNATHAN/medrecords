import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/label_above.dart';
import '../../../core/widgets/option_chip.dart';
import '../../../l10n/l10n.dart';
import '../../people/domain/person.dart';
import '../../people/presentation/person_widgets.dart';
import '../../records/presentation/hospital_picker.dart';
import '../../records/presentation/record_labels.dart';
import '../domain/dose_time.dart';
import '../domain/medication_plan.dart';
import '../domain/reminder.dart';
import 'reminder_widgets.dart';

/// The icon of a reminder category.
IconData reminderKindIcon(ReminderKind kind) => switch (kind) {
      ReminderKind.followUp => AppIcons.eventAvailable,
      ReminderKind.repeatTest => AppIcons.science,
      ReminderKind.document => AppIcons.description,
      ReminderKind.custom => AppIcons.alarm,
    };

/// Add or edit a general reminder. Pops with what the user confirmed (a
/// [ReminderDraft]) or null when cancelled; nothing is saved here.
///
/// Date and time start empty for a new reminder: the user chooses them
/// (no time is made up). Without a time, the notification follows the
/// "Alert time for reminders without a time" setting; the form says so.
class ReminderFormScreen extends StatefulWidget {
  const ReminderFormScreen({super.key, this.existing, this.personId, this.clock = appNow});

  /// The reminder being edited; null for a new one.
  final Reminder? existing;

  /// Who a new reminder is for (null = Unassigned).
  final int? personId;
  final DateTime Function() clock;

  @override
  State<ReminderFormScreen> createState() => _ReminderFormScreenState();
}

class _ReminderFormScreenState extends State<ReminderFormScreen> {
  late final Reminder? _existing = widget.existing;
  late final _title = TextEditingController(text: _existing?.title ?? '');
  late final _description = TextEditingController(text: _existing?.description ?? '');
  late ReminderKind _kind = _existing?.kind ?? ReminderKind.custom;
  late DateTime? _date = _existing == null ? null : dateOnly(_existing.dueAt);
  late DoseTime? _time = _existing != null && _existing.hasTime ? DoseTime(_existing.dueAt.hour, _existing.dueAt.minute) : null;
  late int? _personId = _existing?.personId ?? widget.personId;
  late int? _hospitalId = _existing?.hospitalId;
  String? _hospitalName;
  late bool _notify = _existing?.notify ?? true;
  late bool _done = _existing?.done ?? false;
  ReminderFormErrors _errors = const ReminderFormErrors();
  bool _submitted = false;
  Stream<List<Person>>? _people;
  bool _hospitalLoaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = AppScope.of(context);
    _people ??= scope.people?.watchAll().asBroadcastStream();
    final id = _hospitalId;
    final repo = scope.hospitals;
    if (!_hospitalLoaded && id != null && repo != null) {
      _hospitalLoaded = true;
      unawaited(repo.findById(id).then((h) {
        if (mounted && h != null && _hospitalId == id) setState(() => _hospitalName = hospitalDisplayName(h));
      }).catchError((Object e) => AppLogger.error('reminder_hospital_load', e)));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  DateTime? get _dueAt {
    final d = _date;
    if (d == null) return null;
    final t = _time;
    return t == null ? d : DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  /// New reminders, and active ones whose due date/time changed, must not
  /// be in the past.
  bool get _checkPast {
    if (_done) return false;
    final e = _existing;
    if (e == null) return true;
    return e.dueAt != _dueAt || e.hasTime != (_time != null);
  }

  ReminderFormErrors _validate() => validateReminder(
        title: _title.text,
        description: _description.text,
        date: _date,
        time: _time,
        now: widget.clock(),
        checkPast: _checkPast,
        l: context.l10n,
      );

  void _revalidate() {
    if (_submitted) setState(() => _errors = _validate());
  }

  Future<void> _pickDate() async {
    final now = widget.clock();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: context.l10n.medDueDate,
    );
    if (picked == null || !mounted) return;
    setState(() => _date = dateOnly(picked));
    _revalidate();
  }

  Future<void> _pickTime() async {
    final current = _time ?? AppScope.of(context).reminderSettings?.untimedAlertTime;
    final now = widget.clock();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current?.hour ?? now.hour, minute: current?.minute ?? now.minute),
      helpText: context.l10n.medReminderTime,
    );
    if (picked == null || !mounted) return;
    setState(() => _time = DoseTime(picked.hour, picked.minute));
    _revalidate();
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

  Future<void> _chooseHospital() async {
    final h = await showHospitalPicker(context);
    if (h == null || !mounted) return;
    setState(() {
      _hospitalId = h.id;
      _hospitalName = hospitalDisplayName(h);
    });
  }

  void _save() {
    final errors = _validate();
    setState(() {
      _submitted = true;
      _errors = errors;
    });
    if (!errors.isEmpty) return;
    Navigator.pop(
      context,
      ReminderDraft(
        kind: _kind,
        title: _title.text.trim(),
        description: _description.text.trim().isEmpty ? null : _description.text.trim(),
        dueAt: _dueAt!,
        hasTime: _time != null,
        personId: _personId,
        documentId: _existing?.documentId,
        hospitalId: _hospitalId,
        notify: _notify,
        done: _done,
      ),
    );
  }

  Widget _error(String? text) {
    if (text == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.md, bottom: AppSpacing.sm),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final untimedAlert = AppScope.of(context).reminderSettings?.untimedAlertTime;
    return Scaffold(
      appBar: AppBar(title: Text(_existing == null ? l.medNewReminder : l.medEditReminder)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          LabelAbove(
            top: 0,
            label: l.medReminderTitleField,
            child: TextField(
              key: const ValueKey('reminderTitle'),
              controller: _title,
              maxLength: ReminderLimits.title,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => _revalidate(),
              decoration: InputDecoration(
                helperText: l.medReminderFieldHelp,
                helperMaxLines: 3,
                errorText: _errors.title,
                errorMaxLines: 3,
              ),
            ),
          ),
          LabelAbove(
            label: l.medReminderDescriptionField,
            child: TextField(
              key: const ValueKey('reminderDescription'),
              controller: _description,
              maxLength: ReminderLimits.description,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => _revalidate(),
              decoration: InputDecoration(
                errorText: _errors.description,
                errorMaxLines: 3,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Semantics(header: true, child: Text(l.medReminderCategory, style: theme.textTheme.titleSmall)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final k in ReminderKind.choices)
                OptionChip(
                  key: ValueKey('reminderKind-${k.dbValue}'),
                  label: k.labelIn(l),
                  selected: _kind == k,
                  onSelected: () => setState(() => _kind = k),
                ),
            ],
          ),
          const SizedBox(height: 12),
          DateRow(
            key: const ValueKey('reminderDate'),
            label: l.medDueDate,
            value: _date == null ? l.medChooseADate : formatLongDate(_date!, locale: l.localeName),
            onTap: _pickDate,
          ),
          _error(_errors.due),
          DateRow(
            key: const ValueKey('reminderTime'),
            label: l.medTimeOptional,
            icon: AppIcons.schedule,
            value: _time == null ? l.medNoTimeSet : formatDoseTime(context, _time!),
            onTap: _pickTime,
            onClear: _time == null
                ? null
                : () {
                    setState(() => _time = null);
                    _revalidate();
                  },
          ),
          if (_time == null && _notify)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SuggestionNote(
                key: const ValueKey('untimedHint'),
                text: untimedAlert == null
                    ? l.medUntimedNoAlertHint
                    : l.medUntimedAlertHint(formatDoseTime(context, untimedAlert)),
              ),
            ),
          if (_people != null)
            StreamBuilder<List<Person>>(
              stream: _people,
              builder: (context, snap) {
                final name = _personId == null
                    ? l.peopleUnassigned
                    : snap.data?.where((p) => p.id == _personId).firstOrNull?.displayName ?? '';
                return DateRow(
                  key: const ValueKey('reminderPerson'),
                  label: l.medReminderFor,
                  icon: AppIcons.person,
                  value: name,
                  onTap: _choosePerson,
                );
              },
            ),
          if (AppScope.of(context).hospitals != null)
            DateRow(
              key: const ValueKey('reminderHospital'),
              label: l.medReminderHospital,
              icon: AppIcons.hospitalBuilding,
              value: _hospitalId == null ? l.medNotChosen : (_hospitalName ?? ''),
              onTap: _chooseHospital,
              onClear: _hospitalId == null
                  ? null
                  : () => setState(() {
                        _hospitalId = null;
                        _hospitalName = null;
                      }),
            ),
          SwitchListTile(
            key: const ValueKey('reminderNotify'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.medPhoneNotification),
            subtitle: Text(_notify ? l.medPhoneNotificationOn : l.medPhoneNotificationOff),
            value: _notify,
            onChanged: (v) => setState(() => _notify = v),
          ),
          if (_existing != null)
            SwitchListTile(
              key: const ValueKey('reminderDone'),
              contentPadding: EdgeInsets.zero,
              title: Text(l.medReminderCompleted),
              value: _done,
              onChanged: (v) {
                setState(() => _done = v);
                _revalidate();
              },
            ),
          const SizedBox(height: 16),
          PrimaryButton(label: l.medSaveReminder, icon: AppIcons.check, onPressed: _save),
          const SizedBox(height: 8),
          SecondaryButton(label: l.cancel, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }
}
