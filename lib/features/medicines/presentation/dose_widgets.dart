import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/widgets/motion.dart';
import '../../documents/domain/medical_details.dart';
import '../../documents/domain/medicine_readable.dart';
import '../domain/dose_log.dart';
import '../domain/dose_time.dart';
import '../domain/medication_plan.dart';
import 'reminder_widgets.dart';
import '../../../l10n/l10n.dart';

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
/// "Missed"; a dose not yet marked: "Due at 9:00 PM" before its time,
/// "Due now (9:00 PM)" for [dueNowFor] after it, then "Overdue since
/// 9:00 PM" until it counts as missed.
String doseStateText(BuildContext context, PlannedDose dose, DoseState state, {DateTime? now}) {
  final l = context.l10n;
  switch (state) {
    case DoseState.taken:
      return dose.entry?.actedAt == null
          ? l.medDoseStatusTaken
          : l.medTakenAt(formatTimeOf(context, dose.entry!.actedAt!));
    case DoseState.skipped:
      return l.medDoseStatusSkipped;
    case DoseState.missed:
      return l.medDoseStatusMissed;
    case DoseState.due:
      final at = dose.scheduledAt;
      final time = formatTimeOf(context, at);
      final t = now ?? appNow();
      if (t.isBefore(at)) return l.medDueAt(time);
      if (t.isBefore(at.add(dueNowFor))) return l.medDueNow(time);
      return l.medOverdueSince(time);
  }
}

/// How long after its time a dose reads "Due now" before "Overdue since".
const dueNowFor = Duration(minutes: 15);

IconData doseStateIcon(DoseState state) => switch (state) {
      DoseState.taken => AppIcons.checkCircle,
      DoseState.skipped => AppIcons.skipCircle,
      DoseState.missed => AppIcons.error,
      DoseState.due => AppIcons.schedule,
    };

Color doseStateColor(DoseState state) => switch (state) {
      DoseState.taken => AppColors.success,
      DoseState.skipped => AppColors.textSecondary,
      DoseState.missed => AppColors.coral,
      DoseState.due => AppColors.navy,
    };

/// Icon + words; the colour is never the only signal.
/// A small check pop when a dose becomes Taken.
Widget _maybePop(DoseState state, Widget icon) => state == DoseState.taken ? CheckPop(child: icon) : icon;

class DoseStateLine extends StatelessWidget {
  const DoseStateLine({super.key, required this.dose, required this.state, this.now});

  final PlannedDose dose;
  final DoseState state;

  /// The time [state] was worked out at (defaults to now).
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final color = doseStateColor(state);
    return Row(
      children: [
        ExcludeSemantics(
          child: _maybePop(
            state,
            Icon(doseStateIcon(state), color: color, size: 22, fill: state == DoseState.due ? 0 : 1),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            doseStateText(context, dose, state, now: now),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
