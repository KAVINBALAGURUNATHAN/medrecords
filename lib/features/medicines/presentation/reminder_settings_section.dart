import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../application/reminder_settings.dart';
import '../domain/notification_plan.dart';

/// Explains alarm mode, asks for the permissions it needs (only now, not
/// at launch) and turns it on. Without a scheduler (tests, desktop) it is
/// only turned on.
Future<void> turnOnAlarmMode(BuildContext context, ReminderSettings settings) async {
  final scheduler = AppScope.of(context).reminderScheduler;
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Turn on alarm mode?'),
      content: const SingleChildScrollView(
        child: Text(
          'Medicine reminders will ring with the alarm sound and show on the full screen, and keep ringing '
          'until you tap Taken or Skip.\n\n'
          'The phone may ask you to allow notifications and full-screen alerts for this app. '
          'Reminders can still arrive a few minutes late when the phone is saving battery.',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Turn on')),
      ],
    ),
  );
  if (ok != true) return;
  await settings.setAlarmMode(true);
  if (scheduler == null) return;
  final allowed = await scheduler.requestAlarmPermission();
  if (!allowed) {
    messenger.showSnackBar(const SnackBar(
      content: Text('Alarm mode is on, but the phone has not allowed full-screen alerts or notifications. '
          'You can allow them in the phone’s settings for this app.'),
    ));
  }
}

/// Settings → Reminders: whether notifications name the medicine.
class ReminderSettingsSection extends StatelessWidget {
  const ReminderSettingsSection({super.key, required this.settings});

  final ReminderSettings settings;

  @override
  Widget build(BuildContext context) {
    final scheduler = AppScope.of(context).reminderScheduler;
    return Card(
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => Column(
          children: [
            SwitchListTile(
              secondary: const Icon(Icons.visibility_outlined, color: AppColors.primary),
              title: const Text('Show medicine names in notifications'),
              subtitle: Text(
                settings.showNames
                    ? 'Notifications name the medicine or reminder. Anyone who can see your lock screen may read them.'
                    : 'Off: notifications only say “${NotificationText.hiddenMedicineBody}”',
              ),
              value: settings.showNames,
              onChanged: settings.setShowNames,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.auto_mode_outlined, color: AppColors.primary),
              title: const Text('Set reminders automatically from new documents'),
              subtitle: Text(
                settings.autoFromDocuments
                    ? 'On: after you save a record, its medicine times and visit reminders are turned on. '
                        'You can review or undo them right away. Suggested dates are never set automatically.'
                    : 'Off: after you save a record, you are asked which reminders to turn on.',
              ),
              value: settings.autoFromDocuments,
              onChanged: settings.setAutoFromDocuments,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.alarm_on_outlined, color: AppColors.primary),
              title: const Text('Alarm mode for medicines'),
              subtitle: Text(
                settings.alarmMode
                    ? 'On: medicine reminders ring like an alarm and keep ringing until you tap Taken or Skip.'
                    : 'Off: medicine reminders are normal notifications.',
              ),
              value: settings.alarmMode,
              onChanged: (on) => on ? turnOnAlarmMode(context, settings) : settings.setAlarmMode(false),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.event_busy_outlined, color: AppColors.primary),
              title: const Text('Missed doses today, at 9 PM'),
              subtitle: Text(
                settings.missedNudge
                    ? 'On: at 9 PM, if a dose of the day was not marked, a notification says how many. '
                        '${settings.showNames ? 'It names the medicines.' : 'It does not name the medicines.'}'
                    : 'Off: no end-of-day notification.',
              ),
              value: settings.missedNudge,
              onChanged: settings.setMissedNudge,
            ),
            if (scheduler != null)
              ListTile(
                minTileHeight: 56,
                leading: const Icon(Icons.notifications_active_outlined, color: AppColors.primary),
                trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
                title: const Text('Allow notifications'),
                subtitle: const Text('Needed for reminders to appear on this phone.'),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final ok = await scheduler.requestPermission();
                  messenger.showSnackBar(SnackBar(
                    content: Text(ok
                        ? 'Notifications are allowed.'
                        : 'Notifications are off. You can allow them in the phone’s settings for this app.'),
                  ));
                },
              ),
          ],
        ),
      ),
    );
  }
}
