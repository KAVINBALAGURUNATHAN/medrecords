import 'dart:typed_data';

/// One page image that was sent to cloud AI (a photo, or a rendered page of
/// a scanned PDF). Held in memory only, for the review screen's
/// "From the document" thumbnails; never saved.
class CloudPage {
  const CloudPage(this.bytes, this.mimeType);

  final Uint8List bytes;

  /// image/jpeg, image/png or image/webp.
  final String mimeType;
}

/// Where on a page image a value was read, as returned by cloud AI
/// (`evidence_box` in the reply): [page] is 1-based, the edges are
/// normalised to 0-1000 of the page image's width (x) and height (y).
///
/// Only ever built through [tryParse], which rejects anything that is not
/// a sane box inside a page that was actually sent. The box only locates
/// the value for the user; it never makes a value more trusted.
class EvidenceBox {
  const EvidenceBox._(this.page, this.x0, this.y0, this.x1, this.y1);

  final int page;
  final double x0, y0, x1, y1;

  /// A box over more than this share of the page shows nothing useful.
  static const maxAreaShare = 0.6;

  /// Each side must be at least this many thousandths of the page.
  static const minSide = 4.0;

  /// A valid box on one of [pageCount] pages, or null.
  static EvidenceBox? tryParse(Object? raw, {required int pageCount}) {
    if (raw is! Map) return null;
    final page = raw['page'];
    if (page is! int || page < 1 || page > pageCount) return null;
    final box = raw['box'];
    if (box is! List || box.length != 4) return null;
    final v = <double>[];
    for (final c in box) {
      if (c is! num || c.isNaN || c < 0 || c > 1000) return null;
      v.add(c.toDouble());
    }
    final w = v[2] - v[0];
    final h = v[3] - v[1];
    if (w < minSide || h < minSide) return null;
    if (w * h > maxAreaShare * 1000 * 1000) return null;
    return EvidenceBox._(page, v[0], v[1], v[2], v[3]);
  }

  /// The box as fractions (0-1) of the page, padded by [pad] (fraction of
  /// the page) on each side so the crop shows a little context, and clamped
  /// to the page.
  ({double left, double top, double right, double bottom}) fractions({double pad = 0.015}) => (
    left: (x0 / 1000 - pad).clamp(0.0, 1.0),
    top: (y0 / 1000 - pad).clamp(0.0, 1.0),
    right: (x1 / 1000 + pad).clamp(0.0, 1.0),
    bottom: (y1 / 1000 + pad).clamp(0.0, 1.0),
  );

  @override
  bool operator ==(Object other) =>
      other is EvidenceBox && other.page == page && other.x0 == x0 && other.y0 == y0 && other.x1 == x1 && other.y1 == y1;

  @override
  int get hashCode => Object.hash(page, x0, y0, x1, y1);

  @override
  String toString() => 'EvidenceBox(p$page [$x0, $y0, $x1, $y1])';
}

/// The valid evidence boxes of one cloud reply read from page images.
/// Holds positions only (no values); medicine and lab boxes are keyed by
/// the normalised name the model returned.
class EvidenceIndex {
  const EvidenceIndex({this.fields = const {}, this.medicines = const {}, this.labs = const {}});

  static const empty = EvidenceIndex();

  /// Reply field name ("doctor", "document_date", ...) -> box.
  final Map<String, EvidenceBox> fields;

  /// [nameKey] of a medicine name -> boxes, in reply order (a medicine can
  /// be written on more than one page).
  final Map<String, List<EvidenceBox>> medicines;
  final Map<String, List<EvidenceBox>> labs;

  bool get isEmpty => fields.isEmpty && medicines.isEmpty && labs.isEmpty;

  /// Box of the first place [name] was read, if any.
  EvidenceBox? medicine(String name) => medicines[nameKey(name)]?.first;
  EvidenceBox? lab(String name) => labs[nameKey(name)]?.first;

  /// Lower-case letters and digits only, single-spaced.
  static String nameKey(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

  /// Reads every `evidence_box` of [reply], keeping only valid boxes on one
  /// of the [pageCount] pages sent. Text input (pageCount 0) has none.
  static EvidenceIndex fromReply(Map<String, Object?> reply, {required int pageCount}) {
    if (pageCount < 1) return empty;
    final fields = <String, EvidenceBox>{};
    final meds = <String, List<EvidenceBox>>{};
    final labs = <String, List<EvidenceBox>>{};
    for (final MapEntry(:key, :value) in reply.entries) {
      if (value is Map) {
        final box = EvidenceBox.tryParse(value['evidence_box'], pageCount: pageCount);
        if (box != null) fields[key] = box;
      } else if (value is List && (key == 'medicines' || key == 'lab_results')) {
        final target = key == 'medicines' ? meds : labs;
        final nameField = key == 'medicines' ? 'name' : 'test_name';
        for (final item in value) {
          if (item is! Map) continue;
          final name = item[nameField];
          final box = EvidenceBox.tryParse(item['evidence_box'], pageCount: pageCount);
          if (name is! String || box == null) continue;
          (target[nameKey(name)] ??= []).add(box);
        }
      }
    }
    return EvidenceIndex(fields: fields, medicines: meds, labs: labs);
  }
}
