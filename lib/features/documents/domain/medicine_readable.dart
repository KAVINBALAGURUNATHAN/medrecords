import '../../../core/utils/date_format.dart';
import '../../../l10n/l10n.dart';
import '../../medicines/domain/dose_time.dart';
import '../../medicines/domain/schedule_suggestions.dart';
import 'medical_details.dart';

// A plain-language reading of one prescribed medicine, for display only.
// Every piece is read from what is written; anything not understood with
// confidence is left null so the screen shows the original text instead.
// No dose advice, drug information or interactions are ever added.

/// The kind of medicine, from "Tab." / "Cap." / "Syp." etc. or words in
/// the name.
enum MedicineForm {
  tablet('Tablet', 'tablet'),
  capsule('Capsule', 'capsule'),
  syrup('Syrup', null),
  suspension('Suspension', null),
  injection('Injection', null),
  eyeDrops('Eye drops', 'drop'),
  earDrops('Ear drops', 'drop'),
  nasalDrops('Nose drops', 'drop'),
  drops('Drops', 'drop'),
  ointment('Ointment', null),
  cream('Cream', null),
  gel('Gel', null),
  lotion('Lotion', null),
  inhaler('Inhaler', 'puff'),
  nasalSpray('Nasal spray', 'spray'),
  sachet('Sachet', 'sachet'),
  powder('Powder', null);

  const MedicineForm(this.englishLabel, this.unit);

  /// "Tablet": English, for matching words in the medicine name.
  final String englishLabel;

  /// The form's name in the user's language, for display.
  String get label {
    final l = currentL10n;
    return switch (this) {
      tablet => l.medFormTablet,
      capsule => l.medFormCapsule,
      syrup => l.medFormSyrup,
      suspension => l.medFormSuspension,
      injection => l.medFormInjection,
      eyeDrops => l.medFormEyeDrops,
      earDrops => l.medFormEarDrops,
      nasalDrops => l.medFormNasalDrops,
      drops => l.medFormDrops,
      ointment => l.medFormOintment,
      cream => l.medFormCream,
      gel => l.medFormGel,
      lotion => l.medFormLotion,
      inhaler => l.medFormInhaler,
      nasalSpray => l.medFormNasalSpray,
      sachet => l.medFormSachet,
      powder => l.medFormPowder,
    };
  }

  /// What one counted dose is called ("1 tablet", "2 puffs"); null when
  /// a bare number would not say what it counts.
  final String? unit;

  bool get isLiquid => this == syrup || this == suspension;
  bool get isDrops => this == eyeDrops || this == earDrops || this == nasalDrops || this == drops;
  bool get isSkin => this == ointment || this == cream || this == gel || this == lotion;
}

/// A part of the day on the "when to take" strip.
enum DoseSlot {
  morning,
  afternoon,
  evening,
  night;

  /// "Morning" (in the user's language).
  String get label => switch (this) {
    morning => currentL10n.medSlotMorning,
    afternoon => currentL10n.medSlotAfternoon,
    evening => currentL10n.medSlotEvening,
    night => currentL10n.medSlotNight,
  };

  /// "in the morning" (in the user's language).
  String get phrase => switch (this) {
    morning => currentL10n.medSlotMorningPhrase,
    afternoon => currentL10n.medSlotAfternoonPhrase,
    evening => currentL10n.medSlotEveningPhrase,
    night => currentL10n.medSlotNightPhrase,
  };
}

/// One column of the strip: [taken] or not, with the amount when written.
class SlotDose {
  const SlotDose(this.slot, {required this.taken, this.amount});

  final DoseSlot slot;
  final bool taken;

  /// "1", "½", "5 ml"; null when taken but no amount was written.
  final String? amount;
}

class ReadableMedicine {
  const ReadableMedicine({
    required this.displayName,
    required this.original,
    this.form,
    this.doses = const [],
    this.plainSchedule,
    this.food,
    this.duration,
    this.endDate,
    this.route,
    this.instructions,
  });

