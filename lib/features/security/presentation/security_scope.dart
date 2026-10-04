import 'package:flutter/widgets.dart';

import '../../backup/application/backup_actions.dart';
import '../application/app_lock_controller.dart';

/// App lock and backup services for widgets. Absent in most widget tests;
/// Settings then hides the "Security" section.
class SecurityScope extends InheritedWidget {
  const SecurityScope({super.key, this.lock, this.backup, required super.child});

  final AppLockController? lock;
  final BackupActions? backup;

  static SecurityScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SecurityScope>();

  @override
  bool updateShouldNotify(SecurityScope oldWidget) => lock != oldWidget.lock || backup != oldWidget.backup;
}
