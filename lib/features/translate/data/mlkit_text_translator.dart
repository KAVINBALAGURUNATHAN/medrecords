import 'package:google_mlkit_translation/google_mlkit_translation.dart';

import '../domain/text_translator.dart';

/// Google ML Kit on-device translation (English -> Tamil). The text never
/// leaves the phone; the only network use is ML Kit's one-time model
/// download in [downloadModel].
///
/// The plugin's translateText downloads a missing model by itself, so
/// [translate] checks first and refuses instead: nothing is downloaded
/// without the user's consent.
class MlKitTextTranslator implements TextTranslator {
  MlKitTextTranslator();

  final _models = OnDeviceTranslatorModelManager();
  OnDeviceTranslator? _translator;

  static final _tamil = TranslateLanguage.tamil.bcpCode;

  @override
  Future<bool> isModelDownloaded() => _models.isModelDownloaded(_tamil);

  @override
  Future<void> downloadModel() async {
    // Wi-Fi is recommended in the consent sheet but not required.
    final ok = await _models.downloadModel(_tamil, isWifiRequired: false);
    if (!ok) throw StateError('model download failed');
  }

  @override
  Future<void> deleteModel() async {
    await _translator?.close();
    _translator = null;
    await _models.deleteModel(_tamil);
  }

  @override
  Future<String> translate(String text) async {
    if (!await isModelDownloaded()) throw const TranslationModelMissing();
    final translator = _translator ??= OnDeviceTranslator(
      sourceLanguage: TranslateLanguage.english,
      targetLanguage: TranslateLanguage.tamil,
    );
    return translator.translateText(text);
  }
}
