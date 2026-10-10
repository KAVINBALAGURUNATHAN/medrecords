import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _read(String path) => (jsonDecode(File(path).readAsStringSync()) as Map).cast<String, Object?>();

Iterable<String> _messageKeys(Map<String, Object?> arb) => arb.keys.where((k) => !k.startsWith('@'));

/// Placeholder names used in a message: `{name}` and the argument of
/// `{count, plural, ...}` / `{kind, select, ...}`.
Set<String> _placeholders(String message) =>
    {for (final m in RegExp(r'\{\s*([A-Za-z_]\w*)\s*[,}]').allMatches(message)) m.group(1)!};

void main() {
  final en = _read('lib/l10n/app_en.arb');
  final ta = _read('lib/l10n/app_ta.arb');

  test('every English key has a Tamil message and vice versa', () {
    final enKeys = _messageKeys(en).toSet();
    final taKeys = _messageKeys(ta).toSet();
    expect(enKeys.difference(taKeys), isEmpty, reason: 'missing in app_ta.arb');
    expect(taKeys.difference(enKeys), isEmpty, reason: 'only in app_ta.arb');
    expect(enKeys.length, greaterThan(100));
  });

  test('no empty messages', () {
    for (final arb in [en, ta]) {
      for (final k in _messageKeys(arb)) {
        expect((arb[k] as String).trim(), isNotEmpty, reason: '$k is empty in ${arb['@@locale']}');
      }
    }
  });

  test('placeholders match between English and Tamil', () {
    for (final k in _messageKeys(en)) {
      final declared = ((en['@$k'] as Map?)?['placeholders'] as Map?)?.keys.cast<String>().toSet() ?? <String>{};
      final inEn = _placeholders(en[k] as String);
      final inTa = _placeholders(ta[k] as String? ?? '');
      expect(inEn, declared, reason: '$k: English placeholders vs @$k metadata');
      expect(inTa, inEn, reason: '$k: Tamil placeholders differ from English');
    }
  });

  test('plural messages keep an "other" form in Tamil', () {
    for (final k in _messageKeys(en)) {
      final e = en[k] as String;
      if (!e.contains(', plural,')) continue;
      expect(ta[k] as String, contains(', plural,'), reason: k);
      expect(ta[k] as String, contains('other{'), reason: k);
    }
  });

  test('lib/l10n/app_*.arb are up to date with l10n_parts/ (run tool/build_arb.dart)', () {
    for (final locale in ['en', 'ta']) {
      final merged = <String, Object?>{};
      final fragments = Directory('l10n_parts')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('_$locale.arb'))
          .toList();
      for (final f in fragments) {
        final frag = _read(f.path)..remove('@@locale');
        for (final k in frag.keys) {
          expect(merged.containsKey(k), isFalse, reason: 'duplicate key $k (${f.path})');
        }
        merged.addAll(frag);
      }
      final built = _read('lib/l10n/app_$locale.arb')..remove('@@locale');
      expect(built.keys.toSet(), merged.keys.toSet(), reason: 'app_$locale.arb is stale');
      for (final k in merged.keys) {
        expect(jsonEncode(built[k]), jsonEncode(merged[k]), reason: 'app_$locale.arb is stale at $k');
      }
    }
  });

  test('each fragment has a Tamil twin with the same keys', () {
    final enFragments = Directory('l10n_parts').listSync().whereType<File>().where((f) => f.path.endsWith('_en.arb'));
    for (final f in enFragments) {
      final twin = File(f.path.replaceFirst(RegExp(r'_en\.arb$'), '_ta.arb'));
      expect(twin.existsSync(), isTrue, reason: '${twin.path} missing');
      expect(_messageKeys(_read(twin.path)).toSet(), _messageKeys(_read(f.path)).toSet(), reason: twin.path);
    }
  });
}
