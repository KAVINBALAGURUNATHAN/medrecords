import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../application/document_processing_service.dart';
import '../domain/cloud_document_reader.dart' show providerDisplayName;

/// The person's answer on the handwriting consent sheet.
class HandwritingConsent {
  const HandwritingConsent({required this.askEveryTime});

  /// false = "Don't ask again on this phone".
  final bool askEveryTime;
}

/// Consent before page images of ONE document leave the phone for cloud AI.
///
/// Says what is sent ([input]: the photo, or [pagesSent] of [totalPages]
/// rendered pages), to whom (this app's server, then the AI provider it is
/// set up with: [provider], e.g. "gemini"; or "an AI provider chosen by the
/// app owner" when unknown), that the server keeps nothing, and that every
/// value must be checked. Offers "Always ask" (default) or "Don't ask
/// again on this phone".
///
/// Resolves to null unless the person taps the send button.
Future<HandwritingConsent?> showHandwritingConsentSheet(
  BuildContext context, {
  required CloudInput input,
  int pagesSent = 1,
  int totalPages = 1,
  String? provider,
}) =>
    showModalBottomSheet<HandwritingConsent>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _HandwritingConsentSheet(
        input: input,
        pagesSent: pagesSent,
        totalPages: totalPages,
        provider: provider,
      ),
    );

class _HandwritingConsentSheet extends StatefulWidget {
  const _HandwritingConsentSheet({
    required this.input,
    required this.pagesSent,
    required this.totalPages,
    required this.provider,
  });

  final CloudInput input;
  final int pagesSent;
  final int totalPages;
  final String? provider;

  @override
  State<_HandwritingConsentSheet> createState() => _HandwritingConsentSheetState();
}

class _HandwritingConsentSheetState extends State<_HandwritingConsentSheet> {
  bool _askEveryTime = true;

  bool get _photo => widget.input == CloudInput.image;

  String get _what {
    if (_photo) {
      return 'What is sent: the photo of this document itself, so the handwriting '
          'can be read. Nothing else from your records.';
    }
    final n = widget.pagesSent;
    final pages = n == 1 ? 'a picture of the page' : 'pictures of the $n pages';
    final more = widget.totalPages > n
        ? ' Only the first $n of ${widget.totalPages} pages are sent; check the rest yourself.'
        : '';
    return 'What is sent: $pages of this document, so the handwriting can be read. '
        'Nothing else from your records.$more';
  }

  String get _who {
    final p = widget.provider;
    final provider = p == null
        ? 'an AI provider chosen by the app owner'
        : 'the AI provider it is set up with (${providerDisplayName(p)})';
    return "Who receives it: your app's server, which passes it to $provider to read it. "
        'The server does not store it.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = theme.textTheme.bodyMedium;

    Widget point(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 22, color: AppColors.primary)),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: body)),
            ],
          ),
        );

    final sendLabel = _photo
        ? 'Send photo'
        : widget.pagesSent == 1
            ? 'Send page'
            : 'Send ${widget.pagesSent} pages';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                _photo ? 'Send this photo to cloud AI?' : 'Send these pages to cloud AI?',
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 16),
            point(_photo ? Icons.image_outlined : Icons.collections_outlined, _what),
            point(Icons.business_outlined, _who),
            point(
              Icons.fact_check_outlined,
              'The AI only suggests what it reads. Each value stays marked "Check this" '
              'until you compare it with the original and confirm it. Nothing is saved until you do.',
            ),
            Text(
              "If you don't want this document to leave your phone, tap Cancel.",
              style: body?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            RadioGroup<bool>(
              groupValue: _askEveryTime,
              onChanged: (v) => setState(() => _askEveryTime = v ?? true),
              child: const Column(
                children: [
                  RadioListTile<bool>(
                    value: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text('Always ask'),
                    subtitle: Text('Show this before sending each document (recommended)'),
                  ),
                  RadioListTile<bool>(
                    value: false,
                    contentPadding: EdgeInsets.zero,
                    title: Text("Don't ask again on this phone"),
                    subtitle: Text('Send when you tap "Read handwriting with cloud AI"'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    autofocus: true,
                    style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                    onPressed: () => Navigator.pop(context, HandwritingConsent(askEveryTime: _askEveryTime)),
                    child: Text(sendLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
