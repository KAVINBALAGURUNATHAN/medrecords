import 'package:flutter/widgets.dart';

/// Lets a page inside [HomeShell] switch the bottom tab, e.g. Today's
/// "View all" medicine reminders opens the Reminders tab on Medicines.
/// Absent when a page is shown on its own (then it pushes the screen).
class HomeTabs extends InheritedWidget {
  const HomeTabs({super.key, required this.openReminders, required super.child});

  /// Shows the Reminders tab on its Medicines sub-tab.
  final VoidCallback openReminders;

  static HomeTabs? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<HomeTabs>();

  @override
  bool updateShouldNotify(HomeTabs oldWidget) => false;
}
