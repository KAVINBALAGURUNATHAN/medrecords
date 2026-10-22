import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/medical_details.dart';

/// "Reference information on this report (n)": tables and lines the lab
/// printed for comparison (a CKD stage table). Collapsed by default, kept
/// apart from Test results; these are never the person's own results.
class ReferenceInfoSection extends StatelessWidget {
  const ReferenceInfoSection({super.key, required this.sections});

  final List<ReferenceSection> sections;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: const ValueKey('reference-info'),
        tilePadding: EdgeInsets.zero,
        minTileHeight: 64,
        title: Text(context.l10n.detReferenceInfo(sections.length), style: AppTheme.sectionTitle),
        subtitle: Text(
          context.l10n.detReferenceInfoHint,
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        childrenPadding: const EdgeInsets.only(bottom: AppSpacing.lg),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, s) in sections.indexed) ...[
            if (i > 0) const Divider(),
            ReferenceSectionView(section: s),
          ],
        ],
      ),
    );
  }
}

/// One reference section: title, page and its rows, as a small table
/// (Category · Description · Range) when every line was read into a row
/// ([parseReferenceTable]), otherwise the lines as written.
class ReferenceSectionView extends StatelessWidget {
  const ReferenceSectionView({super.key, required this.section});

  final ReferenceSection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = theme.textTheme.bodyLarge?.copyWith(color: AppColors.text);
    final secondary = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final table = parseReferenceTable(section.body);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (section.title case final t? when t.trim().isNotEmpty)
            Text(t, style: theme.textTheme.titleSmall?.copyWith(color: AppColors.navy)),
          if (section.page case final p?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(context.l10n.trendsPage(p), style: secondary),
            ),
          const SizedBox(height: AppSpacing.xs),
          if (!table.allRead)
            for (final l in section.lines) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(l, style: body))
          else ...[
            _ReferenceTableView(table: table, style: body, headerStyle: secondary?.copyWith(fontWeight: FontWeight.w600)),
            // A symbol or wrapped line was placed by a guess: say so.
            if (!table.certain)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(context.l10n.rvReasonReferenceTableUnclear, style: secondary),
              ),
          ],
        ],
      ),
    );
  }
}

/// The rows of a read reference table. Values are shown as written; the
/// unit of the range column goes in its header.
class _ReferenceTableView extends StatelessWidget {
  const _ReferenceTableView({required this.table, this.style, this.headerStyle});

  final ReferenceTable table;
  final TextStyle? style;
  final TextStyle? headerStyle;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final codes = table.rows.any((r) => r.code != null);
    final descriptions = table.rows.any((r) => r.description.isNotEmpty);
    final tableUnit = table.unit?.replaceAll(' ', '').toLowerCase();
    String rangeOf(ReferenceTableRow r) =>
        r.unit == null || r.unit!.replaceAll(' ', '').toLowerCase() == tableUnit ? r.range : '${r.range} ${r.unit}';
    Widget cell(String text, TextStyle? s, {bool bold = false, TextAlign align = TextAlign.start}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Text(text, style: bold ? s?.copyWith(fontWeight: FontWeight.w600) : s, textAlign: align),
        );
    return Table(
      key: const ValueKey('reference-table'),
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      border: const TableBorder(horizontalInside: BorderSide(color: AppColors.hairline)),
      columnWidths: {
        if (codes) 0: const IntrinsicColumnWidth(),
        (codes ? 1 : 0): const FlexColumnWidth(3),
        if (descriptions) (codes ? 2 : 1): const FlexColumnWidth(2),
      },
      children: [
        TableRow(children: [
          if (codes) cell(l.detRefColCategory, headerStyle),
          if (descriptions) cell(l.detRefColDescription, headerStyle),
          cell(table.unit == null ? l.detRefColRange : l.detRefColRangeUnit(table.unit!), headerStyle),
        ]),
        for (final r in table.rows)
          TableRow(children: [
            if (codes) cell(r.code ?? '', style, bold: true),
            if (descriptions) cell(r.description, style),
            cell(rangeOf(r), style),
          ]),
      ],
    );
  }
}
