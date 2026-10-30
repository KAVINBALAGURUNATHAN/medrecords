import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/label_above.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/option_chip.dart';
import '../domain/dose_time.dart';
import '../domain/reminder.dart';
import 'reminder_widgets.dart';
import '../../../l10n/l10n.dart';

/// A one-tap date choice ("In 3 months").
class ReminderQuickPick {
  const ReminderQuickPick(this.label, this.dueAt);
  final String label;
  final DateTime dueAt;
}

/// Opens the one-off reminder sheet. Resolves to what the user confirmed,
/// or null when cancelled. Nothing is saved here.
Future<ReminderDraft?> showReminderSheet(
  BuildContext context, {
  required ReminderDraft initial,
  String? note,
  List<ReminderQuickPick> quickPicks = const [],
  DateTime Function() clock = appNow,
}) {
  return showModalBottomSheet<ReminderDraft>(sheetAnimationStyle: AppMotion.sheetStyle, 
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ReminderSheet(initial: initial, note: note, quickPicks: quickPicks, clock: clock),
  );
}

class ReminderSheet extends StatefulWidget {
  const ReminderSheet({
    super.key,
    required this.initial,
    this.note,
    this.quickPicks = const [],
    this.clock = appNow,
  });

  final ReminderDraft initial;
  final String? note;
  final List<ReminderQuickPick> quickPicks;
  final DateTime Function() clock;

  @override
  State<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<ReminderSheet> {
  late final _title = TextEditingController(text: widget.initial.title);
  late DateTime _dueAt = widget.initial.dueAt;
  late bool _notify = widget.initial.notify;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: context.l10n.medReminderDate,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueAt = DateTime(picked.year, picked.month, picked.day, _dueAt.hour, _dueAt.minute);
      _error = null;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _dueAt.hour, minute: _dueAt.minute),
      helpText: context.l10n.medReminderTime,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dueAt = DateTime(_dueAt.year, _dueAt.month, _dueAt.day, picked.hour, picked.minute);
      _error = null;
    });
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = context.l10n.medReminderTitleMissing);
      return;
    }
    if (!_dueAt.isAfter(widget.clock())) {
      setState(() => _error = context.l10n.medReminderPastError);
      return;
    }
    Navigator.pop(
      context,
      ReminderDraft(
        kind: widget.initial.kind,
        title: title,
        dueAt: _dueAt,
        notify: _notify,
        personId: widget.initial.personId,
        documentId: widget.initial.documentId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        // Clear of the phone's navigation bar, so Cancel is never hidden.
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Semantics(header: true, child: Text(l.medRemindMe, style: theme.textTheme.titleLarge)),
          const SizedBox(height: 8),
          if (widget.note case final note?) ...[
            SuggestionNote(text: note),
            const SizedBox(height: 12),
          ],
          LabelAbove(
            top: 0,
            label: l.medReminderField,
            child: TextField(
              controller: _title,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                helperText: l.medReminderFieldHelp,
              ),
            ),
          ),
          if (widget.quickPicks.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              children: [
                for (final p in widget.quickPicks)
                  OptionChip(
                    label: p.label,
                    selected: _dueAt == p.dueAt,
                    onSelected: () => setState(() {
                      _dueAt = p.dueAt;
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 4),
          ],
          DateRow(label: l.medDate, value: formatLongDate(_dueAt, locale: l.localeName), onTap: _pickDate),
          DateRow(
            label: l.medTime,
            icon: AppIcons.schedule,
            value: formatDoseTime(context, DoseTime(_dueAt.hour, _dueAt.minute)),
            onTap: _pickTime,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.medPhoneNotification),
            // Describes the current setting, not the opposite one.
            subtitle: Text(
              _notify
                  ? l.medPhoneNotificationOn
                  : l.medPhoneNotificationOff,
            ),
            value: _notify,
            onChanged: (v) => setState(() => _notify = v),
          ),
          if (_error case final e?)
            Semantics(
              liveRegion: true,
              child: Text(e, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong)),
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
