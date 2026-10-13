import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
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
    showModalBottomSheet<HandwritingConsent>(sheetAnimationStyle: AppMotion.sheetStyle, 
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
    final l = context.l10n;
    if (_photo) return l.handwritingWhatPhoto;
    final n = widget.pagesSent;
    final more = widget.totalPages > n ? ' ${l.handwritingOnlyFirstPages(n, widget.totalPages)}' : '';
    return '${l.handwritingWhatPages(n)}$more';
  }

  String get _who {
    final p = widget.provider;
    final l = context.l10n;
    return p == null ? l.handwritingWhoUnknown : l.handwritingWhoProvider(providerDisplayName(p));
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

    final l = context.l10n;
    final sendLabel = _photo ? l.cloudConsentSendPhoto : l.handwritingSendPages(widget.pagesSent);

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
                _photo ? l.cloudConsentTitlePhoto : l.handwritingTitlePages,
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 16),
            point(_photo ? AppIcons.image : AppIcons.collections, _what),
            point(AppIcons.hospitalBuilding, _who),
            point(
              AppIcons.factCheck,
              l.handwritingCheckEach,
            ),
            Text(
              l.cloudConsentCancelHint,
              style: body?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            RadioGroup<bool>(
              groupValue: _askEveryTime,
              onChanged: (v) => setState(() => _askEveryTime = v ?? true),
              child: Column(
                children: [
                  RadioListTile<bool>(
                    value: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.handwritingAlwaysAsk),
                    subtitle: Text(l.handwritingAlwaysAskHint),
                  ),
                  RadioListTile<bool>(
                    value: false,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.handwritingDontAsk),
                    subtitle: Text(l.handwritingDontAskHint(l.rvReadHandwriting)),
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
                    child: Text(l.cancel),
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
