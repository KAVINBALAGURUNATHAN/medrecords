// DEVELOPMENT-ONLY TOOL. Provided in debug builds only (see main.dart).

import 'package:flutter/widgets.dart';

import 'database_inspector.dart';

/// Hands the [DatabaseInspector] to the dev screens. Kept separate from
/// AppScope so app screens never get access to raw database tooling.
class DatabaseViewerScope extends InheritedWidget {
  const DatabaseViewerScope({
    super.key,
    required this.inspector,
    required super.child,
  });

  final DatabaseInspector inspector;

  /// Null in release builds, where the scope is never created.
  static DatabaseInspector? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<DatabaseViewerScope>()
      ?.inspector;

  @override
  bool updateShouldNotify(DatabaseViewerScope oldWidget) =>
      inspector != oldWidget.inspector;
}
