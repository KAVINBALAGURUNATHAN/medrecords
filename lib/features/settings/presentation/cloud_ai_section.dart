import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';

/// Read-only explanation of the optional "Read with cloud AI" step. Shown
/// only in builds where cloud reading is available. There is nothing to
/// configure: no API key is entered or stored on the phone, and the app's
/// cloud AI service chooses the AI provider.
class CloudAiSection extends StatelessWidget {
  const CloudAiSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    Widget line(String text) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(text, style: secondary),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Cloud AI'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ExcludeSemantics(child: Icon(Icons.cloud_outlined, color: AppColors.primary)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Read with cloud AI (optional)',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                line(
                  'When the built-in reading misses details or a photo is hard to read, '
                  'you can ask a cloud AI to read that one document and suggest the details. '
                  'You still review and confirm everything before it is saved.',
                ),
                line(
                  'It is used only when you tap “Read with cloud AI” on a document and agree. '
                  'Nothing is sent automatically, and you are asked again for every document.',
                ),
                line(
                  'What is sent: only the text read from the document on this phone, or, when '
                  'that text is unusable, the photo itself. It goes to this app’s cloud AI '
                  'service, which passes it to an AI provider chosen by the app owner. '
                  'The app does not store it.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
