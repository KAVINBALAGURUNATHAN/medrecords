import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/security/app_logger.dart';

/// Noto Sans fonts bundled for Indian scripts (assets/fonts, SIL OFL 1.1).
/// Used as PDF font fallback: Latin text stays in the built-in Helvetica,
/// Tamil / Devanagari characters are drawn with these.
const summaryPdfFontAssets = (
  tamilRegular: 'assets/fonts/NotoSansTamil-Regular.ttf',
  tamilBold: 'assets/fonts/NotoSansTamil-Bold.ttf',
  devanagariRegular: 'assets/fonts/NotoSansDevanagari-Regular.ttf',
  devanagariBold: 'assets/fonts/NotoSansDevanagari-Bold.ttf',
);

/// Licence files for the bundled fonts, registered with [LicenseRegistry].
const summaryPdfFontLicences = {
  'Noto Sans Tamil': 'assets/fonts/OFL-NotoSansTamil.txt',
  'Noto Sans Devanagari': 'assets/fonts/OFL-NotoSansDevanagari.txt',
  // The app's UI font (registered here so all bundled font licences are shown).
  'Plus Jakarta Sans': 'assets/fonts/OFL-PlusJakartaSans.txt',
  // Latin runs of the shaped doctor-summary PDF text.
  'Roboto': 'assets/fonts/OFL-Roboto.txt',
};

/// Fallback fonts for the doctor-summary PDF.
///
/// Tamil / Devanagari runs are normally shaped by Flutter's text engine and
/// embedded as images (shaped_pdf_text.dart). These PDF fonts are the
/// fallback when that is not possible: the pdf package then draws the
/// characters one by one, without complex-script shaping.
class SummaryPdfFonts {
  SummaryPdfFonts._(this.regular, this.bold, this._supported);

  /// Builds the fallback fonts from TTF bytes, regular and bold per script.
  factory SummaryPdfFonts.fromBytes({required List<ByteData> regular, required List<ByteData> bold}) {
    final supported = <int>{};
    for (final data in [...regular, ...bold]) {
      supported.addAll(TtfParser(data).charToGlyphIndexMap.keys.where((c) => c > 0xFF));
    }
    return SummaryPdfFonts._(
      [for (final d in regular) pw.Font.ttf(d)],
      [for (final d in bold) pw.Font.ttf(d)],
      supported,
    );
  }

  /// Fallback fonts for normal-weight text.
  final List<pw.Font> regular;

  /// Fallback fonts for bold text.
  final List<pw.Font> bold;

  final Set<int> _supported;

  /// Whether a fallback font can draw [rune] (characters above U+00FF).
  bool supports(int rune) => _supported.contains(rune);

  static Future<SummaryPdfFonts?>? _cached;

  /// The bundled fonts (loaded once). Null if they cannot be loaded; the
  /// PDF then falls back to Latin-only text with "?" placeholders.
  static Future<SummaryPdfFonts?> loadBundled([AssetBundle? bundle]) {
    if (bundle != null) return _load(bundle);
    return _cached ??= _load(rootBundle);
  }

  static Future<SummaryPdfFonts?> _load(AssetBundle bundle) async {
    try {
      final a = summaryPdfFontAssets;
      return SummaryPdfFonts.fromBytes(
        regular: [await bundle.load(a.tamilRegular), await bundle.load(a.devanagariRegular)],
        bold: [await bundle.load(a.tamilBold), await bundle.load(a.devanagariBold)],
      );
    } catch (e) {
      AppLogger.error('summary_pdf_fonts', e);
      return null;
    }
  }
}

bool _licencesRegistered = false;

/// Adds the OFL licences of the bundled PDF fonts to the app's licence page.
/// Safe to call more than once (registers once).
void registerSummaryPdfFontLicences() {
  if (_licencesRegistered) return;
  _licencesRegistered = true;
  LicenseRegistry.addLicense(() async* {
    for (final entry in summaryPdfFontLicences.entries) {
      final text = await rootBundle.loadString(entry.value);
      yield LicenseEntryWithLineBreaks([entry.key], text);
    }
  });
}
