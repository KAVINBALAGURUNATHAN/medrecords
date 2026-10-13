import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../processing/domain/evidence_box.dart';
import '../../../l10n/l10n.dart';
import '../../../core/widgets/motion.dart';

/// "From the document:" and a small crop of the page image where cloud AI
/// says it read a value, so it can be compared at a glance. Tap to enlarge.
///
/// Shown only for a valid [EvidenceBox] (see EvidenceBox.tryParse). The
/// crop locates the value; it does not make the value confirmed.
class EvidenceThumbnail extends StatefulWidget {
  const EvidenceThumbnail({super.key, required this.page, required this.box, required this.label});

  final CloudPage page;
  final EvidenceBox box;

  /// Field name for screen readers, e.g. "Doctor".
  final String label;

  static const height = 56.0;

  @override
  State<EvidenceThumbnail> createState() => _EvidenceThumbnailState();
}

class _EvidenceThumbnailState extends State<EvidenceThumbnail> {
  ui.Image? _image;
  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener(
    (info, _) {
      if (!mounted) return;
      setState(() => _image = info.image);
    },
    // A page that cannot be decoded just shows no picture.
    onError: (_, _) {},
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(EvidenceThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.page.bytes, widget.page.bytes)) _resolve();
  }

  void _resolve() {
    final stream = MemoryImage(widget.page.bytes).resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final f = widget.box.fractions();
    // Crop aspect in pixels (unknown until decoded: assume a text line).
    final aspect = image == null
        ? 4.0
        : ((f.right - f.left) * image.width) / ((f.bottom - f.top) * image.height).clamp(1, double.infinity);
    final width = (EvidenceThumbnail.height * aspect).clamp(48.0, 260.0);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        button: true,
        label: context.l10n.evidenceSemantics(widget.label, widget.box.page),
        excludeSemantics: true,
        child: InkWell(
          onTap: image == null ? null : () => _enlarge(context, image),
          borderRadius: BorderRadius.circular(8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.l10n.evidenceFromDocument, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(width: 8),
              Container(
                width: width,
                height: EvidenceThumbnail.height,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(6),
                ),
                clipBehavior: Clip.antiAlias,
                child: image == null ? null : CustomPaint(painter: _CropPainter(image, widget.box)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _enlarge(BuildContext context, ui.Image image) => showAppDialog<void>(
        context: context,
        builder: (context) {
          final f = widget.box.fractions(pad: 0.04);
          final aspect = ((f.right - f.left) * image.width) / ((f.bottom - f.top) * image.height);
          return AlertDialog(
            title: Text(context.l10n.evidenceTitle(widget.label, widget.box.page)),
            content: SizedBox(
              width: 600,
              child: InteractiveViewer(
                maxScale: 5,
                child: AspectRatio(
                  aspectRatio: aspect.clamp(0.2, 12.0),
                  child: CustomPaint(painter: _CropPainter(image, widget.box, pad: 0.04)),
                ),
              ),
            ),
            actions: [
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
                onPressed: () => Navigator.pop(context),
                child: Text(context.l10n.close),
              ),
            ],
          );
        },
      );
}

class _CropPainter extends CustomPainter {
  _CropPainter(this.image, this.box, {this.pad = 0.015});

  final ui.Image image;
  final EvidenceBox box;
  final double pad;

  @override
  void paint(Canvas canvas, Size size) {
    final f = box.fractions(pad: pad);
    final src = Rect.fromLTRB(
      f.left * image.width,
      f.top * image.height,
      f.right * image.width,
      f.bottom * image.height,
    );
    // Fit the crop inside the box, keeping its proportions.
    final scale = (size.width / src.width) < (size.height / src.height)
        ? size.width / src.width
        : size.height / src.height;
    final w = src.width * scale, h = src.height * scale;
    final dst = Rect.fromLTWH((size.width - w) / 2, (size.height - h) / 2, w, h);
    canvas.drawImageRect(image, src, dst, Paint()..filterQuality = FilterQuality.medium);
  }

  @override
  bool shouldRepaint(_CropPainter old) => old.image != image || old.box != box || old.pad != pad;
}
