// Guards the Tamil term choices recorded in docs/tamil_glossary.md: key terms
// use the chosen word, rejected variants do not creep back in, and the same
// English text gets the same Tamil text unless the split is deliberate.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, String> _messages(String path) {
  final json = (jsonDecode(File(path).readAsStringSync()) as Map).cast<String, Object?>();
  return {
    for (final e in json.entries)
      if (!e.key.startsWith('@')) e.key: e.value! as String,
  };
}

void main() {
  final en = _messages('lib/l10n/app_en.arb');
  final ta = _messages('lib/l10n/app_ta.arb');

  test('key glossary terms use the chosen Tamil word', () {
    const expected = {
      // Bottom tabs.
      'navToday': 'இன்று',
      'navRecords': 'பதிவுகள்',
      'navReminders': 'நினைவூட்டல்',
      'navHealth': 'உடல்நலம்',
      // The Health screen is called Health wherever it is opened.
      'trendsTitle': 'உடல்நலம்',
      'moreTrends': 'உடல்நலம்',
      'navMore': 'மேலும்',
      // Buttons: short verb forms.
      'save': 'சேமி',
      'delete': 'நீக்கு',
      'edit': 'திருத்து',
      'cancel': 'ரத்து செய்',
      'emergShare': 'பகிர்',
      'skip': 'தவிர்',
      'todayTakenButton': 'எடுத்தேன்',
      'medNotifActionTaken': 'எடுத்தேன்',
      'medNotifActionSkip': 'தவிர்',
      'tryAgain': 'மீண்டும் முயற்சி செய்',
      // Dose status: one tense for all three.
      'medDoseStatusTaken': 'எடுக்கப்பட்டது',
      'medDoseStatusSkipped': 'தவிர்க்கப்பட்டது',
      'medDoseStatusMissed': 'தவறியது',
      // Documents.
      'docTypePrescription': 'மருந்துச் சீட்டு',
      'docTypeLabReport': 'லேப் ரிப்போர்ட்',
      'recCatLabTests': 'லேப் ரிப்போர்ட்டுகள்',
      'detDiagnosis': 'நோயறிதல்',
      // Appointments and visits.
      'apptSchedule': 'வருகையை அமை',
      'apptNew': 'வருகையை அமை',
      'todayAddAppointmentAction': 'வருகையை அமை',
      'medScheduleAppointment': 'வருகையை அமை',
      'docScheduleAppointment': 'வருகையை அமை',
      // Visit Schedule (planned visits) vs a hospital visit (records of one trip).
      'apptTitle': 'வருகை அட்டவணை',
      'moreAppointments': 'வருகை அட்டவணை',
      'apptSingle': 'அமைத்த வருகை',
      'recVisitTitle': 'மருத்துவமனை வருகை',
      'apptFollowUp': 'மறு வருகை',
      'docFollowUp': 'மறு வருகை',
      'medFollowUp': 'மறு வருகை',
      'apptUpcoming': 'வரவிருப்பவை',
      'medUpcoming': 'வரவிருப்பவை',
      'apptPast': 'முடிந்தவை',
      // People, emergency card, settings, backup.
      'peopleFamilyMember': 'குடும்ப உறுப்பினர்',
      'moreEmergencyCard': 'அவசர அட்டை',
      'emergTitle': 'அவசர அட்டை',
      'settingsTitle': 'அமைப்புகள்',
      'bkBackupHeader': 'பேக்கப்',
      'bkRestoreHeader': 'மீட்டெடு',
      // Parts of the day.
      'medDayPartMorning': 'காலை',
      'medDayPartAfternoon': 'மதியம்',
      'medDayPartEvening': 'மாலை',
      'medDayPartNight': 'இரவு',
      // Reference range.
      'rvFieldRange': 'வரம்பு',
      'labWithinRange': 'வரம்புக்குள் உள்ளது',
      // Health test groups.
      'trendsGroupBloodChemistry': 'இரத்த வேதியியல்',
    };
    for (final MapEntry(:key, :value) in expected.entries) {
      expect(ta[key], value, reason: key);
    }
    expect(ta['medPlanTimesADay'], contains('தினமும்'));
    expect(ta['medTimesADay'], contains('தினமும்'));
    expect(ta['medicalDisclaimer'], startsWith('இது மருத்துவ ஆலோசனை அல்ல'));
    expect(ta['onboardingAdviceTitle'], ta['ppAdviceTitle']);
  });

  test('rejected variants are not used in any Tamil message', () {
    const rejected = {
      'ஃபோன': 'phone is written போன்',
      'முயற்சிக்கவும்': 'sentences use the polite form: முயற்சி செய்யுங்கள்',
      'தட்டவும்': 'sentences use the polite form: தட்டுங்கள்',
      'திறக்கவும்': 'sentences use the polite form: திறங்கள்',
      'சேர்க்கவும்': 'sentences use the polite form: சேருங்கள்',
      'நாளுக்கு ஒரு முறை': 'once a day is தினமும் ஒரு முறை',
      'நோய் கண்டறிதல்': 'diagnosis is நோயறிதல்',
      'ரேஞ்ச்': 'range is வரம்பு',
      'சாதாரண அளவு': 'reference range is வரம்பு (the app does not say what is normal)',
      'ஏற்பாடு செய்': 'schedule a visit is வருகையை அமை',
      'திட்டமிடு': 'schedule a visit is வருகையை அமை',
      'பதிவேற்': 'upload is (வெளியே) அனுப்பு',
      'சாதனத்தில்': 'device is போன்',
      'ஏற்கனவே': 'spelt ஏற்கெனவே',
      'ஆப்பிற்கு': 'spelt ஆப்புக்கு',
      'உள்ளிடு': 'enter (type) is எழுது',
      'போட்டோ': 'photo is புகைப்படம்',
      'பொத்தான்': 'button is பட்டன்',
      'ரிப்போர்ட்கள்': 'plural is ரிப்போர்ட்டுகள்',
      'கடைசி {days}': 'last N days is கடந்த N நாட்கள்',
      'தரவுத்தளம்': 'database is டேட்டாபேஸ்',
      'மருத்துவர்': 'doctor is டாக்டர்',
      'அறிக்கை': 'report is ரிப்போர்ட்',
      'ஆய்வக': 'lab is லேப்',
    };
    for (final MapEntry(key: k, value: message) in ta.entries) {
      for (final MapEntry(key: bad, value: why) in rejected.entries) {
        expect(message.contains(bad), isFalse, reason: '$k contains "$bad": $why');
      }
    }
  });

  test('the same English text has the same Tamil text unless the split is deliberate', () {
    // English text -> why its Tamil differs by context.
    const deliberate = {
      'Taken': 'button "I took it" (எடுத்தேன்) vs status (எடுக்கப்பட்டது)',
      'Custom': 'reminder time chip vs date-range filter chip',
      'Appointment': 'general reminder category (சந்திப்பு) vs document type out of context (டாக்டர் சந்திப்பு)',
      'Not set': 'time/reminder (அமைக்கவில்லை) vs emergency details (குறிப்பிடவில்லை)',
      'All': 'people (அனைவரும்) vs record types (எல்லாம்)',
      'Unassigned': 'filter chip (ஒதுக்கப்படாதவை) vs record status sentence',
      'Unknown': 'unknown person vs unknown blood group',
      'Recently prescribed': 'medicines-tab header vs emergency-card heading that needs the noun',
      'Done': 'button (முடிந்தது) vs list section (முடிந்தவை)',
      'Medicines': 'short bottom-tab label (மருந்து) vs screen titles (மருந்துகள்)',
      'Reminders': 'short bottom-tab label (நினைவூட்டல்) vs screen titles and headers (நினைவூட்டல்கள்)',
      'Medical Records': 'app name (மருத்துவப் பதிவுகள்) vs short Records screen title (பதிவுகள்)',
      'Skipped': 'dose status (தவிர்க்கப்பட்டது) vs summary-tile count label (தவிர்த்தவை)',
      'Missed': 'dose status (தவறியது) vs summary-tile count label (தவறியவை)',
    };
    final byEnglish = <String, Set<String>>{};
    for (final MapEntry(:key, :value) in en.entries) {
      (byEnglish[value] ??= {}).add(ta[key]!);
    }
    for (final MapEntry(key: english, value: tamil) in byEnglish.entries) {
      if (tamil.length < 2 || deliberate.containsKey(english)) continue;
      fail('"$english" has ${tamil.length} Tamil versions: ${tamil.join(' | ')}');
    }
  });
}
