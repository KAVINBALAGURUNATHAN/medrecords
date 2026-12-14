/// An online look-up of medicine names read by AI (backend POST
/// /v1/verify-medicine-names). Only the name strings are sent: no image,
/// patient name or date. The answers are hints for the person checking the
/// original; they never verify a medicine and are never stored.
library;

enum NameCheckStatus {
  /// The name was found as written.
  found,

  /// A medicine with a close but different spelling was found.
  differentSpelling,

  /// Nothing like it was found.
  notFound,

  /// The service could not tell.
  unclear;

  static NameCheckStatus parse(Object? v) => switch (v) {
        'found' => found,
        'different_spelling' => differentSpelling,
        'not_found' => notFound,
        _ => unclear,
      };
}

class NameCheckSource {
  const NameCheckSource({required this.title, required this.url});

  final String title;

  /// Only http(s) links are kept.
  final Uri url;
}

class NameCheckResult {
  const NameCheckResult({
    required this.status,
    this.matchedName,
    this.generic,
    this.form,
    this.sources = const [],
  });

  /// No answer (offline, error or a reply that could not be read).
  static const unknown = NameCheckResult(status: NameCheckStatus.unclear);

  final NameCheckStatus status;
  final String? matchedName;
  final String? generic;
  final String? form;
  final List<NameCheckSource> sources;

  /// Worth a "Mismatch" on the list: not found, or found with another spelling.
  bool get isMismatch => status == NameCheckStatus.notFound || status == NameCheckStatus.differentSpelling;

  static String? _s(Object? v) {
    if (v is! String) return null;
    final t = v.trim();
    return t.isEmpty ? null : t;
  }

  /// One entry of the reply's `results`. Anything unexpected reads as unclear.
  static NameCheckResult parse(Object? json) {
    if (json is! Map) return unknown;
    var status = NameCheckStatus.parse(json['status']);
    final matched = _s(json['matched_name']);
    // "Did you mean" needs a name to suggest; "found" may show the input.
    if (status == NameCheckStatus.differentSpelling && matched == null) status = NameCheckStatus.unclear;
    final sources = <NameCheckSource>[];
    if (json['sources'] case final List list) {
      for (final s in list) {
        if (s is! Map) continue;
        final url = Uri.tryParse(_s(s['url']) ?? '');
        if (url == null || !(url.scheme == 'https' || url.scheme == 'http') || url.host.isEmpty) continue;
        sources.add(NameCheckSource(title: _s(s['title']) ?? url.host, url: url));
      }
    }
    return NameCheckResult(
      status: status,
      matchedName: matched,
      generic: _s(json['generic']),
      form: _s(json['form']),
      sources: List.unmodifiable(sources),
    );
  }
}

/// Looks medicine names up online. Implemented by the cloud client.
abstract interface class MedicineNameVerifier {
  /// One result per name, in the same order.
  Future<List<NameCheckResult>> verifyMedicineNames(List<String> names);
}

/// The cache key of a name: trimmed, lower case, single spaces.
String normalizeMedicineName(String name) => name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
