import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_header.dart';
import '../../processing/application/cloud_consent_preference.dart';
import '../../../l10n/l10n.dart';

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

    final l = context.l10n;
    Widget line(String text) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(text, style: secondary),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l.cloudAiHeader),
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
                        l.cloudAiTitle,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                line(l.cloudAiWhat),
                line(l.cloudAiWhen),
                line(l.cloudAiSent),
                if (consent != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: consent.askEveryTime,
                    title: Text(l.cloudAiAskTitle),
                    subtitle: Text(l.cloudAiAskSubtitle),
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
