import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards against regressions to the injectable clock: every date/time that
/// affects behaviour in `lib/` must come from `appNow()`
/// (`lib/core/utils/app_clock.dart`) so tests can pin "today".
///
/// Allow-listed files use the wall clock only for something that is not
/// date logic (unique temp/file names), keyed by path suffix with the reason.
const _allowList = <String, String>{
  'features/processing/data/local_document_text_extractor.dart': 'unique OCR temp file name',
  'features/share_in/application/incoming_share_service.dart': 'unique imported file name',
};

final _pattern = RegExp(r'\bDateTime\s*\.\s*(now|timestamp)\b');

void main() {
  test('lib/ never calls DateTime.now()/DateTime.timestamp() directly (use appNow())', () {
    final offenders = <String>[];
    final seenAllowed = <String>{};
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'));
    for (final file in files) {
      final path = file.path.replaceAll(r'\', '/');
      final allowed = _allowList.keys.where(path.endsWith).firstOrNull;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final code = lines[i].split('//').first; // ignore comments
        if (!_pattern.hasMatch(code)) continue;
        if (allowed != null) {
          seenAllowed.add(allowed);
        } else {
          offenders.add('$path:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(offenders, isEmpty,
        reason: 'Use appNow() from lib/core/utils/app_clock.dart (or add a justified allow-list entry):\n'
            '${offenders.join('\n')}');
    // Keep the allow-list honest: drop entries that no longer need it.
    expect(seenAllowed, unorderedEquals(_allowList.keys), reason: 'stale allow-list entries');
  });
}
