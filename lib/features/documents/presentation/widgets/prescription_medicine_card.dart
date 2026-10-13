import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../medicines/presentation/document_reminder_actions.dart';
import '../../domain/medical_details.dart';
import '../../domain/medical_document.dart';
import '../../domain/medicine_readable.dart';
import '../../../../l10n/l10n.dart';
import '../../../translate/presentation/translation_widgets.dart';

/// The "Medicines (N)" section of a record: one
/// readable card per medicine, each with its reminder action.
class PrescriptionMedicinesSection extends StatelessWidget {
  const PrescriptionMedicinesSection({super.key, required this.document, required this.showReminders});

  final MedicalDocument document;

  /// Reminders are available (the medicines store is set up).
  final bool showReminders;

  @override
  Widget build(BuildContext context) {
    final doc = document;
    // The date and doctor are already in the record's summary at the top,
    // so the section goes straight to the medicines, divided by lines
    // rather than each in its own box.
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(context.l10n.docMedicinesHeader(doc.medicines.length)),
          const SizedBox(height: AppSpacing.xs),
          for (final (i, m) in doc.medicines.indexed) ...[
            if (i > 0) const Divider(height: AppSpacing.xl),
            PrescriptionMedicineCard(
              medicine: m,
              prescribedOn: doc.documentDate,
              document: doc,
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
  const PrescriptionMedicineCard({super.key, required this.medicine, this.prescribedOn, this.footer, this.document});

  final Medicine medicine;

  /// The record, for "Show in Tamil" under written instructions (its
  /// medicine names are kept as written). Null hides it.
  final MedicalDocument? document;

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
        Text(
          r.displayName,
          style: theme.textTheme.titleLarge?.copyWith(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.navy),
        ),
        if (form != null) Text(form.label, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
        if (r.hasSlots) ...[const SizedBox(height: 12), _DoseStrip(doses: r.doses)],
        const SizedBox(height: 12),
        if (r.plainSchedule != null)
          Text(r.plainSchedule!, style: body?.copyWith(fontWeight: FontWeight.w600, color: AppColors.text))
        else if (writtenSchedule.isNotEmpty)
          Text(context.l10n.docAsWritten(writtenSchedule), style: body),
        if (r.food != null) _InfoLine(icon: Icons.restaurant_outlined, text: r.food!),
        if (r.durationText != null)
          _InfoLine(icon: Icons.event_outlined, text: r.durationText!)
        else if (_has(writtenDuration))
          _InfoLine(icon: Icons.event_outlined, text: context.l10n.docDurationAsWritten(writtenDuration!)),
        if (r.route != null) _InfoLine(icon: Icons.touch_app_outlined, text: r.route!),
        if (r.instructions != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(r.instructions!, style: body)),
        const SizedBox(height: 12),
        SelectableText(
          currentL10n.medOnPrescription(r.original),
          style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(container: true, label: r.semanticsLabel, child: ExcludeSemantics(child: reading)),
        // Outside the merged reading so the button can be reached.
        if (document != null && r.instructions != null) ShowInTamil(text: r.instructions!, document: document),
        if (footer != null) Padding(padding: const EdgeInsets.only(top: AppSpacing.xs), child: footer!),
      ],
    );
  }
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
