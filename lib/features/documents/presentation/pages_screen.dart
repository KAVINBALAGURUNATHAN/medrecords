import 'package:flutter/material.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../data/document_picker.dart';
import '../domain/document_repository.dart';

/// The photos picked for one record, before anything is read or saved:
/// thumbnails in page order, move up / down, remove, add more (camera or
/// gallery), then "Combine into one document". Pops with the pages in
/// order, or null when the user goes back (the pages are then discarded).
class PagesScreen extends StatefulWidget {
  const PagesScreen({super.key, required this.initial, required this.picker});

  final List<PickedDocument> initial;
  final DocumentPicker picker;

  @override
  State<PagesScreen> createState() => _PagesScreenState();
}

class _PagesScreenState extends State<PagesScreen> {
  late final List<PickedDocument> _pages = [...widget.initial];
  bool _busy = false;
  bool _returned = false;

  @override
  void dispose() {
    // Went back: none of the pages will be used.
    if (!_returned) {
      for (final p in _pages) {
        widget.picker.discard(p);
      }
    }
    super.dispose();
  }

  void _move(int from, int to) => setState(() => _pages.insert(to, _pages.removeAt(from)));

  void _remove(int i) {
    final removed = _pages.removeAt(i);
    setState(() {});
    // Only camera photos are deleted now: gallery picks share the picker
    // cache with the pages that stay (cleared once the record is done).
    widget.picker.discardIfOwned(removed);
  }

  Future<void> _add(DocumentSource source) async {
    setState(() => _busy = true);
    try {
      if (source == DocumentSource.camera) {
        final p = await widget.picker.pick(DocumentSource.camera);
        if (p != null) _pages.add(p);
      } else {
        _pages.addAll(await widget.picker.pickImages());
      }
    } on UnsupportedDocumentFormatException {
      if (mounted) _snack(context.l10n.addRecordUnsupportedFormat);
    } catch (e) {
      AppLogger.error('document_pick_page', e);
      if (mounted) {
        _snack(source == DocumentSource.camera ? context.l10n.addRecordCameraFailed : context.l10n.addRecordImportFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.pagesTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(l.pagesHint, style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          for (final (i, page) in _pages.indexed)
            Padding(
              key: ObjectKey(page),
              padding: const EdgeInsets.only(bottom: 12),
              child: _PageTile(
                number: i + 1,
                image: widget.picker.imagePreview(page),
                onUp: i == 0 || _busy ? null : () => _move(i, i - 1),
                onDown: i == _pages.length - 1 || _busy ? null : () => _move(i, i + 1),
                onRemove: _busy ? null : () => _remove(i),
              ),
            ),
          const SizedBox(height: 4),
          if (widget.picker.canScan)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton.icon(
                onPressed: _busy ? null : () => _add(DocumentSource.camera),
                icon: const Icon(AppIcons.photoCamera),
                label: Text(l.pagesAddCamera),
              ),
            ),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _add(DocumentSource.image),
            icon: const Icon(AppIcons.photoLibrary),
            label: Text(l.pagesAddGallery),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _pages.isEmpty || _busy
                ? null
                : () {
                    _returned = true;
                    Navigator.pop(context, List.of(_pages));
                  },
            icon: const Icon(AppIcons.callMerge),
            label: Text(l.pagesCombine),
          ),
        ),
      ),
    );
  }
}

class _PageTile extends StatelessWidget {
  const _PageTile({
    required this.number,
    required this.image,
    required this.onUp,
    required this.onDown,
    required this.onRemove,
  });

  final int number;
  final ImageProvider image;
  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            image: true,
            label: l.pagesPageN(number),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 72,
                height: 96,
                child: ExcludeSemantics(
                  child: Image(
                    image: image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Center(child: Icon(AppIcons.image, color: AppColors.primary)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(
                    l.pagesPageN(number),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w600),
                  ),
                ),
                Wrap(
                  children: [
                    IconButton(
                      onPressed: onUp,
                      tooltip: l.pagesMoveUp(number),
                      icon: const Icon(AppIcons.arrowUpward),
                    ),
                    IconButton(
                      onPressed: onDown,
                      tooltip: l.pagesMoveDown(number),
                      icon: const Icon(AppIcons.arrowDownward),
                    ),
                    IconButton(
                      onPressed: onRemove,
                      tooltip: l.pagesRemove(number),
                      icon: const Icon(AppIcons.delete, color: AppColors.error),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
