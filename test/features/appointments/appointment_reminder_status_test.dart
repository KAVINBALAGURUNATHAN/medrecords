import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:medrecords/core/utils/date_format.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/medicines/application/reminder_scheduler.dart';
import 'package:medrecords/features/medicines/domain/notification_plan.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../medicines/reminder_scheduler_test.dart' show FakeGateway;

// Synthetic data only. The reported case: a visit on 21 Oct 2026, reminder
// "1 day before" at 9:00 AM, looked at on 20 Oct 2026 at 11:56 (local).
final _now = DateTime(2026, 10, 20, 11, 56);
final _en = lookupAppLocalizations(AppLanguages.english);
final _ta = lookupAppLocalizations(AppLanguages.tamil);

AppointmentDraft _draft({
  DateTime? date,
  String? time = '10:00',
  ReminderOffset offset = ReminderOffset.dayBefore,
  String? reminderTime,
  DateTime? reminderAt,
  bool morningOf = false,
}) => AppointmentDraft(
  date: date ?? DateTime(2026, 10, 21),
  time: time,
  reminderEnabled: true,
  reminderOffset: offset,
  reminderTime: reminderTime,
  reminderAt: reminderAt,
  reminderMorningOf: morningOf,
);

Appointment _appt(AppointmentDraft d, {int id = 9}) => Appointment(
  id: id,
  date: d.date,
  time: d.time,
  reminderEnabled: d.reminderEnabled,
  reminderOffset: d.reminderOffset,
  reminderTime: d.reminderTime,
  reminderAt: d.reminderAt,
  reminderMorningOf: d.reminderMorningOf,
  createdAt: _now,
  updatedAt: _now,
);

List<PlannedNotification> _plan(List<Appointment> list, {DateTime? now}) => NotificationPlanner.plan(
  plans: const [],
  reminders: const [],
  now: now ?? _now,
  showNames: false,
  appointments: list,
);

