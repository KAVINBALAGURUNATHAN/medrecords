import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/label_above.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/option_chip.dart';
import '../../documents/domain/medicine_readable.dart';
import '../domain/dose_log.dart';
import '../domain/dose_time.dart';
import '../domain/medication_plan.dart';
import '../domain/schedule_suggestions.dart';
import 'reminder_widgets.dart';
import '../../../l10n/l10n.dart';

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
  bool timesChosen = false,
}) {
  return showModalBottomSheet<MedicationPlanDraft>(sheetAnimationStyle: AppMotion.sheetStyle,
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => PlanSetupSheet(initial: initial, suggestion: suggestion, editing: editing, timesChosen: timesChosen),
  );
}

/// The quick "1-0-1" style patterns and the parts of the day they set.
const dosePatterns = <String, Set<DayPart>>{
  '1-0-1': {DayPart.morning, DayPart.night},
  '1-0-0': {DayPart.morning},
  '0-0-1': {DayPart.night},
  '1-1-1': {DayPart.morning, DayPart.afternoon, DayPart.night},
  '1-1-1-1': {DayPart.morning, DayPart.afternoon, DayPart.evening, DayPart.night},
};

/// First and last minute of each part of the day (as in [DayPart.of]).
(DoseTime, DoseTime) dayPartWindow(DayPart part) => switch (part) {
  DayPart.morning => (const DoseTime(4, 0), const DoseTime(11, 59)),
  DayPart.afternoon => (const DoseTime(12, 0), const DoseTime(16, 59)),
  DayPart.evening => (const DoseTime(17, 0), const DoseTime(20, 59)),
  DayPart.night => (const DoseTime(21, 0), const DoseTime(3, 59)),
};

IconData dayPartIcon(DayPart part) => switch (part) {
  DayPart.morning => AppIcons.wbSunny,
  DayPart.afternoon => AppIcons.lightMode,
  DayPart.evening => AppIcons.wbTwilight,
  DayPart.night => AppIcons.bedtime,
};

/// "8:00 AM", "8:00 AM and 9:00 PM", "8:00 AM, 1:00 PM and 9:00 PM".
String joinWithAnd(List<String> items, AppLocalizations l) => switch (items.length) {
  0 => '',
  1 => items.single,
  _ => l.medListAnd(items.sublist(0, items.length - 1).join(', '), items.last),
};

/// Amounts offered as quick choices, stored in the dosage as written here.
const _amounts = ['½ tablet', '1 tablet', '2 tablets'];

class PlanSetupSheet extends StatefulWidget {
  const PlanSetupSheet({super.key, required this.initial, this.suggestion, this.editing = false, this.timesChosen = false, this.usualTimes});

  final MedicationPlanDraft initial;
  final PlanSuggestionInfo? suggestion;
  final bool editing;

  /// The initial times were already chosen by the user (e.g. a draft they
  /// confirmed before), so they are kept rather than asked for again.
  /// Always true when [editing].
  final bool timesChosen;

  /// The times a newly chosen part of the day starts with; from Settings
  /// when null.
  final UsualTimes? usualTimes;

  @override
  State<PlanSetupSheet> createState() => _PlanSetupSheetState();
}

class _PlanSetupSheetState extends State<PlanSetupSheet> {
  late final _name = TextEditingController(text: widget.initial.medicineName);
  late final _dosage = TextEditingController(text: widget.initial.dosage);
  late final _instructions = TextEditingController(text: widget.initial.instructions);
  final Map<DayPart, DoseTime> _slots = {};
  final List<DoseTime> _custom = [];

  /// Parts of the day a prescription asks for whose time the user has
  /// not chosen yet. Times are never assumed: each is picked by the user.
  final Set<DayPart> _pending = {};
  late bool _asNeeded = widget.initial.asNeeded;
  late DateTime _start = dateOnly(widget.initial.startDate);
  late DateTime? _end = widget.initial.endDate == null ? null : dateOnly(widget.initial.endDate!);
  bool _nameError = false;
  bool _foodNoMatter = false;
  UsualTimes _usual = UsualTimes.defaults;

