import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

/// The app's single source of "now".
///
/// Every behaviour that depends on the current date/time (relative labels,
/// "date has passed" warnings, record checks, reminder scheduling, timeline
/// filters, ...) must read the time through [appNow] (or take an injected
/// `DateTime Function()` that defaults to it). Calling `DateTime.now`
/// directly in `lib/` is rejected by `test/core/no_direct_datetime_now_test.dart`.
///
/// In production [debugAppClockOverride] is never set, so [appNow] is
/// `package:clock`'s `clock.now()`, which is exactly `DateTime.now()` unless a
/// `withClock` zone is active.
///
/// Tests pin "today" globally via `test/flutter_test_config.dart`, which sets
/// [debugAppClockOverride]. A global override is needed because a
/// `withClock` zone established in `testExecutable` does not reach test
/// bodies (package:test runs them in its own zones), and `testWidgets` runs
/// inside FakeAsync whose zone clock starts at the real wall-clock time.
DateTime appNow() => (_override ?? clock).now();

Clock? _override;

/// Test-only hook replacing the clock behind [appNow].
@visibleForTesting
Clock? get debugAppClockOverride => _override;

@visibleForTesting
set debugAppClockOverride(Clock? value) => _override = value;
