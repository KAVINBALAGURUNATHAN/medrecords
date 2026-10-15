import 'appointment.dart';

/// How far back a missed appointment alert is still worth showing late.
const catchUpWindow = Duration(hours: 36);

/// An appointment alert that should have been shown but was not: the
/// phone was off (or restarting) when it was due, and Android drops
/// scheduled notifications whose time passed while it was off.
class MissedAppointmentAlert {
  const MissedAppointmentAlert({required this.appointment, required this.alertAt, required this.keys});

  final Appointment appointment;

  /// The latest missed alert of [appointment] (when both the main and the
  /// "on the day" alert were missed, one late notification covers both).
  final DateTime alertAt;

  /// [caughtUpKey]s of every missed alert it covers, to store once shown.
  final List<String> keys;
}

/// Identifies one alert of one appointment: "12@1791867600" (appointment id
/// and alert time in seconds). Changing the reminder makes a new key.
String caughtUpKey(int appointmentId, DateTime alertAt) => '$appointmentId@${alertAt.millisecondsSinceEpoch ~/ 1000}';

/// Appointment alerts to show now, late, because they were missed:
/// - the alert time has passed, within the last [catchUpWindow];
/// - the phone started after the alert time ([bootedAt]), so the scheduled
///   notification never fired (Android drops past ones on restart); when
///   the start time is unknown ([bootedAt] null) nothing is shown;
/// - the reminder was saved before its alert time (a reminder saved
///   already late is reported on the form instead);
/// - the appointment is still ahead: today (and, with a time, not yet
///   started) or a later day. Deleted appointments are simply not in
///   [appointments];
/// - not shown before ([delivered] holds [caughtUpKey]s).
List<MissedAppointmentAlert> missedAppointmentAlerts({
  required List<Appointment> appointments,
  required DateTime now,
  required DateTime? bootedAt,
  required Set<String> delivered,
}) {
  if (bootedAt == null) return const [];
  final out = <MissedAppointmentAlert>[];
  for (final a in appointments) {
    if (!a.isUpcoming(now)) continue;
    if (a.time != null && !a.startsAt.isAfter(now)) continue;
    final missed = [
      for (final at in a.alertTimes)
        if (!at.isAfter(now) &&
            now.difference(at) <= catchUpWindow &&
            bootedAt.isAfter(at) &&
            a.updatedAt.isBefore(at) &&
            !delivered.contains(caughtUpKey(a.id, at)))
          at,
    ];
    if (missed.isEmpty) continue;
    out.add(MissedAppointmentAlert(
      appointment: a,
      alertAt: missed.last,
      keys: [for (final at in missed) caughtUpKey(a.id, at)],
    ));
  }
  return out;
}
