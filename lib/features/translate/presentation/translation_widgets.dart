import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../l10n/l10n.dart';
import '../../documents/domain/medical_document.dart';
import '../application/document_translation.dart';
import '../domain/medical_glossary.dart';

/// True when the app is shown in Tamil. Document data is only ever given
/// Tamil help then; English mode is unchanged.
bool isTamilUi(BuildContext context) => context.l10n.localeName == 'ta';

/// The glossary entry for a printed test name, in Tamil mode only.
GlossaryEntry? tamilEntryFor(BuildContext context, String printedName) {
  if (!isTamilUi(context)) return null;
  return _scope(context)?.glossary?.lookup(printedName);
}

// Null where no AppScope is installed (widget tests of single widgets).
AppScope? _scope(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>();

/// The Tamil name of a lab test, under the printed name (secondary style).
/// Tap opens [showGlossarySheet]. Nothing in English mode or for unknown
/// names. [interactive] false for places that are one big button already
/// (record cards): the name is then only shown.
class TamilTestName extends StatelessWidget {
  const TamilTestName({super.key, required this.printedName, this.interactive = true, this.maxLines});

  final String printedName;
  final bool interactive;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final entry = tamilEntryFor(context, printedName);
    if (entry == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final text = Text(
      entry.tamil,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
    );
    if (!interactive) return text;
    return Semantics(
      button: true,
      label: context.l10n.trGlossarySemantics(entry.tamil),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => showGlossarySheet(context, entry: entry, printedName: printedName),
        borderRadius: BorderRadius.circular(6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: text),
              const SizedBox(width: 4),
              const Icon(AppIcons.info, size: 16, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small sheet: the Tamil name, its plain Tamil meaning (what it
/// measures, no interpretation), and the name as printed on the report.
Future<void> showGlossarySheet(BuildContext context, {required GlossaryEntry entry, required String printedName}) =>
    showModalBottomSheet<void>(sheetAnimationStyle: AppMotion.sheetStyle, 
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        final l = context.l10n;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  entry.tamil,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.navy),
                ),
                Text(entry.key, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: AppSpacing.lg),
                Text(l.trMeaningTitle, style: AppTheme.fieldLabel),
                const SizedBox(height: AppSpacing.xs),
                Text(entry.meaning, style: theme.textTheme.bodyLarge),
                const SizedBox(height: AppSpacing.lg),
                Text(l.trNameOnReport(printedName.trim()), style: theme.textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.md),
                Text(l.trGlossaryNote, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
        );
      },
    );

/// One-time consent before the Tamil model is downloaded. True only when
/// the person taps Download.
Future<bool> showTamilModelConsentSheet(BuildContext context) async {
  final ok = await showModalBottomSheet<bool>(sheetAnimationStyle: AppMotion.sheetStyle, 
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      final l = context.l10n;
      final body = theme.textTheme.bodyLarge;
      Widget point(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(child: Icon(icon, size: 22, color: AppColors.primary)),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(text, style: body)),
          ],
        ),
      );
      // The explanation scrolls; the two buttons stay visible below it.
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l.trConsentTitle,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      point(AppIcons.download, l.trConsentSize),
                      point(AppIcons.phone, l.trConsentOnPhone),
                      point(AppIcons.translate, l.trConsentAccuracy),
                      point(AppIcons.delete, l.trConsentDelete),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: l.trConsentDownload,
                icon: AppIcons.download,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: AppSpacing.sm),
              SecondaryButton(label: l.trConsentNotNow, onPressed: () => Navigator.of(context).pop(false)),
            ],
          ),
        ),
      );
    },
  );
  return ok ?? false;
}

enum _Status { idle, downloading, translating, shown, unsafe, failed, downloadFailed }

/// Under free text from a document, in Tamil mode only: medical words with
/// their Tamil names (offline glossary), and a "Show in Tamil" button. The
/// machine translation appears BELOW the original (which stays), in a
/// separate labelled box. Nothing happens without a tap; the model is
/// downloaded only after the one-time consent.
class ShowInTamil extends StatefulWidget {
  const ShowInTamil({super.key, required this.text, this.document});

  final String text;

  /// For the names kept as written (its medicines, tests, doctor...).
  final MedicalDocument? document;

  @override
  State<ShowInTamil> createState() => _ShowInTamilState();
}

class _ShowInTamilState extends State<ShowInTamil> {
  _Status _status = _Status.idle;
  String? _translation;

