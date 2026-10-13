import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/security/app_logger.dart';
import '../../processing/domain/medicine_name_matcher.dart';
import '../domain/medical_glossary.dart';

/// The bundled medical word list and medicine names (for keeping names as
/// written in translations). Decoded here rather than with loadString,
/// which hands large files to a background isolate.
Future<({MedicalGlossary? glossary, List<String> medicineNames})> loadTranslationAssets(AssetBundle bundle) async {
  Future<String?> read(String path) async {
    try {
      final data = await bundle.load(path);
      return utf8.decode(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } catch (e) {
      AppLogger.error('translation_asset_load', e);
      return null;
    }
  }

  final (glossaryText, namesText) = await (read(MedicalGlossary.assetPath), read(MedicineNameMatcher.assetPath)).wait;
  MedicalGlossary? glossary;
  if (glossaryText != null) {
    try {
      glossary = MedicalGlossary.fromJson(glossaryText);
    } catch (e) {
      AppLogger.error('glossary_parse', e);
    }
  }
  final names = [
    for (final l in (namesText ?? '').split('\n'))
      if (l.trim().isNotEmpty && !l.trim().startsWith('#')) l.trim(),
  ];
  return (glossary: glossary, medicineNames: names);
}
