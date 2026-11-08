import '../../../documents/domain/hospital_identifiers.dart';
import '../../../documents/domain/medical_details.dart';
import '../../../trends/domain/lab_values.dart';
import '../field_relevance.dart';

/// INDEPENDENT READING: cloud AI reads the whole original document without
/// ever seeing the phone's values. Three layers stay separate:
/// * raw: the service's replies, exactly as received;
/// * cleaned ([IndependentReplyCleaner]): the same shape with harmless
///   formatting removed; every change is logged and the original kept beside
///   it, and no letter or number of a value is ever "corrected";
/// * reconciled (independent_reconciliation.dart).

/// How a discovered piece of information is printed.
enum DiscoveryCategory {
  labelled,
  unlabelled,
  heading;

  static DiscoveryCategory fromWire(Object? v) => switch (v) {
        'unlabelled' => unlabelled,
        'heading' => heading,
        _ => labelled,
      };
}

/// How a discovered item relates to the document's other discovered items.
enum DiscoveryOccurrence {
  /// Printed once.
  single,

  /// The same label with another value, date or section (a repeated
  /// investigation, for example): every printing is kept.
  repeated,

  /// Identical label, value, section and date printed again: shown once;
  /// the pages of every printing are kept in [DiscoveredField.pages].
  duplicate,
}

/// Anything cloud AI read that the app has no named field for. The label is
/// whatever is printed, so a new kind of information needs no new field and
/// no database migration.
class DiscoveredField {
  const DiscoveredField({
    this.label,
    required this.value,
    required this.original,
    this.section,
    required this.category,
    this.date,
    this.pages = const [],
    this.evidence,
    this.uncertain = false,
    this.occurrence = DiscoveryOccurrence.single,
  });

  final String? label;

  /// Cleaned value.
  final String value;

  /// The value exactly as received.
  final String original;
  final String? section;
  final DiscoveryCategory category;
  final DateTime? date;

  /// Every page it is printed on.
  final List<int> pages;
  final String? evidence;

  /// Cloud AI itself marked it unclear.
  final bool uncertain;
  final DiscoveryOccurrence occurrence;

  DiscoveredField copyWith({DiscoveryOccurrence? occurrence, List<int>? pages}) => DiscoveredField(
        label: label,
        value: value,
        original: original,
        section: section,
        category: category,
        date: date,
        pages: pages ?? this.pages,
        evidence: evidence,
        uncertain: uncertain,
        occurrence: occurrence ?? this.occurrence,
      );

  Map<String, Object?> toJson() => {
        'label': label,
        'value': value,
        if (original != value) 'original': original,
        'section': section,
        'category': category.name,
        'date': date?.toIso8601String().substring(0, 10),
        'pages': pages,
        'evidence': evidence,
        'uncertain': uncertain,
        'occurrence': occurrence.name,
      };
}

/// One change the cleaner made.
class CleanupEntry {
  const CleanupEntry(this.path, this.step, this.before, this.after);

  final String path, step;
  final String? before, after;

  Map<String, Object?> toJson() => {'path': path, 'step': step, 'before': before, 'after': after};
}

/// The cleaned layer. [raw] is never changed.
class CleanedReading {
  const CleanedReading({
    required this.raw,
    required this.cleaned,
    required this.log,
    required this.removedRows,
    required this.discoveries,
    required this.excluded,
  });

  final Map<String, Object?> raw;
  final Map<String, Object?> cleaned;
  final List<CleanupEntry> log;

  /// Exact repeats taken out of the cleaned rows (still in [raw]).
  final List<Map<String, Object?>> removedRows;
  final List<DiscoveredField> discoveries;

  /// Discoveries never offered: identifiers, contact details, boilerplate.
  final List<({DiscoveredField field, String reason})> excluded;
}