  final MedicineForm? form;

  /// The name without the form prefix, strength kept ("Dolo 650").
  final String displayName;

  /// Columns of the "when to take" strip; empty when the times of day were
  /// not clearly written.
  final List<SlotDose> doses;

  /// "1 tablet in the morning and 1 at night", "Twice a day"; null when
  /// not understood.
  final String? plainSchedule;

  /// "After food", "Before food", "With food".
  final String? food;

  /// "For 5 days", "Continue until your doctor says", "Till your next visit".
  final String? duration;

  /// Last day of the course, from the prescription date and [duration].
  final DateTime? endDate;

  /// "Apply on the skin", "Put in the eye".
  final String? route;

  /// Written instructions not already shown as [food] or [duration].
  final String? instructions;

  /// Everything as printed, for checking against the paper.
  final String original;

  bool get hasSlots => doses.isNotEmpty;

  /// "For 5 days, until 10 Oct 2026".
  String? get durationText {
    final d = duration;
    if (d == null) return null;
    final end = endDate;
    return end == null ? d : currentL10n.medUntilDate(d, formatShortDate(end));
  }

  /// "Dolo 650 tablet".
  String get nameWithForm {
    final f = form;
    if (f == null || displayName.toLowerCase().contains(f.englishLabel.toLowerCase())) return displayName;
    return '$displayName ${f.label.toLowerCase()}';
  }

  /// One sentence-by-sentence reading for screen readers.
  String get semanticsLabel {
    final parts = <String>[
      nameWithForm,
      ?plainSchedule,
      ?food,
      if (durationText != null) _longDuration(),
      ?route,
      ?instructions,
    ];
    return '${parts.map(_sentence).join(' ')} ${currentL10n.medOnPrescription(original)}';
  }

  String _longDuration() {
    final end = endDate;
    return end == null ? duration! : currentL10n.medUntilDate(duration!, formatLongDate(end));
  }
}

String _sentence(String s) {
  final t = s.trim();
  return RegExp(r'[.!?]$').hasMatch(t) ? t : '$t.';
}

// ---------------------------------------------------------------------------
// Form and name.

/// Form words, longest first so "eye drops" wins over "drops".
final List<(RegExp, MedicineForm)> _formWords = [
  (RegExp(r'\b(eye\s*drops?|e/d)\b'), MedicineForm.eyeDrops),
  (RegExp(r'\b(ear\s*drops?)\b'), MedicineForm.earDrops),
  (RegExp(r'\b(nasal\s*drops?|nose\s*drops?)\b'), MedicineForm.nasalDrops),
  (RegExp(r'\b(nasal\s*spray)\b'), MedicineForm.nasalSpray),
  (RegExp(r'\b(tabs?|tablets?|tab)\b'), MedicineForm.tablet),
  (RegExp(r'\b(caps?|capsules?)\b'), MedicineForm.capsule),
  (RegExp(r'\b(syp|syr|syrup)\b'), MedicineForm.syrup),
  (RegExp(r'\b(susp|suspension)\b'), MedicineForm.suspension),
  (RegExp(r'\b(inj|injection)\b'), MedicineForm.injection),
  (RegExp(r'\b(drops?|drp|gtt)\b'), MedicineForm.drops),
  (RegExp(r'\b(oint|ointment)\b'), MedicineForm.ointment),
  (RegExp(r'\b(cream|crm)\b'), MedicineForm.cream),
  (RegExp(r'\b(gel)\b'), MedicineForm.gel),
  (RegExp(r'\b(lotion)\b'), MedicineForm.lotion),
  (RegExp(r'\b(inhaler|inh|rotacaps?|mdi)\b'), MedicineForm.inhaler),
  (RegExp(r'\b(sachets?|sach)\b'), MedicineForm.sachet),
  (RegExp(r'\b(powder|pwd)\b'), MedicineForm.powder),
];

