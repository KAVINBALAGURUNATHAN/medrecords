import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Explicit, per-document consent before any text leaves the device.
///
/// Resolves to true only when the user taps "Send text". Cancel, back,
/// and tapping outside all resolve to false.
Future<bool> showCloudConsentDialog(
  BuildContext context, {
  required int characterCount,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => _CloudConsentDialog(characterCount: characterCount),
  );
  return result ?? false;
}

class _CloudConsentDialog extends StatelessWidget {
  const _CloudConsentDialog({required this.characterCount});

  final int characterCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bodyStyle = theme.textTheme.bodyMedium;
    final count = _formatCount(characterCount);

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
        child: Icon(Icons.cloud_upload_outlined, color: AppColors.primary),
      ),
      title: const Text("Send this document's text to cloud AI?"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            point(
              Icons.notes_outlined,
              'What is sent: the text extracted from this document '
              '(about $count characters). The original file is not sent.',
            ),
            point(
              Icons.business_outlined,
              "Who receives it: Anthropic, through the Claude API, using "
              "your own API key. Usage may be billed to your Anthropic "
              "account.",
            ),
            point(
              Icons.fact_check_outlined,
              'The AI only suggests details. You still review and confirm '
              'everything before it is saved.',
            ),
            point(
              Icons.description_outlined,
              'This choice applies to this document only. You will be asked '
              'again for any other document.',
            ),
            Text(
              "If you don't want this document to leave your phone, "
              'tap Cancel.',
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
          child: const Text('Cancel'),
        ),
        Tooltip(
          message: "Send this document's extracted text to Anthropic",
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send text'),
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