  Future<void> _show(DocumentTranslation translation) async {
    await translation.refreshModelState();
    if (!mounted) return;
    if (translation.modelState != TamilModelState.ready) {
      final agreed = await showTamilModelConsentSheet(context);
      if (!agreed || !mounted) return;
      setState(() => _status = _Status.downloading);
      final ok = await translation.downloadModel();
      if (!mounted) return;
      if (!ok) {
        setState(() => _status = _Status.downloadFailed);
        return;
      }
    }
    setState(() => _status = _Status.translating);
    final outcome = await translation.translate(widget.text, document: widget.document);
    if (!mounted) return;
    setState(() {
      switch (outcome) {
        case Translated(:final text):
          _translation = text;
          _status = _Status.shown;
        case TranslationUnsafe():
          _status = _Status.unsafe;
        case TranslationFailed():
          _status = _Status.failed;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!isTamilUi(context) || widget.text.trim().isEmpty) return const SizedBox.shrink();
    final scope = _scope(context);
    final translation = scope?.translation;
    final glossary = scope?.glossary;
    final hits = glossary?.findTerms(widget.text) ?? const <GlossaryHit>[];
    if (translation == null && hits.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final l = context.l10n;
    final small = theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final busy = _status == _Status.downloading || _status == _Status.translating;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hits.isNotEmpty) ...[
            Text(l.trMedicalWords, style: small),
            const SizedBox(height: 2),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final h in hits)
                  ActionChip(
                    label: Text('${h.text} · ${h.entry.tamil}'),
                    onPressed: () => showGlossarySheet(context, entry: h.entry, printedName: h.text),
                  ),
              ],
            ),
          ],
          if (translation != null) ...[
            if (_status == _Status.shown && _translation != null) ...[
              const SizedBox(height: AppSpacing.sm),
              _TranslationBox(text: _translation!),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() => _status = _Status.idle),
                  child: Text(l.trHideTranslation),
                ),
              ),
            ] else if (busy) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(_status == _Status.downloading ? l.trDownloading : l.trTranslating, style: small),
              const SizedBox(height: AppSpacing.xs),
              const LinearProgressIndicator(),
            ] else ...[
              if (_status == _Status.unsafe || _status == _Status.failed || _status == _Status.downloadFailed)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ExcludeSemantics(child: Icon(AppIcons.info, size: 18, color: AppColors.errorStrong)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          switch (_status) {
                            _Status.unsafe => l.trUnsafe,
                            _Status.downloadFailed => l.trDownloadFailed,
                            _ => l.trFailed,
                          },
                          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.errorStrong),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_status != _Status.unsafe)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: const Icon(AppIcons.translate),
                    label: Text(l.trShowInTamil),
                    onPressed: () => _show(translation),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

/// The machine translation, set apart from the original and labelled.
class _TranslationBox extends StatelessWidget {
  const _TranslationBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return Container(
      key: const ValueKey('machine-translation'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(child: Icon(AppIcons.translate, size: 18, color: AppColors.navy)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l.trMachineLabel,
                  style: theme.textTheme.labelLarge?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(text, style: theme.textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(l.trKeptAsWritten, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

/// Settings → Language: whether the Tamil model is on the phone, and
/// Delete.
class TranslationModelTile extends StatefulWidget {
  const TranslationModelTile({super.key, required this.translation});

  final DocumentTranslation translation;

  @override
  State<TranslationModelTile> createState() => _TranslationModelTileState();
}

class _TranslationModelTileState extends State<TranslationModelTile> {
  @override
  void initState() {
    super.initState();
    widget.translation.refreshModelState();
  }

  Future<void> _delete() async {
    final l = context.l10n;
    final confirmed = await showConfirmationDialog(
      context,
      title: l.trModelDeleteTitle,
      message: l.trModelDeleteMessage,
      confirmLabel: l.trModelDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await widget.translation.deleteModel();
    messenger.showSnackBar(SnackBar(content: Text(ok ? currentL10n.trModelDeleted : currentL10n.trModelDeleteFailed)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.translation,
      builder: (context, _) {
        final l = context.l10n;
        final ready = widget.translation.modelState == TamilModelState.ready;
        return Card(
          child: ListTile(
            minTileHeight: 64,
            leading: const Icon(AppIcons.gTranslate, color: AppColors.primary),
            title: Text(l.trModelTitle, style: Theme.of(context).textTheme.titleMedium),
            subtitle: Text(ready ? l.trModelDownloaded : l.trModelNotDownloaded),
            trailing: ready ? TextButton(onPressed: _delete, child: Text(l.trModelDelete)) : null,
          ),
        );
      },
    );
  }
}
