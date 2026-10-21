import 'dart:math';
import 'dart:typed_data';

/// Storage for original document files.
///
/// Callers only ever see opaque references and bytes, never filesystem paths.
/// That keeps the door open for an encrypting implementation (e.g. AES-GCM
/// with a key from Android Keystore / iOS Keychain) that decrypts into memory
/// without writing plaintext temp files.
abstract interface class DocumentFileStore {
  /// Copies [sourcePath] into private storage and returns a reference to the
  /// stored copy. [extension] is without the leading dot. The copy is filed
  /// under the month of [at] (the import time; defaults to now).
  Future<String> importCopy(String sourcePath, {required String extension, DateTime? at});

  Future<Uint8List> read(String ref);

  /// Deleting a reference that does not exist is not an error.
  Future<void> delete(String ref);
}

/// The two reference shapes a store accepts. '/' is the separator in every
/// reference, on every platform; stores map it to the platform separator.
///
/// * legacy (flat, before monthly folders): `<32 hex>.<ext>`
/// * monthly: `medical_records/YYYY/MM/<32 hex>.<ext>`
///
/// Anything else is rejected, so a damaged or malicious DB value can never
/// point outside the store (no `..`, no backslashes, no absolute paths).
abstract final class DocumentRefs {
  static const folder = 'medical_records';

  /// Quarantine for unreferenced files (inside [folder], never a valid ref).
  static const orphansFolder = '.orphans';

  static final legacy = RegExp(r'^[0-9a-f]{32}\.[a-z0-9]{1,5}$');
  static final monthly = RegExp(r'^medical_records/20[0-9]{2}/(0[1-9]|1[0-2])/[0-9a-f]{32}\.[a-z0-9]{1,5}$');

  static bool isValid(String ref) => legacy.hasMatch(ref) || monthly.hasMatch(ref);
  static bool isLegacy(String ref) => legacy.hasMatch(ref);

  static final _random = Random.secure();

  /// A new random reference filed under the month of [at]. Falls back to a
  /// flat name when the clock is outside 2000-2099 (a reset device clock),
  /// so an import never fails because of the date.
  static String create(DateTime at, String extension) {
    final name = '${_randomHex(16)}.${extension.toLowerCase()}';
    if (at.year < 2000 || at.year > 2099) return name;
    return '$folder/${at.year}/${at.month.toString().padLeft(2, '0')}/$name';
  }

  static String _randomHex(int bytes) => List.generate(
        bytes,
        (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
}
