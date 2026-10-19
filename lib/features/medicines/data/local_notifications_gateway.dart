import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/security/app_logger.dart';
import '../../../core/security/secret_store.dart';
import '../../../core/utils/app_clock.dart';
import '../../../l10n/l10n.dart';
import '../application/dose_actions.dart';
import '../application/reminder_scheduler.dart';
import '../domain/notification_plan.dart';

/// [NotificationGateway] using flutter_local_notifications (Android, iOS).
///
/// - Inexact alarms (AndroidScheduleMode.inexactAllowWhileIdle): no exact
///   alarm permission is needed; a reminder may arrive a few minutes late.
/// - Rescheduled after a reboot by the plugin's boot receiver (manifest).
/// - Lock-screen visibility "private": the lock screen shows only that
///   there is a notification unless the phone is set to show all content.
/// - Tapping a notification opens the app (the app lock, if on, is shown
///   first) on the Today screen.
/// - Medicine doses have "Taken" and "Skip" buttons. They do not open the
///   app: the tap is handled by [onBackgroundNotificationResponse] in a
///   background isolate, which stores it ([PendingDoseActionStore]) and
///   removes the notification; a running app applies it at once, otherwise
///   when it next opens or comes to the foreground. The payload holds only
///   the plan id and the dose time, never names.
/// - One-off reminders have a "Snooze 1 hour" button, handled the same
///   way (stored, then applied by the app); the payload is only the
///   reminder id.
/// - Alarm mode (off by default): doses use a separate channel with the
///   alarm sound, maximum importance, a full-screen intent, category
///   "alarm" and the insistent flag, so the sound repeats until Taken /
///   Skip or the notification is dismissed. Still inexact timing (no exact
///   alarm permission), and the app's screen is not shown over the lock
///   screen (no showWhenLocked), so nothing medical appears before unlocking.
class LocalNotificationsGateway implements NotificationGateway {
  LocalNotificationsGateway({FlutterLocalNotificationsPlugin? plugin, this.onResponse})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  /// A notification (or a button that opens the app) was tapped while the
  /// app was running.
  final void Function(String? actionId, String? payload)? onResponse;

  static const _channelId = 'reminders';
  static const _alarmChannelId = 'dose_alarms';
  static const _doseCategory = 'dose';
  static const _reminderCategory = 'reminder';

