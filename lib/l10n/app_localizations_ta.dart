// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get appTitle => 'மருத்துவப் பதிவுகள்';

  @override
  String get cancel => 'ரத்து செய்';

  @override
  String get ok => 'சரி';

  @override
  String get save => 'சேமி';

  @override
  String get delete => 'நீக்கு';

  @override
  String get edit => 'திருத்து';

  @override
  String get close => 'மூடு';

  @override
  String get done => 'முடிந்தது';

  @override
  String get add => 'சேர்';

  @override
  String get remove => 'அகற்று';

  @override
  String get change => 'மாற்று';

  @override
  String get back => 'பின்செல்';

  @override
  String get next => 'அடுத்து';

  @override
  String get skip => 'தவிர்';

  @override
  String get yes => 'ஆம்';

  @override
  String get no => 'இல்லை';

  @override
  String get notNow => 'இப்போது வேண்டாம்';

  @override
  String get tryAgain => 'மீண்டும் முயற்சி செய்';

  @override
  String get tryAgainLower => 'மீண்டும் முயற்சி செய்';

  @override
  String get relToday => 'இன்று';

  @override
  String get relYesterday => 'நேற்று';

  @override
  String get relTomorrow => 'நாளை';

  @override
  String relDaysAgo(int days) {
    return '$days நாட்களுக்கு முன்';
  }

  @override
  String relInDays(int days) {
    return 'இன்னும் $days நாட்களில்';
  }

  @override
  String clockAm(String time) {
    return 'முற்பகல் $time';
  }

  @override
  String clockPm(String time) {
    return 'பிற்பகல் $time';
  }

  @override
  String get searchRecordsHint => 'மருத்துவப் பதிவுகளில் தேடுங்கள்…';

  @override
  String get searchLabel => 'தேடு';

  @override
  String get clearSearch => 'தேடலை அழி';

  @override
  String get medicalDisclaimer =>
      'இது மருத்துவ ஆலோசனை அல்ல — உங்கள் டாக்டரிடம் கேளுங்கள்.';

  @override
  String get notSpecified => 'குறிப்பிடப்படவில்லை';

  @override
  String removeFilter(String label) {
    return 'வடிகட்டியை அகற்று: $label';
  }

  @override
  String get errorLabel => 'பிழை';

  @override
  String get loadingRecords => 'உங்கள் பதிவுகள் ஏற்றப்படுகின்றன';

  @override
  String get startupErrorTitle => 'பதிவுகளைத் திறக்க முடியவில்லை';

  @override
  String get startupMigrationFailed =>
      'உங்கள் பதிவுகளைப் புதிய பூட்டப்பட்ட (encrypted) வடிவத்திற்கு மாற்ற முடியவில்லை. அவை இருந்தபடியே பாதுகாப்பாக உள்ளன. போனில் போதுமான இடம் இருக்கிறதா என்று பார்த்து, மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get startupKeyStoreUnavailable =>
      'போனின் பாதுகாப்பான சாவி சேமிப்பைப் படிக்க முடியவில்லை. போனைத் திறந்து (unlock) மீண்டும் முயற்சி செய்யுங்கள்; போனை மறுதொடக்கம் செய்வதும் உதவும்.';

  @override
  String get startupKeyMissing =>
      'உங்கள் பதிவுகளைப் பாதுகாக்கும் சாவி இந்த போனில் இப்போது இல்லை, அதனால் அவற்றைத் திறக்க முடியாது. அவை நீக்கப்படவில்லை. உங்களிடம் பேக்கப் இருந்தால், ஆப்பை மீண்டும் நிறுவிய பிறகு அதை மீட்டெடுக்கலாம்.';

  @override
  String get startupOpenFailed =>
      'உங்கள் பதிவுகளைத் திறக்க முடியவில்லை. அவை நீக்கப்படவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get navToday => 'இன்று';

  @override
  String get navRecords => 'பதிவுகள்';

  @override
  String get navVisits => 'வருகைகள்';

  @override
  String get navVisitsTooltip => 'டாக்டர் சந்திப்புகள்';

  @override
  String get navMedicines => 'மருந்துகள்';

  @override
  String get navMore => 'மேலும்';

  @override
  String get moreTitle => 'மேலும்';

  @override
  String get moreTrends => 'மாற்றங்கள் (Trends)';

  @override
  String get moreMedicineHistory => 'மருந்து வரலாறு';

  @override
  String get moreEmergencyCard => 'அவசர அட்டை';

  @override
  String get moreShareWithDoctor => 'டாக்டரிடம் பகிர்';

  @override
  String get medDoseStatusTaken => 'எடுக்கப்பட்டது';

  @override
  String get medDoseStatusSkipped => 'தவிர்க்கப்பட்டது';

  @override
  String get medDoseStatusMissed => 'தவறியது';

  @override
  String get medDayPartMorning => 'காலை';

  @override
  String get medDayPartAfternoon => 'மதியம்';

  @override
  String get medDayPartEvening => 'மாலை';

  @override
  String get medDayPartNight => 'இரவு';

  @override
  String medAdherenceNoneYet(int days) {
    return 'கடந்த $days நாட்களில் கணக்கிட இன்னும் டோஸ் எதுவும் இல்லை.';
  }

  @override
  String medAdherenceLine(int taken, int total, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'கடந்த $days நாட்களில் $total டோஸில் $taken எடுக்கப்பட்டது',
    );
    return '$_temp0';
  }

  @override
  String medSummaryDoseLine(int taken, int total, int days) {
    return 'கடந்த $days நாட்களில் எடுத்த டோஸ்: $total-இல் $taken';
  }

  @override
  String get medDayStatusAllTaken => 'எல்லாம் எடுக்கப்பட்டது';

  @override
  String get medDayStatusNoneMissed => 'எதுவும் தவறவில்லை';

  @override
  String get medDayStatusSomeMissed => 'சில தவறின';

  @override
  String get medDayStatusAllMissed => 'எல்லாம் தவறின';

  @override
  String get medDayStatusNothingDue => 'டோஸ் எதுவும் இல்லை';

  @override
  String get medDayStatusInProgress => 'நடந்துகொண்டிருக்கிறது';

  @override
  String medCountTaken(int count) {
    return '$count எடுக்கப்பட்டது';
  }

  @override
  String medCountSkipped(int count) {
    return '$count தவிர்க்கப்பட்டது';
  }

  @override
  String medCountMissed(int count) {
    return '$count தவறியது';
  }

  @override
  String medCountStillDue(int count) {
    return '$count இன்னும் எடுக்க வேண்டும்';
  }

  @override
  String medLabelWithDetails(String label, String details) {
    return '$label: $details';
  }

  @override
  String medWithBrackets(String text, String details) {
    return '$text ($details)';
  }

  @override
  String medMissedThisWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'இந்த வாரம் $count டோஸ் தவறின',
      one: 'இந்த வாரம் 1 டோஸ் தவறியது',
      zero: 'இந்த வாரம் டோஸ் எதுவும் தவறவில்லை',
    );
    return '$_temp0';
  }

  @override
  String medMissedInLastDays(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'கடந்த $days நாட்களில் $count தவறின',
      zero: 'கடந்த $days நாட்களில் எதுவும் தவறவில்லை',
    );
    return '$_temp0';
  }

  @override
  String medDoseChartSummary(int days, int taken, int missed, int skipped) {
    return 'கடந்த $days நாட்கள்: $taken எடுக்கப்பட்டது, $missed தவறியது, $skipped தவிர்க்கப்பட்டது';
  }

  @override
  String medTakenOfTotal(int taken, int total) {
    return '$total-இல் $taken எடுக்கப்பட்டது';
  }

  @override
  String medWeekCountsLine(String week, int taken, int total) {
    return '$week முதல் ஒரு வாரம்: $total-இல் $taken';
  }

  @override
  String medNoMissedInLastDays(int days) {
    return 'கடந்த $days நாட்களில் தவறிய டோஸ் எதுவும் இல்லை.';
  }

  @override
  String get medReminderKindFollowUp => 'மறு வருகை';

  @override
  String get medReminderKindRepeatTest => 'மீண்டும் பரிசோதனை';

  @override
  String get medReminderKindCustom => 'நினைவூட்டல்';

  @override
  String get medNotifMedicineTitle => 'மருந்து நினைவூட்டல்';

  @override
  String get medNotifHiddenMedicineBody =>
      'மருந்து எடுக்கும் நேரம். எந்த மருந்து என்று பார்க்க ஆப்பைத் திறக்கவும்.';

  @override
  String get medNotifReminderTitle => 'உடல்நல நினைவூட்டல்';

  @override
  String get medNotifHiddenReminderBody =>
      'உங்களுக்கு ஒரு நினைவூட்டல் உள்ளது. பார்க்க ஆப்பைத் திறக்கவும்.';

  @override
  String get medNotifAppointmentTitle => 'டாக்டர் சந்திப்பு நினைவூட்டல்';

  @override
  String get medNotifMissedTitle => 'இன்று தவறிய டோஸ்';

  @override
  String medNotifMissedBodyHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'இன்று $count டோஸ் எடுத்ததாகக் குறிக்கப்படவில்லை. எவை என்று பார்க்க ஆப்பைத் திறக்கவும்.',
      one: 'இன்று 1 டோஸ் எடுத்ததாகக் குறிக்கப்படவில்லை. எது என்று பார்க்க ஆப்பைத் திறக்கவும்.',
    );
    return '$_temp0';
  }

  @override
  String medNotifMissedBodyNames(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'இன்று $count டோஸ் எடுத்ததாகக் குறிக்கப்படவில்லை: $names.',
      one: 'இன்று 1 டோஸ் எடுத்ததாகக் குறிக்கப்படவில்லை: $names.',
    );
    return '$_temp0';
  }

  @override
  String medNotifPrescribedByOn(String doctor, String date) {
    return '$date அன்று $doctor எழுதியபடி';
  }

  @override
  String medNotifPrescribedBy(String doctor) {
    return '$doctor எழுதியபடி';
  }

  @override
  String medNotifPrescribedOn(String date) {
    return '$date அன்று எழுதியபடி';
  }

  @override
  String medNotifMedicineBody(String medicine) {
    return 'நினைவூட்டல்: $medicine';
  }

  @override
  String medNotifMedicineBodyWithOrigin(String medicine, String origin) {
    return 'நினைவூட்டல்: $medicine ($origin)';
  }

  @override
  String medVisitInMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'இன்னும் $minutes நிமிடத்தில்',
    );
    return '$_temp0';
  }

  @override
  String medVisitInHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'இன்னும் $hours மணி நேரத்தில்',
    );
    return '$_temp0';
  }

  @override
  String medVisitTodayAt(String time) {
    return 'இன்று $time மணிக்கு';
  }

  @override
  String get medVisitToday => 'இன்று';

  @override
  String medVisitTomorrowAt(String time) {
    return 'நாளை $time மணிக்கு';
  }

  @override
  String get medVisitTomorrow => 'நாளை';

  @override
  String medVisitOnDateAt(String date, String time) {
    return '$date அன்று $time மணிக்கு';
  }

  @override
  String medVisitOnDate(String date) {
    return '$date அன்று';
  }

  @override
  String medNotifVisitBody(String when) {
    return 'டாக்டர் சந்திப்பு: $when';
  }

  @override
  String get medNotifActionTaken => 'எடுத்தேன்';

  @override
  String get medNotifActionSkip => 'தவிர்';

  @override
  String get medNotifChannelReminders => 'நினைவூட்டல்கள்';

  @override
  String get medNotifChannelRemindersDescription =>
      'நீங்கள் அமைத்த மருந்து, மறு வருகை, மீண்டும் பரிசோதனை நினைவூட்டல்கள்';

  @override
  String get medNotifChannelAlarms => 'மருந்து அலாரங்கள்';

  @override
  String get medNotifChannelAlarmsDescription =>
      'அலாரம் முறையில் மருந்து நினைவூட்டல்கள்: \"எடுத்தேன்\" அல்லது \"தவிர்\" தட்டும் வரை ஒலிக்கும்';

  @override
  String medTakenAt(String time) {
    return '$time-க்கு எடுக்கப்பட்டது';
  }

  @override
  String medDueAt(String time) {
    return '$time-க்கு எடுக்க வேண்டும்';
  }

  @override
  String medDueNow(String time) {
    return 'இப்போது எடுக்க வேண்டும் ($time)';
  }

  @override
  String medOverdueSince(String time) {
    return '$time முதல் தாமதம்';
  }

  @override
  String get medAlarmDialogTitle => 'அலாரம் முறையை இயக்கவா?';

  @override
  String get medAlarmDialogBody =>
      'மருந்து நினைவூட்டல்கள் அலாரம் ஒலியுடன் முழுத் திரையில் தோன்றும். \"எடுத்தேன்\" அல்லது \"தவிர்\" தட்டும் வரை ஒலித்துக்கொண்டே இருக்கும்.\n\nஇந்த ஆப்புக்கு அறிவிப்புகளையும் முழுத் திரை எச்சரிக்கைகளையும் அனுமதிக்க போன் கேட்கலாம். போன் பேட்டரியைச் சேமிக்கும்போது நினைவூட்டல்கள் சில நிமிடங்கள் தாமதமாக வரலாம்.';

  @override
  String get medTurnOn => 'இயக்கு';

  @override
  String get medAlarmNotAllowed =>
      'அலாரம் முறை இயக்கப்பட்டது, ஆனால் போன் முழுத் திரை எச்சரிக்கைகளையோ அறிவிப்புகளையோ அனுமதிக்கவில்லை. போனின் அமைப்புகளில் இந்த ஆப்புக்கு அவற்றை அனுமதிக்கலாம்.';

  @override
  String get medShowNamesTitle => 'அறிவிப்புகளில் மருந்தின் பெயரைக் காட்டு';

  @override
  String get medShowNamesOn =>
      'அறிவிப்புகளில் மருந்தின் அல்லது நினைவூட்டலின் பெயர் வரும். உங்கள் பூட்டுத் திரையைப் பார்க்கும் எவரும் அதைப் படிக்கலாம்.';

  @override
  String medShowNamesOff(String text) {
    return 'அணைக்கப்பட்டது: அறிவிப்புகள் “$text” என்று மட்டும் சொல்லும்';
  }

  @override
  String get medAutoRemindersTitle =>
      'புதிய ஆவணங்களிலிருந்து நினைவூட்டல்களைத் தானாக அமை';

  @override
  String get medAutoRemindersOn =>
      'இயக்கப்பட்டது: ஒரு பதிவைச் சேமித்த பிறகு, அதன் மருந்து நேரங்களும் வருகை நினைவூட்டல்களும் இயக்கப்படும். அவற்றை உடனே சரிபார்க்கலாம் அல்லது ரத்து செய்யலாம். பரிந்துரைக்கப்பட்ட தேதிகள் ஒருபோதும் தானாக அமைக்கப்படாது.';

  @override
  String get medAutoRemindersOff =>
      'அணைக்கப்பட்டது: ஒரு பதிவைச் சேமித்த பிறகு, எந்த நினைவூட்டல்களை இயக்க வேண்டும் என்று கேட்கப்படும்.';

  @override
  String get medAlarmModeTitle => 'மருந்துகளுக்கு அலாரம் முறை';

  @override
  String get medAlarmModeOn =>
      'இயக்கப்பட்டது: மருந்து நினைவூட்டல்கள் அலாரம் போல ஒலிக்கும். \"எடுத்தேன்\" அல்லது \"தவிர்\" தட்டும் வரை ஒலித்துக்கொண்டே இருக்கும்.';

  @override
  String get medAlarmModeOff =>
      'அணைக்கப்பட்டது: மருந்து நினைவூட்டல்கள் சாதாரண அறிவிப்புகளாக வரும்.';

  @override
  String get medMissedNudgeTitle => 'இன்று தவறிய டோஸ், இரவு 9 மணிக்கு';

  @override
  String get medMissedNudgeOnNames =>
      'இயக்கப்பட்டது: இரவு 9 மணிக்கு, அன்றைய டோஸ் ஏதாவது குறிக்கப்படவில்லை என்றால், எத்தனை என்று ஒரு அறிவிப்பு சொல்லும். மருந்துகளின் பெயர்களும் வரும்.';

  @override
  String get medMissedNudgeOnHidden =>
      'இயக்கப்பட்டது: இரவு 9 மணிக்கு, அன்றைய டோஸ் ஏதாவது குறிக்கப்படவில்லை என்றால், எத்தனை என்று ஒரு அறிவிப்பு சொல்லும். மருந்துகளின் பெயர்கள் வராது.';

  @override
  String get medMissedNudgeOff =>
      'அணைக்கப்பட்டது: நாள் முடிவில் அறிவிப்பு இல்லை.';

  @override
  String get medAllowNotifications => 'அறிவிப்புகளை அனுமதி';

  @override
  String get medAllowNotificationsSubtitle =>
      'இந்த போனில் நினைவூட்டல்கள் தோன்ற இது தேவை.';

  @override
  String get medNotificationsAllowed => 'அறிவிப்புகள் அனுமதிக்கப்பட்டன.';

  @override
  String get medNotificationsOff =>
      'அறிவிப்புகள் அணைக்கப்பட்டுள்ளன. போனின் அமைப்புகளில் இந்த ஆப்புக்கு அவற்றை அனுமதிக்கலாம்.';

  @override
  String medDateRowSemantics(String label, String value) {
    return '$label: $value. மாற்று';
  }

  @override
  String get medClear => 'அழி';

  @override
  String get medMedicinesTitle => 'மருந்துகள்';

  @override
  String get medRemindersTab => 'நினைவூட்டல்கள்';

  @override
  String get medLoadError => 'உங்கள் மருந்துகளைக் காட்ட முடியவில்லை.';

  @override
  String medAsPrescribedByOn(String doctor, String date) {
    return '$date அன்று $doctor எழுதியபடி';
  }

  @override
  String medAsPrescribedBy(String doctor) {
    return '$doctor எழுதியபடி';
  }

  @override
  String medAsPrescribedOn(String date) {
    return '$date அன்று எழுதியபடி';
  }

  @override
  String get medFromPrescription => 'ஒரு மருந்துச் சீட்டிலிருந்து';

  @override
  String get medTabIntro =>
      'மருந்துச் சீட்டில் எழுதியதையும் நீங்கள் உறுதி செய்ததையும் மட்டுமே நினைவூட்டல்கள் சொல்கின்றன. இவை மருத்துவ ஆலோசனை அல்ல.';

  @override
  String get medCurrentMedicines => 'இப்போதைய மருந்துகள்';

  @override
  String get medMissedDoses => 'தவறிய டோஸ்';

  @override
  String get medNoRemindersYet => 'இன்னும் மருந்து நினைவூட்டல்கள் இல்லை';

  @override
  String get medNoRemindersAddHint =>
      'மருந்து எடுக்கும் நேரத்தில் நினைவூட்டல் பெற, ஒரு மருந்தைச் சேர்க்கவும்.';

  @override
  String get medNoRemindersSetUpHint =>
      'கீழே சமீபத்தில் எழுதப்பட்ட மருந்தில் “நினைவூட்டல் அமை” என்பதைத் தட்டவும், அல்லது நீங்களே ஒன்றைச் சேர்க்கவும்.';

  @override
  String get medAddMedicine => 'மருந்தைச் சேர்';

  @override
  String get medRecentlyPrescribed => 'சமீபத்தில் எழுதப்பட்டவை';

  @override
  String get medFinished => 'முடிந்தவை';

  @override
  String medRemindersPausedFor(String name) {
    return '$name-க்கான நினைவூட்டல்கள் நிறுத்திவைக்கப்பட்டன.';
  }

  @override
  String medRemindersResumedFor(String name) {
    return '$name-க்கான நினைவூட்டல்கள் மீண்டும் தொடங்கின.';
  }

  @override
  String get medCourseFinishedQuestion => 'மருந்து காலம் முடிந்ததா?';

  @override
  String medCourseFinishedMessage(String name) {
    return '$name-க்கான நினைவூட்டல்கள் நிற்கும். இது \"முடிந்தவை\" பகுதிக்குச் செல்லும்.';
  }

  @override
  String get medCourseFinished => 'மருந்து காலம் முடிந்தது';

  @override
  String medDeletePlanTitle(String name) {
    return '$name-ஐ நீக்கவா?';
  }

  @override
  String get medDeletePlanMessage =>
      'இதன் நினைவூட்டல்கள் நீக்கப்படும். உங்கள் பதிவுகள் மாறாது.';

  @override
  String get medChangeError =>
      'இந்த மருந்தை மாற்ற முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get medAsNeededNoReminders => 'தேவைப்படும்போது — நினைவூட்டல் இல்லை';

  @override
  String get medNoReminderTimes => 'நினைவூட்டல் நேரம் இல்லை';

  @override
  String medTimesADay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'நாளுக்கு $count முறை',
      one: 'நாளுக்கு ஒரு முறை',
    );
    return '$_temp0';
  }

  @override
  String medSinceDate(String date) {
    return '$date முதல்';
  }

  @override
  String medDateRange(String start, String end) {
    return '$start முதல் $end வரை';
  }

  @override
  String get medPausedNoReminders =>
      'நிறுத்திவைக்கப்பட்டது — நினைவூட்டல் இல்லை';

  @override
  String medPlanMissedSemantics(String name, String missed) {
    return '$name: $missed. தவறிய டோஸைத் திற';
  }

  @override
  String medDoseHistoryFor(String name) {
    return '$name-இன் டோஸ் வரலாறு, கடந்த 30 நாட்கள்';
  }

  @override
  String get medDoseHistory => 'டோஸ் வரலாறு';

  @override
  String medOptionsFor(String name) {
    return '$name-க்கான விருப்பங்கள்';
  }

  @override
  String get medPauseReminders => 'நினைவூட்டல்களை நிறுத்திவை';

  @override
  String get medResumeReminders => 'நினைவூட்டல்களை மீண்டும் தொடங்கு';

  @override
  String medSetUpRemindersFor(String name) {
    return '$name-க்கு நினைவூட்டல் அமை';
  }

  @override
  String get medSetUpReminders => 'நினைவூட்டல் அமை';

  @override
  String get medUpcoming => 'வரவிருப்பவை';

  @override
  String get medNoRemindersTitle => 'இன்னும் நினைவூட்டல்கள் இல்லை';

  @override
  String get medNoRemindersMessage =>
      'இங்கே ஒன்றைச் சேர்க்கவும். அடுத்த வருகைத் தேதி அல்லது பரிசோதனை முடிவுகள் உள்ள பதிவிலிருந்தும் சேர்க்கலாம்.';

  @override
  String get medAddReminder => 'நினைவூட்டல் சேர்';

  @override
  String get medDoneSection => 'முடிந்தவை';

  @override
  String get medReminderChangeError =>
      'இந்த நினைவூட்டலை மாற்ற முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get medNoNotification => 'அறிவிப்பு இல்லை';

  @override
  String medMarkNotDone(String title) {
    return '$title-ஐ முடியவில்லை எனக் குறி';
  }

  @override
  String medMarkDone(String title) {
    return '$title-ஐ முடிந்தது எனக் குறி';
  }

  @override
  String get medDatePassed => 'தேதி கடந்துவிட்டது';

  @override
  String medDeleteReminderTooltip(String title) {
    return '$title நினைவூட்டலை நீக்கு';
  }

  @override
  String get medDeleteReminderTitle => 'இந்த நினைவூட்டலை நீக்கவா?';

  @override
  String medSavedNotificationsOff(String message) {
    return '$message இந்த ஆப்புக்கு அறிவிப்புகள் அணைக்கப்பட்டுள்ளன, அதனால் இது இங்கே மட்டும் காட்டப்படும். போனின் அமைப்புகளில் அறிவிப்புகளை அனுமதிக்கலாம்.';
  }

  @override
  String get medSaveError =>
      'சேமிக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get medRemindersSaved => 'நினைவூட்டல்கள் சேமிக்கப்பட்டன.';

  @override
  String get medMedicineSaved => 'மருந்து சேமிக்கப்பட்டது.';

  @override
  String get medChangesSaved => 'மாற்றங்கள் சேமிக்கப்பட்டன.';

  @override
  String get medReminderSaved => 'நினைவூட்டல் சேமிக்கப்பட்டது.';

  @override
  String medInMonths(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months மாதங்களில்',
      one: '1 மாதத்தில்',
    );
    return '$_temp0';
  }

  @override
  String get medRepeatTestNote =>
      'எப்போது நினைவூட்ட வேண்டும் என்று தேர்ந்தெடுக்கவும். இந்தப் பரிசோதனையை எப்போது மீண்டும் செய்ய வேண்டும் என்று உங்கள் டாக்டரிடம் கேளுங்கள்.';

  @override
  String medRepeatTitle(String title) {
    return 'மீண்டும்: $title';
  }

  @override
  String get medReminderDate => 'நினைவூட்டல் தேதி';

  @override
  String get medReminderTime => 'நினைவூட்டல் நேரம்';

  @override
  String get medReminderTitleMissing => 'நினைவூட்டல் எதற்கு என்று எழுதுங்கள்.';

  @override
  String get medReminderPastError =>
      'வரும் நாளில் ஒரு தேதியையும் நேரத்தையும் தேர்ந்தெடுக்கவும்.';

  @override
  String get medRemindMe => 'எனக்கு நினைவூட்டு';

  @override
  String get medReminderField => 'நினைவூட்டல்';

  @override
  String get medReminderFieldHelp =>
      'எதை நினைவில் வைக்க வேண்டும், உதாரணமாக “இரத்தப் பரிசோதனை”.';

  @override
  String get medDate => 'தேதி';

  @override
  String get medTime => 'நேரம்';

  @override
  String get medPhoneNotification => 'போன் அறிவிப்பு';

  @override
  String get medPhoneNotificationOn =>
      'இயக்கப்பட்டது: இந்த நேரத்தில் உங்கள் போன் ஒரு அறிவிப்பைக் காட்டும்.';

  @override
  String get medPhoneNotificationOff =>
      'அணைக்கப்பட்டது: நினைவூட்டல் ஆப்பில் மட்டும் காட்டப்படும்.';

  @override
  String get medSaveReminder => 'நினைவூட்டலைச் சேமி';

  @override
  String get medAddReminderTime => 'நினைவூட்டல் நேரம் சேர்';

  @override
  String get medChangeReminderTime => 'நினைவூட்டல் நேரத்தை மாற்று';

  @override
  String get medStartDate => 'தொடங்கும் தேதி';

  @override
  String get medLastDayOfReminders => 'நினைவூட்டல்களின் கடைசி நாள்';

  @override
  String get medEditReminders => 'நினைவூட்டல்களைத் திருத்து';

  @override
  String get medSuggestedFromPrescription =>
      'மருந்துச் சீட்டிலிருந்து பரிந்துரைக்கப்பட்டது — மருந்துச் சீட்டுடன் / டாக்டரிடம் சரிபாருங்கள்.';

  @override
  String medWrittenOnPrescription(String text) {
    return ' எழுதியிருப்பது: “$text”.';
  }

  @override
  String get medMedicineField => 'மருந்து';

  @override
  String get medMedicineNameMissing => 'மருந்தின் பெயரை எழுதுங்கள்';

  @override
  String get medDoseOptional => 'மருந்து அளவு (விருப்பம்)';

  @override
  String get medDoseHint => 'எ.கா. 1 மாத்திரை';

  @override
  String get medInstructionsOptional => 'குறிப்புகள் (விருப்பம்)';

  @override
  String get medInstructionsHint => 'எ.கா. சாப்பாட்டுக்குப் பின்';

  @override
  String get medOnlyWhenNeeded => 'தேவைப்படும்போது மட்டும் (SOS)';

  @override
  String get medOnlyWhenNeededSubtitle =>
      'நினைவூட்டல் இல்லை; மருந்து “தேவைப்படும்போது” என்று காட்டப்படும்.';

  @override
  String get medReminderTimesSuggested => 'நினைவூட்டல் நேரங்கள் (பரிந்துரை)';

  @override
  String get medReminderTimes => 'நினைவூட்டல் நேரங்கள்';

  @override
  String get medNoTimesYet =>
      'இன்னும் நேரம் இல்லை. நினைவூட்டல் பெற, இந்த மருந்தை எடுக்கும் நேரங்களைச் சேர்க்கவும்.';

  @override
  String medChangeTimeTooltip(String time) {
    return '$time-ஐ மாற்று';
  }

  @override
  String medRemoveTimeTooltip(String time) {
    return '$time-ஐ அகற்று';
  }

  @override
  String get medAddTime => 'நேரம் சேர்';

  @override
  String get medLastDaySuggested => 'கடைசி நாள் (பரிந்துரை)';

  @override
  String get medLastDay => 'கடைசி நாள்';

  @override
  String get medNoEndDate => 'முடிவுத் தேதி இல்லை';

  @override
  String get medRemoveEndDate => 'முடிவுத் தேதியை அகற்று';

  @override
  String get medLastDayPassed =>
      'இந்தக் கடைசி நாள் கடந்துவிட்டது, அதனால் நினைவூட்டல்கள் வராது.';

  @override
  String get medSetupDisclaimer =>
      'நீங்கள் இங்கே எழுதுவதையே நினைவூட்டல்கள் சொல்லும். இவை மருத்துவ ஆலோசனை அல்ல; உங்கள் டாக்டரின் அறிவுரையைப் பின்பற்றுங்கள்.';

  @override
  String medDoseHistoryTitle(String name) {
    return 'டோஸ் வரலாறு — $name';
  }

  @override
  String get medDoseHistoryLoadError => 'டோஸ் வரலாற்றைக் காட்ட முடியவில்லை.';

  @override
  String medLastDays(int days) {
    return 'கடந்த $days நாட்கள்';
  }

  @override
  String medMissedExplanation(int hours) {
    return '\"தவறியது\" என்றால், டோஸ் அதன் நேரத்திலிருந்து $hours மணி நேரத்துக்குள் குறிக்கப்படவில்லை. நினைவூட்டல் அமைப்பதற்கு முன்பும், நிறுத்திவைத்திருந்த நாட்களும் கணக்கில் வராது.';
  }

  @override
  String get medNoDosesYet => 'இன்னும் டோஸ் இல்லை';

  @override
  String get medNoDosesYetMessage =>
      'டோஸின் நேரம் கடந்ததும் அது இங்கே தோன்றும்.';

  @override
  String get medRemindersPaused => 'நினைவூட்டல்கள் நிறுத்திவைக்கப்பட்டன';

  @override
  String get medListedAsNeeded =>
      'தேவைப்படும்போது எனக் குறிக்கப்பட்டது — நினைவூட்டல் இல்லை';

  @override
  String medRemindersAt(String times) {
    return 'நினைவூட்டல்கள்: $times';
  }

  @override
  String medEditRemindersFor(String name) {
    return '$name-க்கான நினைவூட்டல்களைத் திருத்து';
  }

  @override
  String medRepeatTestSetFor(String when) {
    return 'மீண்டும் பரிசோதனை நினைவூட்டல்: $when';
  }

  @override
  String medRepeatTestHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'இந்த ரிப்போர்ட்டில் உள்ள $count பரிசோதனைகளையும் மீண்டும் செய்ய ஒரு நினைவூட்டல், உதாரணமாக 3 மாதங்களில்.',
      one: 'இந்தப் பரிசோதனையை மீண்டும் செய்ய ஒரு நினைவூட்டல், உதாரணமாக 3 மாதங்களில்.',
    );
    return '$_temp0';
  }

  @override
  String get medRemindRepeatReport =>
      'இந்த ரிப்போர்ட்டை மீண்டும் எடுக்க நினைவூட்டு';

  @override
  String medTodayPrefix(String date) {
    return 'இன்று, $date';
  }

  @override
  String medWeekTakenSemantics(String line) {
    return '$line எடுக்கப்பட்டது';
  }

  @override
  String medWeekOf(String week) {
    return '$week வாரம்:';
  }

  @override
  String medCountOfTotal(int count, int total) {
    return '$total-இல் $count';
  }

  @override
  String get medNoDoseHistory => 'டோஸ் வரலாறு இல்லை';

  @override
  String get medNoDoseHistoryMessage =>
      'மருந்து நினைவூட்டல்களில் குறித்த டோஸ் இங்கே தோன்றும்.';

  @override
  String get medEveryone => 'அனைவரும்';

  @override
  String medOnlyPlan(String name) {
    return '$name மட்டும்';
  }

  @override
  String medDaysCount(int days) {
    return '$days நாட்கள்';
  }

  @override
  String medTakenAndMissedLastDays(int days) {
    return 'எடுத்தவை, தவறியவை — கடந்த $days நாட்கள்';
  }

  @override
  String get medByMedicine => 'மருந்து வாரியாக';

  @override
  String get medMissedAndSkipped => 'தவறியவை, தவிர்த்தவை';

  @override
  String get medMissedListEmpty =>
      'தவறிய அல்லது தவிர்த்த டோஸ் நாள் வாரியாக இங்கே காட்டப்படும்.';

  @override
  String get medSetRemindersError =>
      'நினைவூட்டல்களை அமைக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get medNotificationsOffListed =>
      ' இந்த ஆப்புக்கு அறிவிப்புகள் அணைக்கப்பட்டுள்ளன, அதனால் அவை பட்டியலில் மட்டும் இருக்கும்.';

  @override
  String medTurnedOnReminders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count நினைவூட்டல்கள் இயக்கப்பட்டன.',
      one: '1 நினைவூட்டல் இயக்கப்பட்டது.',
    );
    return '$_temp0';
  }

  @override
  String medRemindersSetFromDocument(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'இந்த ஆவணத்திலிருந்து $count நினைவூட்டல்கள் அமைக்கப்பட்டன.',
      one: 'இந்த ஆவணத்திலிருந்து 1 நினைவூட்டல் அமைக்கப்பட்டது.',
    );
    return '$_temp0';
  }

  @override
  String get medReview => 'சரிபார்';

  @override
  String get medUndo => 'செயல்தவிர்';

  @override
  String medRemindersRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'நினைவூட்டல்கள் நீக்கப்பட்டன.',
      one: 'நினைவூட்டல் நீக்கப்பட்டது.',
    );
    return '$_temp0';
  }

  @override
  String medUntilDate(String date) {
    return '$date வரை';
  }

  @override
  String get medTimesNotClear =>
      'மருந்துச் சீட்டில் நேரங்கள் தெளிவாக இல்லை. “நேரம் அமை” என்பதைத் தட்டவும்.';

  @override
  String get medFollowUp => 'மறு வருகை';

  @override
  String get medSetRemindersTitle => 'நினைவூட்டல்கள் அமை';

  @override
  String get medFoundInRecordReminders =>
      'இந்தப் பதிவில் கிடைத்தவை. வேண்டாதவற்றின் டிக்கை எடுங்கள்; மாற்ற ஒன்றைத் தட்டவும்.';

  @override
  String get medFoundInRecordFollowUp =>
      'இந்தப் பதிவில் கிடைத்தது. இதற்கு ஒரு டாக்டர் சந்திப்பை அமைக்கலாம்.';

  @override
  String medTurnOnReminders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count நினைவூட்டல்களை இயக்கு',
      one: '1 நினைவூட்டலை இயக்கு',
    );
    return '$_temp0';
  }

  @override
  String get medScheduleAppointment => 'டாக்டர் சந்திப்பை அமை';

  @override
  String get medSetTimes => 'நேரம் அமை';

  @override
  String onboardingWelcomeTitle(String appName) {
    return '$appName-க்கு வரவேற்கிறோம்';
  }

  @override
  String get onboardingWelcomeBody =>
      'உங்கள் குடும்பத்தின் எல்லா மருத்துவப் பதிவுகளையும் ஒரே இடத்தில் வையுங்கள்: ரிப்போர்ட்கள், மருந்துச் சீட்டுகள், பில்கள், ஸ்கேன்கள் — நபர் வாரியாகவும் தேதி வாரியாகவும்.';

  @override
  String get onboardingPrivateTitle => 'முழுக்க உங்களுக்கு மட்டும்';

  @override
  String get onboardingPrivateBodyCloud =>
      'உங்கள் பதிவுகள் இந்த போனில் மட்டுமே, பூட்டப்பட்டு (encrypted) சேமிக்கப்படும். கணக்கு (account) எதுவும் இல்லை. ஆவணங்கள் போனிலேயே படிக்கப்படும். ஒரு ஆவணத்திற்கு “கிளவுட் AI மூலம் படி” என்பதை நீங்கள் தேர்ந்தெடுத்தால் மட்டுமே அது படிப்பதற்காக வெளியே அனுப்பப்படும்.';

  @override
  String get onboardingPrivateBodyLocal =>
      'உங்கள் பதிவுகள் இந்த போனில் மட்டுமே, பூட்டப்பட்டு (encrypted) சேமிக்கப்படும். கணக்கு (account) எதுவும் இல்லை, எதுவும் அனுப்பப்படுவதில்லை. ஆவணங்கள் போனிலேயே படிக்கப்படும்.';

  @override
  String get onboardingAdviceTitle => 'இது மருத்துவ ஆலோசனை அல்ல';

  @override
  String onboardingAdviceBody(String appName) {
    return 'உங்கள் ஆவணங்களில் உள்ளதை $appName சேமித்து ஒழுங்குபடுத்துகிறது. இது நோயைக் கண்டறிவதோ மருத்துவ ஆலோசனை தருவதோ இல்லை. எப்போதும் உங்கள் டாக்டரிடம் கேளுங்கள்.';
  }

  @override
  String get onboardingSetupTitle => 'இது யாருக்காக?';

  @override
  String get onboardingSetupBody =>
      'தொடங்க உங்களைச் சேர்த்துக்கொள்ளுங்கள். குடும்ப உறுப்பினர்களைப் பிறகு சேர்க்கலாம்.';

  @override
  String get onboardingSetupDoneBody =>
      'குடும்ப உறுப்பினர்களை எப்போது வேண்டுமானாலும் சேர்க்கலாம்.';

  @override
  String get onboardingDefaultMeName => 'நான்';

  @override
  String get onboardingAddMeFailed =>
      'உங்களைச் சேர்க்க முடியவில்லை. இதைப் பிறகு செய்யலாம்.';

  @override
  String onboardingPageOf(int page, int count) {
    return 'பக்கம் $page / $count';
  }

  @override
  String onboardingStepOf(int step, int count) {
    return 'படி $step / $count';
  }

  @override
  String get onboardingGetStarted => 'தொடங்குவோம்';

  @override
  String onboardingAdded(String name) {
    return '$name சேர்க்கப்பட்டார்';
  }

  @override
  String get onboardingNameLabel => 'உங்கள் பெயர் (விருப்பத்திற்கு)';

  @override
  String get onboardingNameHint => 'எ.கா. பிரியா';

  @override
  String get onboardingAdding => 'சேர்க்கிறது…';

  @override
  String get onboardingAddMe => 'என்னைச் சேர்';

  @override
  String get onboardingLockOn => 'ஆப் பூட்டு இயக்கத்தில் உள்ளது';

  @override
  String get onboardingLockBody =>
      'விருப்பத்திற்கு: ஒவ்வொரு முறை ஆப்பைத் திறக்கும்போதும் உங்கள் கைரேகை, முகம் அல்லது போன் PIN கேட்கும்.';

  @override
  String get onboardingLockTurnOn => 'ஆப் பூட்டை இயக்கு';

  @override
  String get settingsTitle => 'அமைப்புகள்';

  @override
  String get settingsLanguageHeader => 'மொழி';

  @override
  String get languageRowTitle => 'Language / மொழி';

  @override
  String get settingsPrivacyHeader => 'தனியுரிமை';

  @override
  String get settingsRemindersHeader => 'நினைவூட்டல்கள்';

  @override
  String get settingsSecurityHeader => 'பாதுகாப்பு';

  @override
  String get settingsCloudHeader => 'AI மூலம் ஆவணங்களைப் படித்தல்';

  @override
  String get settingsAboutHeader => 'ஆப் பற்றி & தனியுரிமை';

  @override
  String get privacyCardTitle => 'உங்கள் பதிவுகள் இந்த போனிலேயே இருக்கும்.';

  @override
  String get privacyPointEncrypted =>
      'பதிவுகளும் ஆவணக் கோப்புகளும் இந்த ஆப்பின் தனிப்பட்ட இடத்தில் வைக்கப்பட்டு, இந்த போனில் பூட்டப்பட்டு (encrypted) இருக்கும். அவற்றின் சாவிகள் போனின் பாதுகாப்பான சாவி சேமிப்பில் இருக்கும்.';

  @override
  String get privacyPointNoBackups =>
      'இவை போன் பேக்கப்பிலோ கிளவுட் பேக்கப்பிலோ சேர்க்கப்படாது. கணக்கு (account) எதுவும் இல்லை.';

  @override
  String get privacyPointUploadCloud =>
      'ஒரு ஆவணத்திற்கு “கிளவுட் AI மூலம் படி” என்பதைத் தட்டி நீங்கள் ஒப்புக்கொண்டால் மட்டுமே எதுவும் அனுப்பப்படும். அப்போதும் அந்த ஆவணத்தின் எழுத்து மட்டும் (எழுத்தைப் படிக்க முடியாவிட்டால் அதன் புகைப்படம்) இந்த ஆப்பின் கிளவுட் AI சேவைக்கு அனுப்பப்படும். ஆப் அதைச் சேமிப்பதில்லை.';

  @override
  String get privacyPointUploadNone =>
      'எதுவும் அனுப்பப்படுவதில்லை: ஆவணங்களைப் படிப்பதும் ஒழுங்குபடுத்துவதும் இந்த போனில் மட்டுமே நடக்கும்.';

  @override
  String get privacyPointBackupPassword =>
      'நீங்கள் எடுக்கும் பேக்கப்கள் உங்கள் கடவுச்சொல்லால் பூட்டப்படும். கடவுச்சொல் தெரிந்த எவரும் அவற்றைத் திறக்கலாம்.';

  @override
  String get privacyPointRooted =>
      'Root செய்யப்பட்ட, jailbreak செய்யப்பட்ட அல்லது பாதுகாப்பு உடைக்கப்பட்ட போனில் பூட்டு (encryption) பதிவுகளைக் காக்க முடியாது.';

  @override
  String get privacyTechnical =>
      'தொழில்நுட்ப விவரம்: டேட்டாபேஸ் SQLCipher மூலமும், ஒவ்வொரு ஆவணக் கோப்பும் AES-256 மூலமும் பூட்டப்படுகின்றன; சாவிகள் Android Keystore / iOS Keychain மூலம் பாதுகாக்கப்படுகின்றன.';

  @override
  String get cloudAiHeader => 'கிளவுட் AI';

  @override
  String get cloudAiTitle => 'கிளவுட் AI மூலம் படி (விருப்பத்திற்கு)';

  @override
  String get cloudAiWhat =>
      'ஆப்பின் சொந்த படிப்பு சில விவரங்களை விட்டுவிட்டால் அல்லது புகைப்படம் தெளிவாக இல்லாவிட்டால், அந்த ஒரு ஆவணத்தைப் படித்து விவரங்களைப் பரிந்துரைக்க கிளவுட் AI-யிடம் கேட்கலாம். சேமிப்பதற்கு முன் எல்லாவற்றையும் நீங்களே சரிபார்த்து உறுதிசெய்வீர்கள்.';

  @override
  String get cloudAiWhen =>
      'ஒரு ஆவணத்தில் “கிளவுட் AI மூலம் படி” (அல்லது “கையெழுத்தை கிளவுட் AI மூலம் படி”) என்பதைத் தட்டினால் மட்டுமே இது பயன்படும். தானாக எதுவும் அனுப்பப்படாது.';

  @override
  String get cloudAiSent =>
      'அனுப்பப்படுவது: இந்த போனில் ஆவணத்திலிருந்து படித்த எழுத்து மட்டும்; அந்த எழுத்து பயன்படாவிட்டால் அல்லது ஆவணம் கையெழுத்து / ஸ்கேன் போலத் தெரிந்தால், அதன் புகைப்படம் அல்லது பக்கங்களின் படங்கள் (6 வரை). இது இந்த ஆப்பின் கிளவுட் AI சேவைக்குச் சென்று, ஆப் உரிமையாளர் தேர்ந்தெடுத்த AI நிறுவனத்திற்கு அனுப்பப்படும். ஆப் அதைச் சேமிப்பதில்லை.';

  @override
  String get cloudAiAskTitle => 'கையெழுத்தை அனுப்பும் முன் கேள்';

  @override
  String get cloudAiAskSubtitle =>
      'பக்கப் படங்கள் இந்த போனை விட்டுச் செல்லும் முன், என்ன அனுப்பப்படும், யாருக்கு என்று காட்டு (பரிந்துரைக்கப்படுகிறது).';

  @override
  String get todayTitle => 'இன்று';

  @override
  String todayTitleFor(String name) {
    return 'இன்று — $name';
  }

  @override
  String get todayLoadError => 'இன்றைய திட்டத்தைக் காட்ட முடியவில்லை.';

  @override
  String get todayEveryone => 'அனைவரும்';

  @override
  String get todayMedicinesToday => 'இன்றைய மருந்துகள்';

  @override
  String get todayNoMedicineReminders => 'இன்று மருந்து நினைவூட்டல்கள் இல்லை';

  @override
  String get todayNoMedicineRemindersMessage =>
      'நினைவூட்டல் நேரம் உள்ள மருந்துகள் இங்கே தோன்றும், எடுத்ததைக் குறிக்கும் பட்டன்களுடன்.';

  @override
  String get todaySetMedicineReminders => 'மருந்து நினைவூட்டல் அமை';

  @override
  String get todayNotAssignedToAnyone => 'யாருக்கும் ஒதுக்கப்படவில்லை';

  @override
  String get todayNotAssigned => 'ஒதுக்கப்படவில்லை';

  @override
  String get todayThisWeek => 'இந்த வாரம்';

  @override
  String get todayNextAppointment => 'அடுத்த டாக்டர் சந்திப்பு';

  @override
  String get todayDueSoon => 'விரைவில் வர இருப்பவை';

  @override
  String todayNoRepeatTestsDue(int days) {
    return 'அடுத்த $days நாட்களில் மீண்டும் செய்ய வேண்டிய பரிசோதனை இல்லை.';
  }

  @override
  String todayRepeatTestWasDue(String date) {
    return 'மீண்டும் பரிசோதனை · $date அன்று செய்திருக்க வேண்டும்';
  }

  @override
  String todayRepeatTestDueOn(String date) {
    return 'மீண்டும் பரிசோதனை · $date அன்று';
  }

  @override
  String todayRepeatTestDueRelative(String when, String date) {
    return 'மீண்டும் பரிசோதனை · $when ($date)';
  }

  @override
  String todayOpenMissedSemantics(String line) {
    return '$line. தவறிய டோஸைத் திற';
  }

  @override
  String todayOpenMissedSemanticsFor(String name, String line) {
    return '$name: $line. தவறிய டோஸைத் திற';
  }

  @override
  String get todaySaveError =>
      'சேமிக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get todayUndoError =>
      'செயல்தவிர்க்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String todayMarkTaken(String name, String time) {
    return '$time $name எடுத்ததாகக் குறி';
  }

  @override
  String get todayTakenButton => 'எடுத்தேன்';

  @override
  String todayMarkSkipped(String name, String time) {
    return '$time $name தவிர்த்ததாகக் குறி';
  }

  @override
  String get todaySkipButton => 'தவிர்';

  @override
  String todayUndoDose(String name, String time) {
    return '$time $name — செயல்தவிர்';
  }

  @override
  String get todayUndoButton => 'செயல்தவிர்';

  @override
  String get todayTimeNotSet => 'நேரம் அமைக்கப்படவில்லை';

  @override
  String todayForPerson(String name) {
    return '$name-க்கு';
  }

  @override
  String get todayView => 'பார்';

  @override
  String get todayNoUpcomingAppointments =>
      'வரவிருக்கும் டாக்டர் சந்திப்புகள் இல்லை';

  @override
  String get todayAddReport => 'ரிப்போர்ட் சேர்';

  @override
  String get todayAddReportText =>
      'மருந்துச் சீட்டு அல்லது லேப் ரிப்போர்ட்டைப் போட்டோ எடுங்கள், அல்லது ஒரு PDF-ஐத் தேர்ந்தெடுங்கள்.';

  @override
  String get todaySetRemindersText =>
      'ஒவ்வொரு நேரத்திலும் நினைவூட்டல் பெறுங்கள், எடுத்த டோஸை இங்கே குறியுங்கள்.';

  @override
  String get todayAddAppointment => 'டாக்டர் சந்திப்பைச் சேர்';

  @override
  String get todayAddAppointmentText =>
      'அடுத்த டாக்டர் வருகையை ஒரே இடத்தில் வைத்திருங்கள்.';

  @override
  String get todayWelcome => 'வணக்கம்! தொடங்கலாம்';

  @override
  String get todayThreeSteps =>
      'மூன்று எளிய படிகள். எந்த வரிசையிலும் செய்யலாம்.';

  @override
  String todayStep(int step, String title) {
    return 'படி $step: $title';
  }

  @override
  String get trendsTitle => 'மாற்றங்கள்';

  @override
  String get trendsTestResultsTab => 'பரிசோதனை முடிவுகள்';

  @override
  String get trendsMedicinesTakenTab => 'எடுத்த மருந்துகள்';

  @override
  String get trendsLoadError => 'உங்கள் பதிவுகளைக் காட்ட முடியவில்லை.';

  @override
  String get trendsEmptyTitle => 'இன்னும் மாற்றங்கள் இல்லை';

  @override
  String get trendsEmptyMessage =>
      'ஒரே பரிசோதனை, எண் முடிவுடன், தேதி உள்ள இரண்டு அல்லது அதற்கு மேற்பட்ட ரிப்போர்ட்டுகளில் இருந்தால், இங்கே ஒரு வரைபடம் தோன்றும்.';

  @override
  String get trendsAddRecord => 'பதிவு சேர்';

  @override
  String get trendsFootnote =>
      'தேதி உள்ள ரிப்போர்ட்டுகளில் எண்ணாக எழுதிய முடிவுகள் மட்டுமே காட்டப்படும். சாதாரண அளவுகள் லேபுக்கு லேப் மாறலாம்.';

  @override
  String get trendsDiscussWithDoctor =>
      'முடிவுகளைப் பற்றி உங்கள் டாக்டரிடம் பேசுங்கள்.';

  @override
  String trendsResultsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count முடிவுகள்',
      one: '1 முடிவு',
    );
    return '$_temp0';
  }

  @override
  String trendsShadedRange(String range) {
    return 'நிழலிட்ட பகுதி: கடைசி ரிப்போர்ட்டில் உள்ள சாதாரண அளவு ($range)';
  }

  @override
  String trendsLatestRange(String range) {
    return 'கடைசி சாதாரண அளவு: $range';
  }

  @override
  String trendsChartSemantics(String name, int count, String from, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$name வரைபடம்: $from முதல் $to வரை $count முடிவுகள். மதிப்புகள் கீழே உள்ளன.',
    );
    return '$_temp0';
  }

  @override
  String get trendsDoseHistoryLoadError => 'டோஸ் வரலாற்றைக் காட்ட முடியவில்லை.';

  @override
  String get trendsEveryone => 'அனைவரும்';

  @override
  String get trendsNoDosesTitle => 'காட்ட இன்னும் டோஸ் இல்லை';

  @override
  String get trendsNoDosesMessage =>
      'நினைவூட்டல் நேரம் உள்ள ஒவ்வொரு மருந்தும், ஒவ்வொரு வாரமும் எத்தனை டோஸ் எடுத்தீர்கள் என்பதுடன் இங்கே தோன்றும்.';

  @override
  String trendsForPerson(String name) {
    return '$name-க்கு';
  }

  @override
  String get trendsDosesEachWeek =>
      'ஒவ்வொரு வாரமும் எடுத்த டோஸ் (திங்கள் முதல் ஞாயிறு வரை)';

  @override
  String trendsWeeksFootnote(int hours) {
    return 'டோஸ் இல்லாத வாரங்கள் காட்டப்படாது. நேரத்திலிருந்து $hours மணி நேரத்துக்குள் குறிக்கப்படாத டோஸ் \"தவறியது\" எனக் கணக்கிடப்படும்.';
  }

  @override
  String trendsPage(int page) {
    return 'பக்கம் $page';
  }

  @override
  String trendsSpecimen(String specimen) {
    return 'மாதிரி: $specimen';
  }

  @override
  String trendsMethod(String method) {
    return 'முறை: $method';
  }

  @override
  String get trendsAnotherResult =>
      'இந்தப் பரிசோதனைக்கு வேறொரு முடிவும் உள்ளது';

  @override
  String trendsAlsoPrintedOn(int count, String pages) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'பக்கங்கள் $pages-இலும் அச்சிடப்பட்டுள்ளது',
      one: 'பக்கம் $pages-இலும் அச்சிடப்பட்டுள்ளது',
    );
    return '$_temp0';
  }

  @override
  String trendsPrintedTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'இந்த ரிப்போர்ட்டில் $count முறை அச்சிடப்பட்டுள்ளது',
      two: 'இந்த ரிப்போர்ட்டில் இரண்டு முறை அச்சிடப்பட்டுள்ளது',
    );
    return '$_temp0';
  }
}
