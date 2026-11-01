import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../data/document_picker.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../domain/document_repository.dart';
import '../domain/medical_document.dart';
import '../../../l10n/l10n.dart';
import 'pages_screen.dart';
import 'review_document_screen.dart';

/// Add Medical Record: choose a source, pick the file, review, save.
/// The record is for the app's active person (the review screen asks
/// "Who is this for?" when everyone is shown). After saving, a message says
/// whose records it went to. Resolves to true if a record was saved.
Future<bool> startAddRecordFlow(BuildContext context) async {
  final scope = AppScope.of(context);
  final picker = scope.picker;
  final messenger = ScaffoldMessenger.of(context);
  final source = await showModalBottomSheet<DocumentSource>(sheetAnimationStyle: AppMotion.sheetStyle, 
    context: context,
    isScrollControlled: true,
    builder: (_) => _AddRecordSheet(canScan: picker.canScan),
  );
  if (source == null || !context.mounted) return false;

  while (true) {
    if (!context.mounted) return false;
    final List<PickedDocument> picked;
    final loading = _showPreparingOverlay(context);
    try {
      // Photos: one or several from the gallery; camera: the first page
      // (more are added on the pages screen).
      picked = source == DocumentSource.image
          ? await picker.pickImages()
          : [?await picker.pick(source)];
    } on UnsupportedDocumentFormatException {
      loading.remove();
      if (!context.mounted) return false;
      final retry = await showErrorDialog(
        context,
        title: context.l10n.addRecordImportFailed,
        message: context.l10n.addRecordUnsupportedFormat,
      );
      if (retry && context.mounted) continue;
      return false;
    } catch (e) {
      AppLogger.error('document_pick', e);
      loading.remove();
      if (!context.mounted) return false;
      final camera = source == DocumentSource.camera;
      final retry = await showErrorDialog(
        context,
        title: camera ? context.l10n.addRecordCameraFailed : context.l10n.addRecordImportFailed,
        message: camera
            ? context.l10n.addRecordCameraPermission
            : null,
      );
      if (retry && context.mounted) continue;
      return false;
    } finally {
      loading.remove();
    }

    if (picked.isEmpty || !context.mounted) return false;
    var pages = picked;
    // Several photos, or a camera scan (which can add pages): the pages
    // screen to order them and "Combine into one document" first.
    if (pages.length > 1 || source == DocumentSource.camera) {
      final combined = await Navigator.of(context).push<List<PickedDocument>>(
        MaterialPageRoute(fullscreenDialog: true, builder: (_) => PagesScreen(initial: pages, picker: picker)),
      );
      if (combined == null || combined.isEmpty || !context.mounted) return false;
      pages = combined;
    }
    List<PickedDocument>? separate;
    MedicalDocument? record;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ReviewDocumentScreen(
          document: pages.first,
          morePages: pages.sublist(1),
          initialPerson: scope.activePerson.value,
          onSaved: (d) => record = d,
          onSaveSeparately: (p) => separate = p,
        ),
      ),
    );
    if (saved == true) {
      final l = currentL10n;
      final message = await savedToMessageFor(scope, record?.personId, l);
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
    if (separate case final list? when context.mounted) return _reviewSeparately(context, list);
    return saved ?? false;
  }
}

/// "Save as separate documents": each page is reviewed and saved as its
/// own record, in order. The picked files are cleaned up once all are done.
Future<bool> _reviewSeparately(BuildContext context, List<PickedDocument> pages) async {
  final scope = AppScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  var any = false;
  try {
    for (final (i, page) in pages.indexed) {
      if (!context.mounted) break;
      messenger.showSnackBar(SnackBar(content: Text(context.l10n.pagesSeparateProgress(i + 1, pages.length))));
      MedicalDocument? record;
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => ReviewDocumentScreen(
            document: page,
            initialPerson: scope.activePerson.value,
            onSaved: (d) => record = d,
            discardOnClose: false,
          ),
        ),
      );
      if (saved == true) {
        any = true;
        final message = await savedToMessageFor(scope, record?.personId, currentL10n);
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    }
  } finally {
    for (final p in pages) {
      await scope.picker.discard(p);
    }
  }
  return any;
}

/// Blocks input and shows progress while the picker copies the file or the
/// camera processes the photo. The system picker opens on top of it, so the
/// user sees it as soon as they return. [_Overlay.remove] is idempotent.
_Overlay _showPreparingOverlay(BuildContext context) {
  final entry = OverlayEntry(
    builder: (context) => Stack(
      children: [
        const ModalBarrier(dismissible: false, color: Colors.black26),
        Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(context.l10n.addRecordPreparing),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entry);
  return _Overlay(entry);
}

class _Overlay {
  _Overlay(this._entry);

  final OverlayEntry _entry;
  bool _removed = false;

  void remove() {
    if (_removed) return;
    _removed = true;
    _entry.remove();
  }
}

class _AddRecordSheet extends StatelessWidget {
  const _AddRecordSheet({required this.canScan});

  final bool canScan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                context.l10n.addRecordTitle,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.addRecordWhere,
              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            if (canScan)
              _SourceOption(
                source: DocumentSource.camera,
                icon: AppIcons.photoCamera,
                title: context.l10n.addRecordScanCamera,
                subtitle: context.l10n.addRecordScanCameraHint,
              ),
            _SourceOption(
              source: DocumentSource.pdf,
              icon: AppIcons.pictureAsPdf,
              title: context.l10n.addRecordChoosePdf,
              subtitle: context.l10n.addRecordChoosePdfHint,
            ),
            _SourceOption(
              source: DocumentSource.image,
              icon: AppIcons.photoLibrary,
              title: context.l10n.addRecordChoosePhoto,
              subtitle: context.l10n.addRecordChoosePhotoHint,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const ExcludeSemantics(
                  child: Icon(AppIcons.lock, size: 16, color: AppColors.textSecondary),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    context.l10n.addRecordPrivateCopy,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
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

/// One large, easy-to-hit choice: icon, title and a one-line hint.
class _SourceOption extends StatelessWidget {
  const _SourceOption({
    required this.source,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final DocumentSource source;
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.pop(context, source),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 80),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ExcludeSemantics(child: Icon(icon, color: AppColors.primary, size: 28)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const ExcludeSemantics(child: Icon(AppIcons.chevronRight, color: AppColors.primary)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
