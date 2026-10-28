import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../l10n/l10n.dart';
import '../../processing/domain/text_extraction.dart';

/// DEVELOPER VIEW (hidden developer options only): the text the app read
/// from a document, exactly as the extractor produced it, line-numbered,
/// with page starts and the lines OCR was unsure about marked. For fixing
/// extraction rules against real layouts.
///
/// Privacy: the text is shown only. It is never logged and never sent;
/// it reaches the clipboard only when "Copy all" is tapped.
class ReadTextScreen extends StatelessWidget {
  const ReadTextScreen({
    super.key,
    required this.text,
    this.method,
    this.quality,
    this.lowConfidenceLines = const {},
    this.pageStartLines = const [],
    this.pageCount,
    this.pagesProcessed,
    this.stored = false,
  });

  /// From a fresh reading (review screen).
  factory ReadTextScreen.fromExtraction(TextExtractionResult e) => ReadTextScreen(
        text: e.text,
        method: e.method,
        quality: e.quality,
        lowConfidenceLines: e.lowConfidenceLines,
        pageStartLines: e.pageStartLines,
        pageCount: e.pageCount,
        pagesProcessed: e.pagesProcessed,
      );

  final String text;
  final ExtractionMethod? method;

  /// 0-1, see [textQuality].
  final double? quality;
  final Set<String> lowConfidenceLines;

  /// 1-based line where each page starts; empty when unknown.
  final List<int> pageStartLines;
  final int? pageCount;
  final int? pagesProcessed;

  /// The text saved with a record (identifiers already removed).
  final bool stored;

  bool _unsure(String line) {
    final t = line.trim();
    if (t.isEmpty) return false;
    return lowConfidenceLines.any((l) {
      final u = l.trim();
      return u.isNotEmpty && (t.contains(u) || u.contains(t));
    });
  }

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final copied = context.l10n.devTextCopied;
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(copied)));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lines = text.isEmpty ? const <String>[] : text.split('\n');
    final unsure = [for (final line in lines) _unsure(line)];
    final unsureCount = unsure.where((u) => u).length;
    final pageOf = <int, int>{
      if (pageStartLines.length > 1)
        for (final (i, start) in pageStartLines.indexed) start: i + 1,
    };
    final digits = '${lines.length}'.length;
    return Scaffold(
      appBar: AppBar(title: Text(l.devReadTextTitle)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, AppSpacing.sm),
          child: SecondaryButton(
            key: const ValueKey('devCopyAll'),
            label: l.devCopyAll,
            icon: AppIcons.contentCopy,
            onPressed: text.isEmpty ? null : () => _copy(context),
          ),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xl),
        itemCount: lines.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) return _header(context, lines.length, unsureCount);
          final n = i;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (pageOf[n] case final page?) _PageMarker(l.devReadTextPage(page)),
              _Line(number: n, digits: digits, text: lines[n - 1], unsure: unsure[n - 1]),
            ],
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, int lineCount, int unsureCount) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final small = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final q = quality;
    final total = pageCount;
    final facts = [
      if (method case final m?) m == ExtractionMethod.ocr ? l.devReadTextMethodOcr : l.devReadTextMethodPdf,
      if (q != null) l.devReadTextQuality((q * 100).round()),
      if (total != null) l.devReadTextPages(pagesProcessed ?? total, total),
      l.devReadTextLines(lineCount),
      if (unsureCount > 0) l.devReadTextLowConfidence(unsureCount),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const ValueKey('devReadTextWarning'),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(color: AppColors.amberSoft, borderRadius: BorderRadius.circular(AppTheme.radius)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ExcludeSemantics(child: Icon(AppIcons.warning, color: AppColors.amber)),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    l.devReadTextWarning,
                    style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.amber, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (stored) Text(l.devReadTextStoredNote, style: small),
          for (final f in facts) Text(f, style: small),
          if (lineCount == 0) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(l.devReadTextEmpty, style: theme.textTheme.bodyLarge),
          ],
        ],
      ),
    );
  }
}

class _PageMarker extends StatelessWidget {
  const _PageMarker(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            const Expanded(child: Divider(color: AppColors.primary)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.primary),
              ),
            ),
            const Expanded(child: Divider(color: AppColors.primary)),
          ],
        ),
      );
}

class _Line extends StatelessWidget {
  const _Line({required this.number, required this.digits, required this.text, required this.unsure});

  final int number;
  final int digits;
  final String text;
  final bool unsure;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.text,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    return Container(
      key: unsure ? ValueKey('devUnsureLine$number') : null,
      color: unsure ? AppColors.amberSoft : null,
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(10) * digits + AppSpacing.xs,
            child: Text(
              '$number',
              textAlign: TextAlign.right,
              style: style?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(text, style: style)),
        ],
      ),
    );
  }
}
