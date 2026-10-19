import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../application/reminder_settings.dart';
import '../domain/dose_log.dart';
import '../domain/dose_time.dart';
import 'plan_setup_sheet.dart';
import 'reminder_widgets.dart';
import '../../../l10n/l10n.dart';
import '../../../core/widgets/motion.dart';

/// Explains alarm mode, asks for the permissions it needs (only now, not
/// at launch) and turns it on. Without a scheduler (tests, desktop) it is
/// only turned on.
Future<void> turnOnAlarmMode(BuildContext context, ReminderSettings settings) async {
  final scheduler = AppScope.of(context).reminderScheduler;
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l10n;
  final ok = await showAppDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.l10n.medAlarmDialogTitle),
      content: SingleChildScrollView(
        child: Text(context.l10n.medAlarmDialogBody),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l10n.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(context.l10n.medTurnOn)),
      ],
    ),
  );
  if (ok != true) return;
  await settings.setAlarmMode(true);
  if (scheduler == null) return;
  final allowed = await scheduler.requestAlarmPermission();
  if (!allowed) {
    messenger.showSnackBar(SnackBar(content: Text(l.medAlarmNotAllowed)));
  }
}

/// Settings → Reminders: whether notifications name the medicine.
class ReminderSettingsSection extends StatelessWidget {
  const ReminderSettingsSection({super.key, required this.settings});

  final ReminderSettings settings;

  @override
  Widget build(BuildContext context) {
    final scheduler = AppScope.of(context).reminderScheduler;
    final l = context.l10n;
    return Card(
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => Column(
          children: [
            SwitchListTile(
              secondary: const Icon(AppIcons.visibility, color: AppColors.primary),
              title: Text(l.medShowNamesTitle),
              subtitle: Text(
                settings.showNames
                    ? l.medShowNamesOn
                    : l.medShowNamesOff(l.medNotifHiddenMedicineBody),
              ),
              value: settings.showNames,
              onChanged: settings.setShowNames,
            ),
            SwitchListTile(
              secondary: const Icon(AppIcons.autoMode, color: AppColors.primary),
              title: Text(l.medAutoRemindersTitle),
              subtitle: Text(
                settings.autoFromDocuments
                    ? l.medAutoRemindersOn
                    : l.medAutoRemindersOff,
              ),
              value: settings.autoFromDocuments,
              onChanged: settings.setAutoFromDocuments,
            ),
            SwitchListTile(
              secondary: const Icon(AppIcons.alarmOn, color: AppColors.primary),
              title: Text(l.medAlarmModeTitle),
              subtitle: Text(
                settings.alarmMode
                    ? l.medAlarmModeOn
                    : l.medAlarmModeOff,
              ),
              value: settings.alarmMode,
              onChanged: (on) => on ? turnOnAlarmMode(context, settings) : settings.setAlarmMode(false),
            ),
            SwitchListTile(
              secondary: const Icon(AppIcons.eventBusy, color: AppColors.primary),
              title: Text(l.medMissedNudgeTitle),
              subtitle: Text(
                settings.missedNudge
                    ? (settings.showNames ? l.medMissedNudgeOnNames : l.medMissedNudgeOnHidden)
                    : l.medMissedNudgeOff,
              ),
              value: settings.missedNudge,
              onChanged: settings.setMissedNudge,
            ),
            _UsualTimesRows(settings: settings),
            _UntimedAlertRow(settings: settings),
            if (scheduler != null)
              ListTile(
                minTileHeight: 56,
                leading: const Icon(AppIcons.notificationsActive, color: AppColors.primary),
                trailing: const Icon(AppIcons.chevronRight, color: AppColors.primary),
                title: Text(l.medAllowNotifications),
                subtitle: Text(l.medAllowNotificationsSubtitle),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final ok = await scheduler.requestPermission();
                  messenger.showSnackBar(SnackBar(
                    content: Text(ok ? l.medNotificationsAllowed : l.medNotificationsOff),
                  ));
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Settings → Reminders → "Alert time for reminders without a time".
/// Empty by default (no notification for those reminders); the user picks
/// a time or clears it.
class _UntimedAlertRow extends StatelessWidget {
  const _UntimedAlertRow({required this.settings});

  final ReminderSettings settings;

  Future<void> _change(BuildContext context) async {
    final current = settings.untimedAlertTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: current == null ? TimeOfDay.fromDateTime(appNow()) : TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: context.l10n.medUntimedAlertTitle,
    );
    if (picked == null || !context.mounted) return;
    await settings.setUntimedAlertTime(DoseTime(picked.hour, picked.minute));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final time = settings.untimedAlertTime;
    return ListTile(
      key: const ValueKey('untimedAlertTime'),
      minTileHeight: 56,
      leading: const Icon(AppIcons.notificationsActive, color: AppColors.primary),
      title: Text(l.medUntimedAlertTitle),
      subtitle: Text(time == null ? l.medUntimedAlertNotSet : l.medUntimedAlertSetTo(formatDoseTime(context, time))),
      trailing: time == null
          ? const Icon(AppIcons.edit, size: 20, color: AppColors.primary)
          : IconButton(
              key: const ValueKey('clearUntimedAlertTime'),
              tooltip: l.medClear,
              icon: const Icon(AppIcons.close),
              onPressed: () => settings.setUntimedAlertTime(null),
            ),
      onTap: () => _change(context),
    );
  }
}

/// Settings → Reminders → Usual times: the clock time for morning,
/// afternoon, evening and night that new medicine plans start with.
class _UsualTimesRows extends StatelessWidget {
  const _UsualTimesRows({required this.settings});

  final ReminderSettings settings;

  Future<void> _change(BuildContext context, DayPart part) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final current = settings.usualTimes.at(part.index);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      helpText: part.labelIn(l),
    );
    if (picked == null || !context.mounted) return;
    final time = DoseTime(picked.hour, picked.minute);
    if (DayPart.of(time.hour) != part) {
      final (from, to) = dayPartWindow(part);
      messenger.showSnackBar(SnackBar(
        content: Text(l.medUsualTimeOutOfRange(part.labelIn(l), formatDoseTime(context, from), formatDoseTime(context, to))),
      ));
      return;
    }
    await settings.setUsualTimes(settings.usualTimes.withAt(part.index, time));
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(l.medUsualTimeSaved(part.labelIn(l), formatDoseTime(context, time)))));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          leading: const Icon(AppIcons.schedule, color: AppColors.primary),
          title: Semantics(header: true, child: Text(l.medUsualTimesTitle)),
          subtitle: Text(l.medUsualTimesSubtitle),
        ),
        for (final part in DayPart.values)
          ListTile(
            minTileHeight: 56,
            leading: Icon(dayPartIcon(part), color: AppColors.primary),
            title: Text(part.labelIn(l)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatDoseTime(context, settings.usualTimes.at(part.index)),
                  style: theme.textTheme.titleMedium?.copyWith(color: AppColors.navy, fontFeatures: appNumberFeatures),
                ),
                const SizedBox(width: 6),
                const Icon(AppIcons.edit, size: 20, color: AppColors.primary),
              ],
            ),
            onTap: () => _change(context, part),
          ),
      ],
    );
  }
}
