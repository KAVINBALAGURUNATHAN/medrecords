import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// An icon on a small soft-tinted rounded square: the leading mark of cards
/// and rows (record type, appointment, setting). Decorative; the words next
/// to it carry the meaning.
class IconWell extends StatelessWidget {
  const IconWell({
    super.key,
    required this.icon,
    this.color = AppColors.primary,
    this.background = AppColors.lightBlue,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(size * 0.3)),
        alignment: Alignment.center,
        child: Icon(icon, size: size * 0.55, color: color),
      ),
    );
  }
}
