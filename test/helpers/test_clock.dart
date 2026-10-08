import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/utils/app_clock.dart';

/// Deterministic "now" for the test suite.
///
/// `test/flutter_test_config.dart` installs [testClock] as the app clock
/// (`debugAppClockOverride`) for every test in `test/`, so nothing in `lib/`
/// observes the machine's real date:
///  * plain `test()` bodies see exactly [testToday] (or the time of an explicit
///    `withClock(...)` zone, which takes precedence there);
///  * `testWidgets()` bodies see [testToday] plus the FakeAsync time elapsed
///    through `tester.pump(...)`, so timers and clock stay consistent.
///
/// Use [setTestToday] to move "today" for a single test (works in widget and
/// plain tests). Override the suite-wide anchor with the `TEST_TODAY`
/// environment variable (`YYYY-MM-DD` or an ISO date-time).
final DateTime defaultTestToday = DateTime(2026, 10, 2, 9);

/// The suite-wide anchor: `TEST_TODAY` if set, else [defaultTestToday].
final DateTime testToday = _resolveTestToday();

DateTime _resolveTestToday() {
  final raw = Platform.environment['TEST_TODAY']?.trim();
  if (raw == null || raw.isEmpty) return defaultTestToday;
  final parsed = DateTime.parse(raw);
  final dateOnly = !raw.contains('T') && !raw.contains(' ');
  return dateOnly ? DateTime(parsed.year, parsed.month, parsed.day, 9) : parsed;
}

DateTime? _perTestToday;

/// Pins "today" to [today] for the current test only.
void setTestToday(DateTime today) {
  _perTestToday = today;
  addTearDown(() => _perTestToday = null);
}

/// The clock installed for every test by `flutter_test_config.dart`.
final Clock testClock = Clock(_testNow);

final DateTime _fakeAsyncEpoch = DateTime.utc(2015);

DateTime _testNow() {
  final base = _perTestToday ?? testToday;
  final widgetElapsed = _widgetTestElapsed();
  if (widgetElapsed != null) return base.add(widgetElapsed);
  // In a plain test an explicit `withClock(...)` zone wins.
  final zoned = clock;
  if (!identical(zoned, const Clock())) return zoned.now();
  return base;
}

/// FakeAsync time elapsed in the running `testWidgets` body, or null when not
/// inside an automated widget test.
Duration? _widgetTestElapsed() {
  if (BindingBase.debugBindingType() == null) return null;
  final binding = WidgetsBinding.instance;
  if (binding is! AutomatedTestWidgetsFlutterBinding || !binding.inTest) return null;
  // The binding's fake clock starts at 2015-01-01 UTC for every test.
  return binding.clock.now().difference(_fakeAsyncEpoch);
}

/// Installs [testClock] as the app clock (idempotent).
void installTestClock() {
  debugAppClockOverride = testClock;
}
