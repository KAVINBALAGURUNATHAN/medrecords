import 'dart:typed_data';

/// Storage for original document files.
///
/// Callers only ever see opaque references and bytes, never filesystem paths.
/// That keeps the door open for an encrypting implementation (e.g. AES-GCM
/// with a key from Android Keystore / iOS Keychain) that decrypts into memory
/// without writing plaintext temp files.
abstract interface class DocumentFileStore {
  /// Copies [sourcePath] into private storage unchanged and returns a
  /// reference to the stored copy. [extension] is without the leading dot.
  Future<String> importCopy(String sourcePath, {required String extension});

  Future<Uint8List> read(String ref);

  /// Deleting a reference that does not exist is not an error.
  Future<void> delete(String ref);
}
