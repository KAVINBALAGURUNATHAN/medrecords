import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Heading above a group of content, e.g. "Test results": 20sp bold navy,
/// sentence case, no decoration, so it stands clearly apart from content.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.trailing});

  final String text;

  /// Optional small action at the end of the line (e.g. a text button).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final title = Semantics(header: true, child: Text(text, style: AppTheme.sectionTitle));
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: trailing == null
          ? Row(children: [Expanded(child: title)])
          // The action sits at the end of the line, or moves below the title
          // when both do not fit (long Tamil text, large text sizes).
          : Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [title, trailing!],
            ),
    );
  }
}
