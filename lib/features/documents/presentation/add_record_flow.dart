import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../data/document_picker.dart';
import '../domain/document_repository.dart';
import 'review_document_screen.dart';

/// Add Medical Record: choose a source, pick the file, review, save.
/// Resolves to true if a record was saved.
Future<bool> startAddRecordFlow(BuildContext context) async {
  final picker = AppScope.of(context).picker;
  final source = await showModalBottomSheet<DocumentSource>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _AddRecordSheet(canScan: picker.canScan),
  );
  if (source == null || !context.mounted) return false;

  while (true) {
    if (!context.mounted) return false;
    final PickedDocument? picked;
    final loading = _showPreparingOverlay(context);
    try {
      picked = await picker.pick(source);
    } on UnsupportedDocumentFormatException {
      loading.remove();
      if (!context.mounted) return false;
      final retry = await showErrorDialog(
        context,
        title: 'Unable to import this file.',
        message: 'Only PDF files and images (JPG, PNG or WebP) are supported.',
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
        title: camera ? 'Unable to open the camera.' : 'Unable to import this file.',
        message: camera
            ? 'Check that camera access is allowed for this app in your device settings.'
            : null,
      );
      if (retry && context.mounted) continue;
      return false;
    } finally {
      loading.remove();
    }

    if (picked == null || !context.mounted) return false;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ReviewDocumentScreen(document: picked!),
      ),
    );
    return saved ?? false;
  }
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
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Preparing document…'),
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
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Add Medical Record',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 16),
            if (canScan)
              const _SourceOption(
                source: DocumentSource.camera,
                icon: Icons.photo_camera_outlined,
                title: 'Scan Document',
                subtitle: 'Take a photo with your camera',
              ),
            const _SourceOption(
              source: DocumentSource.pdf,
              icon: Icons.picture_as_pdf_outlined,
              title: 'Choose PDF',
              subtitle: 'From your files',
            ),
            const _SourceOption(
              source: DocumentSource.image,
              icon: Icons.image_outlined,
              title: 'Choose Image',
              subtitle: 'JPG, PNG or WebP',
            ),
            const SizedBox(height: 16),
            Text(
              'A copy is saved in this app’s private storage on this device.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: const BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          minVerticalPadding: 16,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.lightBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: AppColors.navy,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right, color: AppColors.primary),
          onTap: () => Navigator.pop(context, source),
        ),
      ),
    );
  }
}
