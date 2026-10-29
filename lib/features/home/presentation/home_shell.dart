import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../medicines/presentation/medicines_screen.dart';
import '../../medicines/application/dose_actions.dart';
import '../../people/application/owner_backfill.dart';
import '../../records/presentation/records_browse_screens.dart';
import '../../today/presentation/today_screen.dart';
import '../../trends/presentation/trends_screen.dart';
import 'app_navigation_bar.dart';
import 'home_tabs.dart';
import 'more_screen.dart';
import '../../../l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';

/// The app's main sections, switched with a bottom navigation bar:
/// Today (when medicines and the dose log are available), Records (the
/// timeline), Reminders (medicines and general reminders), Health
/// (test-result trends and medicines taken)
/// and More. Appointments open from Today ("View all") and from More.
/// Tapping a reminder notification shows Today. A section is
/// built the first time it is opened and then kept, so switching back
/// keeps its scroll position and filters.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _Section {
  const _Section(this.id, this.label, this.icon, this.selectedIcon, this.build);

  /// Stable key for the built-page cache (labels change with the language).
  final String id;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final WidgetBuilder build;
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _built = <String, Widget>{};

  /// Bumped when a section is rebuilt afresh, so it gets a new state.
  final _generation = <String, int>{};

  DoseActionHandler? _actions;
  OwnerBackfill? _backfill;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final actions = AppScope.of(context).doseActions;
    if (actions != _actions) {
      _actions?.openTodayRequests.removeListener(_openToday);
      _actions = actions;
      actions?.openTodayRequests.addListener(_openToday);
    }
    final backfill = AppScope.of(context).ownerBackfill;
    if (backfill != _backfill) {
      _backfill?.notice.removeListener(_showLinked);
      _backfill = backfill;
      backfill?.notice.addListener(_showLinked);
      // Linked before this screen was shown (at start).
      WidgetsBinding.instance.addPostFrameCallback((_) => _showLinked());
    }
  }

  @override
  void dispose() {
    _actions?.openTodayRequests.removeListener(_openToday);
    _backfill?.notice.removeListener(_showLinked);
    super.dispose();
  }

  /// "1 record linked to Name" once, for records an earlier save of a
  /// family member linked by their printed name.
  void _showLinked() {
    final notice = _backfill?.notice;
    if (!mounted || notice == null || notice.value.isEmpty) return;
    final linked = notice.value;
    notice.value = const [];
    final byPerson = <int, (String, int)>{};
    for (final s in linked) {
      final (name, n) = byPerson[s.person.id] ?? (s.person.name, 0);
      byPerson[s.person.id] = (name, n + 1);
    }
    final l = context.l10n;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
      content: Text([for (final (name, n) in byPerson.values) l.peopleAutoLinked(n, name)].join(' · ')),
    ));
  }

  void _openToday() {
    if (!mounted) return;
    final scope = AppScope.of(context);
    if (!_hasToday(scope)) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    setState(() => _index = 0);
  }

  /// Today's "View all" medicine reminders: the Reminders tab, opened
  /// afresh so it shows its Medicines sub-tab.
  void _openReminders() {
    if (!mounted) return;
    final i = _sections(AppScope.of(context), context.l10n).indexWhere((s) => s.id == 'reminders');
    if (i < 0) return;
    setState(() {
      _built.remove('reminders');
      _generation.update('reminders', (g) => g + 1, ifAbsent: () => 1);
      _index = i;
    });
  }

  static bool _hasToday(AppScope scope) => scope.medicines != null && scope.doseLog != null;

  List<_Section> _sections(AppScope scope, AppLocalizations l) => [
        if (_hasToday(scope))
          _Section('today', l.navToday, AppIcons.today, AppIcons.today, (_) => const TodayScreen()),
        _Section('records', l.navRecords, AppIcons.description, AppIcons.description, (_) => const RecordsTab()),
        // Reminders: "Medicines" (full medicine management) and "General".
        if (scope.medicines != null)
          _Section('reminders', l.navReminders, AppIcons.alarm, AppIcons.alarm, (_) => const MedicinesScreen()),
        // Trends need only the records, which are always there.
        _Section('health', l.navHealth, AppIcons.monitorHeart, AppIcons.monitorHeart, (_) => const TrendsScreen()),
        _Section('more', l.navMore, AppIcons.menu, AppIcons.menu, (_) => const MoreScreen()),
      ];

  @override
  Widget build(BuildContext context) {
    final sections = _sections(AppScope.of(context), context.l10n);
    if (_index >= sections.length) _index = 0;
    final current = sections[_index];
    _built.putIfAbsent(current.id, () => current.build(context));
    return HomeTabs(
      openReminders: _openReminders,
      child: Scaffold(
        body: Stack(
          children: [
            for (final (i, s) in sections.indexed)
              if (_built[s.id] case final page?)
                Offstage(
                  // A page built afresh (see [_openReminders]) gets a new state.
                  key: ValueKey((s.id, _generation[s.id] ?? 0)),
                  offstage: i != _index,
                  child: TickerMode(
                    enabled: i == _index,
                    // Only the visible section's buttons take part in page transitions.
                    child: HeroMode(enabled: i == _index, child: page),
                  ),
                ),
          ],
        ),
        bottomNavigationBar: AppNavigationBar(
          selectedIndex: _index,
          onSelected: (i) => setState(() => _index = i),
          destinations: [
            for (final s in sections) AppNavDestination(icon: s.icon, label: s.label),
          ],
        ),
      ),
    );
  }
}
