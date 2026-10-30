import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/label_above.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/icon_well.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/states.dart';
import '../../../l10n/l10n.dart';
import '../domain/hospital.dart';

/// Settings -> Hospitals & clinics: rename (a clash offers a merge),
/// merge duplicates (select, then choose the name to keep) and delete
/// (records are kept, just no longer filed under it). Printed names on
/// records never change.
class HospitalsSettingsScreen extends StatefulWidget {
  const HospitalsSettingsScreen({super.key});

  @override
  State<HospitalsSettingsScreen> createState() => _HospitalsSettingsScreenState();
}

class _HospitalsSettingsScreenState extends State<HospitalsSettingsScreen> {
  Stream<List<Hospital>>? _hospitals;
  bool _merging = false;
  final _selected = <int>{};

  HospitalRepository get _repo => AppScope.of(context).hospitals!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hospitals ??= _repo.watchAll();
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _edit(Hospital h, List<Hospital> all) async {
    final result = await showAppDialog<(String, String)>(
      context: context,
      builder: (_) => _EditHospitalDialog(hospital: h),
    );
    if (result == null || !mounted) return;
    final l = context.l10n;
    try {
      await _repo.edit(h.id, name: result.$1, location: result.$2);
      if (mounted) _snack(l.recHospitalSaved);
    } on HospitalNameConflictException catch (e) {
      if (!mounted) return;
      final other = all.where((x) => x.id == e.existingHospitalId).firstOrNull;
      final merge = await showConfirmationDialog(
        context,
        title: l.recNameConflictTitle(other?.name ?? result.$1),
        message: l.recNameConflictBody,
        confirmLabel: l.recMerge,
      );
      if (!merge || !mounted) return;
      await _merge([h.id], e.existingHospitalId);
    } catch (e) {
      AppLogger.error('hospital_edit', e);
      if (mounted) _snack(l.recHospitalFailed);
    }
  }

  Future<void> _merge(List<int> sources, int target) async {
    final l = context.l10n;
    try {
      await _repo.merge(sources, target);
      if (!mounted) return;
      setState(() {
        _merging = false;
        _selected.clear();
      });
      _snack(l.recMerged);
    } catch (e) {
      AppLogger.error('hospital_merge', e);
      if (mounted) _snack(l.recHospitalFailed);
    }
  }

  Future<void> _chooseTarget(List<Hospital> all) async {
    final chosen = [for (final h in all) if (_selected.contains(h.id)) h];
    if (chosen.length < 2) return;
    final target = await showAppDialog<int>(
      context: context,
      builder: (context) {
        final l = context.l10n;
        return AlertDialog(
          title: Text(l.recMergeChooseTarget),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.recMergeTargetHint),
                const SizedBox(height: AppSpacing.sm),
                for (final h in chosen)
                  ListTile(
                    key: ValueKey('mergeTarget-${h.id}'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(AppIcons.radioButtonUnchecked, color: AppColors.primary),
                    title: Text(h.name),
                    subtitle: h.location == null ? null : Text(h.location!),
                    onTap: () => Navigator.pop(context, h.id),
                  ),
              ],
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel))],
        );
      },
    );
    if (target == null || !mounted) return;
    await _merge([for (final h in chosen) if (h.id != target) h.id], target);
  }

  Future<void> _delete(Hospital h) async {
    final l = context.l10n;
    final ok = await showConfirmationDialog(
      context,
      title: l.recDeleteHospitalTitle(h.name),
      message: l.recDeleteHospitalBody,
      confirmLabel: l.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await _repo.delete(h.id);
      if (mounted) _snack(l.recHospitalDeleted);
    } catch (e) {
      AppLogger.error('hospital_delete', e);
      if (mounted) _snack(l.recHospitalFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StreamBuilder<List<Hospital>>(
      stream: _hospitals,
      builder: (context, snap) {
        final all = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(l.recHospitalsTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              if (all != null && all.length > 1)
                IconButton(
                  key: const ValueKey('mergeMode'),
                  tooltip: _merging ? l.cancel : l.recMergeDuplicates,
                  icon: Icon(_merging ? AppIcons.close : AppIcons.callMerge),
                  onPressed: () => setState(() {
                    _merging = !_merging;
                    _selected.clear();
                  }),
                ),
            ],
          ),
          bottomNavigationBar: _merging && all != null
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, AppSpacing.md),
                    child: PrimaryButton(
                      key: const ValueKey('mergeSelected'),
                      label: l.recMerge,
                      icon: AppIcons.callMerge,
                      onPressed: _selected.length >= 2 ? () => _chooseTarget(all) : null,
                    ),
                  ),
                )
              : null,
          body: _body(context, all, snap.hasError),
        );
      },
    );
  }

  Widget _body(BuildContext context, List<Hospital>? all, bool failed) {
    final l = context.l10n;
    if (failed) return ErrorState(message: l.recHospitalFailed);
    if (all == null) return const CardListSkeleton();
    if (all.isEmpty) {
      return EmptyState(icon: AppIcons.hospitalBuilding, title: l.recHospitalsEmpty, message: l.recHospitalsEmptyHint);
    }
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, AppSpacing.xxl),
      children: [
        Text(
          _merging ? l.recMergeSelectHint : l.recHospitalsHint,
          style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, h) in all.indexed) ...[
                if (i > 0) const Divider(height: 1, indent: 72),
                _merging
                    ? CheckboxListTile(
                        key: ValueKey('mergeSelect-${h.id}'),
                        value: _selected.contains(h.id),
                        onChanged: (v) => setState(() => v == true ? _selected.add(h.id) : _selected.remove(h.id)),
                        title: Text(h.name),
                        subtitle: h.location == null ? null : Text(h.location!),
                      )
                    : ListTile(
                        key: ValueKey('hospitalRow-${h.id}'),
                        leading: const IconWell(icon: AppIcons.hospitalBuilding),
                        title: Text(h.name),
                        subtitle: h.location == null ? null : Text(h.location!),
                        onTap: () => _edit(h, all),
                        trailing: PopupMenuButton<VoidCallback>(
                          key: ValueKey('hospitalMenu-${h.id}'),
                          tooltip: l.detMoreOptions,
                          icon: const Icon(AppIcons.moreVert),
                          onSelected: (f) => f(),
                          itemBuilder: (context) => [
                            PopupMenuItem(value: () => _edit(h, all), child: Text(l.edit)),
                            PopupMenuItem(value: () => _delete(h), child: Text(l.delete)),
                          ],
                        ),
                      ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _EditHospitalDialog extends StatefulWidget {
  const _EditHospitalDialog({required this.hospital});
  final Hospital hospital;

  @override
  State<_EditHospitalDialog> createState() => _EditHospitalDialogState();
}

class _EditHospitalDialogState extends State<_EditHospitalDialog> {
  late final _name = TextEditingController(text: widget.hospital.name);
  late final _location = TextEditingController(text: widget.hospital.location ?? '');
  bool _missing = false;

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.recEditHospital),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LabelAbove(
              top: 0,
              label: l.recHospitalName,
              child: TextField(
                key: const ValueKey('editHospitalName'),
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(errorText: _missing ? l.recNameRequired : null),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            LabelAbove(
              top: 0,
              label: l.recHospitalLocation,
              child: TextField(
                key: const ValueKey('editHospitalLocation'),
                controller: _location,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: () {
            if (_name.text.trim().isEmpty) {
              setState(() => _missing = true);
              return;
            }
            Navigator.pop(context, (_name.text.trim(), _location.text.trim()));
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}
