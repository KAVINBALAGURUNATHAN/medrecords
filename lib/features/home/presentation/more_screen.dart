import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../emergency/presentation/emergency_card_screen.dart';
import '../../medicines/presentation/missed_doses_screen.dart';
import '../../people/domain/person.dart';
import '../../settings/presentation/language_picker.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../summary/presentation/doctor_summary_screen.dart';
import '../../trends/presentation/trends_screen.dart';
import '../../../l10n/l10n.dart';

/// "More": the other sections in one simple list.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _push(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _shareWithDoctor(BuildContext context) async {
    final repo = AppScope.of(context).people;
    if (repo == null) {
      _push(context, const DoctorSummaryScreen(subject: PersonFilter.all));
      return;
    }
    List<Person> people;
    try {
      people = await repo.watchAll().first;
    } catch (e) {
      AppLogger.error('more_people_load', e);
      people = const [];
    }
    if (!context.mounted) return;
    final subject = await showSummaryPersonPicker(context, people: people, initial: PersonFilter.all);
    if (subject != null && context.mounted) _push(context, DoctorSummaryScreen(subject: subject));
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final emergency = scope.people != null && scope.emergency != null;
    final l = context.l10n;
    Widget item(IconData icon, String label, VoidCallback onTap, {Color color = AppColors.primary}) => Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            minTileHeight: 64,
            leading: Icon(icon, color: color),
            title: Text(label, style: Theme.of(context).textTheme.titleMedium),
            trailing: const Icon(Icons.chevron_right),
            onTap: onTap,
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.moreTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          item(Icons.show_chart, l.moreTrends, () => _push(context, const TrendsScreen())),
          if (scope.doseLog != null && scope.medicines != null)
            item(Icons.event_busy_outlined, l.moreMedicineHistory, () => _push(context, const MissedDosesScreen())),
          if (emergency)
            item(Icons.emergency_outlined, l.moreEmergencyCard, () => _push(context, const EmergencyCardScreen()),
                color: AppColors.errorStrong),
          item(Icons.ios_share, l.moreShareWithDoctor, () => _shareWithDoctor(context)),
          item(Icons.settings_outlined, l.settingsTitle, () => _push(context, const SettingsScreen())),
          if (scope.language case final language?)
            Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              child: LanguageTile(settings: language, card: false),
            ),
        ],
      ),
    );
  }
}