/// Puts the replies of several six-page batches together, as one reply.
abstract final class IndependentReplyMerger {
  /// [firstPages]: the 1-based document page each batch starts at.
  static Map<String, Object?> merge(List<Map<String, Object?>> replies, List<int> firstPages) {
    if (replies.isEmpty) return const {};
    final out = <String, Object?>{};
    void shift(Object? o, int offset) {
      if (o is! Map || offset == 0) return;
      final page = o['page'];
      if (page is int) o['page'] = page + offset;
      final box = o['evidence_box'];
      if (box is Map && box['page'] is int) box['page'] = (box['page'] as int) + offset;
    }

    bool present(Object? f) => f is Map && '${f['status']}'.toUpperCase() != 'MISSING' && f['value'] != null;
    for (final (n, original) in replies.indexed) {
      final offset = firstPages[n] - 1;
      final reply = _deepCopy(original) as Map<String, Object?>;
      for (final MapEntry(:key, :value) in reply.entries) {
        if (value is List) {
          for (final row in value) {
            shift(row, offset);
          }
          (out[key] ??= <Object?>[]);
          (out[key]! as List).addAll(value);
        } else if (key == 'discharge') {
          if (value is! Map) {
            out.putIfAbsent(key, () => null);
            continue;
          }
          final into = (out[key] ??= <String, Object?>{}) as Map<String, Object?>;
          for (final MapEntry(key: k, value: v) in value.cast<String, Object?>().entries) {
            if (v is List) {
              for (final row in v) {
                shift(row, offset);
              }
              (into[k] ??= <Object?>[]);
              (into[k]! as List).addAll(v);
            } else if (!present(into[k])) {
              shift(v, offset);
              into[k] = v;
            }
          }
        } else if (key == 'imaging') {
          if (out[key] == null) out[key] = value;
        } else if (!present(out[key])) {
          // The first page that prints a field wins; later batches never
          // replace it.
          shift(value, offset);
          out[key] = value;
        }
      }
    }
    return out;
  }
}

Object? _deepCopy(Object? o) => switch (o) {
      final Map<Object?, Object?> m => <String, Object?>{for (final e in m.entries) '${e.key}': _deepCopy(e.value)},
      final List<Object?> l => <Object?>[for (final e in l) _deepCopy(e)],
      _ => o,
    };

/// raw -> cleaned. Formatting only: never changes a letter or digit of a
/// value (a misread stays visible as a conflict), and never removes a row
/// that could be a legitimate repeat.
abstract final class IndependentReplyCleaner {
  static const _sectionHeadings = <String, String>{
    'examination': r'(?:on\s+)?examination(?:\s+findings)?',
    'brief_history': r'(?:brief\s+)?history(?:\s+of\s+present\s+illness)?',
    'presenting_complaints': r'(?:presenting\s+)?complaints?',
    'past_history': r'past\s+(?:medical\s+)?history',
    'hospital_course': r'(?:hospital\s+)?course(?:\s+in\s+(?:the\s+)?hospital)?',
    'condition_at_discharge': r'condition\s+(?:at|on)\s+discharge',
    'advice': r'(?:discharge\s+)?advice',
  };

  static final _doneOn = RegExp(
    r'^(.+?)\s+(?:was|were)\s+done\s+on\s+\S+\s+(?:which|that)\s+(?:revealed|showed)\s+(.+)$',
    caseSensitive: false,
    dotAll: true,
  );
  static final _revealedOnly = RegExp(
    r'^(?:was|were)\s+done\s+on\s+\S+\s+(?:which|that)\s+(?:revealed|showed)\s+(.+)$',
    caseSensitive: false,
    dotAll: true,
  );

  /// Spaces on a line and a space before a comma or semicolon. Line breaks
  /// stay; an identifier never does.
  static String tidy(String v) => redactHospitalIdentifiers(v)
      .split(RegExp(r'\r?\n'))
      .map((l) => l.replaceAll(RegExp(r'[ \t]+'), ' ').replaceAll(RegExp(r' +(?=[,;])'), '').trim())
      .where((l) => l.isNotEmpty)
      .join('\n');

