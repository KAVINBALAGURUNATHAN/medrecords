import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/appointments/domain/appointment.dart';
import 'package:medrecords/features/appointments/domain/appointment_catch_up.dart';
import 'package:medrecords/features/medicines/application/caught_up_alert_store.dart';
import 'package:medrecords/features/medicines/application/reminder_scheduler.dart';
import 'package:medrecords/features/medicines/domain/notification_plan.dart';
import 'package:medrecords/l10n/l10n.dart';

import '../../helpers/memory_secret_store.dart';
import '../medicines/reminder_scheduler_test.dart' show FakeGateway;

// Appointment alerts missed while the phone was off are shown late, once.
// Synthetic data only.

// The reported case: appointment 15 Oct 10:00, reminder "1 day before,
// 9:00 AM" (14 Oct 09:00); the phone was off then and started again on
// 15 Oct at 07:00.
final _alert = DateTime(2026, 10, 14, 9);
final _booted = DateTime(2026, 10, 15, 7);
final _now = DateTime(2026, 10, 15, 7, 30);

Appointment _appt({
  int id = 1,
  DateTime? date,
  String? time = '10:00',
  bool reminder = true,
  bool morning = false,
  DateTime? updatedAt,
}) =>
    Appointment(
      id: id,
      date: date ?? DateTime(2026, 10, 15),
      time: time,
      doctor: 'Dr. Test Kumar',
      hospital: 'Test Hospital',
      reminderEnabled: reminder,
      reminderOffset: reminder ? ReminderOffset.dayBefore : null,
      reminderTime: reminder ? '09:00' : null,
      reminderMorningOf: morning,
      createdAt: DateTime(2026, 10, 1),
      updatedAt: updatedAt ?? DateTime(2026, 10, 1),
    );

List<MissedAppointmentAlert> _missed(List<Appointment> a, {DateTime? now, DateTime? booted, Set<String> delivered = const {}}) =>
    missedAppointmentAlerts(appointments: a, now: now ?? _now, bootedAt: booted ?? _booted, delivered: delivered);

