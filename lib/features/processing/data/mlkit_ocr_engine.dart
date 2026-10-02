import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../domain/text_extraction.dart';

/// On-device OCR with Google ML Kit's bundled Latin model
/// (com.google.mlkit:text-recognition). The model ships inside the app;
/// images are processed locally and never uploaded.
class MlKitOcrEngine implements OcrEngine {
  /// ML Kit line confidence below this is treated as uncertain.
  static const _minConfidence = 0.7;

  @override
  Future<OcrResult> recognizeImageFile(String path) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(InputImage.fromFilePath(path));
      final lines = [
        for (final block in result.blocks)
          for (final line in block.lines)
            _Line(line.text, line.boundingBox.left, line.boundingBox.top,
                line.boundingBox.bottom),
      ];
      // Confidence is not reported on every platform; null means unknown,
      // not low.
      final unsure = {
        for (final block in result.blocks)
          for (final line in block.lines)
            if (line.confidence != null && line.confidence! < _minConfidence)
              line.text.trim(),
      };
      return OcrResult(_rowsInReadingOrder(lines), lowConfidenceLines: unsure);
    } finally {
      await recognizer.close();
    }
  }

  /// ML Kit groups text by visual block, which splits table columns apart
  /// ("Haemoglobin" in one block, "13.1" in another). Rebuild rows by
  /// joining lines that sit at the same height, left to right, so a table
  /// row reads "Haemoglobin 13.1 g/dL 13.5 - 17.5" like PDF text does.
  static String _rowsInReadingOrder(List<_Line> lines) {
    lines.sort((a, b) => a.centerY.compareTo(b.centerY));
    final rows = <List<_Line>>[];
    for (final line in lines) {
      final row = rows.isEmpty ? null : rows.last;
      if (row != null) {
        final rowCenter = row.map((l) => l.centerY).reduce((a, b) => a + b) / row.length;
        final rowHeight = row.map((l) => l.height).reduce((a, b) => a < b ? a : b);
        final tolerance = (line.height < rowHeight ? line.height : rowHeight) * 0.5;
        if ((line.centerY - rowCenter).abs() <= tolerance) {
          row.add(line);
          continue;
        }
      }
      rows.add([line]);
    }
    return rows.map((row) {
      row.sort((a, b) => a.left.compareTo(b.left));
      return row.map((l) => l.text.trim()).join(' ');
    }).join('\n');
  }
}

class _Line {
  _Line(this.text, this.left, double top, double bottom)
      : centerY = (top + bottom) / 2,
        height = (bottom - top).abs();

  final String text;
  final double left;
  final double centerY;
  final double height;
}
