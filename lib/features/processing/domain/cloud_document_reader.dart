import 'dart:typed_data';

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
abstract interface class CloudDocumentReader {
  /// Sends only the extracted text.
  Future<CloudReadResult> readText(String text);

  /// Sends the photo itself. [mimeType]: image/jpeg, image/png or image/webp.
  Future<CloudReadResult> readImage(Uint8List bytes, String mimeType);
}
