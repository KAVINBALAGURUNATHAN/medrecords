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
/// (null = every saved hospital).
Future<DocumentQuery?> showFilterSheet(BuildContext context, DocumentQuery current, {Set<int>? hospitalIds}) =>
    showModalBottomSheet<DocumentQuery>(
      sheetAnimationStyle: AppMotion.sheetStyle,
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(initial: current, hospitalIds: hospitalIds),
    );

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial, this.hospitalIds});

  final DocumentQuery initial;
  final Set<int>? hospitalIds;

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
    _query = _query.copyWith(hospitalId: id, clearHospital: id == null);
  });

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
                  if (_hospitals != null)
                    StreamBuilder<List<Hospital>>(
                      stream: _hospitals,
                      builder: (context, snap) {
                        final ids = widget.hospitalIds;
                        final shown = [
                          for (final h in snap.data ?? const <Hospital>[])
                            if (ids == null || ids.contains(h.id) || h.id == _query.hospitalId) h,
                        ];
                        if (shown.isEmpty) return const SizedBox.shrink();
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
                                    selected: _query.hospitalId == null,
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
                          label: filter == DateFilter.custom
                              ? (_query.dateFilter == DateFilter.custom
                                    ? dateFilterLabel(_query)
                                    : context.l10n.tlCustomEllipsis)
                              : filter.label,
                          icon: filter == DateFilter.custom ? AppIcons.dateRange : null,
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
                    onPressed: () => Navigator.pop(context, DocumentQuery(text: _query.text)),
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
