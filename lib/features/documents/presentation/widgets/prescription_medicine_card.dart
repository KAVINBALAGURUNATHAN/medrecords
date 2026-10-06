import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../medicines/presentation/document_reminder_actions.dart';
import '../../domain/doctor_name.dart';
import '../../domain/medical_details.dart';
import '../../domain/medical_document.dart';
import '../../domain/medicine_readable.dart';

/// "3 medicines · prescribed 6 Oct 2026 by Dr X", from what the record has.
String prescriptionSummaryLine(MedicalDocument doc) {
  final n = doc.medicines.length;
  final date = doc.documentDate;
  final doctor = isRealDoctor(doc.doctor) ? doc.doctor!.trim() : null;
  final prescribed = switch ((date, doctor)) {
    (final d?, final dr?) => 'prescribed ${formatShortDate(d)} by $dr',
    (final d?, null) => 'prescribed ${formatShortDate(d)}',
    (null, final dr?) => 'prescribed by $dr',
    _ => null,
  };
  return [n == 1 ? '1 medicine' : '$n medicines', ?prescribed].join(' · ');
}

/// The "Medicines (N)" section of a record: a summary line and one
/// readable card per medicine, each with its reminder action.
class PrescriptionMedicinesSection extends StatelessWidget {
  const PrescriptionMedicinesSection({super.key, required this.document, required this.showReminders});

  final MedicalDocument document;

  /// Reminders are available (the medicines store is set up).
  final bool showReminders;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final doc = document;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader('Medicines (${doc.medicines.length})'),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 12),
            child: Text(
              prescriptionSummaryLine(doc),
              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          for (final (i, m) in doc.medicines.indexed) ...[
            if (i > 0) const SizedBox(height: 12),
            PrescriptionMedicineCard(
              medicine: m,
              prescribedOn: doc.documentDate,
              footer: showReminders
                  ? MedicinesWatcher(
                      builder: (context, plans, _) => MedicineReminderAction(document: doc, medicine: m, plans: plans),
                    )
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

IconData _formIcon(MedicineForm? form) => switch (form) {
  MedicineForm.syrup || MedicineForm.suspension => Icons.medication_liquid,
  MedicineForm.injection => Icons.vaccines,
  final f? when f.isDrops => Icons.water_drop_outlined,
  MedicineForm.inhaler || MedicineForm.nasalSpray => Icons.air,
  final f? when f.isSkin => Icons.healing_outlined,
  _ => Icons.medication,
};

IconData _slotIcon(DoseSlot slot) => switch (slot) {
  DoseSlot.morning => Icons.wb_sunny_outlined,
  DoseSlot.afternoon => Icons.light_mode_outlined,
  DoseSlot.evening => Icons.wb_twilight,
  DoseSlot.night => Icons.bedtime_outlined,
};

bool _has(String? s) => s != null && s.trim().isNotEmpty;

/// One prescribed medicine in plain language: what it is, when to take it,
/// food, how long, and the text exactly as printed to check against the
/// paper. Pieces that could not be read show the written text instead.
class PrescriptionMedicineCard extends StatelessWidget {
  const PrescriptionMedicineCard({super.key, required this.medicine, this.prescribedOn, this.footer});

  final Medicine medicine;

  /// The prescription date, for the course end date.
  final DateTime? prescribedOn;

  /// Shown below, outside the merged reading (e.g. the reminder action).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = readableMedicine(medicine, prescribedOn: prescribedOn);
    final form = r.form;
    final body = theme.textTheme.bodyLarge;
    // When the schedule was not understood, show it as written.
    final writtenSchedule = [medicine.dosage, medicine.frequency].where(_has).map((s) => s!.trim()).join(' · ');
    final writtenDuration = medicine.duration?.trim();

    final reading = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(12)),
              child: Icon(_formIcon(form), color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.displayName,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                  ),
                  if (form != null) ...[const SizedBox(height: 4), _FormChip(label: form.label)],
                ],
              ),
            ),
          ],
        ),
        if (r.hasSlots) ...[const SizedBox(height: 12), _DoseStrip(doses: r.doses)],
        const SizedBox(height: 12),
        if (r.plainSchedule != null)
          Text(r.plainSchedule!, style: body?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text))
        else if (writtenSchedule.isNotEmpty)
          Text('As written: $writtenSchedule', style: body),
        if (r.food != null) _InfoLine(icon: Icons.restaurant_outlined, text: r.food!),
        if (r.durationText != null)
          _InfoLine(icon: Icons.event_outlined, text: r.durationText!)
        else if (_has(writtenDuration))
          _InfoLine(icon: Icons.event_outlined, text: 'Duration as written: $writtenDuration'),
        if (r.route != null) _InfoLine(icon: Icons.touch_app_outlined, text: r.route!),
        if (r.instructions != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(r.instructions!, style: body)),
        const SizedBox(height: 12),
        SelectableText(
          'On prescription: ${r.original}',
          style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(container: true, label: r.semanticsLabel, child: ExcludeSemantics(child: reading)),
          if (footer != null) footer! else const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _FormChip extends StatelessWidget {
  const _FormChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.border),
      color: AppColors.background,
    ),
    child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.textSecondary)),
  );
}

/// Morning / Afternoon / (Evening /) Night with the amount, or a faint
/// dash when not taken then.
class _DoseStrip extends StatelessWidget {
  const _DoseStrip({required this.doses});

  final List<SlotDose> doses;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, d) in doses.indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              decoration: BoxDecoration(
                color: d.taken ? AppColors.lightBlue : AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: d.taken ? AppColors.primary : AppColors.border),
              ),
              child: Column(
                children: [
                  Icon(_slotIcon(d.slot), size: 20, color: d.taken ? AppColors.primary : AppColors.textSecondary),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      d.slot.label,
                      maxLines: 1,
                      style: theme.textTheme.labelMedium?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: d.taken && d.amount == null
                        ? const Icon(Icons.check, color: AppColors.navy)
                        : Text(
                            d.taken ? d.amount! : '—',
                            maxLines: 1,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: d.taken ? AppColors.navy : AppColors.textSecondary,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
      ],
    ),
  );
}
