import 'dart:io';

import 'package:crypto/crypto.dart';

/// SHA-256 of a file's bytes, streamed so large PDFs are not loaded into
/// memory at once. Identical files give identical fingerprints, which is
/// how re-imports of the same document are detected.
Future<String> sha256OfFile(String path) async =>
    (await sha256.bind(File(path).openRead()).first).toString();
