import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../documents/domain/medical_details.dart';
import '../../documents/domain/medicine_readable.dart';
import '../domain/dose_log.dart';
import '../domain/dose_time.dart';
import '../domain/medication_plan.dart';
import 'reminder_widgets.dart';

/// "Dolo 650 tablet" from "Tab. Dolo 650": the plan's medicine as it is
/// easiest to read. The user's own name is used when nothing is gained.
String readablePlanName(MedicationPlan plan) {
  try {
    final r = readableMedicine(Medicine(name: plan.medicineName, dosage: plan.dosage));
    final name = r.nameWithForm.trim();
    return name.isEmpty ? plan.medicineName : name;
  } catch (_) {
    return plan.medicineName;
  }
}

/// "8:05 AM" for a [DateTime], following the phone's 12/24-hour setting.
String formatTimeOf(BuildContext context, DateTime d) => formatDoseTime(context, DoseTime(d.hour, d.minute));

/// What happened to a dose, in words: "Taken 8:05 AM", "Skipped",
/// "Missed", "Due at 9:00 PM".
String doseStateText(BuildContext context, PlannedDose dose, DoseState state) => switch (state) {
      DoseState.taken => dose.entry?.actedAt == null ? 'Taken' : 'Taken ${formatTimeOf(context, dose.entry!.actedAt!)}',
      DoseState.skipped => 'Skipped',
      DoseState.missed => 'Missed',
      DoseState.due => 'Due at ${formatTimeOf(context, dose.scheduledAt)}',
    };

IconData doseStateIcon(DoseState state) => switch (state) {
      DoseState.taken => Icons.check_circle,
      DoseState.skipped => Icons.remove_circle_outline,
      DoseState.missed => Icons.error_outline,
      DoseState.due => Icons.schedule,
    };

Color doseStateColor(DoseState state) => switch (state) {
      DoseState.taken => AppColors.primary,
      DoseState.skipped => AppColors.textSecondary,
      DoseState.missed => AppColors.errorStrong,
      DoseState.due => AppColors.navy,
    };

/// Icon + words; the colour is never the only signal.
class DoseStateLine extends StatelessWidget {
  const DoseStateLine({super.key, required this.dose, required this.state});

  final PlannedDose dose;
  final DoseState state;

  @override
  Widget build(BuildContext context) {
    final color = doseStateColor(state);
    return Row(
      children: [
        ExcludeSemantics(child: Icon(doseStateIcon(state), color: color, size: 22)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            doseStateText(context, dose, state),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
