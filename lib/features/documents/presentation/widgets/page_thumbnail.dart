import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../app_scope.dart';
import '../../../../core/security/app_logger.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/icon_well.dart';
import '../../domain/document_pages.dart';

/// A small picture of page 1 of a photo record, in place of the type icon.
/// The page is decrypted in memory only (never written anywhere), shrunk
/// for display, and the last few are kept so scrolling stays smooth. Shows
/// [icon] while loading, for a PDF, or when the page cannot be read.
class PageThumbnail extends StatefulWidget {
  const PageThumbnail({super.key, required this.documentId, required this.icon, this.revision});

  final int documentId;
  final IconData icon;

  /// Changes when page 1 may have changed (reordered or combined).
  final Object? revision;

  static const _keep = 16;
  static final _cache = <(int, Object?), Uint8List>{};

  /// Forgets cached pictures (tests; after a restore).
  static void clearCache() => _cache.clear();

  @override
  State<PageThumbnail> createState() => _PageThumbnailState();
}

class _PageThumbnailState extends State<PageThumbnail> {
  Uint8List? _bytes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(PageThumbnail old) {
    super.didUpdateWidget(old);
    if (old.documentId != widget.documentId || old.revision != widget.revision) _load();
  }

  Future<void> _load() async {
    final key = (widget.documentId, widget.revision);
    final cached = PageThumbnail._cache.remove(key);
    if (cached != null) {
      PageThumbnail._cache[key] = cached;
      _bytes = cached;
      return;
    }
    final repo = AppScope.of(context).documents;
    if (repo is! DocumentPagesRepository) return;
    try {
      final bytes = await (repo as DocumentPagesRepository).firstPageImage(widget.documentId);
      if (bytes == null) return;
      PageThumbnail._cache[key] = bytes;
      while (PageThumbnail._cache.length > PageThumbnail._keep) {
        PageThumbnail._cache.remove(PageThumbnail._cache.keys.first);
      }
      if (mounted && key == (widget.documentId, widget.revision)) setState(() => _bytes = bytes);
    } catch (e) {
      AppLogger.error('page_thumbnail', e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes == null) return IconWell(icon: widget.icon);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 40,
          height: 52,
          color: AppColors.lightBlue,
          child: Image(
            image: ResizeImage(MemoryImage(bytes), width: (40 * dpr).round(), allowUpscaling: false),
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => IconWell(icon: widget.icon),
          ),
        ),
      ),
    );
  }
}