/// A form word with its dot at the start of a name ("Tab.", "Cap ", "Syp.").
final _formPrefix = RegExp(
  r'^\s*(eye\s*drops?|ear\s*drops?|nasal\s*drops?|nasal\s*spray|tabs?|tablets?|caps?|capsules?|syp|syr|syrup|susp|suspension|'
  r'inj|injection|drops?|drp|gtt|oint|ointment|cream|crm|gel|lotion|inhaler|inh|sachets?|sach|powder|pwd)\b\.?\s*',
  caseSensitive: false,
);

/// A form word at the end of a name ("Atorvastatin 10 mg tablet").
final _formSuffix = RegExp(
  r'\s+(tablets?|tabs?|capsules?|caps?|syrup|suspension|injection|ointment|cream|gel|lotion|inhaler|sachets?|'
  r'eye\s*drops?|ear\s*drops?|drops)\.?\s*$',
  caseSensitive: false,
);

MedicineForm? _formIn(String text) {
  final t = text.toLowerCase();
  for (final (re, form) in _formWords) {
    if (re.hasMatch(t)) return form;
  }
  return null;
}

/// Suffixes kept in capitals when a shouted name is softened.
const _keepCaps = {
  'SR', 'XR', 'MR', 'CR', 'ER', 'XL', 'DSR', 'CV', 'LS', 'OD', 'DS', 'MF', 'IP', 'HCL', 'HCl', //
  'TR', 'LA', 'PR', 'MD', 'DT', 'EC', 'IV', 'IM', 'SC', 'D3', 'B12', 'K2', 'PLUS',
};

String _displayName(String name) {
  var n = name.trim().replaceFirst(_formPrefix, '');
  n = n.replaceFirst(_formSuffix, '').trim();
  if (n.isEmpty) n = name.trim();
  // "DOLO 650" -> "Dolo 650"; mixed-case names are kept as written.
  final letters = n.replaceAll(RegExp('[^A-Za-z]'), '');
  final caps = letters.replaceAll(RegExp('[^A-Z]'), '').length;
  if (letters.isEmpty || caps / letters.length <= 0.8) return n;
  return n.splitMapJoin(
    RegExp(r'[A-Za-z][A-Za-z0-9]*'),
    onMatch: (m) {
      final w = m[0]!;
      if (w.length <= 2 || _keepCaps.contains(w) || RegExp(r'\d').hasMatch(w)) return w;
      return w[0] + w.substring(1).toLowerCase();
    },
  );
}

// ---------------------------------------------------------------------------
// Amounts.

/// One dose as written: a number and, when known, what it counts.
class _Amount {
  const _Amount(this.n, [this.unit]);
  final String n;
  final String? unit;
}

const _measures = {'ml', 'tsp', 'tbsp', 'IU', 'units'};

String _fraction(String p) => switch (p.replaceAll(' ', '')) {
  '1/2' || '0.5' || '.5' => '½',
  '1/4' || '0.25' || '.25' => '¼',
  '3/4' || '0.75' || '.75' => '¾',
  '1.5' || '11/2' || '1½' => '1½',
  final s => s,
};

bool _taken(String part) => part.contains(RegExp('[½¼¾]')) || RegExp('[1-9]').hasMatch(part);

/// The dosage column when it is only an amount ("1 tablet", "5 ml", "½",
/// "2 puffs"). A strength such as "500 mg" is not an amount.
final _dosageAmount = RegExp(
  r'^\s*(\d+(?:\.\d+)?|\d\s*/\s*\d|½|¼|¾|1½)\s*'
  r'(tabs?|tablets?|caps?|capsules?|ml|tsp|teaspoons?|tbsp|tablespoons?|puffs?|drops?|sachets?|units?|iu)?\.?\s*$',
  caseSensitive: false,
);

