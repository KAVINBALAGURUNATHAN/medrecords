import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/label_above.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/states.dart';
import '../../../l10n/l10n.dart';
import '../../appointments/domain/appointment.dart';
import '../../appointments/presentation/appointment_flows.dart';
import '../../documents/domain/medical_document.dart';
import '../../documents/presentation/document_details_screen.dart';
import '../../documents/presentation/widgets/document_card.dart';
import '../../people/domain/person.dart';
import '../domain/hospital.dart';
import '../domain/record_category.dart';
import 'browse_widgets.dart';
import 'hospital_picker.dart';
import 'record_labels.dart';

/// One hospital visit: hospital, date and notes, then its documents
/// grouped by category and its appointments. Edit changes hospital, date
/// and notes; Delete removes only the visit (records stay, unlinked).
class HospitalVisitScreen extends StatefulWidget {
  const HospitalVisitScreen({super.key, required this.visitId});

  final int visitId;

  @override
  State<HospitalVisitScreen> createState() => _HospitalVisitScreenState();
}

class _VisitData {
  const _VisitData(this.contents, this.hospital);
  final HospitalVisitContents? contents;
  final Hospital? hospital;
}

class _HospitalVisitScreenState extends State<HospitalVisitScreen> {
  Future<_VisitData> _load() async {
    final scope = AppScope.of(context);
    final contents = await scope.hospitalVisits!.contents(widget.visitId);
    final hid = contents?.visit.hospitalId;
    final hospital = hid == null ? null : await scope.hospitals?.findById(hid);
    return _VisitData(contents, hospital);
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _delete() async {
    final l = context.l10n;
    final ok = await showConfirmationDialog(
      context,
      title: l.recVisitDeleteTitle,
      message: l.recVisitDeleteBody,
      confirmLabel: l.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await AppScope.of(context).hospitalVisits!.delete(widget.visitId);
      if (!mounted) return;
      _snack(l.recVisitDeleted);
      Navigator.of(context).pop();
    } catch (e) {
      AppLogger.error('visit_delete', e);
      if (mounted) _snack(l.recVisitFailed);
    }
  }

  Future<void> _edit(_VisitData data) async {
    final visit = data.contents!.visit;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      sheetAnimationStyle: AppMotion.sheetStyle,
      builder: (_) => _EditVisitSheet(visit: visit, hospital: data.hospital),
    );
    if (saved == true && mounted) setState(() {});
  }

  Future<void> _unlinkDocument(int id) async {
    try {
      await AppScope.of(context).hospitalVisits!.unlinkDocument(id);
    } catch (e) {
      AppLogger.error('visit_unlink', e);
      if (mounted) _snack(context.l10n.recVisitFailed);
    }
  }

