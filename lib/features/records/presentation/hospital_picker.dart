import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/label_above.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/icon_well.dart';
import '../../../l10n/l10n.dart';
import '../domain/hospital.dart';
import 'record_labels.dart';

/// Opens the hospital picker: search the family's hospitals, choose one,
/// or add a new one (name + location). While typing, close names already
/// saved are offered ("This looks like Apollo Hospital, Chennai — use
/// it?") so the same place is not added twice. [printedName] is the name
/// as printed / typed on the record; it is shown, never changed here.
/// Resolves to the chosen hospital, or null when dismissed.
Future<Hospital?> showHospitalPicker(BuildContext context, {String? printedName}) =>
    showModalBottomSheet<Hospital>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      sheetAnimationStyle: AppMotion.sheetStyle,
      builder: (_) => FractionallySizedBox(heightFactor: 0.92, child: HospitalPickerSheet(printedName: printedName)),
    );

class HospitalPickerSheet extends StatefulWidget {
  const HospitalPickerSheet({super.key, this.printedName});

  final String? printedName;

  @override
  State<HospitalPickerSheet> createState() => _HospitalPickerSheetState();
}

class _HospitalPickerSheetState extends State<HospitalPickerSheet> {
  final _search = TextEditingController();
  final _newName = TextEditingController();
  final _newLocation = TextEditingController();
  Stream<List<Hospital>>? _all;
  List<HospitalSuggestion> _similar = const [];
  bool _adding = false;
  bool _saving = false;
  bool _nameMissing = false;
  int _lookup = 0;

