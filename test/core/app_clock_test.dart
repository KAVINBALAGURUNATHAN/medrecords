import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/core/utils/app_clock.dart';

import '../helpers/test_clock.dart';

/// The suite-wide pinned clock installed by `test/flutter_test_config.dart`.
void main() {
  test('plain tests see the pinned "today", not the machine date', () {
    expect(appNow(), testToday);
  });

  test('an explicit withClock zone wins in plain tests', () {
    final t = DateTime(2030, 1, 2, 3);
    withClock(Clock.fixed(t), () => expect(appNow(), t));
  });

  test('setTestToday pins one test', () {
    final t = DateTime(2031, 5, 6, 7);
    setTestToday(t);
    expect(appNow(), t);
  });

  testWidgets('widget tests start at the pinned today and follow fake time', (tester) async {
    expect(appNow(), testToday);
    await tester.pump(const Duration(hours: 2));
    expect(appNow(), testToday.add(const Duration(hours: 2)));
  });

  testWidgets('setTestToday works in widget tests', (tester) async {
    final t = DateTime(2029, 2, 3, 4);
    setTestToday(t);
    expect(appNow(), t);
  });

  test('without the override appNow() is the real clock', () {
    final saved = debugAppClockOverride;
    addTearDown(() => debugAppClockOverride = saved);
    debugAppClockOverride = null;
    final before = DateTime.now();
    final now = appNow();
    expect(now.isBefore(before), isFalse);
    expect(now.difference(before), lessThan(const Duration(minutes: 1)));
  });
}
