import '../../../core/config/app_features.dart';
import '../domain/document_pages.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../data/document_picker.dart';
import '../../people/presentation/active_person_widgets.dart';
import '../../people/domain/patient_identity.dart';
import '../domain/document_repository.dart';
import '../domain/document_type.dart';
import '../domain/medical_details.dart';
import '../domain/medical_document.dart';
import '../domain/verification_status.dart';
import '../../../l10n/l10n.dart';
import 'document_details_screen.dart';
import 'pages_screen.dart';
import 'review_document_screen.dart';

/// Add Medical Record: choose a source and pick the file. One file is stored
/// at once and its record offers Analyze; several pages go through review
/// first. The record is for the app's active person (review asks "Who is
/// this for?" when everyone is shown). After saving, a message says whose
/// records it went to. Resolves to true if a record was saved.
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
    // Nothing is read: the pages are stored as one record, and the list shows it.
    if (AppFeatures.fileOnlyRecords) return await storeRecordFile(context, pages) != null;
    // One file: stored now; the record then offers Analyze. Several pages are
    // read straight away, because repeated pages and pages of different
    // documents can only be sorted out before they are stored together.
    if (pages.length == 1) {
      final stored = await storeRecordFile(context, pages);
      if (stored == null) return false;
      // Opened at once: the record list may be showing categories, where a
      // new record would be out of sight, and its Analyze action with it.
      if (context.mounted) {
        await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DocumentDetailsScreen(document: stored)));
      }
      return true;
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

/// Stores [pages] encrypted as one record with no details yet. File-only: it
/// is ALWAYS saved Unassigned; the app's selected (active) person is never
/// used as whose record it is. Once the printed patient name is read in the
/// background, the record asks the user to confirm the family member
/// (nothing is assigned without that tap). Otherwise (the older flow): for
/// the active person, with the real check at Analyze against the name read
/// from the document. [announce] says where it was saved. The temporary
/// copies are discarded.
Future<MedicalDocument?> storeRecordFile(BuildContext context, List<PickedDocument> pages, {bool announce = true}) async {
  final scope = AppScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final int? personId = AppFeatures.fileOnlyRecords ? null : scope.activePerson.value.personId;
  var shared = false;
  try {
    while (true) {
      try {
        final processing = scope.processing;
        final hashes = processing == null ? const <String>[] : [for (final p in pages) await processing.fingerprint(p.path)];
        final hash = hashes.isEmpty ? null : (hashes.length == 1 ? hashes.single : combinedPagesHash(hashes));
        final documents = scope.documents;
        final metadata = NewDocumentMetadata(
            type: DocumentType.other,
            title: DocumentType.other.label,
            extractionSource: ExtractionSource.manual,
            contentHash: hash,
            personId: personId,
            identity: IdentityResolution(
              personId == null ? IdentityDecision.autoUnassigned : IdentityDecision.manualEntry,
              personId: personId,
            ),
            sharedFileConfirmed: shared,
            // File-only: waits for background reading of its type and date.
            verificationStatus: AppFeatures.fileOnlyRecords ? DocumentVerificationStatus.pending : null,
        );
        final saved = pages.length > 1 && documents is DocumentPagesRepository
            ? await (documents as DocumentPagesRepository).importPages(
                pages: [
                  for (final (i, p) in pages.indexed)
                    NewPage(sourcePath: p.path, contentHash: i < hashes.length ? hashes[i] : null),
                ],
                metadata: metadata,
              )
            : await documents.importDocument(sourcePath: pages.first.path, metadata: metadata);
        // Type and date are read in the background (once agreed).
        if (AppFeatures.fileOnlyRecords) unawaited(scope.documentReading?.run());
        if (announce) {
          final l = currentL10n;
          final message = await savedToMessageFor(scope, saved.personId, l);
          messenger.showSnackBar(
            SnackBar(content: Text(AppFeatures.fileOnlyRecords ? l.foSavedUnassigned : '$message ${l.anzSavedHint}')),
          );
        }
        return saved;
      } on DuplicateDocumentException catch (e) {
        if (!context.mounted) return null;
        if (e.samePerson) {
          await showErrorDialog(context, title: context.l10n.dupAlreadySavedTitle, canRetry: false);
          return null;
        }
        shared = await showConfirmationDialog(
          context,
          title: context.l10n.rvDuplicateTitle,
          message: context.l10n.anzSavedForOther,
          confirmLabel: context.l10n.rvAddAnyway,
        );
        if (!shared) return null;
      } on UnsupportedDocumentFormatException {
        if (!context.mounted) return null;
        await showErrorDialog(
          context,
          title: context.l10n.addRecordImportFailed,
          message: context.l10n.addRecordUnsupportedFormat,
          canRetry: false,
        );
        return null;
      } catch (e) {
        AppLogger.error('document_store', e);
        if (!context.mounted) return null;
        final retry = await showErrorDialog(
          context,
          title: context.l10n.addRecordImportFailed,
          message: e is FileSystemException ? context.l10n.rvSaveStorageFailed : context.l10n.rvNotSavedTryAgain,
        );
        if (!retry) return null;
      }
    }
  } finally {
    for (final p in pages) {
      await scope.picker.discard(p);
    }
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