  @override
  void initState() {
    super.initState();
    // Each time goes to its part of the day; a second time in the same
    // part is an "other time".
    for (final t in DoseTime.normalize(widget.initial.times)) {
      final part = DayPart.of(t.hour);
      // A new plan (e.g. from a prescription) only marks which parts of
      // the day are needed; the user picks each exact time.
      if (!widget.editing && !widget.timesChosen) {
        _pending.add(part);
        continue;
      }
      if (_slots.containsKey(part)) {
        _custom.add(t);
      } else {
        _slots[part] = t;
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _usual = widget.usualTimes ??
        context.getInheritedWidgetOfExactType<AppScope>()?.reminderSettings?.usualTimes ??
        UsualTimes.defaults;
  }

  @override
  void dispose() {
    _name.dispose();
    _dosage.dispose();
    _instructions.dispose();
    super.dispose();
  }

  List<DoseTime> get _times => DoseTime.normalize([..._slots.values, ..._custom]);

  bool get _canSave => _asNeeded || (_times.isNotEmpty && _pending.isEmpty);

  String? get _matchingPattern {
    final parts = _slots.keys.toSet();
    for (final MapEntry(:key, :value) in dosePatterns.entries) {
      if (value.length == parts.length && value.containsAll(parts)) return key;
    }
    return null;
  }

  Future<DoseTime?> _pickTime(DoseTime initial, String helpText) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
      helpText: helpText,
    );
    if (picked == null || !mounted) return null;
    return DoseTime(picked.hour, picked.minute);
  }

  /// Tapping a chosen tile removes it; tapping any other tile asks for
  /// the exact time. Nothing is selected until the user picks a time.
  Future<void> _toggleSlot(DayPart part) async {
    if (_slots.containsKey(part)) {
      setState(() => _slots.remove(part));
      return;
    }
    await _editSlot(part);
  }

  /// The user's chosen time goes to the part of the day it falls in.
  Future<void> _editSlot(DayPart part) async {
    final l = context.l10n;
    final picked = await _pickTime(_slots[part] ?? _usual.at(part.index), l.medChooseTimeFor(part.labelIn(l)));
    if (picked == null) return;
    setState(() {
      _slots.remove(part);
      _pending.remove(part);
      final actual = DayPart.of(picked.hour);
      _pending.remove(actual);
      if (_slots.containsKey(actual)) {
        if (!_custom.contains(picked) && _slots[actual] != picked) _custom.add(picked);
        _custom.sort();
      } else {
        _slots[actual] = picked;
        _custom.remove(picked);
      }
    });
  }

  /// "Other time…": an exact time outside the tiles. Starts at the next
  /// whole hour.
  Future<void> _editCustom(int? index) async {
    final l = context.l10n;
    final now = appNow();
    final initial = index == null ? DoseTime((now.hour + 1) % 24, 0) : _custom[index];
    final picked = await _pickTime(initial, index == null ? l.medAddReminderTime : l.medChangeReminderTime);
    if (picked == null) return;
    setState(() {
      if (index != null) _custom.removeAt(index);
      final part = DayPart.of(picked.hour);
      if (_pending.remove(part) && !_slots.containsKey(part)) {
        // A time for a part of the day still waiting for one fills it.
        _slots[part] = picked;
        _custom.remove(picked);
      } else if (!_slots.containsValue(picked) && !_custom.contains(picked)) {
        _custom.add(picked);
      }
      _custom.sort();
    });
  }

  void _setAmount(String amount) {
    final same = _dosage.text.trim() == amount;
    setState(() => _dosage.text = same ? '' : amount);
  }

  void _setFood(FoodTiming? timing, {bool noMatter = false}) {
    setState(() {
      _foodNoMatter = noMatter;
      _instructions.text = setFoodTiming(_instructions.text, timing);
    });
  }

