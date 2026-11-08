import 'package:medrecords/core/config/app_features.dart';
import 'dart:async';

import 'package:medrecords/l10n/l10n.dart';

import 'helpers/test_clock.dart';

/// Runs before every test file in `test/`: pins the app clock so date-relative
/// behaviour ("This date has passed", "after today" record checks, relative
/// labels, reminder scheduling, ...) never depends on the machine's real date.
/// See `helpers/test_clock.dart` (anchor 2026-10-02 09:00, overridable via the
/// `TEST_TODAY` env var; per-test via `setTestToday`).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  installTestClock();
  // Keeps the reading and review code tested; file_only_records_test turns it on.
  AppFeatures.fileOnlyRecords = false;
  // Tamil/English month names for intl DateFormat (the app does this in main).
  await initAppDateFormatting();
  await testMain();
}
