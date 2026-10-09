import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../processing/application/cloud_consent_preference.dart';

/// Explanation of the optional "Read with cloud AI" step. Shown only in
/// builds where cloud reading is available. No API key is entered or
/// stored on the phone, and the app's cloud AI service chooses the AI
/// provider. The only setting: whether "Read handwriting with cloud AI"
/// asks before sending page pictures ([consent]; default: always ask).
class CloudAiSection extends StatefulWidget {
  const CloudAiSection({super.key, this.consent});

  final CloudConsentPreference? consent;

  @override
  State<CloudAiSection> createState() => _CloudAiSectionState();
}

class _CloudAiSectionState extends State<CloudAiSection> {
  @override
  void initState() {
    super.initState();
    widget.consent?.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final consent = widget.consent;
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
                  'It is used only when you tap “Read with cloud AI” (or “Read handwriting with '
                  'cloud AI”) on a document. Nothing is sent automatically.',
                ),
                line(
                  'What is sent: only the text read from the document on this phone, or, when '
                  'that text is unusable or the document looks handwritten or scanned, the photo '
                  'or pictures of its pages (up to 6). It goes to this app’s cloud AI '
                  'service, which passes it to an AI provider chosen by the app owner. '
                  'The app does not store it.',
                ),
                if (consent != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: consent.askEveryTime,
                    title: const Text('Ask before sending handwriting'),
                    subtitle: const Text(
                      'Show what will be sent and to whom before page pictures leave this phone (recommended).',
                    ),
                    onChanged: (v) async {
                      await consent.setAskEveryTime(v);
                      if (mounted) setState(() {});
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
