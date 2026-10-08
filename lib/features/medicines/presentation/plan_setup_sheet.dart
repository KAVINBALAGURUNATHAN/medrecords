import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../domain/dose_time.dart';
import '../domain/medication_plan.dart';
import 'reminder_widgets.dart';

/// What the setup sheet shows as suggested from the prescription.
class PlanSuggestionInfo {
  const PlanSuggestionInfo({this.writtenFrequency, this.writtenDuration, this.timesSuggested = false, this.endDateSuggested = false});

  /// As written on the prescription ("1-0-1", "x 5 days").
  final String? writtenFrequency;
  final String? writtenDuration;
  final bool timesSuggested;
  final bool endDateSuggested;
}

/// Opens the medicine reminder sheet. Resolves to what the user confirmed,
/// or null when cancelled. Nothing is saved here.
Future<MedicationPlanDraft?> showPlanSetupSheet(
  BuildContext context, {
  required MedicationPlanDraft initial,
  PlanSuggestionInfo? suggestion,
  bool editing = false,
}) {
  return showModalBottomSheet<MedicationPlanDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => PlanSetupSheet(initial: initial, suggestion: suggestion, editing: editing),
  );
}

class PlanSetupSheet extends StatefulWidget {
  const PlanSetupSheet({super.key, required this.initial, this.suggestion, this.editing = false});

  final MedicationPlanDraft initial;
  final PlanSuggestionInfo? suggestion;
  final bool editing;

  @override
  State<PlanSetupSheet> createState() => _PlanSetupSheetState();
}

class _PlanSetupSheetState extends State<PlanSetupSheet> {
  late final _name = TextEditingController(text: widget.initial.medicineName);
  late final _dosage = TextEditingController(text: widget.initial.dosage);
  late final _instructions = TextEditingController(text: widget.initial.instructions);
  late List<DoseTime> _times = DoseTime.normalize(widget.initial.times);
  late bool _asNeeded = widget.initial.asNeeded;
  late DateTime _start = dateOnly(widget.initial.startDate);
  late DateTime? _end = widget.initial.endDate == null ? null : dateOnly(widget.initial.endDate!);
  bool _nameError = false;

  @override
  void dispose() {
    _name.dispose();
    _dosage.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _editTime(int? index) async {
    final current = index == null ? const DoseTime(8, 0) : _times[index];
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: index == null ? 'Add reminder time' : 'Change reminder time',
    );
    if (picked == null || !mounted) return;
    setState(() {
      final list = [..._times];
      if (index != null) list.removeAt(index);
      list.add(DoseTime(picked.hour, picked.minute));
      _times = DoseTime.normalize(list);
    });
  }

  Future<void> _pickDate({required bool start}) async {
    final initial = start ? _start : (_end ?? _start);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: start ? 'Start date' : 'Last day of reminders',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _start = dateOnly(picked);
        if (_end != null && _end!.isBefore(_start)) _end = _start;
      } else {
        _end = picked.isBefore(_start) ? _start : dateOnly(picked);
      }
    });
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = true);
      return;
    }
    Navigator.pop(
      context,
      MedicationPlanDraft(
        personId: widget.initial.personId,
        documentId: widget.initial.documentId,
        medicineName: name,
        dosage: _dosage.text.trim().isEmpty ? null : _dosage.text.trim(),
        instructions: _instructions.text.trim().isEmpty ? null : _instructions.text.trim(),
        startDate: _start,
        endDate: _end,
        times: _asNeeded ? const [] : _times,
        asNeeded: _asNeeded,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.suggestion;
    final today = dateOnly(appNow());
    final endPassed = _end != null && _end!.isBefore(today);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Semantics(
            header: true,
            child: Text(widget.editing ? 'Edit reminders' : 'Set up reminders', style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: 8),
          if (s != null) ...[
            SuggestionNote(
              text: 'Suggested from the prescription — check with the prescription/doctor.'
                  '${_written(s)}',
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 200,
            decoration: InputDecoration(labelText: 'Medicine', errorText: _nameError ? 'Enter the medicine name' : null),
            onChanged: (_) {
              if (_nameError) setState(() => _nameError = false);
            },
          ),
          TextField(controller: _dosage, decoration: const InputDecoration(labelText: 'Dose (optional)', hintText: 'e.g. 1 tablet')),
          const SizedBox(height: 12),
          TextField(
            controller: _instructions,
            decoration: const InputDecoration(labelText: 'Instructions (optional)', hintText: 'e.g. after food'),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Only when needed (SOS)'),
            subtitle: const Text('No reminders; the medicine is listed as “as needed”.'),
            value: _asNeeded,
            onChanged: (v) => setState(() => _asNeeded = v),
          ),
          if (!_asNeeded) ...[
            const SizedBox(height: 4),
            Text(
              s != null && s.timesSuggested ? 'Reminder times (suggested)' : 'Reminder times',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            if (_times.isEmpty)
              Text(
                'No times yet. Add the times you take this medicine to get reminders.',
                style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
            Wrap(
              spacing: 8,
              children: [
                for (final (i, t) in _times.indexed)
                  InputChip(
                    label: Text(formatDoseTime(context, t)),
                    tooltip: 'Change ${formatDoseTime(context, t)}',
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onPressed: () => _editTime(i),
                    onDeleted: () => setState(() => _times = [..._times]..removeAt(i)),
                    deleteButtonTooltipMessage: 'Remove ${formatDoseTime(context, t)}',
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18, color: AppColors.primary),
                  label: const Text('Add time'),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onPressed: () => _editTime(null),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          DateRow(label: 'Start date', value: formatLongDate(_start), onTap: () => _pickDate(start: true)),
          DateRow(
            label: s != null && s.endDateSuggested ? 'Last day (suggested)' : 'Last day',
            value: _end == null ? 'No end date' : formatLongDate(_end!),
            onTap: () => _pickDate(start: false),
            onClear: _end == null ? null : () => setState(() => _end = null),
            clearLabel: 'Remove end date',
          ),
          if (endPassed)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'This last day has passed, so no reminders will be shown.',
                style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            'Reminders repeat what you enter here. They are not medical advice; '
            'follow your doctor’s instructions.',
            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          PrimaryButton(label: 'Save', icon: Icons.check, onPressed: _save),
          const SizedBox(height: 8),
          SecondaryButton(label: 'Cancel', onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }

  static String _written(PlanSuggestionInfo s) {
    final parts = [
      if (s.writtenFrequency case final f? when f.trim().isNotEmpty) f.trim(),
      if (s.writtenDuration case final d? when d.trim().isNotEmpty) d.trim(),
    ];
    return parts.isEmpty ? '' : ' Written: “${parts.join(' · ')}”.';
  }
}
