import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../l10n/l10n.dart';

/// Hands a generated summary PDF to the operating system's share sheet.
/// Nothing is uploaded by the app: the user picks where it goes.
abstract interface class SummarySharer {
  /// False where the OS cannot share files; the app then shows the
  /// preview only.
  bool get canShare;

  /// Shares [pdf] as [fileName]. [origin] anchors the share sheet on iPad.
  Future<void> share(Uint8List pdf, {required String fileName, Rect? origin});
}

/// Writes the PDF to a folder in the app's temporary directory and opens
/// the OS share sheet. Summaries from earlier runs are deleted first, so
/// at most one summary file is ever left on the device.
class OsSummarySharer implements SummarySharer {
  const OsSummarySharer();

  static const folderName = 'doctor_summary';

  @override
  bool get canShare =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS || Platform.isWindows);

  @override
  Future<void> share(Uint8List pdf, {required String fileName, Rect? origin}) async {
    final temp = await getTemporaryDirectory();
    final dir = Directory('${temp.path}${Platform.pathSeparator}$folderName');
    final file = await writeSummaryFile(dir, pdf, fileName);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'application/pdf')],
      title: currentL10n.sumHealthSummary,
      sharePositionOrigin: origin,
    ));
  }
}

/// Deletes any earlier summary in [dir], then writes [pdf] as [fileName].
@visibleForTesting
Future<File> writeSummaryFile(Directory dir, Uint8List pdf, String fileName) async {
  if (await dir.exists()) {
    await for (final entity in dir.list()) {
      try {
        await entity.delete(recursive: true);
      } on FileSystemException {
        // In use by another app: removed on the next generation.
      }
    }
  } else {
    await dir.create(recursive: true);
  }
  final file = File('${dir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsBytes(pdf, flush: true);
  return file;
}
