import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// One tab of [AppNavigationBar].
@immutable
class AppNavDestination {
  const AppNavDestination({required this.icon, required this.label, this.tooltip});

  final IconData icon;
  final String label;

  /// Full name for screen readers when [label] is shortened ("Visits").
  final String? tooltip;
}

/// The bottom navigation: a white bar on a hairline. The selected tab has a
/// soft blue pill behind its icon, the icon filled and the label bold, so
/// the selection never depends on colour alone.
///
/// Labels stay on one line in every language: a long Tamil word is scaled
/// down a little to fit its tab instead of breaking mid-word. Text scaling
/// is honoured up to 1.3x here (the bar must stay a bar); the screens above
/// scale fully.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const maxTextScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(textScaler: media.textScaler.clamp(maxScaleFactor: maxTextScale)),
      child: Material(
        color: AppColors.card,
        child: DecoratedBox(
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.hairline))),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
              child: Row(
                children: [
                  for (final (i, d) in destinations.indexed)
                    Expanded(
                      child: _NavItem(destination: d, selected: i == selectedIndex, onTap: () => onSelected(i)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.destination, required this.selected, required this.onTap});

  final AppNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = destination;
    final color = selected ? AppColors.primary : AppColors.textSecondary;
    final label = Text(
      d.label,
      maxLines: 1,
      softWrap: false,
      style: theme.textTheme.labelMedium?.copyWith(
        fontSize: 14,
        height: 1.2,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? AppColors.navy : AppColors.textSecondary,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: d.tooltip ?? d.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(16),
        splashFactory: NoSplash.splashFactory,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Tab switches are instant; only the pill eases in (150ms).
              AnimatedContainer(
                duration: AppMotion.tab,
                curve: AppMotion.enter,
                width: 56,
                height: 32,
                decoration: BoxDecoration(
                  color: selected ? AppColors.lightBlue : AppColors.lightBlue.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Icon(d.icon, size: 24, color: color, fill: selected ? 1 : 0),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(fit: BoxFit.scaleDown, child: label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