void main() {
  setUpAll(() => initializeDateFormatting('ta'));

  group('resolving the alert time (local calendar dates)', () {
    test('1 day before at 9:00 AM resolves to the previous day at 9:00', () {
      expect(_draft(reminderTime: '09:00').reminderAlertAt, DateTime(2026, 10, 20, 9));
      expect(_draft().reminderAlertAt, DateTime(2026, 10, 20, 9), reason: 'default is 9:00 AM');
    });

    test('visit on the 1st: 1 day before is the last day of the previous month (and year)', () {
      expect(_draft(date: DateTime(2026, 11, 1)).reminderAlertAt, DateTime(2026, 10, 31, 9));
      expect(_draft(date: DateTime(2026, 3, 1)).reminderAlertAt, DateTime(2026, 2, 28, 9));
      expect(_draft(date: DateTime(2027, 1, 1)).reminderAlertAt, DateTime(2026, 12, 31, 9));
    });

    test('same day uses the visit date; custom uses the picked date and time', () {
      expect(
        _draft(offset: ReminderOffset.sameDay, reminderTime: '07:15').reminderAlertAt,
        DateTime(2026, 10, 21, 7, 15),
      );
      expect(
        _draft(offset: ReminderOffset.custom, reminderAt: DateTime(2026, 10, 19, 18, 30)).reminderAlertAt,
        DateTime(2026, 10, 19, 18, 30),
      );
    });

    test('visit at 00:30 with a same-day reminder: on the visit day, before the visit', () {
      final d = _draft(time: '00:30', offset: ReminderOffset.sameDay);
      expect(d.reminderAlertAt, DateTime(2026, 10, 21));
      expect(
        _draft(time: '00:30', offset: ReminderOffset.sameDay, reminderTime: '00:10').reminderAlertAt,
        DateTime(2026, 10, 21, 0, 10),
      );
    });

    test('a visit date carrying a time of day is reduced to its local calendar day', () {
      expect(_draft(date: DateTime(2026, 10, 21, 23, 59)).reminderAlertAt, DateTime(2026, 10, 20, 9));
      expect(_draft(date: DateTime(2026, 10, 21, 23, 59)).reminderAlertAt!.isUtc, isFalse);
    });
  });

  group('past or still to come (full date and time against now)', () {
    test('reported case: 20 Oct 9:00 AM has passed at 20 Oct 11:56 — the warning is correct', () {
      final d = _draft(reminderTime: '09:00');
      expect(reminderAlreadyPassed(d, now: _now), isTrue);
      expect(reminderStatusLines(d, now: _now, l10n: _en), [
        'Reminder time has passed: 20 October 2026 at 9:00 AM. No notification will be sent for that time.',
      ]);
      expect(reminderWillNotify(d, now: _now), isFalse);
      expect(reminderSaveNote(d, now: _now, l10n: _en), _en.apptReminderPassed);
      expect(_plan([_appt(d)]), isEmpty);
    });

    test('compares the date, not only the time of day', () {
      // 9:00 is earlier than 11:56 but on a later day: still to come.
      final d = _draft(date: DateTime(2026, 10, 22), reminderTime: '09:00');
      expect(reminderAlreadyPassed(d, now: _now), isFalse);
      // 23:00 is later than 11:56 but on an earlier day: passed.
      final e = _draft(offset: ReminderOffset.custom, reminderAt: DateTime(2026, 10, 19, 23));
      expect(reminderAlreadyPassed(e, now: _now), isTrue);
    });

    test('a reminder later today is still to come and scheduled', () {
      final d = _draft(
        date: DateTime(2026, 10, 20),
        time: '18:00',
        offset: ReminderOffset.sameDay,
        reminderTime: '16:00',
      );
      expect(reminderStatusLines(d, now: _now, l10n: _en), ["You'll be reminded on 20 October 2026 at 4:00 PM."]);
      expect(reminderSaveNote(d, now: _now, l10n: _en), isNull);
      final n = _plan([_appt(d)]).single;
      expect(n.id, NotificationIds.appointment(9));
      expect(n.at, DateTime(2026, 10, 20, 16));
    });

    test('main reminder passed, extra day-of alert still to come: said precisely', () {
      final d = _draft(reminderTime: '09:00', morningOf: true);
      expect(reminderStatusLines(d, now: _now, l10n: _en), [
        'Reminder time has passed: 20 October 2026 at 9:00 AM. No notification will be sent for that time.',
        'The reminder on the day of the visit is still set: 21 October 2026 at 8:00 AM.',
      ]);
      expect(reminderWillNotify(d, now: _now), isTrue);
      expect(
        reminderSaveNote(d, now: _now, l10n: _en),
        "The first reminder time has passed; you'll still be reminded on 21 October 2026 at 8:00 AM.",
      );
      final planned = _plan([_appt(d)]);
      expect(planned.map((n) => n.id), [NotificationIds.appointmentMorning(9)]);
      expect(planned.single.at, DateTime(2026, 10, 21, 8));
    });

    test('both alerts still to come: one line each', () {
      final d = _draft(date: DateTime(2026, 10, 23), reminderTime: '09:00', morningOf: true);
      expect(reminderStatusLines(d, now: _now, l10n: _en), [
        "You'll be reminded on 22 October 2026 at 9:00 AM.",
        "You'll also be reminded on the day of the visit: 23 October 2026 at 8:00 AM.",
      ]);
      expect(_plan([_appt(d)]).map((n) => n.id).toSet(), {
        NotificationIds.appointment(9),
        NotificationIds.appointmentMorning(9),
      });
    });

    test('both passed: nothing scheduled, the save note says no notification', () {
      final d = _draft(date: DateTime(2026, 10, 20), reminderTime: '09:00', morningOf: true);
      final lines = reminderStatusLines(d, now: _now, l10n: _en);
      expect(
        lines.last,
        'Day-of-visit reminder time has passed: 20 October 2026 at 8:00 AM. No notification will be sent for that time.',
      );
      expect(reminderSaveNote(d, now: _now, l10n: _en), _en.apptReminderPassed);
      expect(_plan([_appt(d)]), isEmpty);
    });

    test('Tamil: the date and time are formatted in Tamil', () {
      final d = _draft(reminderTime: '09:00');
      final date = formatLongDate(DateTime(2026, 10, 20), locale: _ta.localeName);
      final line = reminderStatusLines(d, now: _now, l10n: _ta).single;
      expect(line, _ta.apptReminderPassedAt(date, 'முற்பகல் 9:00'));
      expect(line, contains('அறிவிப்பு எதுவும் வராது'));
      final future = reminderStatusLines(
        _draft(date: DateTime(2026, 10, 23)),
        now: _now,
        l10n: _ta,
      ).single;
      expect(future, contains('நினைவூட்டப்படும்'));
    });
  });

  group('one-tap suggestion (only offered, never applied)', () {
    test('passed "1 day before": the same time on the visit day when still before the visit', () {
      expect(sameDayReminderSuggestion(_draft(reminderTime: '09:00'), now: _now), DateTime(2026, 10, 21, 9));
    });

    test('not offered when it would be at or after the visit, or already past, or not "1 day before"', () {
      expect(
        sameDayReminderSuggestion(
          _draft(time: '08:30', reminderTime: '09:00'),
          now: _now,
        ),
        isNull,
      );
      expect(
        sameDayReminderSuggestion(
          _draft(date: DateTime(2026, 10, 20), time: null, reminderTime: '09:00'),
          now: _now,
        ),
        isNull,
      );
      expect(
        sameDayReminderSuggestion(_draft(date: DateTime(2026, 10, 23)), now: _now),
        isNull,
        reason: 'not passed',
      );
      expect(
        sameDayReminderSuggestion(
          _draft(offset: ReminderOffset.custom, reminderAt: DateTime(2026, 10, 19, 9)),
          now: _now,
        ),
        isNull,
      );
    });
  });

  group('rescheduling on change', () {
    test('date / option changes replace the notification under the same ids; no duplicates', () async {
      final gateway = FakeGateway();
      final scheduler = NotificationReminderScheduler(gateway, clock: () => _now);
      Future<void> sync(AppointmentDraft d) =>
          scheduler.reschedule(plans: const [], reminders: const [], showNames: false, appointments: [_appt(d)]);

      // Visit on 23 Oct, day before + day-of: two alerts.
      await sync(_draft(date: DateTime(2026, 10, 23), reminderTime: '09:00', morningOf: true));
      expect(gateway.scheduled.keys.toSet(), {NotificationIds.appointment(9), NotificationIds.appointmentMorning(9)});
      expect(gateway.scheduled[NotificationIds.appointment(9)]!.at, DateTime(2026, 10, 22, 9));

      // Moved to 25 Oct: same ids, new times.
      await sync(_draft(date: DateTime(2026, 10, 25), reminderTime: '09:00', morningOf: true));
      expect(gateway.scheduled, hasLength(2));
      expect(gateway.scheduled[NotificationIds.appointment(9)]!.at, DateTime(2026, 10, 24, 9));
      expect(gateway.scheduled[NotificationIds.appointmentMorning(9)]!.at, DateTime(2026, 10, 25, 8));

      // Moved to 21 Oct: the day-before alert (20 Oct 9:00) has passed and
      // is cancelled; only the day-of alert stays.
      await sync(_draft(reminderTime: '09:00', morningOf: true));
      expect(gateway.scheduled.keys, [NotificationIds.appointmentMorning(9)]);
      expect(gateway.cancelled, contains(NotificationIds.appointment(9)));

      // Changed to "same day" at 9:00: one alert, the day-of extra is gone.
      await sync(_draft(offset: ReminderOffset.sameDay, reminderTime: '09:00', morningOf: true));
      expect(gateway.scheduled.keys, [NotificationIds.appointment(9)]);
      expect(gateway.scheduled.values.single.at, DateTime(2026, 10, 21, 9));
    });
  });
}