_Amount? _amountFromDosage(String? dosage, MedicineForm? form) {
  final m = _dosageAmount.firstMatch(dosage ?? '');
  if (m == null) return null;
  final n = _fraction(m.group(1)!);
  final u = m.group(2)?.toLowerCase();
  final unit = switch (u) {
    null => form?.unit,
    final u when u.startsWith('tab') => 'tablet',
    final u when u.startsWith('cap') => 'capsule',
    'ml' => 'ml',
    final u when u.startsWith('teaspoon') || u == 'tsp' => 'tsp',
    final u when u.startsWith('tablespoon') || u == 'tbsp' => 'tbsp',
    final u when u.startsWith('puff') => 'puff',
    final u when u.startsWith('drop') => 'drop',
    final u when u.startsWith('sachet') => 'sachet',
    'iu' => 'IU',
    _ => 'units',
  };
  return _Amount(n, unit);
}

/// Short text for a strip column: "1", "½", "5 ml".
String _stripText(_Amount a) => a.unit != null && _measures.contains(a.unit) ? _unitText(a.n, a.unit!, plural: true) : a.n;

/// "2 tablets", "5 ml", "2 units" in the user's language.
String _unitText(String n, String unit, {required bool plural}) {
  final l = currentL10n;
  return switch (unit) {
    'tablet' => plural ? l.medUnitTablets(n) : l.medUnitTablet(n),
    'capsule' => plural ? l.medUnitCapsules(n) : l.medUnitCapsule(n),
    'puff' => plural ? l.medUnitPuffs(n) : l.medUnitPuff(n),
    'drop' => plural ? l.medUnitDrops(n) : l.medUnitDrop(n),
    'spray' => plural ? l.medUnitSprays(n) : l.medUnitSpray(n),
    'sachet' => plural ? l.medUnitSachets(n) : l.medUnitSachet(n),
    'units' => l.medUnitUnits(n),
    _ => '$n $unit', // ml, tsp, tbsp, IU: abbreviations, not translated
  };
}

/// "1 tablet", "2 tablets", "½ tablet", "5 ml"; [noun] false gives "1".
String _spoken(_Amount a, {bool noun = true}) {
  final unit = a.unit;
  if (unit == null) return a.n;
  if (_measures.contains(unit)) return _unitText(a.n, unit, plural: true);
  if (!noun) return a.n;
  final plural = RegExp(r'^\d+(\.\d+)?$').hasMatch(a.n) ? double.parse(a.n) > 1 : a.n.startsWith('1½');
  return _unitText(a.n, unit, plural: plural);
}

