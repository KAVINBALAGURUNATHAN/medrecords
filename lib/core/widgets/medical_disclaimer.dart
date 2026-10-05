import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

const medicalDisclaimerText = 'Not medical advice — check with your doctor.';

/// A quiet one-line reminder that the app only shows what documents say.
/// Never blocks anything; wraps at large text sizes.
class MedicalDisclaimer extends StatelessWidget {
  const MedicalDisclaimer({super.key, this.padding = const EdgeInsets.symmetric(vertical: 8)});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ExcludeSemantics(child: Icon(Icons.info_outline, size: 16, color: AppColors.textSecondary)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              medicalDisclaimerText,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
