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
      // Confidence is not reported on every platform; null means unknown,
      // not low.
      final lines = [
        for (final block in result.blocks)
          for (final line in block.lines)
            OcrLine(
              line.text.trim(),
              left: line.boundingBox.left,
              top: line.boundingBox.top,
              right: line.boundingBox.right,
              bottom: line.boundingBox.bottom,
              confidence: line.confidence,
              angle: line.angle,
              words: [
                for (final e in line.elements)
                  OcrWord(
                    e.text,
                    left: e.boundingBox.left,
                    top: e.boundingBox.top,
                    right: e.boundingBox.right,
                    bottom: e.boundingBox.bottom,
                    confidence: e.confidence,
                  ),
              ],
            ),
      ];
      final unsure = {
        for (final l in lines)
          if (l.confidence != null && l.confidence! < _minConfidence) l.text,
      };
      final rows = rowsInReadingOrder(lines);
      return OcrResult(rows.map((r) => r.text).join('\n'), lowConfidenceLines: unsure, rows: rows);
    } finally {
      await recognizer.close();
    }
  }

  /// ML Kit groups text by visual block, which splits table columns apart
  /// ("Haemoglobin" in one block, "13.1" in another). Rebuild rows by
  /// joining lines that sit at the same height, left to right, so a table
  /// row reads "Haemoglobin 13.1 g/dL 13.5 - 17.5" like PDF text does. Each
  /// row keeps its lines' boxes (same-row evidence for the local verifier).
  static List<LayoutRow> rowsInReadingOrder(List<OcrLine> ocrLines) {
    final lines = [for (final l in ocrLines) _Line(l)];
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
    return [
      for (final row in rows)
        () {
          row.sort((a, b) => a.line.left.compareTo(b.line.left));
          return LayoutRow(row.map((l) => l.line.text).join(' '), lines: [for (final l in row) l.line]);
        }(),
    ];
  }
}

class _Line {
  _Line(this.line)
      : centerY = (line.top + line.bottom) / 2,
        height = (line.bottom - line.top).abs();

  final OcrLine line;
  final double centerY;
  final double height;
}