void main() {
  setUpAll(initAppDateFormatting);
  setUp(() => setCurrentLocale(AppLanguages.english));
  tearDown(() => setCurrentLocale(AppLanguages.english));

  group('missedAppointmentAlerts', () {
    test('a past alert within 36 hours, phone started after it, appointment ahead: missed', () {
      final m = _missed([_appt()]).single;
      expect(m.alertAt, _alert);
      expect(m.keys, [caughtUpKey(1, _alert)]);
    });

    test('already shown late: not again', () {
      expect(_missed([_appt()], delivered: {caughtUpKey(1, _alert)}), isEmpty);
    });

    test('the phone was on at the alert time (started before it): the alert fired, nothing to catch up', () {
      expect(_missed([_appt()], booted: DateTime(2026, 10, 10)), isEmpty);
    });

    test('start time unknown: nothing is shown', () {
      expect(missedAppointmentAlerts(appointments: [_appt()], now: _now, bootedAt: null, delivered: const {}), isEmpty);
    });

    test('older than the 36-hour window: not shown', () {
      // Appointment 18 Oct, time not set; alert 17 Oct 09:00.
      final appt = _appt(date: DateTime(2026, 10, 18), time: null);
      // 37 hours later: too old.
      expect(_missed([appt], now: DateTime(2026, 10, 18, 22), booted: DateTime(2026, 10, 18, 21)), isEmpty);
      // 35 hours later: still shown.
      expect(_missed([appt], now: DateTime(2026, 10, 18, 20), booted: DateTime(2026, 10, 18, 19)), hasLength(1));
    });

    test('the appointment has passed: not shown', () {
      // Yesterday's appointment.
      expect(_missed([_appt(date: DateTime(2026, 10, 14))], now: DateTime(2026, 10, 15, 8)), isEmpty);
      // Today, but its time is over.
      expect(_missed([_appt()], now: DateTime(2026, 10, 15, 11), booted: DateTime(2026, 10, 15, 10, 30)), isEmpty);
    });

    test('deleted (cancelled) appointments are simply not there; reminder off: nothing', () {
      expect(_missed(const []), isEmpty);
      expect(_missed([_appt(reminder: false)]), isEmpty);
    });

    test('a reminder saved after its alert time is not caught up (the form already said it passed)', () {
      expect(_missed([_appt(updatedAt: DateTime(2026, 10, 14, 12))]), isEmpty);
    });

    test('day-before and on-the-day alerts both missed: one late notification covering both', () {
      final now = DateTime(2026, 10, 15, 8, 30);
      final m = _missed([_appt(morning: true)], now: now, booted: DateTime(2026, 10, 15, 8, 15)).single;
      expect(m.alertAt, DateTime(2026, 10, 15, 8));
      expect(m.keys, [caughtUpKey(1, _alert), caughtUpKey(1, DateTime(2026, 10, 15, 8))]);
    });
  });

  group('NotificationReminderScheduler.catchUpMissedAppointments', () {
    late FakeGateway gateway;
    late MemorySecretStore secrets;
    late NotificationReminderScheduler scheduler;

    setUp(() {
      gateway = FakeGateway();
      secrets = MemorySecretStore();
      scheduler = NotificationReminderScheduler(
        gateway,
        clock: () => _now,
        caughtUp: CaughtUpAlertStore(secrets),
        bootedAt: () async => _booted,
      );
    });

    test('shows one notification straight away, then never again', () async {
      expect(await scheduler.catchUpMissedAppointments(appointments: [_appt()], showNames: false), 1);
      final n = gateway.shown.single;
      expect(n.id, NotificationIds.appointment(1));
      expect(n.title, 'Appointment reminder');
      expect(n.body, 'Appointment today at 10:00 AM.');
      expect(n.body, isNot(contains('Kumar')), reason: 'names hidden by default (lock screen)');

      // Next app start (a new scheduler, same secure store).
      final again = NotificationReminderScheduler(
        gateway,
        clock: () => _now.add(const Duration(minutes: 20)),
        caughtUp: CaughtUpAlertStore(secrets),
        bootedAt: () async => _booted,
      );
      expect(await again.catchUpMissedAppointments(appointments: [_appt()], showNames: false), 0);
      expect(gateway.shown, hasLength(1));
    });

    test('with names on: "Appointment today at 10:00 AM (Dr. Test Kumar, Test Hospital)."', () async {
      await scheduler.catchUpMissedAppointments(appointments: [_appt()], showNames: true);
      expect(gateway.shown.single.body, 'Appointment today at 10:00 AM (Dr. Test Kumar, Test Hospital).');
    });

    test('appointment tomorrow: "Appointment tomorrow"', () async {
      final appt = _appt(date: DateTime(2026, 10, 16));
      // Alert 15 Oct 09:00 missed; now 15 Oct 12:00 after a restart at 11:00.
      final s = NotificationReminderScheduler(
        gateway,
        clock: () => DateTime(2026, 10, 15, 12),
        caughtUp: CaughtUpAlertStore(secrets),
        bootedAt: () async => DateTime(2026, 10, 15, 11),
      );
      await s.catchUpMissedAppointments(appointments: [appt], showNames: false);
      expect(gateway.shown.single.body, 'Appointment tomorrow at 10:00 AM.');
    });

    test('in Tamil when the app is in Tamil', () async {
      setCurrentLocale(AppLanguages.tamil);
      await scheduler.catchUpMissedAppointments(appointments: [_appt()], showNames: false);
      expect(gateway.shown.single.body, startsWith('இன்று '));
    });

    test('nothing to catch up: nothing shown, nothing stored', () async {
      expect(await scheduler.catchUpMissedAppointments(appointments: [_appt(reminder: false)], showNames: false), 0);
      expect(gateway.shown, isEmpty);
      expect(secrets.values, isEmpty);
    });

    test('without a store or boot clock the catch-up is off', () async {
      final off = NotificationReminderScheduler(gateway, clock: () => _now);
      expect(await off.catchUpMissedAppointments(appointments: [_appt()], showNames: false), 0);
      expect(gateway.shown, isEmpty);
    });
  });

  test('CaughtUpAlertStore keeps keys and drops those older than a week', () async {
    final secrets = MemorySecretStore();
    final store = CaughtUpAlertStore(secrets);
    await store.add([caughtUpKey(1, DateTime(2026, 10, 1, 9))], now: DateTime(2026, 10, 2));
    await store.add([caughtUpKey(2, DateTime(2026, 10, 14, 9))], now: DateTime(2026, 10, 15));
    expect(await store.read(), {caughtUpKey(2, DateTime(2026, 10, 14, 9))});
    secrets.failReads = true;
    expect(await store.read(), isEmpty, reason: 'a keystore error never crashes the app');
  });

  group('on-the-day 8:00 AM alert (opt-in)', () {
    test('planned as a second notification; off by default', () {
      final now = DateTime(2026, 10, 10, 12);
      final off = NotificationPlanner.plan(plans: const [], reminders: const [], now: now, showNames: false, appointments: [_appt()]);
      expect(off.map((n) => n.at), [_alert]);
      final on = NotificationPlanner.plan(
          plans: const [], reminders: const [], now: now, showNames: false, appointments: [_appt(morning: true)]);
      expect(on.map((n) => n.at), [_alert, DateTime(2026, 10, 15, 8)]);
      expect(on.last.id, NotificationIds.appointmentMorning(1));
      expect(on.last.body, 'Appointment today at 10:00 AM.');
    });

    test('not added to a same-day reminder; said in the reminder summary', () {
      final sameDay = Appointment(
        id: 1,
        date: DateTime(2026, 10, 15),
        reminderEnabled: true,
        reminderOffset: ReminderOffset.sameDay,
        reminderMorningOf: true,
        createdAt: DateTime(2026, 10, 1),
        updatedAt: DateTime(2026, 10, 1),
      );
      expect(sameDay.morningAlertAt, isNull);
      expect(reminderSummary(_appt(morning: true).toDraft(), l10n: lookupAppLocalizations(AppLanguages.english)),
          'Reminder: 1 day before, 9:00 AM · also on the day, 8:00 AM');
    });
  });
}
