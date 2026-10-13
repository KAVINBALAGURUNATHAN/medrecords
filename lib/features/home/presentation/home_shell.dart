import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../appointments/presentation/appointments_screen.dart';
import '../../medicines/presentation/medicines_screen.dart';
import '../../medicines/application/dose_actions.dart';
import '../../timeline/presentation/timeline_screen.dart';
import '../../today/presentation/today_screen.dart';
import 'more_screen.dart';
import '../../../l10n/l10n.dart';
import '../../../core/theme/app_icons.dart';

/// The app's main sections, switched with a bottom navigation bar:
/// Today (when medicines and the dose log are available), Records (the
/// timeline), Appointments, Medicines and More. Tapping a reminder
/// notification shows Today. A section is
/// built the first time it is opened and then kept, so switching back
/// keeps its scroll position and filters.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _Section {
  const _Section(this.id, this.label, this.icon, this.selectedIcon, this.build, {this.tooltip});

  /// Stable key for the built-page cache (labels change with the language).
  final String id;
  final String label;

  /// Full name for screen readers when [label] is shortened.
  final String? tooltip;
  final IconData icon;
  final IconData selectedIcon;
  final WidgetBuilder build;
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _built = <String, Widget>{};

  DoseActionHandler? _actions;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final actions = AppScope.of(context).doseActions;
    if (actions != _actions) {
      _actions?.openTodayRequests.removeListener(_openToday);
      _actions = actions;
      actions?.openTodayRequests.addListener(_openToday);
    }
  }

  @override
  void dispose() {
    _actions?.openTodayRequests.removeListener(_openToday);
    super.dispose();
  }

  void _openToday() {
    if (!mounted) return;
    final scope = AppScope.of(context);
    if (!_hasToday(scope)) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    setState(() => _index = 0);
  }

  static bool _hasToday(AppScope scope) => scope.medicines != null && scope.doseLog != null;

  List<_Section> _sections(AppScope scope, AppLocalizations l) => [
        if (_hasToday(scope))
          _Section('today', l.navToday, AppIcons.today, AppIcons.today, (_) => const TodayScreen()),
        _Section('records', l.navRecords, AppIcons.description, AppIcons.description, (_) => const TimelineScreen()),
        // "Appointments" does not fit five tabs; the tab says "Visits" and
        // screen readers hear the full name.
        if (scope.appointments != null)
          _Section('visits', l.navVisits, AppIcons.event, AppIcons.event, (_) => const AppointmentsScreen(),
              tooltip: l.navVisitsTooltip),
        if (scope.medicines != null)
          _Section('medicines', l.navMedicines, AppIcons.medication, AppIcons.medication,
              (_) => const MedicinesScreen()),
        _Section('more', l.navMore, AppIcons.menu, AppIcons.menuOpen, (_) => const MoreScreen()),
      ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sections = _sections(AppScope.of(context), context.l10n);
    if (_index >= sections.length) _index = 0;
    final current = sections[_index];
    _built.putIfAbsent(current.id, () => current.build(context));
    return Scaffold(
      body: Stack(
        children: [
          for (final (i, s) in sections.indexed)
            if (_built[s.id] case final page?)
              Offstage(
                offstage: i != _index,
                child: TickerMode(
                  enabled: i == _index,
                  // Only the visible section's buttons take part in page transitions.
                  child: HeroMode(enabled: i == _index, child: page),
                ),
              ),
        ],
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => theme.textTheme.labelLarge?.copyWith(
              fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            for (final s in sections)
              NavigationDestination(
                icon: Icon(s.icon),
                selectedIcon: Icon(s.selectedIcon),
                label: s.label,
                tooltip: s.tooltip,
              ),
          ],
        ),
      ),
    );
  }
}