String _capitalise(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "1 tablet in the morning and 1 at night"; "In the morning and at night".
String _slotSentence(List<(DoseSlot, _Amount?)> taken) {
  final parts = [
    for (final (i, (slot, amount)) in taken.indexed)
      amount == null ? slot.phrase : currentL10n.medSlotDose(_spoken(amount, noun: i == 0), slot.phrase),
  ];
  final joined = parts.length == 1
      ? parts.single
      : currentL10n.medListAnd(parts.sublist(0, parts.length - 1).join(', '), parts.last);
  return _capitalise(joined);
}

// ---------------------------------------------------------------------------
// When to take.

String _norm(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'(?<=[a-z])\.(?=[a-z]|\s|$|\))'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

final _asNeeded = RegExp(
  r'\b(sos|prn|as needed|as required|when needed|when required|if needed|if required|if necessary|as and when|on demand)\b',
);
final _stat = RegExp(r'\b(stat|immediately|at once)\b');
final _everyHours = RegExp(r'\bq\s?(\d{1,2})\s?(?:h|hrs?|hourly)\b|\bevery\s+(\d{1,2})\s*(?:hours?|hrs?|h)\b');
final _weekly = RegExp(r'\b(weekly|once a week|once weekly|once in a week)\b');
final _alternate = RegExp(r'\b(alternate days?|every other day|alt days?|on alternate days)\b');
final _slotWord = RegExp(r'\b(morning|mane|afternoon|noon|evening|night|nightly|bedtime|bed time|hs|qhs|nocte)\b');
final _bedtime = RegExp(r'\b(bedtime|bed time|hs|qhs|nocte)\b');
final _count4 = RegExp(r'\b(qid|qds|four times|4 times|4\s?x)\b');
final _count3 = RegExp(r'\b(tds|tid|thrice|three times|3 times|3\s?x)\b');
final _count2 = RegExp(r'\b(bd|bid|twice|two times|2 times|2\s?x)\b');
final _count1 = RegExp(r'\b(od|qd|once|one time|1 time|1\s?x)\b');
final _daily = RegExp(r'\b(daily|every day|a day|per day)\b');

final _slotOf = <DoseTime, DoseSlot>{
  DaySlots.morning: DoseSlot.morning,
  DaySlots.afternoon: DoseSlot.afternoon,
  DaySlots.evening: DoseSlot.evening,
  DaySlots.night: DoseSlot.night,
};

/// The strip columns: morning, afternoon, (evening,) night.
List<SlotDose> _columns(Map<DoseSlot, _Amount?> taken, {required bool fourSlots}) => [
  for (final slot in DoseSlot.values)
    if (slot != DoseSlot.evening || fourSlots)
      SlotDose(
        slot,
        taken: taken.containsKey(slot),
        amount: taken[slot] == null ? null : _stripText(taken[slot]!),
      ),
];

typedef _Schedule = ({List<SlotDose> doses, String? sentence});

const _Schedule _none = (doses: <SlotDose>[], sentence: null);

_Schedule _schedule(String written, String? dosage, MedicineForm? form, {required bool allowCounts}) {
  final text = _norm(written);
  if (text.isEmpty) return _none;
  final perDose = _amountFromDosage(dosage, form);
  final l = currentL10n;
  String withAmount(String s) => perDose == null ? _capitalise(s) : l.medWithAmount(_spoken(perDose), s.toLowerCase());

  if (_asNeeded.hasMatch(text)) {
    final tag = text.contains(RegExp(r'\bsos\b'))
        ? ' (SOS)'
        : text.contains(RegExp(r'\bprn\b'))
        ? ' (PRN)'
        : '';
    return (doses: const [], sentence: l.medOnlyWhenNeeded(tag));
  }
  if (_stat.hasMatch(text)) {
    final tag = text.contains(RegExp(r'\bstat\b')) ? ' (STAT)' : '';
    return (doses: const [], sentence: l.medStat(tag));
  }

  final parts = dosePatternParts(written);
  if (parts != null) return _fromPattern(parts, perDose, form);

  if (!allowCounts) return _none;

  final hours = _everyHours.firstMatch(text);
  if (hours != null) {
    final n = int.parse(hours.group(1) ?? hours.group(2)!);
    if (n < 1 || n > 72) return _none;
    return (doses: const [], sentence: withAmount(l.medEveryHours(n)));
  }
  if (_weekly.hasMatch(text)) return (doses: const [], sentence: withAmount(l.medOnceAWeek));
  if (_alternate.hasMatch(text)) return (doses: const [], sentence: withAmount(l.medEveryOtherDay));

  final slotWords = {for (final m in _slotWord.allMatches(text)) _slotKey(m[1]!)};
  if (slotWords.isNotEmpty) {
    final suggestion = suggestSchedule(text.replaceAll(RegExp(r'\bqhs\b'), 'hs'));
    final slots = [for (final t in suggestion.times) ?_slotOf[t]];
    if (suggestion.asNeeded || slots.length != suggestion.times.length || slots.length != slotWords.length) {
      return _none;
    }
    final taken = {for (final s in slots) s: perDose};
    final doses = _columns(taken, fourSlots: taken.containsKey(DoseSlot.evening));
    if (slots.length == 1 && slots.single == DoseSlot.night && _bedtime.hasMatch(text)) {
      final s = perDose == null ? l.medBedtimeOnce : l.medBedtimeAmount(_spoken(perDose));
      return (doses: doses, sentence: _capitalise(s));
    }
    return (doses: doses, sentence: _slotSentence([for (final s in slots) (s, perDose)]));
  }

  final counts = [
    if (_count4.hasMatch(text)) 4,
    if (_count3.hasMatch(text)) 3,
    if (_count2.hasMatch(text)) 2,
    if (_count1.hasMatch(text)) 1,
  ];
  final count = switch (counts) {
    [] => _daily.hasMatch(text) ? 1 : null,
    [final c] => c,
    _ => null,
  };
  final phrase = count == null ? null : l.medTimesADay(count);
  return (doses: const [], sentence: phrase == null ? null : withAmount(phrase));
}

/// Groups the words for one part of the day.
String _slotKey(String word) => switch (word) {
  'morning' || 'mane' => 'morning',
  'afternoon' || 'noon' => 'afternoon',
  'evening' => 'evening',
  _ => 'night',
};

_Schedule _fromPattern(List<String> parts, _Amount? perDose, MedicineForm? form) {
  final four = parts.length == 4;
  final slots = four ? DoseSlot.values : const [DoseSlot.morning, DoseSlot.afternoon, DoseSlot.night];
  final takenParts = parts.where(_taken).toList();
  if (takenParts.isEmpty) return _none;
  // "1-0-1" with "5 ml" or "1 tablet" in the dosage column: each 1 is that amount.
  final useDosage = perDose != null && takenParts.every((p) => p.trim() == '1');
  final countUnit = switch (perDose?.unit) {
    null => form?.unit,
    final u when !_measures.contains(u) => u,
    _ => null,
  };
  final taken = <DoseSlot, _Amount?>{
    for (final (i, p) in parts.indexed)
      if (_taken(p)) slots[i]: useDosage ? perDose : _Amount(_fraction(p.trim()), countUnit),
  };
  return (
    doses: _columns(taken, fourSlots: four),
    sentence: _slotSentence([for (final e in taken.entries) (e.key, e.value)]),
  );
}

// ---------------------------------------------------------------------------
// Food, duration, route.

final _beforeFood = RegExp(
  r'\b(ac|bf|b/f|before (food|foods|meals?|breakfast|lunch|dinner|eating)|empty stomach|on an empty stomach)\b',
);
final _afterFood = RegExp(r'\b(pc|af|a/f|after (food|foods|meals?|breakfast|lunch|dinner|eating))\b');
final _withFood = RegExp(r'\b(with (food|meals?|milk))\b');

/// "After food" etc.; null when none is written or two disagree.
String? _food(String text) {
  final found = <String>{};
  final l = currentL10n;
  String phrase(RegExpMatch m, String abbreviation) {
    final w = m[0]!;
    if (w.contains(' ') && !w.endsWith('food') && !w.endsWith('foods')) {
      if (w.contains('empty')) return l.medEmptyStomach;
      final what = w.substring(w.indexOf(' ') + 1);
      return w.startsWith('before')
          ? l.medFoodBefore(what)
          : w.startsWith('after')
          ? l.medFoodAfter(what)
          : l.medFoodWith(what);
    }
    return abbreviation;
  }

  for (final m in _beforeFood.allMatches(text)) {
    found.add(phrase(m, l.medBeforeFood));
  }
  for (final m in _afterFood.allMatches(text)) {
    found.add(phrase(m, l.medAfterFood));
  }
  for (final m in _withFood.allMatches(text)) {
    found.add(phrase(m, l.medWithFood));
  }
  return found.length == 1 ? found.single : null;
}

/// When a medicine is taken with respect to food, as chosen in the
/// reminder setup sheet.
enum FoodTiming {
  before('Before food'),
  after('After food'),
  withFood('With food');

  const FoodTiming(this.written);

  /// How it is stored in a plan's instructions (English, so the readable
  /// card can show it in the user's language).
  final String written;
}

/// The single food timing written in [text]; null when none is written or
/// two disagree.
FoodTiming? foodTimingIn(String? text) {
  if (text == null || text.trim().isEmpty) return null;
  final t = _norm(text);
  final found = {
    if (_beforeFood.hasMatch(t)) FoodTiming.before,
    if (_afterFood.hasMatch(t)) FoodTiming.after,
    if (_withFood.hasMatch(t)) FoodTiming.withFood,
  };
  return found.length == 1 ? found.single : null;
}

RegExp _anyCase(RegExp r) => RegExp(r.pattern, caseSensitive: false);

/// [instructions] with any food timing replaced by [timing] (written
/// first), or removed when [timing] is null. Other text is kept as typed.
String setFoodTiming(String? instructions, FoodTiming? timing) {
  var rest = instructions ?? '';
  for (final r in [_beforeFood, _afterFood, _withFood]) {
    rest = rest.replaceAll(_anyCase(r), ' ');
  }
  rest = rest
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAllMapped(RegExp(r'\s+([,.;])'), (m) => m[1]!)
      .replaceAll(RegExp(r'^[\s,.;]+|[\s,;]+$'), '')
      .trim();
  if (timing == null) return rest;
  return rest.isEmpty ? timing.written : '${timing.written}. $rest';
}

final _nextVisit = RegExp(r'\b(till|until|upto|up to)\s+(the\s+)?(next\s+)?(visit|review|follow\s*-?up)\b');
final _continue = RegExp(r'\b(continue|continued|continuous|long term|long-term|lifelong|life long|ongoing|indefinitely)\b');

/// A course length inside other text, only when introduced by "x" or "for".
final _periodInText = RegExp(
  r'(?:\bx|×|\bfor)\s*((?:\d+|one|two|three|four|five|six|seven|ten|fourteen|fifteen|thirty|an?)\s*'
  r'(?:days?|d|weeks?|wks?|w|months?|mths?|m)\b)',
);

typedef _Duration = ({String? text, DateTime? end, String? matched});

String _periodText((int, CourseUnit) p) {
  final (n, unit) = p;
  return switch (unit) {
    CourseUnit.day => currentL10n.medForDays(n),
    CourseUnit.week => currentL10n.medForWeeks(n),
    CourseUnit.month => currentL10n.medForMonths(n),
  };
}

_Duration _duration(String? written, String otherText, DateTime? prescribedOn) {
  const none = (text: null, end: null, matched: null);
  final d = _norm(written ?? '');
  if (d.isNotEmpty) {
    if (_nextVisit.hasMatch(d)) return (text: currentL10n.medTillNextVisit, end: null, matched: null);
    if (_continue.hasMatch(d)) return (text: currentL10n.medContinueUntilDoctor, end: null, matched: null);
    final p = coursePeriod(d);
    if (p == null) return none;
    return (text: _periodText(p), end: suggestEndDate(d, prescribedOn), matched: null);
  }
  final o = _norm(otherText);
  if (_nextVisit.firstMatch(o) case final m?) {
    return (text: currentL10n.medTillNextVisit, end: null, matched: m[0]);
  }
  final periods = _periodInText.allMatches(o).toList();
  if (periods.length != 1) return none;
  final p = coursePeriod(periods.single[1]!);
  if (p == null) return none;
  return (text: _periodText(p), end: suggestEndDate(periods.single[1], prescribedOn), matched: periods.single[0]);
}

final _notSkin = RegExp(r'\b(eye|ophthalmic|ear|otic|nasal|nose|rectal|vaginal|oral|mouth|gum|dental|lip)\b');

String? _route(MedicineForm? form, String name) {
  final n = name.toLowerCase();
  return switch (form) {
    MedicineForm.eyeDrops => currentL10n.medRouteEye,
    MedicineForm.earDrops => currentL10n.medRouteEar,
    MedicineForm.nasalDrops || MedicineForm.nasalSpray => currentL10n.medRouteNose,
    final f? when f.isSkin && !_notSkin.hasMatch(n) => currentL10n.medRouteSkin,
    _ => null,
  };
}

/// Words that say nothing once food and duration are shown.
final _filler = RegExp(r'\b(take|to be taken|tab|tabs|tablet|daily|and|then|stop|days?|weeks?|months?)\b');

/// The instructions, unless they only repeated the food and duration.
String? _remainingInstructions(String? instructions, {required bool foodShown, required bool durationShown}) {
  final written = instructions?.trim() ?? '';
  if (written.isEmpty) return null;
  var rest = _norm(written);
  if (foodShown) {
    rest = rest.replaceAll(_beforeFood, ' ').replaceAll(_afterFood, ' ').replaceAll(_withFood, ' ');
  }
  if (durationShown) {
    rest = rest
        .replaceAll(_periodInText, ' ')
        .replaceAll(_nextVisit, ' ')
        .replaceAll(_continue, ' ')
        .replaceAll(RegExp(r'\b\d+\s*(days?|d|weeks?|wks?|w|months?|m)\b'), ' ');
  }
  if (foodShown || durationShown) rest = rest.replaceAll(_filler, ' ');
  final letters = rest.replaceAll(RegExp('[^a-z]'), '');
  return letters.length < 3 ? null : written;
}

// ---------------------------------------------------------------------------

String _hasText(String? s) => s?.trim() ?? '';

/// A plain-language reading of [m]. [prescribedOn] (the prescription
/// date) lets a course length become an end date. Pieces that cannot be
/// read with confidence are null; [ReadableMedicine.original] always holds
/// the text as printed.
ReadableMedicine readableMedicine(Medicine m, {DateTime? prescribedOn}) {
  final name = m.name.trim();
  final dosage = _hasText(m.dosage);
  final frequency = _hasText(m.frequency);
  final duration = _hasText(m.duration);
  final instructions = _hasText(m.instructions);
  final original = [name, dosage, frequency, duration, instructions].where((s) => s.isNotEmpty).join(' ');

  final form = _formIn(name) ?? (dosage.isEmpty ? null : _formIn(dosage));

  // The frequency column decides; a pattern or SOS written elsewhere is
  // used only when it is empty.
  var schedule = _schedule(frequency, dosage.isEmpty ? null : dosage, form, allowCounts: true);
  if (frequency.isEmpty) {
    schedule = _schedule(dosage, null, form, allowCounts: false);
    if (schedule.sentence == null && instructions.isNotEmpty) {
      schedule = _schedule(instructions, null, form, allowCounts: false);
    }
  }

  final allText = _norm([dosage, frequency, duration, instructions].join(' . '));
  final food = _food(allText);
  final course = _duration(duration, [frequency, instructions].join(' . '), prescribedOn);

  return ReadableMedicine(
    form: form,
    displayName: _displayName(name),
    doses: schedule.doses,
    plainSchedule: schedule.sentence,
    food: food,
    duration: course.text,
    endDate: course.end,
    route: _route(form, name),
    instructions: _remainingInstructions(
      instructions,
      foodShown: food != null,
      durationShown: course.text != null,
    ),
    original: original,
  );
}

/// A short name for lists: the readable name up to its strength
/// ("Tab. Dolo 650" -> "Dolo", "Vitamin D3 60000 IU capsule" -> "Vitamin D3").
String shortMedicineName(Medicine m) {
  final name = _displayName(m.name);
  final cut = name.split(RegExp(r'\s+(?=\d)')).first.trim();
  return cut.isEmpty ? name : cut;
}

/// "3 medicines: Paracetamol, Pantoprazole, +1" for a record card.
String medicinesSummaryLine(List<Medicine> medicines) {
  final n = medicines.length;
  final names = [for (final m in medicines.take(2)) shortMedicineName(m)];
  final more = n - names.length;
  return '${currentL10n.medCount(n)}: ${names.join(', ')}${more > 0 ? ', +$more' : ''}';
}