  HospitalRepository get _repo => AppScope.of(context).hospitals!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_all == null) {
      _all = _repo.watchAll();
      final printed = widget.printedName?.trim() ?? '';
      if (printed.isNotEmpty) _lookSimilar(printed);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _newName.dispose();
    _newLocation.dispose();
    super.dispose();
  }

  Future<void> _lookSimilar(String text) async {
    final run = ++_lookup;
    try {
      final found = text.trim().isEmpty ? const <HospitalSuggestion>[] : await _repo.similar(text);
      if (mounted && run == _lookup) setState(() => _similar = found);
    } catch (e) {
      AppLogger.error('hospital_similar', e);
    }
  }

  void _onSearch(String text) {
    setState(() {});
    _lookSimilar(text.trim().isEmpty ? (widget.printedName ?? '') : text);
  }

  void _onNewName(String text) {
    setState(() => _nameMissing = false);
    _lookSimilar(text);
  }

  void _startAdding() {
    final seed = _search.text.trim().isNotEmpty ? _search.text.trim() : (widget.printedName?.trim() ?? '');
    _newName.text = seed;
    setState(() => _adding = true);
    _lookSimilar(seed);
  }

  Future<void> _saveNew() async {
    final name = _newName.text.trim();
    if (name.isEmpty) {
      setState(() => _nameMissing = true);
      return;
    }
    setState(() => _saving = true);
    try {
      // Same name key as a saved hospital: that one is returned, so no
      // duplicate is created.
      final h = await _repo.findOrCreate(name, location: _newLocation.text);
      if (mounted) Navigator.pop(context, h);
    } catch (e) {
      AppLogger.error('hospital_create', e);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.recHospitalFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final printed = widget.printedName?.trim() ?? '';
    final suggestion = _similar.firstOrNull?.hospital;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.sm, 0),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(_adding ? l.recNewHospitalTitle : l.recPickHospital, style: theme.textTheme.titleLarge),
                  ),
                ),
                IconButton(
                  tooltip: l.close,
                  icon: const Icon(AppIcons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: _adding
                ? _addForm(context, _top(context, printed, suggestion))
                : _list(context, _top(context, printed, suggestion)),
          ),
        ],
      ),
    );
  }

  /// The printed name and the "looks like" suggestion, scrolled with the
  /// rest so nothing is cut off with large text.
  List<Widget> _top(BuildContext context, String printed, Hospital? suggestion) => [
        if (printed.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.sm),
            child: Text(
              context.l10n.recPrintedOnDocument(printed),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        if (suggestion != null)
          _SuggestionBanner(hospital: suggestion, onUse: () => Navigator.pop(context, suggestion)),
      ];

  Widget _addForm(BuildContext context, List<Widget> top) {
    final l = context.l10n;
    return ListView(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xl),
      children: [
        ...top,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LabelAbove(
                top: 0,
                label: l.recHospitalName,
                child: TextField(
                  key: const ValueKey('newHospitalName'),
                  controller: _newName,
                  autofocus: true,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.words,
                  decoration:
                      InputDecoration(errorText: _nameMissing ? l.recNameRequired : null),
                  onChanged: _onNewName,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              LabelAbove(
                top: 0,
                label: l.recHospitalLocation,
                child: TextField(
                  key: const ValueKey('newHospitalLocation'),
                  controller: _newLocation,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(label: l.save, icon: AppIcons.save, loading: _saving, onPressed: _saveNew),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: _saving ? null : () => setState(() => _adding = false),
                child: Text(l.cancel),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _list(BuildContext context, List<Widget> top) {
    final l = context.l10n;
    return StreamBuilder<List<Hospital>>(
      stream: _all,
      builder: (context, snap) {
        final all = snap.data;
        final q = _search.text.trim().toLowerCase();
        final shown = [
          for (final h in all ?? const <Hospital>[])
            if (q.isEmpty || h.name.toLowerCase().contains(q) || (h.location?.toLowerCase().contains(q) ?? false)) h,
        ];
        return ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          children: [
            ...top,
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.sm),
              child: TextField(
                key: const ValueKey('hospitalSearch'),
                controller: _search,
                decoration: InputDecoration(prefixIcon: const Icon(AppIcons.search), hintText: l.recSearchHospitals),
                onChanged: _onSearch,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: SecondaryButton(label: l.recAddNewHospital, icon: AppIcons.add, onPressed: _startAdding),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (all == null)
              const Center(child: CircularProgressIndicator())
            else if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.screen),
                child: Text(
                  all.isEmpty ? l.recNoHospitalsYet : l.recNoHospitalMatch,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              )
            else
              for (final h in shown)
                ListTile(
                  key: ValueKey('hospitalOption-${h.id}'),
                  leading: const IconWell(icon: AppIcons.hospitalBuilding),
                  title: Text(h.name),
                  subtitle: h.location == null ? null : Text(h.location!),
                  onTap: () => Navigator.pop(context, h),
                ),
          ],
        );
      },
    );
  }
}

class _SuggestionBanner extends StatelessWidget {
  const _SuggestionBanner({required this.hospital, required this.onUse});

  final Hospital hospital;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.sm),
      child: Container(
        key: const ValueKey('hospitalSuggestion'),
        decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(AppRadius.inner)),
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(AppIcons.info, color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l.recLooksLike(hospitalDisplayName(hospital)),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.navy),
                  ),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: onUse, child: Text(l.recUseIt)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Under a hospital text field: which hospital the record is filed under,
/// a button to choose one, the name as printed on the document, and an
/// opt-in to write the chosen name on the record too. The printed text is
/// kept unless the user ticks that box.
class HospitalPickerField extends StatefulWidget {
  const HospitalPickerField({
    super.key,
    required this.textController,
    required this.onChosen,
    this.initialHospitalId,
    this.enabled = true,
  });

  /// The record's hospital text (printed / typed).
  final TextEditingController textController;

  /// Called with the chosen hospital id (null = none chosen yet).
  final ValueChanged<int?> onChosen;

  /// The hospital the record is filed under now (editing).
  final int? initialHospitalId;
  final bool enabled;

  @override
  State<HospitalPickerField> createState() => _HospitalPickerFieldState();
}

class _HospitalPickerFieldState extends State<HospitalPickerField> {
  Hospital? _filed;
  Hospital? _chosen;

  /// The record's text when the hospital was chosen (restored on untick).
  String? _original;
  bool _useName = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final id = widget.initialHospitalId;
    final repo = AppScope.of(context).hospitals;
    if (id != null && _filed == null && repo != null) {
      unawaited(repo.findById(id).then((h) {
        if (mounted && _chosen == null) setState(() => _filed = h);
      }));
    }
  }

  Future<void> _pick() async {
    final printed = _useName ? _original : widget.textController.text;
    final h = await showHospitalPicker(context, printedName: printed);
    if (h == null || !mounted) return;
    setState(() {
      if (_useName) widget.textController.text = _original ?? '';
      _original = widget.textController.text;
      _useName = false;
      _chosen = h;
    });
    widget.onChosen(h.id);
  }

  void _setUseName(bool value) {
    final h = _chosen;
    if (h == null) return;
    setState(() {
      _useName = value;
      widget.textController.text = value ? h.name : (_original ?? '');
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final shown = _chosen ?? _filed;
    final original = (_chosen != null ? _original : null)?.trim() ?? '';
    final differs = _chosen != null && original.toLowerCase() != _chosen!.name.trim().toLowerCase();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              if (shown != null)
                Text(
                  l.recFiledUnder(hospitalDisplayName(shown)),
                  key: const ValueKey('hospitalFiledUnder'),
                  style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
                ),
              TextButton.icon(
                key: const ValueKey('chooseHospital'),
                onPressed: widget.enabled ? _pick : null,
                icon: const Icon(AppIcons.hospitalBuilding),
                label: Text(shown == null ? l.recPickHospital : l.change),
              ),
            ],
          ),
          if (_chosen != null && original.isNotEmpty)
            Text(l.recPrintedOnDocument(original), style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
          if (differs)
            // Own Material so the tile's ink shows on decorated cards.
            Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                key: const ValueKey('useHospitalName'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _useName,
                onChanged: widget.enabled ? (v) => _setUseName(v ?? false) : null,
                title: Text(l.recUseNameOnRecord(_chosen!.name)),
              ),
            ),
        ],
      ),
    );
  }
}
