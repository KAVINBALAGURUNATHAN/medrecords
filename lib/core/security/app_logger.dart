import 'package:flutter/foundation.dart';

/// The only logging entry point in the app.
///
/// Rules (sensitive medical data):
/// - Never pass titles, doctor/hospital names, file names, file contents,
///   OCR text or any other user data. Log event names and error *types* only.
/// - Nothing is logged in release builds.
abstract final class AppLogger {
  static void event(String name) {
    if (kDebugMode) debugPrint('[medrecords] $name');
  }

  static void error(String context, Object error) {
    // Only the runtime type: exception messages can contain file paths.
    if (kDebugMode) debugPrint('[medrecords] $context failed: ${error.runtimeType}');
  }
}