  static CleanedReading clean(Map<String, Object?> raw) {
    final cleaned = _deepCopy(raw) as Map<String, Object?>;
    final log = <CleanupEntry>[];

    String? step(String path, String name, String? before, String? after) {
      if (before != after) log.add(CleanupEntry(path, name, before, after));
      return after;
    }

    // One "F" object: value cleaned, original kept beside it.
    void field(Map<Object?, Object?> f, String path, {String? heading}) {
      final v = f['value'];
      if (v is! String) return;
      var c = tidy(v);
      step(path, 'formatting', v, c);
      if (heading != null) {
        c = step(path, 'section_heading', c, c.replaceFirst(RegExp('^$heading\\s*:\\s*', caseSensitive: false), ''))!;
      }
      if (c != v) {
        f['original_value'] = v;
        f['value'] = c;
      }
    }

    for (final MapEntry(:key, :value) in cleaned.entries) {
      if (value is Map && key != 'discharge' && key != 'imaging') field(value, key);
    }
    final removed = <Map<String, Object?>>[];
    final d = cleaned['discharge'];
    if (d is Map) {
      for (final MapEntry(:key, :value) in d.entries) {
        if (value is Map) field(value, 'discharge.$key', heading: _sectionHeadings[key]);
      }
      if (d['items'] is List) {
        final items = (d['items'] as List).whereType<Map<Object?, Object?>>().toList();
        final seen = <String>{};
        final kept = <Object?>[];
        for (final (i, item) in items.indexed) {
          final path = 'discharge.items[$i]';
          final kind = item['kind'];
          for (final part in const ['text', 'detail']) {
            final v = item[part];
            if (v is! String) continue;
            final c = tidy(v);
            step('$path.$part', 'formatting', v, c);
            if (c != v) {
              item['original_$part'] = v;
              item[part] = c;
            }
          }
          if (kind == 'procedure') {
            final text = item['text'], detail = item['detail'];
            final whole = text is String ? _doneOn.firstMatch(text) : null;
            if (whole != null) {
              item['original_text'] ??= text;
              item['text'] = step('$path.text', 'procedure_sentence', text as String, whole[1]!.trim());
              if (detail == null || detail is String && detail.trim().isEmpty) {
                item['detail'] = step('$path.detail', 'procedure_sentence', null, whole[2]!.trim());
              }
            }
            final after = item['detail'];
            final tail = after is String ? _revealedOnly.firstMatch(after) : null;
            if (tail != null) {
              item['original_detail'] ??= after;
              item['detail'] = step('$path.detail', 'procedure_sentence', after as String, tail[1]!.trim());
            }
          }
          // Only an exact repeat: a test on another date, or with other
          // findings, is a repeated investigation and stays.
          final sig = [kind, item['text'], item['detail'], item['date']].join('\u0001');
          if (seen.add(sig)) {
            kept.add(item);
          } else {
            removed.add({'where': path, 'row': item});
            log.add(CleanupEntry(path, 'exact_duplicate_row', '${item['text']}', null));
          }
        }
        d['items'] = kept;
      }
    }
    if (cleaned['lab_results'] is List) {
      cleaned['lab_results'] = _dedupeLabs(cleaned['lab_results']! as List, removed, log);
    }
    final (discoveries, excluded) = _discoveries(cleaned['discovered_fields'], log);
    return CleanedReading(
      raw: raw,
      cleaned: cleaned,
      log: log,
      removedRows: removed,
      discoveries: discoveries,
      excluded: excluded,
    );
  }

