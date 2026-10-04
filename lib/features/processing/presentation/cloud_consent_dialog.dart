import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../application/document_processing_service.dart';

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
  final result = await showDialog<bool>(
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
      title: Text(_photo ? 'Send this photo to cloud AI?' : "Send this document's text to cloud AI?"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_photo)
              point(
                Icons.image_outlined,
                'What is sent: the photo of this document itself, because its '
                'text could not be read well on this phone.',
              )
            else
              point(
                Icons.notes_outlined,
                'What is sent: only the text extracted from this document '
                '(about $count characters). The original file is not sent.',
              ),
            point(
              Icons.business_outlined,
              "Who receives it: this app's cloud AI service, which passes it "
              'to an AI provider chosen by the app owner to read it. The app '
              'does not store it.',
            ),
            point(
              Icons.fact_check_outlined,
              _photo
                  ? 'The AI only suggests details, and each one must be checked '
                      'against the original. You review and confirm everything '
                      'before it is saved.'
                  : 'The AI only suggests details, and only details written in '
                      'the text are kept. You review and confirm everything '
                      'before it is saved.',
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
          message: _photo
              ? "Send this document's photo to the app's cloud AI service"
              : "Send this document's extracted text to the app's cloud AI service",
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(_photo ? 'Send photo' : 'Send text'),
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
