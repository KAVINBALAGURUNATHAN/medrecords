import 'package:flutter/material.dart';
import '../../l10n/l10n.dart';

/// A selectable filter option. Selection is shown with a checkmark as well
/// as colour, so it does not rely on colour alone.
class OptionChip extends StatelessWidget {
  const OptionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      avatar: (icon == null || selected) ? null : Icon(icon, size: 18),
      selected: selected,
      showCheckmark: true,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onSelected: (_) => onSelected(),
    );
  }
}

/// An active filter shown above a list, removable with one tap.
class ActiveFilterChip extends StatelessWidget {
  const ActiveFilterChip({super.key, required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return InputChip(
      label: Text(label),
      onDeleted: onRemove,
      deleteButtonTooltipMessage: context.l10n.removeFilter(label),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}
