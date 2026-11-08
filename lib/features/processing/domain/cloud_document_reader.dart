import 'dart:typed_data';

import 'evidence_box.dart';

export 'evidence_box.dart' show CloudPage;

/// What the app's cloud AI service returned for one document.
class CloudReadResult {
  const CloudReadResult({required this.provider, required this.model, required this.reply});

  /// AI provider chosen by the service, e.g. "gemini" or "claude".
  final String provider;

  /// Model id chosen by the service; shown to the user in the review banner.
  final String model;

  /// Reply in the StructuredLlmMedicalExtractor schema. Medical content:
  /// never log it.
  final Map<String, Object?> reply;
}

/// Reads ONE document with the app's cloud AI service.
///
/// Only ever called after the user has consented for that specific
/// document (see showCloudConsentDialog). The service, not the app, decides
/// which AI provider and model are used.
///
/// Implementations throw LlmException (llm_client.dart) with a safe,
/// non-medical message, and must never log document text, images, replies
/// or tokens.
/// Background reading of a stored record: only its document type, its
/// printed medical date and the printed patient name (backend POST
/// /v1/classify). The reply has the extraction reply's `document_type`,
/// `document_date` and `date_label` shapes plus `patient_name`, and nothing
/// else.
abstract interface class TypeDateReader {
  Future<CloudReadResult> readTypeAndDate(List<CloudPage> pages);
}

/// Background full reading of a stored record, one batch of at most six
/// pages (backend POST /v1/instructions): medicines, follow-up, other
/// instructions and return precautions, each with a state, its page within
/// the batch and the exact printed text that supports it.
abstract interface class InstructionReader {
  Future<CloudReadResult> readInstructions(List<CloudPage> pages);
}

abstract interface class CloudDocumentReader {
  /// Sends only the extracted text.
  Future<CloudReadResult> readText(String text);

  /// Sends the photo itself. [mimeType]: image/jpeg, image/png or image/webp.
  Future<CloudReadResult> readImage(Uint8List bytes, String mimeType);

  /// Sends whole page images of one document, in page order (at most 6).
  /// Values may come back with an `evidence_box` locating them on a page.
  Future<CloudReadResult> readImages(List<CloudPage> pages);

  /// The AI provider the service is set up with ("gemini", "claude"), for
  /// the consent text; null when it cannot be found out. Sends no document
  /// data.
  Future<String?> providerName();
}

/// A provider id as shown to people, e.g. "gemini" -> "Google Gemini".
String providerDisplayName(String provider) => switch (provider.toLowerCase()) {
  'gemini' => 'Google Gemini',
  'claude' => 'Anthropic Claude',
  final other => other,
};