  // Getters: channel names and button texts follow the app's language
  // (currentL10n) each time a notification is scheduled.
  static NotificationDetails get _details => NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      currentL10n.medNotifChannelReminders,
      channelDescription: currentL10n.medNotifChannelRemindersDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.private,
    ),
    iOS: const DarwinNotificationDetails(),
  );

  /// Taken / Skip: handled without opening the app
  /// ([onBackgroundNotificationResponse]) and the notification is removed.
  /// Needs the plugin's ActionBroadcastReceiver in AndroidManifest.xml;
  /// without it Android drops the button tap silently.
  @visibleForTesting
  static List<AndroidNotificationAction> get doseActions => [
    AndroidNotificationAction(
      DoseNotificationActions.taken,
      DoseNotificationActions.takenLabel,
      showsUserInterface: false,
      cancelNotification: true,
    ),
    AndroidNotificationAction(
      DoseNotificationActions.skip,
      DoseNotificationActions.skipLabel,
      showsUserInterface: false,
      cancelNotification: true,
    ),
  ];

  static NotificationDetails get _doseDetails => NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      currentL10n.medNotifChannelReminders,
      channelDescription: currentL10n.medNotifChannelRemindersDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.private,
      actions: doseActions,
    ),
    iOS: const DarwinNotificationDetails(categoryIdentifier: _doseCategory),
  );

  /// "Snooze 1 hour" on one-off reminders: handled like Taken / Skip,
  /// without opening the app, and the notification is removed.
  @visibleForTesting
  static List<AndroidNotificationAction> get reminderActions => [
    AndroidNotificationAction(
      ReminderNotificationActions.snooze,
      ReminderNotificationActions.snoozeLabel,
      showsUserInterface: false,
      cancelNotification: true,
    ),
  ];

  static NotificationDetails get _reminderDetails => NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      currentL10n.medNotifChannelReminders,
      channelDescription: currentL10n.medNotifChannelRemindersDescription,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.private,
      actions: reminderActions,
    ),
    iOS: const DarwinNotificationDetails(categoryIdentifier: _reminderCategory),
  );

  static NotificationDetails get _alarmDetails => NotificationDetails(
    android: AndroidNotificationDetails(
      _alarmChannelId,
      currentL10n.medNotifChannelAlarms,
      channelDescription: currentL10n.medNotifChannelAlarmsDescription,
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.private,
      fullScreenIntent: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      sound: const UriAndroidNotificationSound('content://settings/system/alarm_alert'),
      // FLAG_INSISTENT: the sound repeats until the notification is
      // answered or dismissed.
      additionalFlags: Int32List.fromList([4]),
      actions: doseActions,
    ),
    iOS: const DarwinNotificationDetails(categoryIdentifier: _doseCategory),
  );

  @override
  Future<void> initialize() async {
    tzdata.initializeTimeZones();
    await _setLocalTimeZone();
    await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked when the user sets up a reminder, not at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: [
            DarwinNotificationCategory(_doseCategory, actions: [
              DarwinNotificationAction.plain(DoseNotificationActions.taken, DoseNotificationActions.takenLabel),
              DarwinNotificationAction.plain(DoseNotificationActions.skip, DoseNotificationActions.skipLabel),
            ]),
            DarwinNotificationCategory(_reminderCategory, actions: [
              DarwinNotificationAction.plain(
                ReminderNotificationActions.snooze,
                ReminderNotificationActions.snoozeLabel,
              ),
            ]),
          ],
        ),
      ),
      onDidReceiveNotificationResponse: (r) => onResponse?.call(r.actionId, r.payload),
      onDidReceiveBackgroundNotificationResponse: onBackgroundNotificationResponse,
    );
  }

  /// The notification tap that started the app, if any.
  Future<({String? actionId, String? payload})?> launchResponse() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      final r = details?.notificationResponse;
      if (details == null || !details.didNotificationLaunchApp || r == null) return null;
      return (actionId: r.actionId, payload: r.payload);
    } catch (e) {
      AppLogger.error('notification_launch_details', e);
      return null;
    }
  }

  static Future<void> _setLocalTimeZone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      AppLogger.error('timezone_lookup', e);
      // Fall back to any zone with the phone's current UTC offset.
      final offset = appNow().timeZoneOffset;
      final match = tz.timeZoneDatabase.locations.values
          .where((l) => l.currentTimeZone.offset == offset)
          .firstOrNull;
      if (match != null) tz.setLocalLocation(match);
    }
  }

  @override
  Future<Set<int>> pendingIds() async => {for (final r in await _plugin.pendingNotificationRequests()) r.id};

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> schedule(PlannedNotification n, {bool alarm = false}) => _plugin.zonedSchedule(
        id: n.id,
        scheduledDate: tz.TZDateTime(tz.local, n.at.year, n.at.month, n.at.day, n.at.hour, n.at.minute),
        notificationDetails: alarm
            ? _alarmDetails
            : n.isDose
                ? _doseDetails
                : n.isReminder
                    ? _reminderDetails
                    : _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: n.title,
        body: n.body,
        payload: n.payload,
        matchDateTimeComponents: n.daily ? DateTimeComponents.time : null,
      );

  @override
  Future<void> show(PlannedNotification n) => _plugin.show(
        id: n.id,
        title: n.title,
        body: n.body,
        notificationDetails: _details,
        payload: n.payload,
      );

  @override
  Future<bool> requestPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(alert: true, sound: true) ?? false;
    }
    return false;
  }

  @override
  Future<bool> requestFullScreenPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestFullScreenIntentPermission() ?? false;
    }
    // iOS has no full-screen alerts; normal notifications are used there.
    return true;
  }
}

/// Taken / Skip tapped on a dose notification (runs in a background
/// isolate started by the plugin's ActionBroadcastReceiver, also while the
/// app is open; the app's UI is not opened). Stores the tap and wakes the
/// running app, if any; see [PendingDoseActionStore] for why the encrypted
/// database is not opened here.
@pragma('vm:entry-point')
Future<void> onBackgroundNotificationResponse(NotificationResponse response) async {
  if (DoseNotificationActions.statusFor(response.actionId) == null &&
      response.actionId != ReminderNotificationActions.snooze) {
    return;
  }
  try {
    // flutter_secure_storage in this isolate.
    DartPluginRegistrant.ensureInitialized();
    await storeBackgroundDoseAction(
      PendingDoseActionStore(OsSecretStore()),
      actionId: response.actionId,
      payload: response.payload,
      actedAt: appNow(),
    );
  } catch (e) {
    AppLogger.error('dose_action_background', e);
  }
}