  Future<void> _pickDate({required bool start}) async {
    final initial = start ? _start : (_end ?? _start);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: start ? context.l10n.medStartDate : context.l10n.medLastDayOfReminders,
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
    if (!_canSave) return;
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

  /// "Reminders at 8:00 AM and 9:00 PM (morning and night, 1-0-1)".
  String _summary(AppLocalizations l) {
    final times = joinWithAnd([for (final t in _times) formatDoseTime(context, t)], l);
    final parts = [
      for (final p in DayPart.values)
        if (_slots.containsKey(p)) p.labelIn(l).toLowerCase(),
    ];
    final pattern = _custom.isEmpty ? _matchingPattern : null;
    final details = [if (parts.isNotEmpty) joinWithAnd(parts, l), ?pattern];
    return details.isEmpty ? l.medTimesSummary(times) : l.medTimesSummaryDetails(times, details.join(', '));
  }

  Widget _tile(DayPart part, AppLocalizations l, ThemeData theme) {
    final selected = _slots.containsKey(part);
    final pending = _pending.contains(part);
    final timeText = selected ? formatDoseTime(context, _slots[part]!) : (pending ? l.medTimeNeeded : l.medTapToChooseTime);
    final timeStyle = theme.textTheme.titleLarge?.copyWith(
      color: selected ? AppColors.navy : AppColors.textSecondary,
      fontFeatures: appNumberFeatures,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.lightBlue : AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          side: BorderSide(
            color: selected ? AppColors.primary : (pending ? AppColors.amber : AppColors.border),
            width: selected || pending ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          checked: selected,
          explicitChildNodes: true,
          label: l.medSlotTileSemantics(part.labelIn(l), timeText),
          excludeSemantics: !selected,
          child: InkWell(
            onTap: () => _toggleSlot(part),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  children: [
                    Icon(dayPartIcon(part), color: AppColors.primary, fill: selected ? 1 : 0, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(child: Text(part.labelIn(l), style: theme.textTheme.titleMedium)),
                          if (selected)
                            Semantics(
                              container: true,
                              button: true,
                              label: l.medChangeSlotTime(part.labelIn(l), timeText),
                              excludeSemantics: true,
                              child: TextButton(
                                onPressed: () => _editSlot(part),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  alignment: Alignment.centerLeft,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(child: Text(timeText, style: timeStyle)),
                                    const SizedBox(width: 6),
                                    const Icon(AppIcons.edit, size: 20, color: AppColors.primary),
                                  ],
                                ),
                              ),
                            )
                          else
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: ExcludeSemantics(child: Text(timeText, style: timeStyle)),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      selected ? AppIcons.checkCircle : AppIcons.radioButtonUnchecked,
                      fill: selected ? 1 : 0,
                      color: selected ? AppColors.primary : AppColors.textSecondary,
                      size: 28,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _timesSection(AppLocalizations l, ThemeData theme) {
    return [
      const SizedBox(height: 8),
      Semantics(header: true, child: Text(l.medWhenTakeIt, style: theme.textTheme.titleMedium)),
      const SizedBox(height: 8),
      for (final part in DayPart.values) _tile(part, l, theme),
      if (_pending.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            l.medPendingTimesHint(joinWithAnd([
              for (final p in DayPart.values)
                if (_pending.contains(p)) p.labelIn(l).toLowerCase(),
            ], l)),
            style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.text),
          ),
        ),
      if (_custom.isNotEmpty)
        Text(l.medOtherTimesLabel, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
      Wrap(
        spacing: 8,
        children: [
          for (final (i, t) in _custom.indexed)
            InputChip(
              label: Text(formatDoseTime(context, t)),
              tooltip: l.medChangeTimeTooltip(formatDoseTime(context, t)),
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onPressed: () => _editCustom(i),
              onDeleted: () => setState(() => _custom.removeAt(i)),
              deleteButtonTooltipMessage: l.medRemoveTimeTooltip(formatDoseTime(context, t)),
            ),
          ActionChip(
            avatar: const Icon(AppIcons.schedule, size: 18, color: AppColors.primary),
            label: Text(l.medOtherTime),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            onPressed: () => _editCustom(null),
          ),
        ],
      ),
      if (_times.isNotEmpty) ...[
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            _summary(l),
            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, color: AppColors.navy),
          ),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.suggestion;
    final today = dateOnly(appNow());
    final endPassed = _end != null && _end!.isBefore(today);
    final l = context.l10n;
    final food = foodTimingIn(_instructions.text);
    final amount = _dosage.text.trim();
    final muted = theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          Semantics(
            header: true,
            child: Text(widget.editing ? l.medEditReminders : l.medSetUpReminders, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: 8),
          if (s != null) ...[
            SuggestionNote(
              text: l.medSuggestedFromPrescription + _written(s, l),
            ),
            const SizedBox(height: 12),
          ],
          LabelAbove(
            top: 0,
            label: l.medMedicineField,
            child: TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 200,
              decoration: InputDecoration(errorText: _nameError ? l.medMedicineNameMissing : null),
              onChanged: (_) {
                if (_nameError) setState(() => _nameError = false);
              },
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.medPlanOnlyWhenNeeded),
            subtitle: Text(l.medOnlyWhenNeededSubtitle),
            value: _asNeeded,
            onChanged: (v) => setState(() => _asNeeded = v),
          ),
          if (!_asNeeded) ...[
            if (s != null && s.timesSuggested) Text(l.medReminderTimesSuggested, style: muted),
            ..._timesSection(l, theme),
          ],
          const SizedBox(height: 16),
          Text(l.medAmountEachTime, style: theme.textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: [
              for (final (i, a) in _amounts.indexed)
                OptionChip(
                  label: i == 2 ? l.medUnitTablets('2') : l.medUnitTablet(i == 0 ? '½' : '1'),
                  selected: amount == a,
                  onSelected: () => _setAmount(a),
                ),
            ],
          ),
          LabelAbove(
            label: l.medDoseOptional,
            child: TextField(
              controller: _dosage,
              decoration: InputDecoration(hintText: l.medDoseHint),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 16),
          Text(l.medFoodQuestion, style: theme.textTheme.titleSmall),
          Wrap(
            spacing: 8,
            children: [
              OptionChip(label: l.medBeforeFood, selected: food == FoodTiming.before, onSelected: () => _setFood(FoodTiming.before)),
              OptionChip(label: l.medAfterFood, selected: food == FoodTiming.after, onSelected: () => _setFood(FoodTiming.after)),
              OptionChip(label: l.medWithFood, selected: food == FoodTiming.withFood, onSelected: () => _setFood(FoodTiming.withFood)),
              OptionChip(
                label: l.medFoodNoMatter,
                selected: food == null && _foodNoMatter,
                onSelected: () => _setFood(null, noMatter: true),
              ),
            ],
          ),
          LabelAbove(
            label: l.medInstructionsOptional,
            child: TextField(
              controller: _instructions,
              decoration: InputDecoration(hintText: l.medInstructionsHint),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 8),
          DateRow(label: l.medStartDate, value: formatLongDate(_start, locale: l.localeName), onTap: () => _pickDate(start: true)),
          DateRow(
            label: s != null && s.endDateSuggested ? l.medLastDaySuggested : l.medLastDay,
            value: _end == null ? l.medNoEndDate : formatLongDate(_end!, locale: l.localeName),
            onTap: () => _pickDate(start: false),
            onClear: _end == null ? null : () => setState(() => _end = null),
            clearLabel: l.medRemoveEndDate,
          ),
          if (endPassed)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l.medLastDayPassed,
                style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong),
              ),
            ),
          const SizedBox(height: 12),
          Text(l.medSetupDisclaimer, style: muted),
          const SizedBox(height: 16),
          if (!_canSave && _pending.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l.medNoTimesChosenHint,
                style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong),
              ),
            ),
          PrimaryButton(label: l.save, icon: AppIcons.check, onPressed: _canSave ? _save : null),
          const SizedBox(height: 8),
          SecondaryButton(label: l.cancel, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }

  static String _written(PlanSuggestionInfo s, AppLocalizations l) {
    final parts = [
      if (s.writtenFrequency case final f? when f.trim().isNotEmpty) f.trim(),
      if (s.writtenDuration case final d? when d.trim().isNotEmpty) d.trim(),
    ];
    return parts.isEmpty ? '' : l.medWrittenOnPrescription(parts.join(' · '));
  }
}
