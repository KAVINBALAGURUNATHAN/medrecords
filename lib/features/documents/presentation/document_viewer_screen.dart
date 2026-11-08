import '../../../core/config/app_features.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../app_scope.dart';
import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/states.dart';
import '../domain/medical_document.dart';
import '../../../l10n/l10n.dart';
import 'pages_viewer.dart';

// Error text: context.l10n.viewerOpenError.

/// Image zoom limits. 0.5 lets users shrink a large scan below "fit" so the
/// whole page is comfortably visible; 8 matches the PDF viewer's default max.
const imageMinScale = 0.5;
const imageMaxScale = 8.0;

/// Factor applied by each tap on the image zoom buttons.
const _imageZoomStep = 1.5;

/// Shows the original file inside the app. Rendering from bytes, rather than
/// handing a file path to an external viewer, means the document is never
/// shared with other apps and works unchanged once storage is encrypted.
class DocumentViewerScreen extends StatefulWidget {
  const DocumentViewerScreen({super.key, required this.document, this.page});

  final MedicalDocument document;

  /// Page of the original to open on (1-based, as stored with an extracted
  /// row), when known: a PDF goes to it; a record of several pages only
  /// when [MedicalDocument.pageIndexOf] can tell which page it is.
  final int? page;

  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  Future<Uint8List>? _bytes;

  final _pdfController = PdfViewerController();
  final _imageController = TransformationController();

  /// Size of the image viewport, used to zoom around its centre.
  Size _imageViewport = Size.zero;

  /// True once pdfrx has loaded the document and laid out its pages.
  bool _pdfReady = false;

