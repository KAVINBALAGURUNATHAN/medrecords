import '../../../core/config/app_features.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/option_chip.dart';
import '../../../app_scope.dart';
import '../../documents/domain/document_query.dart';
import '../../records/domain/hospital.dart';
import '../../records/domain/record_category.dart';
import '../../records/presentation/record_labels.dart';
import '../../documents/domain/document_type.dart';
import '../../documents/presentation/widgets/document_card.dart';
import '../../../l10n/l10n.dart';
import '../../../core/theme/app_theme.dart';

/// Human-readable date filter, e.g. "Last 3 months" or "1 Sep 2026 – 30 Sep 2026".
String dateFilterLabel(DocumentQuery query) {
  if (query.dateFilter != DateFilter.custom) return query.dateFilter.label;
  final start = query.customStart, end = query.customEnd;
  if (start == null || end == null) return DateFilter.custom.label;
  return '${formatShortDate(start)} – ${formatShortDate(end)}';
}

/// Resolves to the new filters, or null if the sheet was dismissed.
/// [hospitalIds] limits the hospital choices to those with records here
/// (null = every saved hospital). [lockCategory] / [lockHospital] hide
/// the section a screen already fixes (its value is kept as it was).
/// [viewing] names whose records are shown ("Viewing: Kanimozhi"); the
/// person is changed with the app-wide pill, never here.
Future<DocumentQuery?> showFilterSheet(
  BuildContext context,
  DocumentQuery current, {
  Set<int>? hospitalIds,
  bool lockCategory = false,
  bool lockHospital = false,
  String? viewing,
}) =>
    showModalBottomSheet<DocumentQuery>(
      sheetAnimationStyle: AppMotion.sheetStyle,
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(
        initial: current,
        hospitalIds: hospitalIds,
        lockCategory: lockCategory,
        lockHospital: lockHospital,
        viewing: viewing,
      ),
    );

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.initial,
    this.hospitalIds,
    this.lockCategory = false,
    this.lockHospital = false,
    this.viewing,
  });

  final DocumentQuery initial;
  final Set<int>? hospitalIds;
  final bool lockCategory;
  final bool lockHospital;
  final String? viewing;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late DocumentQuery _query = widget.initial;
  Stream<List<Hospital>>? _hospitals;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hospitals ??= AppScope.of(context).hospitals?.watchAll();
  }

  void _setCategory(RecordCategory? c) => setState(() {
    _query = _query.copyWith(category: c, clearCategory: c == null);
  });

  void _setHospital(int? id) => setState(() {
    _query = _query.copyWith(clearHospital: true).copyWith(hospitalId: id);
  });

  void _setUnknownHospital() => setState(() {
    _query = _query.copyWith(clearHospital: true).copyWith(unknownHospital: true);
  });

  /// Reset clears every filter shown here; the person, the search text
  /// and a section the screen fixes are kept.
  DocumentQuery _reset() {
    var q = _query.cleared();
    if (widget.lockCategory && _query.category != null) q = q.copyWith(category: _query.category);
    if (widget.lockHospital) {
      q = q.copyWith(hospitalId: _query.hospitalId, unknownHospital: _query.unknownHospital);
    }
    return q;
  }

  void _setType(DocumentType? type) => setState(() {
    _query = _query.copyWith(type: type, clearType: type == null);
  });

  void _setDate(DateFilter filter, {DateTime? start, DateTime? end}) => setState(() {
    _query = _query.copyWith(dateFilter: filter, customStart: start, customEnd: end);
  });

  Future<void> _pickCustomRange() async {
    final now = appNow();
    final start = _query.customStart, end = _query.customEnd;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: now.add(const Duration(days: 365)),
      initialDateRange: (start != null && end != null) ? DateTimeRange(start: start, end: end) : null,
      helpText: context.l10n.tlSelectDateRange,
    );
    if (range != null) {
      _setDate(DateFilter.custom, start: range.start, end: range.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      context.l10n.tlFilterRecords,
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (widget.viewing case final name?) ...[
                    const SizedBox(height: 4),
                    Row(
                      key: const ValueKey('filterViewing'),
                      children: [
                        const ExcludeSemantics(child: Icon(AppIcons.person, size: 20, color: AppColors.textSecondary)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.l10n.tlFilterViewing(name),
                            style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  SectionHeader(context.l10n.tlTypeOfRecord),
                  Wrap(
                    spacing: 8,
                    children: [
                      OptionChip(
                        label: context.l10n.tlAll,
                        selected: _query.type == null,
                        onSelected: () => _setType(null),
                      ),
                      for (final type in DocumentType.values)
                        OptionChip(
                          label: type.displayLabel,
                          icon: type.icon,
                          selected: _query.type == type,
                          onSelected: () => _setType(type),
                        ),
                    ],
                  ),
                  if (!widget.lockCategory && !AppFeatures.fileOnlyRecords) ...[
                    const SizedBox(height: 20),
                    SectionHeader(context.l10n.recFilterCategory),
                    Wrap(
                      spacing: 8,
                      children: [
                        OptionChip(
                          label: context.l10n.tlAll,
                          selected: _query.category == null,
                          onSelected: () => _setCategory(null),
                        ),
                        for (final c in RecordCategory.values)
                          OptionChip(
                            key: ValueKey('filterCategory-${c.name}'),
                            label: c.label(context.l10n),
                            icon: c.icon,
                            selected: _query.category == c,
                            onSelected: () => _setCategory(c),
                          ),
                      ],
                    ),
                  ],
                  if (_hospitals != null && !widget.lockHospital && !AppFeatures.fileOnlyRecords)
                    StreamBuilder<List<Hospital>>(
                      stream: _hospitals,
                      builder: (context, snap) {
                        final ids = widget.hospitalIds;
                        final shown = [
                          for (final h in snap.data ?? const <Hospital>[])
                            if (ids == null || ids.contains(h.id) || h.id == _query.hospitalId) h,
                        ];
                        return Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SectionHeader(context.l10n.recFilterHospital),
                              Wrap(
                                spacing: 8,
                                children: [
                                  OptionChip(
                                    label: context.l10n.recAnyHospital,
                                    selected: _query.hospitalId == null && !_query.unknownHospital,
                                    onSelected: () => _setHospital(null),
                                  ),
                                  for (final h in shown)
                                    OptionChip(
                                      key: ValueKey('filterHospital-${h.id}'),
                                      label: h.name,
                                      icon: AppIcons.hospitalBuilding,
                                      selected: _query.hospitalId == h.id,
                                      onSelected: () => _setHospital(h.id),
                                    ),
                                  // Records without a matched hospital; never merged with a named one.
                                  OptionChip(
                                    key: const ValueKey('filterHospital-unknown'),
                                    label: context.l10n.recHospitalUnknown,
                                    icon: AppIcons.help,
                                    selected: _query.hospitalId == null && _query.unknownHospital,
                                    onSelected: _setUnknownHospital,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 20),
                  SectionHeader(context.l10n.detDate),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final filter in DateFilter.values)
                        OptionChip(
                          key: ValueKey('filterDate-${filter.name}'),
                          label: filter == DateFilter.custom
                              ? (_query.dateFilter == DateFilter.custom
                                    ? dateFilterLabel(_query)
                                    : context.l10n.tlCustomEllipsis)
                              : filter.label,
                          icon: switch (filter) {
                            DateFilter.custom => AppIcons.dateRange,
                            DateFilter.unknown => AppIcons.eventBusy,
                            _ => null,
                          },
                          selected: _query.dateFilter == filter,
                          onSelected: () => filter == DateFilter.custom ? _pickCustomRange() : _setDate(filter),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Actions stay pinned under the scrolling options.
          Container(
            decoration: const BoxDecoration(
              color: AppColors.card,
              border: Border(top: BorderSide(color: AppColors.hairline)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: context.l10n.tlReset,
                    onPressed: () => Navigator.pop(context, _reset()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    label: context.l10n.tlShowResults,
                    onPressed: () => Navigator.pop(context, _query),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The chosen filters as removable chips, the number of records shown and
/// "Clear all" (which keeps the person). A section the screen fixes
/// ([lockCategory] / [lockHospital]) is not shown; [showType] adds the
/// type where no type chips are shown above.
class ActiveFilters extends StatelessWidget {
  const ActiveFilters({
    super.key,
    required this.filters,
    required this.resultCount,
    required this.onChanged,
    this.lockCategory = false,
    this.lockHospital = false,
    this.showType = false,
    this.padding = const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, 4),
  });

  final DocumentQuery filters;
  final int resultCount;
  final ValueChanged<DocumentQuery> onChanged;
  final bool lockCategory;
  final bool lockHospital;
  final bool showType;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (showType && filters.type != null)
            ActiveFilterChip(label: filters.type!.displayLabel, onRemove: () => onChanged(filters.withoutType())),
          if (filters.dateFilter != DateFilter.all)
            ActiveFilterChip(label: dateFilterLabel(filters), onRemove: () => onChanged(filters.withoutDate())),
          if (filters.category case final c? when !lockCategory)
            ActiveFilterChip(label: c.label(context.l10n), onRemove: () => onChanged(filters.withoutCategory())),
          if (filters.hospitalId case final id? when !lockHospital)
            FutureBuilder<Hospital?>(
              future: AppScope.of(context).hospitals?.findById(id),
              builder: (context, snap) => ActiveFilterChip(
                label: snap.data?.name ?? context.l10n.recFilterHospital,
                onRemove: () => onChanged(filters.withoutHospital()),
              ),
            )
          else if (filters.unknownHospital && !lockHospital)
            ActiveFilterChip(label: context.l10n.recHospitalUnknown, onRemove: () => onChanged(filters.withoutHospital())),
          Semantics(
            liveRegion: true,
            child: Text(
              context.l10n.tlRecordCount(resultCount),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          TextButton(onPressed: () => onChanged(filters.cleared()), child: Text(context.l10n.tlClearAll)),
        ],
      ),
    );
  }
}
