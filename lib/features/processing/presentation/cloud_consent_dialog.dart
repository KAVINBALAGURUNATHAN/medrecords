import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../application/document_processing_service.dart';
import '../../../core/widgets/motion.dart';

/// Explicit, per-document consent before anything leaves the device.
///
/// [input] says what will be sent: the extracted text ([characterCount]
/// characters) or the photo itself. Resolves to true only when the user
/// taps the send button. Cancel, back, and tapping outside all resolve to
/// false.
Future<bool> showCloudConsentDialog(
  BuildContext context, {
  required CloudInput input,
  int characterCount = 0,
}) async {
  final result = await showAppDialog<bool>(
    context: context,
    builder: (context) => _CloudConsentDialog(input: input, characterCount: characterCount),
  );
  return result ?? false;
}

class _CloudConsentDialog extends StatelessWidget {
  const _CloudConsentDialog({required this.input, required this.characterCount});

  final CloudInput input;
  final int characterCount;

  bool get _photo => input == CloudInput.image;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bodyStyle = theme.textTheme.bodyMedium;
    final count = _formatCount(characterCount);
    final l = context.l10n;

    Widget point(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(icon, size: 22, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: bodyStyle)),
            ],
          ),
        );

    return AlertDialog(
      icon: const ExcludeSemantics(
        child: Icon(AppIcons.cloudUpload, color: AppColors.primary),
      ),
      title: Text(_photo ? l.cloudConsentTitlePhoto : l.cloudConsentTitleText),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_photo)
              point(AppIcons.image, l.cloudConsentWhatPhoto)
            else
              point(AppIcons.notes, l.cloudConsentWhatText(count)),
            point(AppIcons.hospitalBuilding, l.cloudConsentWho),
            point(AppIcons.factCheck, _photo ? l.cloudConsentCheckPhoto : l.cloudConsentCheckText),
            point(AppIcons.description, l.cloudConsentOnlyThis),
            Text(
              l.cloudConsentCancelHint,
              style: bodyStyle?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          autofocus: true,
          style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        Tooltip(
          message: _photo ? l.cloudConsentSendPhotoTooltip : l.cloudConsentSendTextTooltip,
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(_photo ? l.cloudConsentSendPhoto : l.cloudConsentSendText),
          ),
        ),
      ],
    );
  }

  static String _formatCount(int n) {
    final digits = n.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
