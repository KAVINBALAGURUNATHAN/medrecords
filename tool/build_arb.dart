// Merges the per-area ARB fragments in l10n_parts/ into lib/l10n/app_en.arb
// and lib/l10n/app_ta.arb (the files `flutter gen-l10n` reads).
//
//   dart run tool/build_arb.dart && flutter gen-l10n
//
// Each area (settings, today, medicines, ...) owns l10n_parts/<area>_en.arb
// and l10n_parts/<area>_ta.arb, so features can be translated separately
// without editing one huge file. Duplicate keys across fragments are an error.
import 'dart:convert';
import 'dart:io';

void main() {
  final dir = Directory('l10n_parts');
  var failed = false;
  for (final locale in const ['en', 'ta']) {
    final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('_$locale.arb')).toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    final merged = <String, Object?>{'@@locale': locale};
    final owner = <String, String>{};
    for (final f in files) {
      final name = f.uri.pathSegments.last;
      final Map<String, Object?> json;
      try {
        json = (jsonDecode(f.readAsStringSync()) as Map).cast<String, Object?>();
      } on FormatException catch (e) {
        stderr.writeln('$name: invalid JSON: ${e.message}');
        failed = true;
        continue;
      }
      for (final MapEntry(:key, :value) in json.entries) {
        if (key == '@@locale') continue;
        if (merged.containsKey(key)) {
          stderr.writeln('Duplicate key "$key" in $name (already in ${owner[key]})');
          failed = true;
          continue;
        }
        merged[key] = value;
        owner[key] = name;
      }
    }
    const encoder = JsonEncoder.withIndent('  ');
    File('lib/l10n/app_$locale.arb').writeAsStringSync('${encoder.convert(merged)}\n');
    stdout.writeln('lib/l10n/app_$locale.arb: ${merged.keys.where((k) => !k.startsWith('@')).length} messages');
  }
  if (failed) exit(1);
}
