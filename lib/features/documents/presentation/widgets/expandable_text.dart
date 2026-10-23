import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/l10n.dart';

/// Long text shown as a preview of [maxLines] lines with "Show more" /
/// "Show less" (48dp). Short text is shown whole, with no button. The full
/// text is always in the widget (screen readers read all of it); only the
/// visible lines change. With reduced motion the size changes at once.
class ExpandableText extends StatefulWidget {
  const ExpandableText(this.text, {super.key, this.style, this.maxLines = 4});

  final String text;
  final TextStyle? style;
  final int maxLines;

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style ?? Theme.of(context).textTheme.bodyLarge);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: widget.maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        if (!long) return Text(widget.text, style: style);
        final l = context.l10n;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.small,
              curve: AppMotion.enter,
              alignment: Alignment.topCenter,
              child: Text(
                widget.text,
                style: style,
                maxLines: _expanded ? null : widget.maxLines,
                overflow: _expanded ? null : TextOverflow.ellipsis,
              ),
            ),
            Semantics(
              expanded: _expanded,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                ),
                onPressed: () => setState(() => _expanded = !_expanded),
                icon: Icon(_expanded ? AppIcons.expandLess : AppIcons.expandMore),
                label: Text(_expanded ? l.detShowLess : l.detShowMore),
              ),
            ),
          ],
        );
      },
    );
  }
}
