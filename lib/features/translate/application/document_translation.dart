import 'package:flutter/foundation.dart';

import '../../../core/security/app_logger.dart';
import '../../documents/domain/medical_document.dart';
import '../domain/medical_glossary.dart';
import '../domain/text_translator.dart';
import '../domain/translation_guard.dart';

enum TamilModelState { unknown, notDownloaded, downloading, ready }

sealed class TranslationOutcome {
  const TranslationOutcome();
}

/// Safe to show (all protected pieces back, unchanged).
class Translated extends TranslationOutcome {
  const Translated(this.text);
  final String text;
}

/// The guard rejected the translation: show "couldn't translate safely".
class TranslationUnsafe extends TranslationOutcome {
  const TranslationUnsafe();
}

/// The model is missing or the translator failed.
class TranslationFailed extends TranslationOutcome {
  const TranslationFailed();
}

/// "Show in Tamil" for free text in a document (diagnosis, notes, follow-up
/// and medicine instructions, scan impression).
///
/// Cache: in memory for this session only (keyed by the protected text).
/// Translations are derived from records and cheap to redo on the phone;
/// keeping them out of storage needs no database change or migration,
/// nothing extra goes into backups, and nothing derived from a deleted
/// record is left behind.
class DocumentTranslation extends ChangeNotifier {
  DocumentTranslation({required TextTranslator translator, this.glossary, Iterable<String> medicineNames = const []})
    : _translator = translator,
      _bundledNames = ProtectedNames([...medicineNames, ...?glossary?.testNames]);

  final TextTranslator _translator;
  final MedicalGlossary? glossary;
  final ProtectedNames _bundledNames;

  final _cache = <String, String>{};
  TamilModelState _state = TamilModelState.unknown;
  Future<void>? _checking;

  TamilModelState get modelState => _state;

  /// Asks the translator whether the model is on the phone (once).
  Future<void> refreshModelState() => _checking ??= _check();

  Future<void> _check() async {
    try {
      _set(await _translator.isModelDownloaded() ? TamilModelState.ready : TamilModelState.notDownloaded);
    } catch (e) {
      AppLogger.error('translate_model_check', e);
      _set(TamilModelState.notDownloaded);
    } finally {
      _checking = null;
    }
  }

  void _set(TamilModelState s) {
    if (_state == s) return;
    _state = s;
    notifyListeners();
  }

  /// Downloads the model; only called after the user agreed.
  Future<bool> downloadModel() async {
    _set(TamilModelState.downloading);
    try {
      await _translator.downloadModel();
      _set(TamilModelState.ready);
      return true;
    } catch (e) {
      AppLogger.error('translate_model_download', e);
      _set(TamilModelState.notDownloaded);
      return false;
    }
  }

  Future<bool> deleteModel() async {
    try {
      await _translator.deleteModel();
      _cache.clear();
      _set(TamilModelState.notDownloaded);
      return true;
    } catch (e) {
      AppLogger.error('translate_model_delete', e);
      return false;
    }
  }

  /// Names kept as written for [document]: its medicines and tests, the
  /// doctor, hospital, place and patient.
  static List<String> documentNames(MedicalDocument? document) {
    if (document == null) return const [];
    return [
      for (final m in document.medicines) ...[m.name, ..._brandWords(m.name)],
      for (final r in document.labResults) r.testName,
      ?document.doctor,
      ?document.hospital,
      ?document.facilityLocation,
      ?document.patientName,
      ?document.department,
    ];
  }

  // "Atorvastatin 10 mg tablet" -> "Atorvastatin": the name may be written
  // without the strength in the instructions.
  static Iterable<String> _brandWords(String name) sync* {
    final first = RegExp(r'^\s*(?:tab\.?|cap\.?|syp\.?|inj\.?)?\s*([A-Za-z][A-Za-z\-]{2,})').firstMatch(name);
    if (first != null) yield first.group(1)!;
  }

  /// Translates [text] with the protected pieces kept as written. Never
  /// downloads: the model must be [TamilModelState.ready].
  Future<TranslationOutcome> translate(String text, {MedicalDocument? document}) async {
    final protected = protectText(text, names: _bundledNames, extraNames: documentNames(document));
    final cached = _cache[protected.masked];
    final String raw;
    try {
      raw = cached ?? await _translateLines(protected.masked);
    } on TranslationModelMissing {
      _set(TamilModelState.notDownloaded);
      return const TranslationFailed();
    } catch (e) {
      AppLogger.error('translate_text', e);
      return const TranslationFailed();
    }
    _cache[protected.masked] = raw;
    final restored = restoreText(raw, protected);
    return restored == null ? const TranslationUnsafe() : Translated(restored);
  }

  // Line by line, so the layout of the original is kept.
  Future<String> _translateLines(String masked) async {
    final lines = masked.split('\n');
    final out = <String>[];
    for (final line in lines) {
      out.add(line.trim().isEmpty ? line : await _translator.translate(line));
    }
    return out.join('\n');
  }
}
