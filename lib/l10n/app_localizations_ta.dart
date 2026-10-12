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
    return 'கடந்த $days நாட்களில் $total டோஸில் $taken எடுக்கப்பட்டது';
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
    return 'இன்னும் $minutes நிமிடத்தில்';
  }

  @override
  String medVisitInHours(int hours) {
    return 'இன்னும் $hours மணி நேரத்தில்';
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
}
