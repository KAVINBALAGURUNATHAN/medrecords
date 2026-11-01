import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/states.dart';
import '../../../l10n/l10n.dart';
import '../domain/document_pages.dart';
import '../domain/medical_document.dart';
import 'document_viewer_screen.dart' show imageMaxScale, imageMinScale;

/// All pages of a record made of several files: swipe between pages, pinch
/// to zoom, rotate a page (the rotation is saved; the file is never
/// changed), go to the previous / next page, and change the page order.
/// Each page is decrypted in memory only when shown.
class PagesViewer extends StatefulWidget {
  const PagesViewer({super.key, required this.document, this.initialPage = 0});

  final MedicalDocument document;

  /// 0-based page to open on.
  final int initialPage;

  @override
  State<PagesViewer> createState() => _PagesViewerState();
}

class _PagesViewerState extends State<PagesViewer> {
  late final List<DocumentPage> _pages = [...widget.document.allPages];
  late final _controller = PageController(initialPage: widget.initialPage.clamp(0, _pages.length - 1));
  late int _index = widget.initialPage.clamp(0, _pages.length - 1);
  final _bytes = <String, Future<Uint8List>>{};
  bool _reordering = false;

  DocumentPagesRepository? get _repo {
    final r = AppScope.of(context).documents;
    return r is DocumentPagesRepository ? r as DocumentPagesRepository : null;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<Uint8List> _load(DocumentPage page) => _bytes[page.fileRef] ??= () async {
        final repo = _repo;
        if (repo == null) throw StateError('No page storage');
        return repo.readPage(page);
      }()
          .catchError((Object e) {
        AppLogger.error('document_open', e);
        throw e;
      });

  void _go(int i) => _controller.animateToPage(i, duration: AppMotion.page, curve: Curves.easeOutCubic);

  Future<void> _rotate() async {
    final page = _pages[_index];
    final turns = (page.rotation + 1) % 4;
    setState(() => _pages[_index] = DocumentPage(
          id: page.id,
          position: page.position,
          fileRef: page.fileRef,
          kind: page.kind,
          rotation: turns,
          contentHash: page.contentHash,
        ));
    final id = page.id;
    if (id == null) return;
    try {
      await _repo?.setPageRotation(id, turns);
    } catch (e) {
      AppLogger.error('page_rotate', e);
    }
  }

  Future<void> _saveOrder() async {
    final ids = [for (final p in _pages) p.id];
    setState(() => _reordering = false);
    if (ids.contains(null)) return;
    try {
      await _repo?.reorderPages(widget.document.id, ids.cast<int>());
    } catch (e) {
      AppLogger.error('page_reorder', e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final total = _pages.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(_reordering ? l.pagesReorder : l.pagesPageOf(_index + 1, total), overflow: TextOverflow.ellipsis),
        actions: [
          if (_reordering)
            TextButton(onPressed: _saveOrder, child: Text(l.pagesReorderDone))
          else ...[
            IconButton(onPressed: _rotate, tooltip: l.pagesRotate, icon: const Icon(AppIcons.rotateRight)),
            if (total > 1)
              IconButton(
                onPressed: () => setState(() => _reordering = true),
                tooltip: l.pagesReorder,
                icon: const Icon(AppIcons.swapVert),
              ),
          ],
        ],
      ),
      body: _reordering ? _orderList(context) : _pager(context),
      bottomNavigationBar: _reordering || total < 2
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _index == 0 ? null : () => _go(_index - 1),
                      tooltip: l.pagesPrevious,
                      icon: const Icon(AppIcons.chevronLeft),
                    ),
                    Expanded(
                      child: Text(
                        l.pagesPageOf(_index + 1, total),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: _index >= total - 1 ? null : () => _go(_index + 1),
                      tooltip: l.pagesNext,
                      icon: const Icon(AppIcons.chevronRight),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _pager(BuildContext context) => PageView.builder(
        controller: _controller,
        itemCount: _pages.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (context, i) {
          final page = _pages[i];
          return FutureBuilder<Uint8List>(
            future: _load(page),
            builder: (context, snapshot) {
              if (snapshot.hasError) return ErrorState(message: context.l10n.pagesOpenFailed);
              if (!snapshot.hasData) return LoadingState(message: context.l10n.viewerOpening);
              final bytes = snapshot.data!;
              if (page.kind == DocumentFileKind.pdf) {
                return PdfViewer.data(
                  bytes,
                  sourceName: 'page-${page.fileRef}',
                  params: const PdfViewerParams(backgroundColor: AppColors.background),
                );
              }
              return InteractiveViewer(
                minScale: imageMinScale,
                maxScale: imageMaxScale,
                child: Center(
                  child: RotatedBox(
                    quarterTurns: page.rotation,
                    child: Image.memory(
                      bytes,
                      semanticLabel: context.l10n.pagesPageN(i + 1),
                      errorBuilder: (context, error, _) {
                        AppLogger.error('document_render', error);
                        return ErrorState(message: context.l10n.pagesOpenFailed);
                      },
                    ),
                  ),
                ),
              );
            },
          );
        },
      );

  Widget _orderList(BuildContext context) {
    final l = context.l10n;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final (i, page) in _pages.indexed)
          Card(
            key: ValueKey(page.fileRef),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(l.pagesPageN(i + 1), style: Theme.of(context).textTheme.titleMedium)),
                  IconButton(
                    onPressed: i == 0 ? null : () => setState(() => _pages.insert(i - 1, _pages.removeAt(i))),
                    tooltip: l.pagesMoveUp(i + 1),
                    icon: const Icon(AppIcons.arrowUpward),
                  ),
                  IconButton(
                    onPressed: i == _pages.length - 1
                        ? null
                        : () => setState(() => _pages.insert(i + 1, _pages.removeAt(i))),
                    tooltip: l.pagesMoveDown(i + 1),
                    icon: const Icon(AppIcons.arrowDownward),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
