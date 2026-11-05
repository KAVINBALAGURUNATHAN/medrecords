import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/debug/debug_run_store.dart';
import 'evaluation_dashboard_screen.dart';
import 'hybrid_debugger_screen.dart';

/// Settings, developer options only: the extraction debugger (recent runs
/// of every record) and the phone-only vs hybrid evaluation dashboard.
class DeveloperExtractionSection extends StatelessWidget {
  const DeveloperExtractionSection({super.key, required this.store});

  final DebugRunStore store;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Card(
        child: Column(
          children: [
            ListTile(
              key: const ValueKey('openHybridDebugger'),
              leading: const Icon(AppIcons.manageSearch, color: AppColors.primary),
              title: Text(l.hdTitle),
              subtitle: Text(l.hdRecentRuns),
              trailing: const Icon(AppIcons.chevronRight, color: AppColors.primary),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => HybridDebuggerScreen(store: store))),
            ),
            ListTile(
              key: const ValueKey('openEvaluationDashboard'),
              leading: const Icon(AppIcons.insertChart, color: AppColors.primary),
              title: Text(l.evTitle),
              trailing: const Icon(AppIcons.chevronRight, color: AppColors.primary),
              onTap: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EvaluationDashboardScreen(store: store))),
            ),
          ],
        ),
      ),
    );
  }
}
