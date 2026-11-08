import '../../../core/config/app_features.dart';
import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/icon_well.dart';
import '../../appointments/presentation/appointments_screen.dart';
import '../../emergency/presentation/emergency_card_screen.dart';
import '../../medicines/presentation/missed_doses_screen.dart';
import '../../people/domain/person.dart';
import '../../settings/presentation/language_picker.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../summary/presentation/doctor_summary_screen.dart';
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
    // Starts on the app's active person.
    final subject = await showSummaryPersonPicker(context, people: people, initial: AppScope.of(context).activePerson.value);
    if (subject != null && context.mounted) _push(context, DoctorSummaryScreen(subject: subject));
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final emergency = scope.people != null && scope.emergency != null;
    final l = context.l10n;
    // One grouped surface, rows divided by hairlines (like a settings list).
    Widget item(IconData icon, String label, VoidCallback onTap,
            {Color color = AppColors.primary, Color background = AppColors.lightBlue}) =>
        ListTile(
          minTileHeight: 68,
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          leading: IconWell(icon: icon, color: color, background: background),
          title: Text(label, style: Theme.of(context).textTheme.titleMedium),
          trailing: const Icon(AppIcons.chevronRight, color: AppColors.textSecondary),
          onTap: onTap,
        );
    final rows = <Widget>[
          // Appointments are no longer a tab: listed here and under Today.
          if (scope.appointments != null)
            item(AppIcons.event, l.moreAppointments, () => _push(context, const AppointmentsScreen())),
          if (scope.doseLog != null && scope.medicines != null)
            item(AppIcons.eventBusy, l.moreMedicineHistory, () => _push(context, const MissedDosesScreen())),
          if (emergency)
            item(AppIcons.emergency, l.moreEmergencyCard, () => _push(context, EmergencyCardScreen(initialPersonId: scope.activePerson.value.personId)),
                color: AppColors.coral, background: AppColors.coralSoft),
          if (!AppFeatures.fileOnlyRecords) item(AppIcons.share, l.moreShareWithDoctor, () => _shareWithDoctor(context)),
          item(AppIcons.settings, l.settingsTitle, () => _push(context, const SettingsScreen())),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.moreTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, AppSpacing.xl),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, r) in rows.indexed) ...[
                  if (i > 0) const Divider(indent: 72),
                  r,
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (scope.language case final language?)
            Card(
              elevation: 0,
              child: LanguageTile(settings: language, card: false),
            ),
        ],
      ),
    );
  }
}
