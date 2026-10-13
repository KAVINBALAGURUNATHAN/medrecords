import 'package:medrecords/features/translate/domain/text_translator.dart';

/// Test translator: every English word becomes "தமிழ்" and placeholders
/// stay, unless [tamper] changes the output. Records what it was asked.
class FakeTextTranslator implements TextTranslator {
  FakeTextTranslator({this.downloaded = false, this.tamper, this.failDownload = false});

  bool downloaded;
  bool failDownload;
  String Function(String output)? tamper;

  int downloads = 0;
  int deletes = 0;
  final requests = <String>[];

  static final _word = RegExp(r'[A-Za-z]+');

  @override
  Future<bool> isModelDownloaded() async => downloaded;

  @override
  Future<void> downloadModel() async {
    downloads++;
    if (failDownload) throw StateError('offline');
    downloaded = true;
  }

  @override
  Future<void> deleteModel() async {
    deletes++;
    downloaded = false;
  }

  @override
  Future<String> translate(String text) async {
    if (!downloaded) throw const TranslationModelMissing();
    requests.add(text);
    final out = text.replaceAll(_word, 'தமிழ்');
    return tamper?.call(out) ?? out;
  }
}
