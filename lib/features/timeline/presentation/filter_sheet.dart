import 'package:flutter/material.dart';

import '../../../core/utils/app_clock.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/option_chip.dart';
import '../../documents/domain/document_query.dart';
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
Future<DocumentQuery?> showFilterSheet(BuildContext context, DocumentQuery current) =>
    showModalBottomSheet<DocumentQuery>(
      sheetAnimationStyle: AppMotion.sheetStyle,
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(initial: current),
    );

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final DocumentQuery initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late DocumentQuery _query = widget.initial;

  void _setType(DocumentType? type) => setState(() {
    _query = DocumentQuery(
      text: _query.text,
      type: type,
      dateFilter: _query.dateFilter,
      customStart: _query.customStart,
      customEnd: _query.customEnd,
    );
  });

  void _setDate(DateFilter filter, {DateTime? start, DateTime? end}) => setState(() {
    _query = DocumentQuery(
      text: _query.text,
      type: _query.type,
      dateFilter: filter,
      customStart: start,
      customEnd: end,
    );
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
