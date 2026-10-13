/// English -> Tamil translation on the phone. The model is downloaded only
/// by [downloadModel] (after the user agreed); [translate] must never
/// download anything and fails when the model is missing.
abstract class TextTranslator {
  Future<bool> isModelDownloaded();

  /// One-time download (about 30 MB). Throws on failure.
  Future<void> downloadModel();

  Future<void> deleteModel();

  /// Throws [TranslationModelMissing] when the model is not on the phone.
  Future<String> translate(String text);
}

class TranslationModelMissing implements Exception {
  const TranslationModelMissing();

  @override
  String toString() => 'TranslationModelMissing';
}