  /// True when the image bytes could not be decoded.
  bool _imageFailed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A record of several pages is shown by [PagesViewer] instead.
    if (widget.document.pageCount < 2) _bytes ??= _load();
  }

  @override
  void dispose() {
    _imageController.dispose();
    super.dispose();
  }

  Future<Uint8List> _load() => AppScope.of(context)
      .documents
      .readOriginal(widget.document)
      .catchError((Object e) {
        AppLogger.error('document_open', e);
        throw e;
      });

  void _retry() => setState(() {
        _pdfReady = false;
        _imageFailed = false;
        _imageController.value = Matrix4.identity();
        _bytes = _load();
      });

  // ---- PDF zoom ----------------------------------------------------------

  void _onPdfReady(PdfDocument document, PdfViewerController controller) {
    if (mounted) setState(() => _pdfReady = true);
    final page = widget.page;
    if (page != null && page > 1 && page <= document.pages.length) controller.goToPage(pageNumber: page);
  }

  /// Double-tap resets the PDF to fit the current page; other taps keep
  /// pdfrx's default handling.
  bool _onPdfTap(
    BuildContext context,
    PdfViewerController controller,
    PdfViewerGeneralTapHandlerDetails details,
  ) {
    if (details.type != PdfViewerGeneralTapType.doubleTap) return false;
    _fitPdf();
    return true;
  }

  void _zoomPdf({required bool zoomIn}) {
    if (!_pdfController.isReady) return;
    // zoomUp/zoomDown step through pdfrx's zoom stops around the view centre;
    // the lowest stop is the "whole page" fit scale, so zoom-out is never
    // blocked above fit.
    zoomIn ? _pdfController.zoomUp() : _pdfController.zoomDown();
  }

  void _fitPdf() {
    final c = _pdfController;
    if (!c.isReady) return;
    final pages = c.layout.pageLayouts;
    if (pages.isEmpty) return;
    final page = (c.pageNumber ?? 1).clamp(1, pages.length);
    final zoom = c.alternativeFitScale ?? c.minScale;
    c.setZoom(pages[page - 1].center, zoom);
  }

  // ---- Image zoom --------------------------------------------------------

  double get _imageScale => _imageController.value.getMaxScaleOnAxis();

  void _zoomImage({required bool zoomIn}) {
    final current = _imageScale;
    final target = (zoomIn ? current * _imageZoomStep : current / _imageZoomStep)
        .clamp(imageMinScale, imageMaxScale);
    if (target == current || current == 0) return;
    final factor = target / current;
    final centre = _imageViewport.center(Offset.zero);
    // Scale about the viewport centre: T(c) * S(f) * T(-c) * current. Z is
    // scaled too (as InteractiveViewer does) so getMaxScaleOnAxis stays right.
    final aroundCentre = Matrix4.translationValues(centre.dx, centre.dy, 0)
      ..multiply(Matrix4.diagonal3Values(factor, factor, factor))
      ..multiply(Matrix4.translationValues(-centre.dx, -centre.dy, 0));
    _imageController.value = aroundCentre..multiply(_imageController.value);
  }

  void _fitImage() => _imageController.value = Matrix4.identity();

  void _onImageError(Object error) {
    AppLogger.error('document_render', error);
    if (_imageFailed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _imageFailed = true);
    });
  }

  // ---- Build -------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (widget.document.pageCount > 1) {
      return PagesViewer(document: widget.document, initialPage: widget.document.pageIndexOf(widget.page) ?? 0);
    }
    return Scaffold(
      appBar: AppBar(title: Text(AppFeatures.fileOnlyRecords ? widget.document.type.displayLabel : widget.document.title, overflow: TextOverflow.ellipsis)),
      body: FutureBuilder<Uint8List>(
        future: _bytes,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorState(message: context.l10n.viewerOpenError, onRetry: _retry);
          }
          if (!snapshot.hasData) {
            return LoadingState(message: context.l10n.viewerOpening);
          }
          final bytes = snapshot.data!;
          final isPdf = widget.document.fileKind == DocumentFileKind.pdf;
          final viewer = switch (widget.document.fileKind) {
            DocumentFileKind.pdf => PdfViewer.data(
                bytes,
                sourceName: 'document-${widget.document.id}',
                controller: _pdfController,
                params: PdfViewerParams(
                  backgroundColor: AppColors.background,
                  onViewerReady: _onPdfReady,
                  onGeneralTap: _onPdfTap,
                  errorBannerBuilder: (context, error, _, _) {
                    AppLogger.error('document_render', error);
                    return ErrorState(message: context.l10n.viewerOpenError);
                  },
                ),
              ),
            DocumentFileKind.image => LayoutBuilder(
                builder: (context, constraints) {
                  _imageViewport = constraints.biggest;
                  return GestureDetector(
                    onDoubleTap: _fitImage,
                    child: InteractiveViewer(
                      transformationController: _imageController,
                      minScale: imageMinScale,
                      maxScale: imageMaxScale,
                      // InteractiveViewer never lets the child shrink below
                      // its boundary, so with no margin pinch-out stops at
                      // 1x. Half a viewport on each side permits 0.5x while
                      // still keeping the image from being panned away.
                      boundaryMargin: EdgeInsets.symmetric(
                        horizontal: _imageViewport.width / 2,
                        vertical: _imageViewport.height / 2,
                      ),
                      child: Center(
                        child: Image.memory(
                          bytes,
                          semanticLabel: context.l10n.viewerImageLabel,
                          errorBuilder: (context, error, _) {
                            _onImageError(error);
                            return ErrorState(message: context.l10n.viewerOpenError);
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
          };
          final showControls = isPdf ? _pdfReady : !_imageFailed;
          return Stack(
            children: [
              Positioned.fill(child: viewer),
              if (showControls)
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: SafeArea(
                    child: _ZoomControls(
                      onZoomOut: () =>
                          isPdf ? _zoomPdf(zoomIn: false) : _zoomImage(zoomIn: false),
                      onZoomIn: () =>
                          isPdf ? _zoomPdf(zoomIn: true) : _zoomImage(zoomIn: true),
                      onFit: isPdf ? _fitPdf : _fitImage,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ZoomControls extends StatelessWidget {
  const _ZoomControls({
    required this.onZoomOut,
    required this.onZoomIn,
    required this.onFit,
  });

  final VoidCallback onZoomOut;
  final VoidCallback onZoomIn;
  final VoidCallback onFit;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String tooltip, VoidCallback onPressed) => IconButton(
          icon: Icon(icon),
          tooltip: tooltip,
          color: AppColors.primary,
          onPressed: onPressed,
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          padding: EdgeInsets.zero,
        );

    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            button(AppIcons.zoomOut, context.l10n.viewerZoomOut, onZoomOut),
            button(AppIcons.zoomIn, context.l10n.viewerZoomIn, onZoomIn),
            button(AppIcons.fitScreen, context.l10n.viewerFit, onFit),
          ],
        ),
      ),
    );
  }
}