  Future<void> _unlinkAppointment(int id) async {
    try {
      await AppScope.of(context).hospitalVisits!.unlinkAppointment(id);
    } catch (e) {
      AppLogger.error('visit_unlink', e);
      if (mounted) _snack(context.l10n.recVisitFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return RecordsLoader<_VisitData>(
      load: _load,
      builder: (context, data) {
        final contents = data.contents;
        if (contents == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l.recVisitTitle)),
            body: EmptyState(icon: AppIcons.eventBusy, title: l.recVisitGone, message: l.recEmptyHereHint),
          );
        }
        final visit = contents.visit;
        final byCategory = <RecordCategory, List<MedicalDocument>>{};
        for (final d in contents.documents) {
          (byCategory[RecordCategory.of(d)] ??= []).add(d);
        }
        final hospitalName = data.hospital == null ? l.recHospitalUnknown : hospitalDisplayName(data.hospital!);
        return Scaffold(
          appBar: AppBar(
            title: Text(visitShortName(data.hospital?.name, visit.visitDate, l), maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(tooltip: l.recEditVisit, icon: const Icon(AppIcons.edit), onPressed: () => _edit(data)),
              IconButton(tooltip: l.recVisitDelete, icon: const Icon(AppIcons.delete), onPressed: _delete),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, AppSpacing.xxl),
            children: [
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.recVisitTitle, style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: AppSpacing.xs),
                      InfoTag(icon: AppIcons.hospitalBuilding, label: hospitalName, color: AppColors.navy),
                      const SizedBox(height: AppSpacing.xs),
                      InfoTag(
                        icon: AppIcons.calendarToday,
                        label: visit.visitDate == null ? l.recDateUnknown : formatLongDate(visit.visitDate!),
                        color: AppColors.navy,
                      ),
                      if (visit.notes != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(l.detNotes, style: Theme.of(context).textTheme.bodySmall),
                        Text(visit.notes!, style: Theme.of(context).textTheme.bodyLarge),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.section),
              if (contents.documents.isEmpty && contents.appointments.isEmpty)
                EmptyNote(icon: AppIcons.folderShared, title: l.recVisitEmpty, message: l.recVisitEmptyHint),
              for (final c in RecordCategory.values)
                if (byCategory[c] case final docs?) ...[
                  SectionHeader(c.label(l)),
                  for (final d in docs) ...[
                    _VisitDocumentTile(document: d, onRemove: () => _unlinkDocument(d.id)),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                ],
              if (contents.appointments.isNotEmpty) ...[
                SectionHeader(l.recVisitScheduled),
                for (final a in contents.appointments) ...[
                  _VisitAppointmentTile(appointment: a, onRemove: () => _unlinkAppointment(a.id)),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _RemoveMenu extends StatelessWidget {
  const _RemoveMenu({required this.onRemove});
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => PopupMenuButton<VoidCallback>(
        tooltip: context.l10n.detMoreOptions,
        icon: const Icon(AppIcons.moreVert),
        onSelected: (f) => f(),
        itemBuilder: (context) => [
          PopupMenuItem(value: onRemove, child: Text(context.l10n.recVisitRemove)),
        ],
      );
}

class _VisitDocumentTile extends StatelessWidget {
  const _VisitDocumentTile({required this.document, required this.onRemove});
  final MedicalDocument document;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = document;
    return BrowseTile(
      key: ValueKey('visitDocument-${d.id}'),
      icon: d.type.icon,
      title: d.type.displayTitle(d.title),
      lines: [
        d.documentDate == null ? l.recDateUnknown : formatLongDate(d.documentDate!),
        ?d.hospital,
      ],
      trailing: _RemoveMenu(onRemove: onRemove),
      onTap: () async {
        // Only while it still belongs to the person it was listed for.
        await openOwnedDocument(context, d.id, PersonFilter.forDocument(d));
      },
    );
  }
}

class _VisitAppointmentTile extends StatelessWidget {
  const _VisitAppointmentTile({required this.appointment, required this.onRemove});
  final Appointment appointment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final a = appointment;
    return BrowseTile(
      key: ValueKey('visitAppointment-${a.id}'),
      icon: AppIcons.event,
      title: a.doctor ?? a.hospital ?? l.apptSingle,
      lines: [
        '${formatLongDate(a.date)}${a.time == null ? '' : ' · ${a.time}'}',
        if (a.doctor != null) ?a.hospital,
      ],
      trailing: _RemoveMenu(onRemove: onRemove),
      onTap: () => openAppointment(context, a.id),
    );
  }
}

class _EditVisitSheet extends StatefulWidget {
  const _EditVisitSheet({required this.visit, required this.hospital});
  final HospitalVisit visit;
  final Hospital? hospital;

  @override
  State<_EditVisitSheet> createState() => _EditVisitSheetState();
}

class _EditVisitSheetState extends State<_EditVisitSheet> {
  late Hospital? _hospital = widget.hospital;
  late DateTime? _date = widget.visit.visitDate;
  late final _notes = TextEditingController(text: widget.visit.notes ?? '');
  bool _saving = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = appNow();
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year + 2),
      initialDate: _date ?? now,
      helpText: context.l10n.recChooseDate,
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await AppScope.of(context).hospitalVisits!.edit(
            widget.visit.id,
            hospitalId: _hospital?.id,
            visitDate: _date,
            notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      AppLogger.error('visit_edit', e);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.recVisitFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.lg, AppSpacing.screen, AppSpacing.xl),
        children: [
          Semantics(header: true, child: Text(l.recEditVisit, style: Theme.of(context).textTheme.titleLarge)),
          const SizedBox(height: AppSpacing.lg),
          Text(l.detHospital, style: Theme.of(context).textTheme.bodySmall),
          InfoTag(
            icon: AppIcons.hospitalBuilding,
            label: _hospital == null ? l.recHospitalUnknown : hospitalDisplayName(_hospital!),
            color: AppColors.navy,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const ValueKey('visitChooseHospital'),
              onPressed: _saving
                  ? null
                  : () async {
                      final h = await showHospitalPicker(context);
                      if (h != null && mounted) setState(() => _hospital = h);
                    },
              child: Text(_hospital == null ? l.recPickHospital : l.change),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(l.detDate, style: Theme.of(context).textTheme.bodySmall),
          InfoTag(
            icon: AppIcons.calendarToday,
            label: _date == null ? l.recDateUnknown : formatLongDate(_date!),
            color: AppColors.navy,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(onPressed: _saving ? null : _pickDate, child: Text(l.recChooseDate)),
          ),
          const SizedBox(height: AppSpacing.sm),
          LabelAbove(
            top: 0,
            label: l.detNotes,
            child: TextField(
              controller: _notes,
              enabled: !_saving,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(label: l.save, icon: AppIcons.save, loading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}
