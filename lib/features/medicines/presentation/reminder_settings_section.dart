import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../application/reminder_settings.dart';
import '../domain/notification_plan.dart';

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
            if (scheduler != null)
              ListTile(
                minTileHeight: 56,
                leading: const Icon(Icons.notifications_active_outlined),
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
