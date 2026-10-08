import 'dart:async';

import '../test/helpers/test_clock.dart';

/// Same pinned "today" as `test/` (see `test/helpers/test_clock.dart`), so the
/// benchmark scores never drift with the machine date.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  installTestClock();
  await testMain();
}
