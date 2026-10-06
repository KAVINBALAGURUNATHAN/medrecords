import 'package:flutter_test/flutter_test.dart';
import 'package:medrecords/features/documents/domain/medical_details.dart';
import 'package:medrecords/features/documents/domain/medicine_readable.dart';

/// Synthetic prescriptions only.
final _rxDate = DateTime(2026, 10, 6);

ReadableMedicine _read(String name, {String? dosage, String? frequency, String? duration, String? instructions}) =>
    readableMedicine(
      Medicine(name: name, dosage: dosage, frequency: frequency, duration: duration, instructions: instructions),
      prescribedOn: _rxDate,
    );

/// "M:1 A:- N:1" for compact strip checks.
String _strip(ReadableMedicine r) => [
  for (final d in r.doses) '${d.slot.label[0]}:${d.taken ? (d.amount ?? '+') : '-'}',
].join(' ');

void main() {
  test('Tab. Dolo 650 · 1-0-1 · AF · x 5 days', () {
    final r = _read('Tab. Dolo 650', frequency: '1-0-1', duration: 'x 5 days', instructions: 'AF');
    expect(r.form, MedicineForm.tablet);
    expect(r.displayName, 'Dolo 650');
    expect(r.nameWithForm, 'Dolo 650 tablet');
    expect(_strip(r), 'M:1 A:- N:1');
    expect(r.plainSchedule, '1 tablet in the morning and 1 at night');
    expect(r.food, 'After food');
    expect(r.duration, 'For 5 days');
    expect(r.endDate, DateTime(2026, 10, 10));
    expect(r.durationText, 'For 5 days, until 10 Oct 2026');
    expect(r.instructions, isNull, reason: 'AF is already shown as "After food"');
    expect(r.original, 'Tab. Dolo 650 1-0-1 x 5 days AF');
    expect(
      r.semanticsLabel,
      'Dolo 650 tablet. 1 tablet in the morning and 1 at night. After food. '
      'For 5 days, until 10 October 2026. On prescription: Tab. Dolo 650 1-0-1 x 5 days AF',
    );
  });

  test('Cap. PAN 40 · 1-0-0 · BF · 1 month', () {
    final r = _read('Cap. PAN 40', frequency: '1-0-0', duration: '1 month', instructions: 'BF');
    expect(r.form, MedicineForm.capsule);
    expect(r.displayName, 'Pan 40');
    expect(_strip(r), 'M:1 A:- N:-');
    expect(r.plainSchedule, '1 capsule in the morning');
    expect(r.food, 'Before food');
    expect(r.durationText, 'For 1 month, until 5 Nov 2026');
  });

  test('Syp. Ascoril · 5 ml TDS · 1 week', () {
    final r = _read('Syp. Ascoril', dosage: '5 ml', frequency: 'TDS', duration: '1 week');
    expect(r.form, MedicineForm.syrup);
    expect(r.displayName, 'Ascoril');
    expect(r.hasSlots, isFalse, reason: 'TDS says how often, not which times of day');
    expect(r.plainSchedule, '5 ml 3 times a day');
    expect(r.duration, 'For 1 week');
    expect(r.endDate, DateTime(2026, 10, 12));
  });

  test('syrup with 5 ml and a 1-0-1 pattern shows 5 ml per slot', () {
    final r = _read('Syrup Test', dosage: '5ml', frequency: '1-0-1');
    expect(_strip(r), 'M:5 ml A:- N:5 ml');
    expect(r.plainSchedule, '5 ml in the morning and 5 ml at night');
  });

  test('Inj. STAT', () {
    final r = _read('Inj. Testcillin 1 g', frequency: 'STAT');
    expect(r.form, MedicineForm.injection);
    expect(r.displayName, 'Testcillin 1 g');
    expect(r.plainSchedule, 'One dose straight away (STAT)');
    expect(r.hasSlots, isFalse);
  });

  test('½-0-½ and 1/2-0-1/2', () {
    for (final f in ['½-0-½', '1/2-0-1/2']) {
      final r = _read('Tab. Testolol 25 mg', frequency: f);
      expect(_strip(r), 'M:½ A:- N:½', reason: f);
      expect(r.plainSchedule, '½ tablet in the morning and ½ at night');
    }
  });

  test('1-1-1-1 uses four columns', () {
    final r = _read('Tab. Test 10', frequency: '1-1-1-1');
    expect(_strip(r), 'M:1 A:1 E:1 N:1');
    expect(r.plainSchedule, '1 tablet in the morning, 1 in the afternoon, 1 in the evening and 1 at night');
  });

  test('2-0-2 counts tablets in the plural', () {
    final r = _read('Tab. Test', frequency: '2-0-2');
    expect(r.plainSchedule, '2 tablets in the morning and 2 at night');
  });

  test('pattern in the dosage column with a strength', () {
    final r = _read('Tab Paracetamol', dosage: '500 mg', frequency: '1-0-1');
    expect(r.plainSchedule, '1 tablet in the morning and 1 at night');
    final r2 = _read('Tab Paracetamol', dosage: '1-0-1');
    expect(_strip(r2), 'M:1 A:- N:1');
  });

  test('HS and QHS: once a day at bedtime', () {
    for (final f in ['HS', 'H.S.', 'QHS', 'at bedtime']) {
      final r = _read('Tab. Teststatin 10 mg', frequency: f);
      expect(r.plainSchedule, 'Once a day at bedtime', reason: f);
      expect(_strip(r), 'M:- A:- N:+', reason: f);
    }
  });

  test('named times of day fill the strip', () {
    final r = _read('Tab. Test', dosage: '1 tab', frequency: 'twice daily, morning and night');
    expect(_strip(r), 'M:1 A:- N:1');
    expect(r.plainSchedule, '1 tablet in the morning and 1 at night');
  });

  test('SOS / PRN: only when needed', () {
    expect(_read('Tab. Test', frequency: 'SOS').plainSchedule, 'Only when needed (SOS)');
    expect(_read('Tab. Test', frequency: 'PRN for pain').plainSchedule, 'Only when needed (PRN)');
    expect(_read('Tab. Test', frequency: 'SOS').hasSlots, isFalse);
    // Empty frequency: SOS written in the instructions is used.
    expect(_read('Tab. Test', instructions: 'SOS if fever').plainSchedule, 'Only when needed (SOS)');
  });

  test('OD / BD / QID / Q8H / weekly / alternate days', () {
    expect(_read('Tab. Test', dosage: '1 tab', frequency: 'OD').plainSchedule, '1 tablet once a day');
    expect(_read('Tab. Test', frequency: 'O.D.').plainSchedule, 'Once a day');
    expect(_read('Tab. Test', frequency: 'BD').plainSchedule, 'Twice a day');
    expect(_read('Tab. Test', frequency: 'B.D.').hasSlots, isFalse, reason: 'BD does not say which times');
    expect(_read('Tab. Test', frequency: 'QID').plainSchedule, '4 times a day');
    expect(_read('Tab. Test', frequency: 'Q8H').plainSchedule, 'Every 8 hours');
    expect(_read('Tab. Test', frequency: 'every 6 hours').plainSchedule, 'Every 6 hours');
    expect(_read('Tab. Test', frequency: 'once a week').plainSchedule, 'Once a week');
    expect(_read('Tab. Test', frequency: 'alternate days').plainSchedule, 'Every other day');
  });

  test('two different counts are unclear: nothing invented', () {
    final r = _read('Tab. Test', frequency: 'OD or BD');
    expect(r.plainSchedule, isNull);
    expect(r.hasSlots, isFalse);
  });

  test('open-ended durations', () {
    final c = _read('Tab. Test', frequency: 'OD', duration: 'continue');
    expect(c.duration, 'Continue until your doctor says');
    expect(c.endDate, isNull);
    expect(_read('Tab. Test', duration: 'till next visit').duration, 'Till your next doctor visit');
    expect(_read('Tab. Test', duration: 'Until review').duration, 'Till your next doctor visit');
  });

  test('duration written with the frequency or instructions', () {
    final r = _read('Tab. Test', frequency: '1-0-1 x 5d');
    expect(r.duration, 'For 5 days');
    expect(r.endDate, DateTime(2026, 10, 10));
    final r2 = _read('Tab. Test', frequency: 'BD', instructions: 'after food for one week');
    expect(r2.duration, 'For 1 week');
    expect(r2.food, 'After food');
    expect(r2.instructions, isNull);
  });

  test('no prescription date: course length without an end date', () {
    final r = readableMedicine(const Medicine(name: 'Tab. Test', duration: 'x 5 days'));
    expect(r.durationText, 'For 5 days');
    expect(r.endDate, isNull);
  });

  test('unknown text falls back to the original; nothing invented', () {
    final r = _read('Zyx-123', dosage: 'as advised', frequency: 'as directed', duration: 'some time');
    expect(r.form, isNull);
    expect(r.displayName, 'Zyx-123');
    expect(r.plainSchedule, isNull);
    expect(r.hasSlots, isFalse);
    expect(r.food, isNull);
    expect(r.duration, isNull);
    expect(r.route, isNull);
    expect(r.original, 'Zyx-123 as advised as directed some time');
    expect(r.semanticsLabel, 'Zyx-123. On prescription: Zyx-123 as advised as directed some time');
  });

  test('form at the end of a name, mixed case kept', () {
    final r = _read('Atorvastatin 10 mg tablet');
    expect(r.form, MedicineForm.tablet);
    expect(r.displayName, 'Atorvastatin 10 mg');
    final cv = _read('TAB. AUGMENTIN 625 CV', frequency: 'BD');
    expect(cv.displayName, 'Augmentin 625 CV');
  });

  test('routes only when obvious', () {
    expect(_read('Oint. Testderm').route, 'Apply on the skin');
    expect(_read('Testderm cream').route, 'Apply on the skin');
    expect(_read('Testmox eye drops', dosage: '1 drop', frequency: 'QID').route, 'Put in the eye');
    expect(_read('Testmox eye drops', dosage: '1 drop', frequency: 'QID').plainSchedule, '1 drop 4 times a day');
    expect(_read('Ear drops Testotic').route, 'Put in the ear');
    expect(_read('Testdent oral gel').route, isNull);
    expect(_read('Tab. Test').route, isNull);
  });

  test('food: phrases, empty stomach, disagreement', () {
    expect(_read('Tab. Test', instructions: 'Before breakfast').food, 'Before breakfast');
    expect(_read('Tab. Test', instructions: 'on an empty stomach').food, 'On an empty stomach');
    expect(_read('Tab. Test', frequency: 'BD (A.C.)').food, 'Before food');
    expect(_read('Tab. Test', frequency: 'BD P.C.').food, 'After food');
    expect(_read('Tab. Test', instructions: 'with food').food, 'With food');
    expect(_read('Tab. Test', instructions: 'AC or PC').food, isNull);
  });

  test('other instructions are kept as written', () {
    final r = _read('Tab. Test', frequency: 'OD', instructions: 'After food. Avoid driving');
    expect(r.food, 'After food');
    expect(r.instructions, 'After food. Avoid driving');
  });

  test('card summary line names up to two medicines', () {
    const a = Medicine(name: 'Tab. Paracetamol 650 mg');
    const b = Medicine(name: 'Cap. Pantoprazole 40');
    const c = Medicine(name: 'Vitamin D3 60000 IU capsule');
    expect(medicinesSummaryLine(const [a]), '1 medicine: Paracetamol');
    expect(medicinesSummaryLine(const [a, b]), '2 medicines: Paracetamol, Pantoprazole');
    expect(medicinesSummaryLine(const [a, b, c]), '3 medicines: Paracetamol, Pantoprazole, +1');
    expect(shortMedicineName(c), 'Vitamin D3');
  });
}
