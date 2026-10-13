import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../application/reminder_settings.dart';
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