  /// Rows the app's own repeat check calls the same result AND that carry the
  /// same printed date. Serial results stay.
  static List<Object?> _dedupeLabs(List<Object?> rows, List<Map<String, Object?>> removed, List<CleanupEntry> log) {
    String? s(Object? v) => v is String ? v : null;
    final kept = <Object?>[];
    final results = <LabResult>[];
    final dates = <String?>[];
    for (final (i, r) in rows.indexed) {
      if (r is! Map) continue;
      final lab = LabResult(
        testName: s(r['test_name']) ?? '',
        value: s(r['value']),
        unit: s(r['unit']),
        referenceRange: s(r['reference_range']),
        method: s(r['method']),
      );
      final date = s(r['result_date']);
      var repeat = false;
      for (var j = 0; j < results.length && !repeat; j++) {
        repeat = dates[j] == date && isSameLabResult(results[j], lab);
      }
      if (repeat) {
        removed.add({'where': 'lab_results[$i]', 'row': r});
        log.add(CleanupEntry('lab_results[$i]', 'same_result_printed_again', lab.testName, null));
        continue;
      }
      results.add(lab);
      dates.add(date);
      kept.add(r);
    }
    return kept;
  }

  static (List<DiscoveredField>, List<({DiscoveredField field, String reason})>) _discoveries(
    Object? raw,
    List<CleanupEntry> log,
  ) {
    final out = <DiscoveredField>[];
    final excluded = <({DiscoveredField field, String reason})>[];
    final byKey = <String, int>{};
    for (final (i, r) in (raw is List ? raw : const <Object?>[]).indexed) {
      if (r is! Map || r['value'] is! String) continue;
      final original = r['value'] as String;
      final value = tidy(original);
      if (value.isEmpty) continue;
      String? text(Object? v) => v is String && v.trim().isNotEmpty ? tidy(v) : null;
      final label = text(r['label']);
      final page = r['page'] is int ? r['page'] as int : null;
      final date = r['date'] is String ? DateTime.tryParse(r['date'] as String) : null;
      final f = DiscoveredField(
        label: label,
        value: value,
        original: original,
        section: text(r['section']),
        category: DiscoveryCategory.fromWire(r['category']),
        date: date,
        pages: [?page],
        evidence: r['evidence'] is String ? redactHospitalIdentifiers(r['evidence'] as String) : null,
        uncertain: '${r['status']}'.toUpperCase() == 'UNCERTAIN',
      );
      final relevance = label != null
          ? FieldRelevanceClassifier.field(label, value)
          : stripHospitalIdentifiers(value).isEmpty
              ? const RelevanceDecision(FieldRelevance.exclude, RelevanceReason.hospitalIdentifier)
              : const RelevanceDecision(FieldRelevance.keep, RelevanceReason.clinical);
      if (relevance.excluded || value.contains(removedIdentifier)) {
        final why = relevance.excluded ? relevance.reason.name : 'hospitalIdentifier';
        excluded.add((field: f, reason: why));
        log.add(CleanupEntry('discovered_fields[$i]', 'excluded_$why', label, null));
        continue;
      }
      final key = [_key(label), _key(value), _key(f.section), r['date']].join('\u0001');
      final first = byKey[key];
      if (first != null) {
        out[first] = out[first].copyWith(
          occurrence: DiscoveryOccurrence.duplicate,
          pages: {...out[first].pages, ?page}.toList(),
        );
        log.add(CleanupEntry('discovered_fields[$i]', 'identical_printing', label ?? value, null));
        continue;
      }
      byKey[key] = out.length;
      out.add(f);
    }
    // The same label with another value, date or section: every one stays.
    final labels = <String, int>{};
    for (final f in out) {
      if (f.label != null) labels.update(_key(f.label), (n) => n + 1, ifAbsent: () => 1);
    }
    return (
      [
        for (final f in out)
          f.label != null && labels[_key(f.label)]! > 1 ? f.copyWith(occurrence: DiscoveryOccurrence.repeated) : f,
      ],
      excluded,
    );
  }

  static String _key(String? s) => (s ?? '').toLowerCase().replaceAll(RegExp(r'[\s:]+'), ' ').trim();
}
