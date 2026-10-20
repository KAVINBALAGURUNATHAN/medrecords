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

/// One reference section: title, page and its rows (as a table when every
/// row reads as code + description + interval, otherwise the lines as
/// written).
class ReferenceSectionView extends StatelessWidget {
  const ReferenceSectionView({super.key, required this.section});

  final ReferenceSection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = theme.textTheme.bodyLarge?.copyWith(color: AppColors.text);
    final rows = parseReferenceRows(section.body);
    final lines = section.lines;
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
              child: Text(context.l10n.trendsPage(p),
                  style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            ),
          const SizedBox(height: AppSpacing.xs),
          if (rows == null)
            for (final l in lines) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(l, style: body))
          else ...[
            // The header line, as written.
            if (lines.length > rows.length)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(lines.first, style: body?.copyWith(fontWeight: FontWeight.w600)),
              ),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text.rich(
                        TextSpan(children: [
                          if (r.code != null) TextSpan(text: '${r.code}  ', style: const TextStyle(fontWeight: FontWeight.w600)),
                          TextSpan(text: r.description),
                        ]),
                        style: body,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(child: Text(r.interval, style: body, textAlign: TextAlign.end)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
