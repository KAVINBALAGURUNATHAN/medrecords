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
  String get addRecordImportFailed => 'இந்தக் கோப்பைச் சேர்க்க முடியவில்லை.';

  @override
  String get addRecordUnsupportedFormat =>
      'PDF கோப்புகளும் படங்களும் (JPG, PNG அல்லது WebP) மட்டுமே சேர்க்க முடியும்.';

  @override
  String get addRecordCameraFailed => 'கேமராவைத் திறக்க முடியவில்லை.';

  @override
  String get addRecordCameraPermission =>
      'போனின் அமைப்புகளில் இந்த ஆப்புக்கு கேமரா அனுமதி உள்ளதா எனப் பாருங்கள்.';

  @override
  String get addRecordPreparing => 'ஆவணம் தயாராகிறது…';

  @override
  String get addRecordTitle => 'மருத்துவப் பதிவைச் சேர்';

  @override
  String get addRecordWhere => 'ரிப்போர்ட் எங்கே உள்ளது?';

  @override
  String get addRecordScanCamera => 'கேமராவால் ஸ்கேன் செய்';

  @override
  String get addRecordScanCameraHint =>
      'காகித ரிப்போர்ட்டைப் புகைப்படம் எடுங்கள்.';

  @override
  String get addRecordChoosePdf => 'PDF-ஐத் தேர்ந்தெடு';

  @override
  String get addRecordChoosePdfHint => 'PDF கோப்பாகச் சேமித்த ரிப்போர்ட்.';

  @override
  String get addRecordChoosePhoto =>
      'கேலரியிலிருந்து புகைப்படத்தைத் தேர்ந்தெடு';

  @override
  String get addRecordChoosePhotoHint =>
      'இந்த போனில் ஏற்கெனவே உள்ள புகைப்படம் (JPG, PNG அல்லது WebP).';

  @override
  String get addRecordPrivateCopy =>
      'ஒரு நகல் இந்த போனில், இந்த ஆப்பின் தனிப்பட்ட சேமிப்பில் வைக்கப்படும்.';

  @override
  String get medFormTablet => 'மாத்திரை';

  @override
  String get medFormCapsule => 'கேப்ஸ்யூல்';

  @override
  String get medFormSyrup => 'சிரப்';

  @override
  String get medFormSuspension => 'திரவ மருந்து (சஸ்பென்ஷன்)';

  @override
  String get medFormInjection => 'ஊசி';

  @override
  String get medFormEyeDrops => 'கண் சொட்டு மருந்து';

  @override
  String get medFormEarDrops => 'காது சொட்டு மருந்து';

  @override
  String get medFormNasalDrops => 'மூக்கு சொட்டு மருந்து';

  @override
  String get medFormDrops => 'சொட்டு மருந்து';

  @override
  String get medFormOintment => 'களிம்பு';

  @override
  String get medFormCream => 'கிரீம்';

  @override
  String get medFormGel => 'ஜெல்';

  @override
  String get medFormLotion => 'லோஷன்';

  @override
  String get medFormInhaler => 'இன்ஹேலர்';

  @override
  String get medFormNasalSpray => 'மூக்கு ஸ்ப்ரே';

  @override
  String get medFormSachet => 'சாஷே';

  @override
  String get medFormPowder => 'பவுடர்';

  @override
  String get medSlotMorning => 'காலை';

  @override
  String get medSlotAfternoon => 'மதியம்';

  @override
  String get medSlotEvening => 'மாலை';

  @override
  String get medSlotNight => 'இரவு';

  @override
  String get medSlotMorningPhrase => 'காலையில்';

  @override
  String get medSlotAfternoonPhrase => 'மதியம்';

  @override
  String get medSlotEveningPhrase => 'மாலையில்';

  @override
  String get medSlotNightPhrase => 'இரவில்';

  @override
  String medUnitTablet(String n) {
    return '$n மாத்திரை';
  }

  @override
  String medUnitTablets(String n) {
    return '$n மாத்திரை';
  }

  @override
  String medUnitCapsule(String n) {
    return '$n கேப்ஸ்யூல்';
  }

  @override
  String medUnitCapsules(String n) {
    return '$n கேப்ஸ்யூல்';
  }

  @override
  String medUnitPuff(String n) {
    return '$n பஃப்';
  }

  @override
  String medUnitPuffs(String n) {
    return '$n பஃப்';
  }

  @override
  String medUnitDrop(String n) {
    return '$n சொட்டு';
  }

  @override
  String medUnitDrops(String n) {
    return '$n சொட்டு';
  }

  @override
  String medUnitSpray(String n) {
    return '$n ஸ்ப்ரே';
  }

  @override
  String medUnitSprays(String n) {
    return '$n ஸ்ப்ரே';
  }

  @override
  String medUnitSachet(String n) {
    return '$n சாஷே';
  }

  @override
  String medUnitSachets(String n) {
    return '$n சாஷே';
  }

  @override
  String medUnitUnits(String n) {
    return '$n யூனிட்';
  }

  @override
  String medSlotDose(String amount, String slot) {
    return '$slot $amount';
  }

  @override
  String medListAnd(String first, String last) {
    return '$first, $last';
  }

  @override
  String medWithAmount(String amount, String schedule) {
    return '$amount, $schedule';
  }

  @override
  String medOnlyWhenNeeded(String tag) {
    return 'தேவைப்படும்போது மட்டும்$tag';
  }

  @override
  String medStat(String tag) {
    return 'உடனே ஒரு டோஸ்$tag';
  }

  @override
  String medEveryHours(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ஒவ்வொரு $n மணி நேரத்துக்கும்',
      one: 'ஒவ்வொரு மணி நேரமும்',
    );
    return '$_temp0';
  }

  @override
  String get medOnceAWeek => 'வாரம் ஒரு முறை';

  @override
  String get medEveryOtherDay => 'ஒரு நாள் விட்டு ஒரு நாள்';

  @override
  String get medBedtimeOnce => 'தினமும் ஒரு முறை, தூங்கும் முன்';

  @override
  String medBedtimeAmount(String amount) {
    return 'தூங்கும் முன் $amount, தினமும் ஒரு முறை';
  }

  @override
  String medTimesADay(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'தினமும் $n முறை',
      two: 'தினமும் 2 முறை',
      one: 'தினமும் ஒரு முறை',
    );
    return '$_temp0';
  }

  @override
  String get medBeforeFood => 'சாப்பாட்டுக்கு முன்';

  @override
  String get medAfterFood => 'சாப்பாட்டுக்குப் பின்';

  @override
  String get medWithFood => 'சாப்பாட்டுடன்';

  @override
  String get medEmptyStomach => 'வெறும் வயிற்றில்';

  @override
  String medFoodBefore(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'breakfast': 'காலை உணவுக்கு முன்',
      'lunch': 'மதிய உணவுக்கு முன்',
      'dinner': 'இரவு உணவுக்கு முன்',
      'other': 'சாப்பாட்டுக்கு முன்',
    });
    return '$_temp0';
  }

  @override
  String medFoodAfter(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'breakfast': 'காலை உணவுக்குப் பின்',
      'lunch': 'மதிய உணவுக்குப் பின்',
      'dinner': 'இரவு உணவுக்குப் பின்',
      'other': 'சாப்பாட்டுக்குப் பின்',
    });
    return '$_temp0';
  }

  @override
  String medFoodWith(String what) {
    String _temp0 = intl.Intl.selectLogic(what, {
      'milk': 'பாலுடன்',
      'other': 'சாப்பாட்டுடன்',
    });
    return '$_temp0';
  }

  @override
  String medForDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n நாட்களுக்கு',
      one: '1 நாளுக்கு',
    );
    return '$_temp0';
  }

  @override
  String medForWeeks(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n வாரங்களுக்கு',
      one: '1 வாரத்துக்கு',
    );
    return '$_temp0';
  }

  @override
  String medForMonths(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n மாதங்களுக்கு',
      one: '1 மாதத்துக்கு',
    );
    return '$_temp0';
  }

  @override
  String get medTillNextVisit => 'அடுத்த டாக்டர் வருகை வரை';

  @override
  String get medContinueUntilDoctor => 'டாக்டர் சொல்லும் வரை தொடருங்கள்';

  @override
  String medUntilDate(String duration, String date) {
    return '$duration, $date வரை';
  }

  @override
  String get medRouteEye => 'கண்ணில் விடுங்கள்';

  @override
  String get medRouteEar => 'காதில் விடுங்கள்';

  @override
  String get medRouteNose => 'மூக்கில் பயன்படுத்துங்கள்';

  @override
  String get medRouteSkin => 'தோலில் தடவுங்கள்';

  @override
  String medOnPrescription(String original) {
    return 'மருந்துச் சீட்டில்: $original';
  }

  @override
  String medCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n மருந்துகள்',
      one: '1 மருந்து',
    );
    return '$_temp0';
  }

  @override
  String docIntervalDays(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n நாட்கள்',
      one: '1 நாள்',
    );
    return '$_temp0';
  }

  @override
  String docIntervalWeeks(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n வாரங்கள்',
      one: '1 வாரம்',
    );
    return '$_temp0';
  }

  @override
  String docIntervalMonths(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n மாதங்கள்',
      one: '1 மாதம்',
    );
    return '$_temp0';
  }

  @override
  String docReviewAfter(String interval) {
    return '$interval கழித்து மறு வருகை';
  }

  @override
  String docSuggestionBasis(String interval, String date) {
    return '$date முதல் $interval கணக்கிட்டு';
  }

  @override
  String get docTypePrescription => 'மருந்துச் சீட்டு';

  @override
  String get docTypeLabReport => 'லேப் ரிப்போர்ட்';

  @override
  String get docTypeDoctorVisit => 'டாக்டர் வருகை';

  @override
  String get docTypeScan => 'ஸ்கேன்';

  @override
  String get docTypeDischargeSummary => 'டிஸ்சார்ஜ் சுருக்கம்';

  @override
  String get docTypeAppointment => 'டாக்டர் சந்திப்பு';

  @override
  String get docTypeInvoice => 'பில்';

  @override
  String get docTypeVaccination => 'தடுப்பூசி';

  @override
  String get docTypeReferral => 'பரிந்துரைக் கடிதம்';

  @override
  String get docTypeOther => 'மற்றவை';

  @override
  String get docSuggestionUnavailable =>
      'பரிந்துரைத் தேதி இல்லை — ஆவணத் தேதி தெரியவில்லை';

  @override
  String docNextVisit(String when) {
    return 'அடுத்த வருகை: $when';
  }

  @override
  String docSuggestedDate(String date) {
    return 'பரிந்துரைத் தேதி: $date';
  }

  @override
  String get docFollowUp => 'மறு வருகை';

  @override
  String docAsWrittenQuoted(String text) {
    return 'எழுதியபடி: “$text”';
  }

  @override
  String get docCheckAgainstOriginal =>
      'இதை அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get docScheduleAppointment => 'சந்திப்பைத் திட்டமிடு';

  @override
  String get docNoFollowUp =>
      'இந்தப் பதிவில் அடுத்த வருகை பற்றி எதுவும் எழுதப்படவில்லை';

  @override
  String docAppointmentScheduled(String when) {
    return 'சந்திப்பு திட்டமிடப்பட்டது: $when';
  }

  @override
  String get docViewAppointment => 'சந்திப்பைப் பார்';

  @override
  String get dateFilterAll => 'எல்லாக் காலமும்';

  @override
  String get dateFilterThisMonth => 'இந்த மாதம்';

  @override
  String get dateFilterLast3Months => 'கடந்த 3 மாதங்கள்';

  @override
  String get dateFilterThisYear => 'இந்த ஆண்டு';

  @override
  String get dateFilterCustom => 'நீங்கள் தேர்வு செய்த தேதிகள்';

  @override
  String get docFileImage => 'படம்';

  @override
  String docMoreTests(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '+ இன்னும் $n பரிசோதனைகள்',
      one: '+ இன்னும் 1 பரிசோதனை',
    );
    return '$_temp0';
  }

  @override
  String docFollowUpLine(String text) {
    return 'மறு வருகை: $text';
  }

  @override
  String docTotalLine(String amount) {
    return 'மொத்தம்: $amount';
  }

  @override
  String get docDateNotSpecified => 'தேதி குறிப்பிடப்படவில்லை';

  @override
  String docCardSemanticsPerson(String label, String name) {
    return '$label, குடும்ப உறுப்பினர்: $name';
  }

  @override
  String get docCardHint => 'பதிவின் விவரங்களைத் திறக்கும்';

  @override
  String get docHigh => 'அதிகம்';

  @override
  String get docLow => 'குறைவு';

  @override
  String labSemResult(String value) {
    return 'முடிவு $value';
  }

  @override
  String get labSemNoResult => 'முடிவு இல்லை';

  @override
  String labSemRange(String range) {
    return 'ரிப்போர்ட்டில் உள்ள அளவு $range';
  }

  @override
  String get labSemHigh => 'அச்சிட்ட அளவை விட அதிகம்';

  @override
  String get labSemLow => 'அச்சிட்ட அளவை விட குறைவு';

  @override
  String get labSemWithin => 'அச்சிட்ட அளவுக்குள் உள்ளது';

  @override
  String labSemFlag(String flag) {
    return 'ரிப்போர்ட்டில் உள்ள குறி $flag';
  }

  @override
  String labSemMethod(String method) {
    return 'முறை $method';
  }

  @override
  String get labColTest => 'பரிசோதனை';

  @override
  String get labColResult => 'முடிவு';

  @override
  String get labColUnit => 'அலகு';

  @override
  String get labColRange => 'ரிப்போர்ட்டில் உள்ள அளவு';

  @override
  String get labColMethod => 'முறை';

  @override
  String labOnReport(String name) {
    return 'ரிப்போர்ட்டில்: $name';
  }

  @override
  String labFlagOnReport(String flag) {
    return 'ரிப்போர்ட்டில் உள்ள குறி: $flag';
  }

  @override
  String labMethodLine(String method) {
    return 'முறை: $method';
  }

  @override
  String get labWithinRange => 'அளவுக்குள் உள்ளது';

  @override
  String labRangeOnReport(String range) {
    return 'ரிப்போர்ட்டில் உள்ள அளவு: $range';
  }

  @override
  String docMedicinesHeader(int count) {
    return 'மருந்துகள் ($count)';
  }

  @override
  String docAsWritten(String text) {
    return 'எழுதியபடி: $text';
  }

  @override
  String docDurationAsWritten(String text) {
    return 'எழுதியபடி எத்தனை நாள்: $text';
  }

  @override
  String evidenceSemantics(String label, int page) {
    return 'ஆவணத்திலிருந்து: $label படிக்கப்பட்ட இடத்தின் படம், பக்கம் $page. பெரிதாக்கத் தட்டுங்கள்.';
  }

  @override
  String get evidenceFromDocument => 'ஆவணத்திலிருந்து:';

  @override
  String evidenceTitle(String label, int page) {
    return '$label: பக்கம் $page';
  }

  @override
  String get viewerOpenError => 'இந்த ஆவணத்தைத் திறக்க முடியவில்லை.';

  @override
  String get viewerOpening => 'ஆவணம் திறக்கப்படுகிறது…';

  @override
  String get viewerImageLabel => 'அசல் ஆவணப் படம்';

  @override
  String get viewerZoomOut => 'சிறிதாக்கு';

  @override
  String get viewerZoomIn => 'பெரிதாக்கு';

  @override
  String get viewerFit => 'திரைக்குப் பொருத்து';

  @override
  String get detChangesSaved => 'மாற்றங்கள் சேமிக்கப்பட்டன.';

  @override
  String get detPersonChangeFailed =>
      'குடும்ப உறுப்பினரை மாற்ற முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get detDeleteTitle => 'இந்தப் பதிவை நீக்கவா?';

  @override
  String get detDeleteMessage =>
      'இந்தப் பதிவும், இந்த ஆப்பில் சேமித்த ஆவண நகலும் நீக்கப்படும். இதைத் திரும்பப் பெற முடியாது.\n\nஉங்கள் போனில் வேறு இடத்தில் உள்ள அசல் கோப்புக்கு (எ.கா. Downloads அல்லது WhatsApp) எதுவும் ஆகாது.';

  @override
  String get detDeleted => 'பதிவு நீக்கப்பட்டது';

  @override
  String get detDeleteFailed =>
      'இந்தப் பதிவை நீக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get detEditRecord => 'பதிவைத் திருத்து';

  @override
  String get detMoreOptions => 'மேலும் விருப்பங்கள்';

  @override
  String get detDeleteRecord => 'பதிவை நீக்கு';

  @override
  String get detDiagnosis => 'நோய் கண்டறிதல்';

  @override
  String get detTestResults => 'பரிசோதனை முடிவுகள்';

  @override
  String get detSeeTrends => 'காலப்போக்கில் மாற்றங்களைப் பார்';

  @override
  String get detImaging => 'ஸ்கேன் விவரங்கள்';

  @override
  String get detImpression => 'முடிவுரை (Impression)';

  @override
  String get detFindings => 'கண்டவை (Findings)';

  @override
  String get detScanType => 'ஸ்கேன் வகை';

  @override
  String get detBodyPart => 'உடல் பகுதி';

  @override
  String get detBill => 'பில்';

  @override
  String get detTestsOrdered => 'எழுதிக் கொடுத்த பரிசோதனைகள்';

  @override
  String get detNotes => 'குறிப்புகள்';

  @override
  String get detViewOriginal => 'அசல் ஆவணத்தைப் பார்';

  @override
  String get detReadPdf => 'PDF-இல் உள்ள எழுத்துகளிலிருந்து படிக்கப்பட்டன';

  @override
  String get detReadOcr => 'இந்த போனில் படத்திலிருந்து படிக்கப்பட்டன (OCR)';

  @override
  String get detEnteredManually => 'விவரங்கள் கையால் நிரப்பப்பட்டன.';

  @override
  String get detByOnDeviceAi => ', போனில் உள்ள AI பரிந்துரைத்தது';

  @override
  String get detByCloudAi => ', கிளவுட் AI பரிந்துரைத்தது';

  @override
  String get detByRules => ', ஆப்பின் சொந்த முறை பரிந்துரைத்தது';

  @override
  String get detByHybrid =>
      ', ஆப்பின் சொந்த முறையும் போனில் உள்ள AI-யும் பரிந்துரைத்தன';

  @override
  String detSourceSentence(String read, String by) {
    return 'விவரங்கள் $read$by; நீங்கள் சரிபார்த்தீர்கள்.';
  }

  @override
  String get detBillNumber => 'பில் எண்';

  @override
  String get detTotal => 'மொத்தம்';

  @override
  String get detMoreDetails => 'மேலும் விவரங்கள்';

  @override
  String get detMoreDetailsHint =>
      'பதிவு விவரங்கள், அடையாள எண்கள், ஆவணத்திலிருந்து படித்த எழுத்துகள்';

  @override
  String get detType => 'வகை';

  @override
  String get detDate => 'தேதி';

  @override
  String get detReportDate => 'ரிப்போர்ட் தேதி';

  @override
  String get detDoctor => 'டாக்டர்';

  @override
  String detDoctorWithRole(String role) {
    return 'டாக்டர் ($role)';
  }

  @override
  String get detHospital => 'மருத்துவமனை';

  @override
  String get detLocation => 'மருத்துவமனை / லேப் இருப்பிடம்';

  @override
  String get detDepartment => 'பிரிவு';

  @override
  String get detPatient => 'நோயாளி';

  @override
  String get detAge => 'வயது';

  @override
  String get detGender => 'பாலினம்';

  @override
  String get detPatientId => 'மருத்துவமனை நோயாளி எண் (UHID / MR எண்)';

  @override
  String get detVisitId => 'வருகை எண்';

  @override
  String get detFileType => 'கோப்பு வகை';

  @override
  String get detAddedOn => 'இந்த ஆப்பில் சேர்த்த தேதி';

  @override
  String get detHowRead => 'விவரங்கள் எப்படிப் படிக்கப்பட்டன';

  @override
  String get detExtractedText => 'ஆவணத்திலிருந்து படித்த எழுத்துகள்';

  @override
  String get detWhoFor => 'இது யாருக்கு?';

  @override
  String detForName(String name) {
    return 'யாருக்கு: $name';
  }

  @override
  String detPersonSemantics(String name) {
    return 'குடும்ப உறுப்பினர்: $name. குடும்ப உறுப்பினரை மாற்று';
  }

  @override
  String get detUnassigned => 'யாருக்கும் ஒதுக்கப்படவில்லை';

  @override
  String get tlRecordSaved => 'பதிவு சேமிக்கப்பட்டது';

  @override
  String get tlLoadError => 'உங்கள் பதிவுகளைத் திறக்க முடியவில்லை.';

  @override
  String get tlNoUnassigned => 'யாருக்கும் ஒதுக்கப்படாத பதிவுகள் இல்லை';

  @override
  String tlNoRecordsFor(String name) {
    return '$name-க்கு இன்னும் பதிவுகள் இல்லை';
  }

  @override
  String get tlAssignHint =>
      'ஒரு பதிவைத் திறந்து “குடும்ப உறுப்பினர்” என்பதைத் தேர்ந்தெடுத்து ஒதுக்குங்கள், அல்லது “பதிவைச் சேர்” என்பதைத் தட்டுங்கள்.';

  @override
  String get tlNoMatching => 'பொருந்தும் பதிவுகள் இல்லை';

  @override
  String get tlNoMatchFilters =>
      'தேர்ந்தெடுத்த வடிகட்டிகளுக்குப் பொருந்தும் பதிவுகள் இல்லை.';

  @override
  String get tlClearFilters => 'வடிகட்டிகளை அழி';

  @override
  String get tlFilterOn => 'பதிவுகளை வடிகட்டு (வடிகட்டி உள்ளது)';

  @override
  String get tlFilterRecords => 'பதிவுகளை வடிகட்டு';

  @override
  String get tlAddRecord => 'பதிவைச் சேர்';

  @override
  String get tlAddRecordTooltip => 'மருத்துவப் பதிவைச் சேர்';

  @override
  String get tlStepAdd => 'ரிப்போர்ட்டின் PDF அல்லது புகைப்படத்தைச் சேருங்கள்.';

  @override
  String get tlStepCheck => 'கண்டறிந்த விவரங்களைச் சரிபார்த்து, சேமியுங்கள்.';

  @override
  String get tlStepFind => 'தேதி வரிசையில் இங்கே பார்க்கலாம்.';

  @override
  String get tlFirstReport => 'உங்கள் முதல் ரிப்போர்ட்டைச் சேருங்கள்';

  @override
  String get tlStayOnPhone => 'உங்கள் பதிவுகள் இந்த போனிலேயே இருக்கும்.';

  @override
  String get tlShareHint =>
      'WhatsApp அல்லது ஈமெயிலிலிருந்து: Share-ஐத் தட்டி, Medical Records-ஐத் தேர்ந்தெடுங்கள்.';

  @override
  String get tlDocumentType => 'ஆவண வகை';

  @override
  String get tlAllTypes => 'எல்லா வகைகளும்';

  @override
  String tlRecordCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பதிவுகள்',
      one: '1 பதிவு',
    );
    return '$_temp0';
  }

  @override
  String get tlClearAll => 'எல்லாவற்றையும் அழி';

  @override
  String get tlEmergency => 'அவசரம்';

  @override
  String get tlOpenEmergency => 'அவசர அட்டையைத் திற';

  @override
  String get tlTimeNotSet => 'நேரம் குறிக்கப்படவில்லை';

  @override
  String tlFromDocument(String label) {
    return 'எதிலிருந்து: $label';
  }

  @override
  String get tlSelectDateRange => 'தேதி வரம்பைத் தேர்ந்தெடு';

  @override
  String get tlTypeOfRecord => 'பதிவின் வகை';

  @override
  String get tlAll => 'எல்லாம்';

  @override
  String get tlCustomEllipsis => 'நீங்களே தேதிகளைத் தேர்ந்தெடுங்கள்…';

  @override
  String get tlReset => 'மீட்டமை';

  @override
  String get tlShowResults => 'முடிவுகளைக் காட்டு';

  @override
  String get srchEmptyTitle => 'உங்கள் பதிவுகளில் தேடுங்கள்';

  @override
  String get srchEmptyHint =>
      'டாக்டர், மருத்துவமனை, பரிசோதனை அல்லது மருந்தின் பெயரை, அல்லது பதிவில் உள்ள எந்தச் சொல்லையும் தட்டச்சு செய்யுங்கள்.';

  @override
  String get srchError => 'இப்போது தேட முடியவில்லை.';

  @override
  String get srchSearching => 'தேடுகிறது…';

  @override
  String srchNoMatch(String text) {
    return '“$text”-க்கு எதுவும் பொருந்தவில்லை. வேறு சொல்லை முயற்சி செய்யுங்கள் அல்லது எழுத்துப்பிழையைச் சரிபாருங்கள்.';
  }

  @override
  String srchFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பதிவுகள் கிடைத்தன',
      one: '1 பதிவு கிடைத்தது',
    );
    return '$_temp0';
  }

  @override
  String get shareUnsupported =>
      'இந்த ஆப்பில் PDF-களையும் புகைப்படங்களையும் (JPG, PNG, WebP) மட்டுமே சேர்க்க முடியும்.';

  @override
  String get shareFailed =>
      'பகிர்ந்த கோப்பைத் திறக்க முடியவில்லை. மீண்டும் பகிர்ந்து பாருங்கள்.';

  @override
  String shareSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பதிவுகள் சேமிக்கப்பட்டன',
      one: 'பதிவு சேமிக்கப்பட்டது',
    );
    return '$_temp0';
  }

  @override
  String shareAddDocuments(int count) {
    return '$count ஆவணங்களைச் சேர்';
  }

  @override
  String shareNext(int n, int total) {
    return 'அடுத்து: $total-இல் $n-வது ஆவணம்.';
  }

  @override
  String get shareCheckEach =>
      'சேமிக்கும் முன் ஒவ்வொன்றையும் நீங்கள் சரிபார்ப்பீர்கள்.';

  @override
  String sharePdfN(int n) {
    return 'PDF $n';
  }

  @override
  String sharePhotoN(int n) {
    return 'புகைப்படம் $n';
  }

  @override
  String get shareReviewNext => 'அடுத்ததைச் சரிபார்';

  @override
  String get shareReviewOneByOne => 'ஒவ்வொன்றாகச் சரிபார்';

  @override
  String get shareStop => 'நிறுத்து';

  @override
  String get shareFilesStay => 'கோப்புகள் இந்த போனிலேயே இருக்கும்.';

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
  String get rvReasonFutureDate =>
      'இந்தத் தேதி இன்றைக்குப் பிறகு வருகிறது. ஆவணத் தேதியைச் சரிபாருங்கள்.';

  @override
  String get rvReasonTwoDigitFutureYear =>
      'ஆண்டு இரண்டு இலக்கங்களில் எழுதப்பட்டுள்ளது; அது வரப்போகும் ஆண்டாகத் தெரிகிறது. தேதியைச் சரிபாருங்கள்.';

  @override
  String get rvReasonEarlyDate =>
      'இந்தத் தேதி 1950-க்கு முன் உள்ளது. ஆண்டைச் சரிபாருங்கள்.';

  @override
  String get rvReasonFollowUpBefore =>
      'மறு வருகைத் தேதி ஆவணத் தேதிக்கு முன் உள்ளது. இரண்டு தேதிகளையும் சரிபாருங்கள்.';

  @override
  String get rvReasonFollowUpSameDay =>
      'மறு வருகைத் தேதியும் ஆவணத் தேதியும் ஒரே நாள். இரண்டு தேதிகளையும் சரிபாருங்கள்.';

  @override
  String get rvReasonFollowUpFar =>
      'மறு வருகைத் தேதி ஆவணத் தேதியிலிருந்து 2 ஆண்டுகளுக்கு மேல் தள்ளி உள்ளது. இரண்டு தேதிகளையும் சரிபாருங்கள்.';

  @override
  String get rvReasonReportBefore =>
      'ரிப்போர்ட் தேதி, மாதிரி எடுத்த தேதிக்கு முன் உள்ளது. இரண்டு தேதிகளையும் சரிபாருங்கள்.';

  @override
  String get rvReasonReportLate =>
      'ரிப்போர்ட் தேதி, மாதிரி எடுத்த தேதியிலிருந்து 90 நாட்களுக்கு மேல் தள்ளி உள்ளது. இரண்டு தேதிகளையும் சரிபாருங்கள்.';

  @override
  String get rvReasonNotANumber =>
      'இந்தப் பரிசோதனைக்கு ஒரு எண் இருக்க வேண்டும். முடிவை அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonUnknownUnit =>
      'இந்த அலகு ஆவணத்தில் எழுதப்படவில்லை. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonOddRange =>
      'சாதாரண அளவு (ரேஞ்ச்) வழக்கத்துக்கு மாறாகத் தெரிகிறது. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String rvReasonSeveralDates(String dates) {
    return 'இந்த ஆவணத்தில் பல தேதிகள் எழுதப்பட்டுள்ளன ($dates). ஆவணத் தேதி எது எனச் சரிபாருங்கள்.';
  }

  @override
  String rvAndMore(String shown, int count) {
    return '$shown மற்றும் இன்னும் $count';
  }

  @override
  String rvAlsoOnPage(int page) {
    return 'பக்கம் $page-லும் எழுதப்பட்டுள்ளது.';
  }

  @override
  String rvAlsoOnPageDifferentDose(int page) {
    return 'பக்கம் $page-ல் வேறு டோஸுடன் எழுதப்பட்டுள்ளது. எது சரி எனச் சரிபாருங்கள்.';
  }

  @override
  String rvSeveralDocuments(String headings) {
    return 'இந்தக் கோப்பில் ஒன்றுக்கு மேற்பட்ட ஆவணங்கள் இருப்பது போல் தெரிகிறது ($headings)';
  }

  @override
  String get rvReasonUnknownType => 'ஆவண வகையைக் கண்டறிய முடியவில்லை';

  @override
  String get rvAiEmpty =>
      'AI பயனுள்ள எதையும் தரவில்லை; அதனால் ஆப்பின் சொந்த முறையில் படிக்கப்பட்டது.';

  @override
  String get rvAiTimeout =>
      'AI அதிக நேரம் எடுத்தது; அதனால் ஆப்பின் சொந்த முறையில் படிக்கப்பட்டது.';

  @override
  String get rvAiSkipped =>
      'AI-க்காகக் காத்திருக்க வேண்டாம் என்று நீங்கள் தேர்ந்தெடுத்தீர்கள்; அதனால் ஆப்பின் சொந்த முறையில் படிக்கப்பட்டது.';

  @override
  String get rvAiFailed =>
      'AI-ஆல் இந்த ஆவணத்தைப் படிக்க முடியவில்லை; அதனால் ஆப்பின் சொந்த முறையில் படிக்கப்பட்டது.';

  @override
  String get rvExtractionFailed =>
      'தானாகப் படிக்க முடியவில்லை. விவரங்களை நீங்களே நிரப்புங்கள்.';

  @override
  String get rvReasonConflict =>
      'ஆப்பின் சொந்த முறையும் AI-யும் இதை வேறு வேறாகப் படித்தன. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonNotInText =>
      'இது ஆவணத்தில் அப்படியே காணப்படவில்லை. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonMaybeFollowUpDate =>
      'இது மறு வருகைத் தேதியாக இருக்கலாம். ஆவணத் தேதியைச் சரிபாருங்கள்.';

  @override
  String get rvReasonMaybePharmacy =>
      'இது மருத்துவமனை அல்ல, மருந்தகம் அல்லது லேப் ஆக இருக்கலாம். சரிபாருங்கள்.';

  @override
  String rvReasonAiAlternative(String other) {
    return 'ஆப்பின் சொந்த முறையும் AI-யும் இதை வேறு வேறாகப் படித்தன. AI \"$other\" எனப் படித்தது. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';
  }

  @override
  String get rvReasonDaySwap =>
      'நாளும் மாதமும் இடம் மாறியிருக்கலாம். தேதியைச் சரிபாருங்கள்.';

  @override
  String rvReasonDatesDifferAi(String date) {
    return 'ஆப்பின் சொந்த முறையும் AI-யும் வேறு வேறு தேதிகளைக் கண்டன. AI $date எனப் படித்தது. தேதியைச் சரிபாருங்கள்.';
  }

  @override
  String get rvReasonDatesDiffer =>
      'ஆப்பின் சொந்த முறையும் AI-யும் வேறு வேறு தேதிகளைக் கண்டன. தேதியைச் சரிபாருங்கள்.';

  @override
  String get rvReasonCheckType => 'ஆவண வகையைச் சரிபாருங்கள்.';

  @override
  String get rvReasonTypesDiffer =>
      'ஆப்பின் சொந்த முறையும் AI-யும் வேறு வேறு வகைகளைச் சொல்கின்றன. ஒன்றைத் தேர்ந்தெடுங்கள்.';

  @override
  String get rvReasonTypeSuggested =>
      'உள்ளடக்கத்தை வைத்துச் சொல்லப்பட்டது. வகையை உறுதிசெய்யுங்கள்.';

  @override
  String get rvReasonTypeUnclear =>
      'ஆவண வகை தெளிவாக இல்லை. அதைத் தேர்ந்தெடுங்கள்.';

  @override
  String get rvReasonOcrUnclear =>
      'இங்கே ஸ்கேன் தெளிவாக இல்லை. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String rvReasonListConflict(String notes) {
    return 'ஆப்பின் சொந்த முறையும் AI-யும் இதை வேறு வேறாகப் படித்தன ($notes). அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';
  }

  @override
  String rvNoteAiRead(String field, String value) {
    return '$field: AI \"$value\" எனப் படித்தது';
  }

  @override
  String rvNoteDiffers(String field) {
    return '$field வேறுபடுகிறது';
  }

  @override
  String get rvFieldResult => 'முடிவு';

  @override
  String get rvFieldUnit => 'அலகு';

  @override
  String get rvFieldRange => 'ரேஞ்ச்';

  @override
  String get rvFieldMethod => 'முறை';

  @override
  String get rvFieldStrength => 'மருந்து அளவு';

  @override
  String get rvFieldFrequency => 'எத்தனை முறை';

  @override
  String get rvFieldDuration => 'எத்தனை நாள்';

  @override
  String get rvFieldInstructions => 'அறிவுரைகள்';

  @override
  String get rvReasonUnverified =>
      'கிளவுட் AI புகைப்படத்திலிருந்து படித்தது. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonAiUnsure =>
      'இதை எப்படிப் படிப்பது என்று AI-க்கு உறுதியாகத் தெரியவில்லை. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonGarbled =>
      'சில எழுத்துகள் தெளிவாக இல்லை. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonLowConfidence =>
      'இங்கே எழுத்துகளை உறுதியாகப் படிக்க முடியவில்லை.';

  @override
  String get rvReasonPoorScan =>
      'ஸ்கேன் படிக்கக் கடினமாக உள்ளது. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonOcrDigits =>
      'இங்கே ஸ்கேன் தெளிவாக இல்லை (எழுத்துகளும் எண்களும் ஒன்றுபோல் தெரிகின்றன). அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String rvReasonOcrSuggested(String suggested) {
    return 'இங்கே ஸ்கேன் தெளிவாக இல்லை (AI இதை \"$suggested\" எனப் படித்தது). அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';
  }

  @override
  String get rvReasonCheckDate =>
      'இந்தத் தேதியை அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonCheckTime =>
      'இந்த நேரத்தை அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonNoMeridiemCheckTime =>
      'முற்பகலா பிற்பகலா என்று எழுதப்படவில்லை. இந்த நேரத்தை அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonNoMeridiem =>
      'முற்பகலா பிற்பகலா என்று எழுதப்படவில்லை. நேரத்தைச் சரிபாருங்கள்.';

  @override
  String get rvReasonUnlabelledDate =>
      'இந்தத் தேதிக்குப் பெயர் இல்லை. இதுதான் ஆவணத் தேதியா எனச் சரிபாருங்கள்.';

  @override
  String get rvReasonSeveralDoctors =>
      'இந்த ஆவணத்தில் பல டாக்டர்களின் பெயர்கள் உள்ளன. இது யார் எனச் சரிபாருங்கள்.';

  @override
  String get rvReasonImpression =>
      'இது \"impression\" பகுதியிலிருந்து எடுக்கப்பட்டது, நோய் கண்டறிதல் என்று குறிக்கப்படவில்லை. சரிபாருங்கள்.';

  @override
  String get rvReasonSeveralHospitals =>
      'இந்த ஆவணத்தில் பல மருத்துவமனைகளின் பெயர்கள் உள்ளன. இது எது எனச் சரிபாருங்கள்.';

  @override
  String get rvReasonGapInNumber =>
      'எண்ணின் நடுவே இடைவெளி உள்ளது. மதிப்பை அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonColumns =>
      'பெயர்களும் மதிப்புகளும் தனித்தனி நெடுவரிசைகளிலிருந்து சேர்க்கப்பட்டன. ஒவ்வொரு மதிப்பும் சரியான பரிசோதனைக்கு உரியதா எனச் சரிபாருங்கள்.';

  @override
  String get rvReasonMisreadInstruction =>
      'ஸ்கேனில் அறிவுரை தவறாகப் படிக்கப்பட்டது போல் தெரிகிறது. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonLookalike =>
      'எழுத்துகளும் எண்களும் கலந்து தெரிகின்றன (எ.கா. 0-க்கு O, 1-க்கு l). அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvStageImporting => 'சேர்க்கப்படுகிறது…';

  @override
  String get rvStageExtractingText => 'எழுத்துகள் படிக்கப்படுகின்றன…';

  @override
  String get rvStageAnalyzing => 'ஆவணம் ஆராயப்படுகிறது…';

  @override
  String get rvStagePreparing => 'பதிவு தயாராகிறது…';

  @override
  String get rvStageReady => 'சரிபார்க்கத் தயார்';

  @override
  String get rvReadingImageText =>
      'படத்திலிருந்து எழுத்துகள் படிக்கப்படுகின்றன…';

  @override
  String get rvCloudNoContent =>
      'இந்த ஆவணத்தில் அனுப்பக்கூடிய எழுத்தோ புகைப்படமோ இல்லை';

  @override
  String get rvCloudPhotoNotOpened => 'புகைப்படத்தைத் திறக்க முடியவில்லை';

  @override
  String get rvCloudPdfNotPrepared =>
      'இந்த PDF-இன் பக்கங்களைத் தயார் செய்ய முடியவில்லை';

  @override
  String get rvCloudNoText => 'அனுப்ப எழுத்துகள் எதுவும் இல்லை';

  @override
  String get rvCloudImageKind =>
      'இந்த வகைப் படத்தை கிளவுட் AI-க்கு அனுப்ப முடியாது';

  @override
  String get rvCloudPhotoEmpty => 'புகைப்படம் காலியாக உள்ளது';

  @override
  String get rvCloudPhotoTooLarge =>
      'இந்தப் புகைப்படம் அனுப்ப மிகப் பெரியது (8 MB-க்கு மேல்). சிறிய புகைப்படத்தை முயற்சி செய்யுங்கள்';

  @override
  String get rvCloudNoPages => 'அனுப்ப பக்கங்கள் எதுவும் இல்லை';

  @override
  String get rvCloudTooManyPages => 'ஒரே நேரத்தில் அனுப்ப பக்கங்கள் மிக அதிகம்';

  @override
  String get rvCloudPagesTooLarge =>
      'இந்தப் பக்கங்கள் அனுப்ப மிகப் பெரியவை (மொத்தம் 8 MB-க்கு மேல்)';

  @override
  String get rvCloudUnreachable =>
      'கிளவுட் AI சேவையை அடைய முடியவில்லை. இணைய இணைப்பைச் சரிபாருங்கள்';

  @override
  String get rvCloudUnexpectedReply =>
      'கிளவுட் AI சேவை எதிர்பாராத பதிலை அனுப்பியது';

  @override
  String get rvCloudNotAccepted => 'கிளவுட் AI சேவை இந்த ஆப்பை ஏற்கவில்லை';

  @override
  String get rvCloudCannotUse =>
      'கிளவுட் AI சேவையால் இந்த ஆவணத்தைப் பயன்படுத்த முடியவில்லை';

  @override
  String get rvCloudDocTooLarge => 'இந்த ஆவணம் கிளவுட் AI-க்கு மிகப் பெரியது';

  @override
  String get rvCloudBusy =>
      'கிளவுட் AI இப்போது பிஸியாக உள்ளது. சில நிமிடங்கள் கழித்து மீண்டும் முயற்சி செய்யுங்கள்';

  @override
  String get rvCloudProblem =>
      'இந்த ஆவணத்தைப் படிப்பதில் கிளவுட் AI சேவைக்குச் சிக்கல் ஏற்பட்டது';

  @override
  String get cloudConsentTitlePhoto =>
      'இந்தப் புகைப்படத்தை கிளவுட் AI-க்கு அனுப்பவா?';

  @override
  String get cloudConsentTitleText =>
      'இந்த ஆவணத்தின் எழுத்துகளை கிளவுட் AI-க்கு அனுப்பவா?';

  @override
  String get cloudConsentWhatPhoto =>
      'என்ன அனுப்பப்படும்: இந்த ஆவணத்தின் புகைப்படமே. இந்த போனில் அதன் எழுத்துகளைச் சரியாகப் படிக்க முடியவில்லை.';

  @override
  String cloudConsentWhatText(String count) {
    return 'என்ன அனுப்பப்படும்: இந்த ஆவணத்திலிருந்து படித்த எழுத்துகள் மட்டும் (சுமார் $count எழுத்துகள்). அசல் கோப்பு அனுப்பப்படாது.';
  }

  @override
  String get cloudConsentWho =>
      'யாருக்குப் போகும்: இந்த ஆப்பின் கிளவுட் AI சேவைக்கு. அது படிப்பதற்காக ஆப் உரிமையாளர் தேர்ந்தெடுத்த AI நிறுவனத்துக்கு அனுப்பும். ஆப் அதைச் சேமித்து வைக்காது.';

  @override
  String get cloudConsentCheckPhoto =>
      'AI விவரங்களைப் பரிந்துரைக்க மட்டுமே செய்யும்; ஒவ்வொன்றையும் அசல் ஆவணத்துடன் ஒப்பிட வேண்டும். சேமிக்கும் முன் எல்லாவற்றையும் நீங்களே சரிபார்த்து உறுதிசெய்வீர்கள்.';

  @override
  String get cloudConsentCheckText =>
      'AI விவரங்களைப் பரிந்துரைக்க மட்டுமே செய்யும்; ஆவணத்தில் எழுதியுள்ள விவரங்கள் மட்டுமே வைக்கப்படும். சேமிக்கும் முன் எல்லாவற்றையும் நீங்களே சரிபார்த்து உறுதிசெய்வீர்கள்.';

  @override
  String get cloudConsentOnlyThis =>
      'இந்தத் தேர்வு இந்த ஆவணத்துக்கு மட்டுமே. வேறு ஆவணங்களுக்கு மீண்டும் கேட்கப்படும்.';

  @override
  String get cloudConsentCancelHint =>
      'இந்த ஆவணம் உங்கள் போனை விட்டு வெளியே போக வேண்டாம் என்றால், \"ரத்து செய்\" என்பதைத் தட்டுங்கள்.';

  @override
  String get cloudConsentSendPhotoTooltip =>
      'இந்த ஆவணத்தின் புகைப்படத்தை ஆப்பின் கிளவுட் AI சேவைக்கு அனுப்பு';

  @override
  String get cloudConsentSendTextTooltip =>
      'இந்த ஆவணத்திலிருந்து படித்த எழுத்துகளை ஆப்பின் கிளவுட் AI சேவைக்கு அனுப்பு';

  @override
  String get cloudConsentSendPhoto => 'புகைப்படத்தை அனுப்பு';

  @override
  String get cloudConsentSendText => 'எழுத்துகளை அனுப்பு';

  @override
  String get handwritingWhatPhoto =>
      'என்ன அனுப்பப்படும்: கையெழுத்தைப் படிப்பதற்காக இந்த ஆவணத்தின் புகைப்படம் மட்டும். உங்கள் பதிவுகளிலிருந்து வேறு எதுவும் அனுப்பப்படாது.';

  @override
  String handwritingWhatPages(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'என்ன அனுப்பப்படும்: கையெழுத்தைப் படிப்பதற்காக இந்த ஆவணத்தின் $n பக்கங்களின் படங்கள் மட்டும். உங்கள் பதிவுகளிலிருந்து வேறு எதுவும் அனுப்பப்படாது.',
      one: 'என்ன அனுப்பப்படும்: கையெழுத்தைப் படிப்பதற்காக இந்த ஆவணப் பக்கத்தின் படம் மட்டும். உங்கள் பதிவுகளிலிருந்து வேறு எதுவும் அனுப்பப்படாது.',
    );
    return '$_temp0';
  }

  @override
  String handwritingOnlyFirstPages(int n, int total) {
    return '$total பக்கங்களில் முதல் $n மட்டுமே அனுப்பப்படும்; மீதியை நீங்களே சரிபாருங்கள்.';
  }

  @override
  String get handwritingWhoUnknown =>
      'யாருக்குப் போகும்: உங்கள் ஆப்பின் சர்வருக்கு. அது படிப்பதற்காக ஆப் உரிமையாளர் தேர்ந்தெடுத்த AI நிறுவனத்துக்கு அனுப்பும். சர்வர் அதைச் சேமித்து வைக்காது.';

  @override
  String handwritingWhoProvider(String provider) {
    return 'யாருக்குப் போகும்: உங்கள் ஆப்பின் சர்வருக்கு. அது படிப்பதற்காக அமைக்கப்பட்டுள்ள AI நிறுவனத்துக்கு ($provider) அனுப்பும். சர்வர் அதைச் சேமித்து வைக்காது.';
  }

  @override
  String handwritingSendPages(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n பக்கங்களை அனுப்பு',
      one: 'பக்கத்தை அனுப்பு',
    );
    return '$_temp0';
  }

  @override
  String get handwritingTitlePages =>
      'இந்தப் பக்கங்களை கிளவுட் AI-க்கு அனுப்பவா?';

  @override
  String get handwritingCheckEach =>
      'AI தான் படித்ததைப் பரிந்துரைக்க மட்டுமே செய்யும். அசல் ஆவணத்துடன் ஒப்பிட்டு நீங்கள் உறுதிசெய்யும் வரை ஒவ்வொரு மதிப்பும் \"சரிபாருங்கள்\" எனக் குறிக்கப்பட்டிருக்கும். நீங்கள் உறுதிசெய்யும் வரை எதுவும் சேமிக்கப்படாது.';

  @override
  String get handwritingAlwaysAsk => 'எப்போதும் கேள்';

  @override
  String get handwritingAlwaysAskHint =>
      'ஒவ்வொரு ஆவணத்தையும் அனுப்பும் முன் இதைக் காட்டு (பரிந்துரைக்கப்படுகிறது)';

  @override
  String get handwritingDontAsk => 'இந்த போனில் மீண்டும் கேட்க வேண்டாம்';

  @override
  String handwritingDontAskHint(String button) {
    return '\"$button\" என்பதைத் தட்டும்போது அனுப்பு';
  }

  @override
  String get rvReadHandwriting => 'கிளவுட் AI மூலம் கையெழுத்தைப் படி';

  @override
  String get rvSeveralDocumentsHint =>
      'இந்த PDF-இல் பல ஆவணங்கள் இருக்கலாம். இதை ஒரே பதிவாகச் சேமிக்கலாம், அல்லது பக்கங்களைப் பின்னர் தனித்தனியாகச் சேர்க்கலாம்.';

  @override
  String get rvDuplicateTitle => 'இந்த ஆவணம் ஏற்கெனவே சேமிக்கப்பட்டிருக்கலாம்';

  @override
  String rvDuplicateBody(String title) {
    return 'இந்தக் கோப்பு உங்கள் பதிவுகளில் ஏற்கெனவே உள்ள \"$title\" போலவே உள்ளது.';
  }

  @override
  String rvDuplicateBodyDated(String title, String date) {
    return 'இந்தக் கோப்பு உங்கள் பதிவுகளில் ஏற்கெனவே உள்ள \"$title\" ($date) போலவே உள்ளது.';
  }

  @override
  String get rvOpenSavedRecord => 'சேமித்த பதிவைத் திற';

  @override
  String get rvAddAnyway => 'பரவாயில்லை, சேர்';

  @override
  String get rvRequiredEmpty =>
      'தேவையான சில விவரங்கள் காலியாக உள்ளன. குறிக்கப்பட்ட இடங்களை நிரப்புங்கள்.';

  @override
  String rvPendingBeforeSave(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'சேமிக்கும் முன் குறிக்கப்பட்ட $count விவரங்களை உறுதிசெய்யுங்கள் அல்லது திருத்துங்கள்.',
      one: 'சேமிக்கும் முன் குறிக்கப்பட்ட விவரத்தை உறுதிசெய்யுங்கள் அல்லது திருத்துங்கள்.',
    );
    return '$_temp0';
  }

  @override
  String get rvNotSavedTryAgain =>
      'பதிவு சேமிக்கப்படவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get rvSaveWithoutDetailsTitle => 'விவரங்கள் இல்லாமல் சேமிக்கவா?';

  @override
  String get rvSaveWithoutDetailsBody =>
      'கோப்பு, அதன் வகை, தலைப்பு, குடும்ப உறுப்பினர் மட்டுமே சேமிக்கப்படும். பரிந்துரைத்த விவரங்கள் எதுவும் வைக்கப்படாது. விவரங்களைப் பின்னர் \"திருத்து\" மூலம் சேர்க்கலாம்.';

  @override
  String get rvSaveFileOnly => 'கோப்பை மட்டும் சேமி';

  @override
  String get rvFileNotSaved =>
      'கோப்பைச் சேமிக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get rvDiscardTitle => 'இந்தப் பதிவை விட்டுவிடவா?';

  @override
  String get rvDiscardEditBody => 'உங்கள் மாற்றங்கள் சேமிக்கப்படாது.';

  @override
  String get rvDiscardNewBody =>
      'இந்த ஆவணத்திலிருந்து படித்த விவரங்களும் நீங்கள் செய்த மாற்றங்களும் சேமிக்கப்படாது.';

  @override
  String get rvKeepEditing => 'தொடர்ந்து திருத்து';

  @override
  String get rvDiscard => 'விட்டுவிடு';

  @override
  String rvCloudUpdatedPartial(int sent, int total) {
    return '$total பக்கங்களில் முதல் $sent பக்கங்களிலிருந்து புதுப்பிக்கப்பட்டது. மற்ற பக்கங்களை நீங்களே பாருங்கள்; சேமிக்கும் முன் எல்லாவற்றையும் சரிபாருங்கள்.';
  }

  @override
  String get rvCloudUpdated =>
      'கிளவுட் AI பரிந்துரைகளுடன் புதுப்பிக்கப்பட்டது. சேமிக்கும் முன் அவற்றைச் சரிபாருங்கள்.';

  @override
  String get rvCloudFailedTitle =>
      'கிளவுட் AI-ஆல் இந்த ஆவணத்தைப் படிக்க முடியவில்லை.';

  @override
  String rvCloudFailedReason(String reason) {
    return '$reason. இப்போதுள்ள பரிந்துரைகள் மாறவில்லை.';
  }

  @override
  String get rvSuggestionsUnchanged => 'இப்போதுள்ள பரிந்துரைகள் மாறவில்லை.';

  @override
  String get rvEditTitle => 'மருத்துவப் பதிவைத் திருத்து';

  @override
  String get rvReviewTitle => 'மருத்துவப் பதிவைச் சரிபார்';

  @override
  String get rvSaveChanges => 'மாற்றங்களைச் சேமி';

  @override
  String get rvSaveRecord => 'பதிவைச் சேமி';

  @override
  String get rvSaving => 'சேமிக்கிறது…';

  @override
  String get rvEditingInfo =>
      'சேமித்த பதிவைத் திருத்துகிறீர்கள். \"மாற்றங்களைச் சேமி\" என்பதைத் தட்டும்போது மட்டுமே மாற்றங்கள் சேமிக்கப்படும்.';

  @override
  String get rvSectionDocument => 'ஆவணம்';

  @override
  String get rvOtherNeedsReview => 'மற்றவை / சரிபார்க்க வேண்டும்';

  @override
  String get rvCheckType => 'ஆவண வகையைச் சரிபாருங்கள்';

  @override
  String rvKeepAs(String type) {
    return '$type என்றே வை';
  }

  @override
  String get rvTitleLabel => 'தலைப்பு';

  @override
  String get rvEnterTitle => 'தலைப்பை எழுதுங்கள்';

  @override
  String get rvDateCollection => 'தேதி / மாதிரி எடுத்த தேதி';

  @override
  String get rvDocumentDate => 'ஆவணத் தேதி';

  @override
  String get rvPatientName => 'நோயாளியின் பெயர்';

  @override
  String get rvPatientIdShort => 'UHID / MR எண்';

  @override
  String get rvSectionDoctor => 'டாக்டர் & மருத்துவமனை';

  @override
  String rvDoctorSlashRole(String role) {
    return 'டாக்டர் / $role';
  }

  @override
  String get rvAddDoctor => 'டாக்டரைச் சேர்';

  @override
  String rvSourceLabel(String label) {
    return 'ஆவணத்தில் உள்ள குறிப்பு: $label';
  }

  @override
  String get rvRoleNotSpecified => 'ஆவணத்தில் பொறுப்பு குறிப்பிடப்படவில்லை';

  @override
  String get rvHospitalClinic => 'மருத்துவமனை / கிளினிக்';

  @override
  String get rvAddHospital => 'மருத்துவமனையைச் சேர்';

  @override
  String get rvSectionNotes => 'குறிப்புகள் & அடுத்த வருகை';

  @override
  String get rvDiagnosisLabel =>
      'நோய் கண்டறிதல் (ஆவணத்தில் எழுதியிருந்தால் மட்டும்)';

  @override
  String get rvNextVisitLabel => 'அடுத்த டாக்டர் வருகை (மறு வருகைத் தேதி)';

  @override
  String get rvNextVisitHelp => 'அடுத்த டாக்டர் வருகை';

  @override
  String get rvVisitTime => 'வருகை நேரம்';

  @override
  String get rvFollowUpInstructions => 'மறு வருகை அறிவுரைகள்';

  @override
  String get rvPdfDocument => 'PDF ஆவணம்';

  @override
  String get rvPhoto => 'புகைப்படம்';

  @override
  String get rvCompareBelow =>
      'கீழே உள்ள விவரங்களை அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvViewOriginal => 'அசலைப் பார்';

  @override
  String get rvSaveFileOnlyLater =>
      'கோப்பை மட்டும் சேமி, விவரங்களைப் பின்னர் சேர்';

  @override
  String rvPersonSemantics(String name) {
    return 'குடும்ப உறுப்பினர்: $name. மாற்று';
  }

  @override
  String get rvFamilyMember => 'குடும்ப உறுப்பினர்';

  @override
  String rvDidYouMean(String name) {
    return '$name என்பதா?';
  }

  @override
  String rvUseNameTooltip(String name) {
    return '\"$name\" என்ற பெயரைப் பயன்படுத்து. அதை நீங்கள் உறுதிசெய்ய வேண்டும்.';
  }

  @override
  String rvShowWhere(String label) {
    return 'ஆவணத்தில் \"$label\" எங்கே உள்ளது எனக் காட்டு';
  }

  @override
  String rvClearField(String label) {
    return '$label-ஐ அழி';
  }

  @override
  String get rvVisitTimeHelp => 'டாக்டர் வருகை நேரம்';

  @override
  String get rvNoTestsFound =>
      'பரிசோதனை முடிவுகள் எதுவும் கிடைக்கவில்லை. தேவைப்பட்டால் சேருங்கள்.';

  @override
  String rvTestRepeated(int n, int m) {
    return 'பரிசோதனை $n · மீண்டும் வந்துள்ளது (பரிசோதனை $m போலவே)';
  }

  @override
  String rvTestN(int n) {
    return 'பரிசோதனை $n';
  }

  @override
  String get rvTestName => 'பரிசோதனையின் பெயர்';

  @override
  String get rvAddTestResult => 'பரிசோதனை முடிவைச் சேர்';

  @override
  String get rvMedicines => 'மருந்துகள்';

  @override
  String get rvNoMedicinesFound =>
      'மருந்துகள் எதுவும் கிடைக்கவில்லை. தேவைப்பட்டால் சேருங்கள்.';

  @override
  String rvMedicineN(int n) {
    return 'மருந்து $n';
  }

  @override
  String get rvMedicineName => 'மருந்தின் பெயர்';

  @override
  String get rvDosage => 'மருந்து அளவு';

  @override
  String get rvDuration => 'எத்தனை நாள்';

  @override
  String get rvFrequency => 'எத்தனை முறை';

  @override
  String get rvInstructions => 'அறிவுரைகள்';

  @override
  String get rvAddMedicine => 'மருந்தைச் சேர்';

  @override
  String get rvImagingReport => 'ஸ்கேன் ரிப்போர்ட்';

  @override
  String rvItemN(int n) {
    return 'பொருள் $n';
  }

  @override
  String get rvDescription => 'விவரம்';

  @override
  String get rvAmount => 'தொகை';

  @override
  String get rvAddItem => 'பொருளைச் சேர்';

  @override
  String get rvTotalAmount => 'மொத்தத் தொகை';

  @override
  String get rvRequired => 'தேவை';

  @override
  String get rvChipFound => 'ஆவணத்தில் உள்ளது';

  @override
  String get rvChipConfirmed => 'நீங்கள் உறுதிசெய்தீர்கள்';

  @override
  String get rvChipMissing => 'ஆவணத்தில் இல்லை';

  @override
  String get rvChipCheck => 'சரிபாருங்கள்';

  @override
  String get rvConfirm => 'உறுதிசெய்';

  @override
  String get rvThisSection => 'இந்தப் பகுதி';

  @override
  String rvRemoveItem(String title) {
    return '$title-ஐ நீக்கு';
  }

  @override
  String rvItemsToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'சரிபார்க்க $count விவரங்கள்',
      one: 'சரிபார்க்க 1 விவரம்',
    );
    return '$_temp0';
  }

  @override
  String get rvGoToNext => 'சரிபார்க்க வேண்டிய அடுத்த விவரத்துக்குச் செல்';

  @override
  String get rvCloudOfferHandwriting =>
      'இது கையெழுத்து அல்லது ஸ்கேன் போல் தெரிகிறது; இந்த போனால் கையெழுத்தைப் படிக்க முடியாது. கிளவுட் AI மூலம் படிக்கவா?';

  @override
  String get rvCloudOfferMissing =>
      'சில விவரங்கள் இல்லை அல்லது தெளிவாக இல்லை. கிளவுட் AI மூலம் படிக்கவா?';

  @override
  String get rvCloudAsksFirst =>
      'அடுத்த திரையில் நீங்கள் ஒப்புக்கொண்டால் மட்டுமே அனுப்பப்படும்.';

  @override
  String get rvCloudSendsDirectly =>
      'பட்டனைத் தட்டினால் பக்கப் படங்கள் அனுப்பப்படும் (ஒவ்வொரு முறையும் கேட்க வேண்டாம் என்று நீங்கள் தேர்ந்தெடுத்தீர்கள்; அமைப்புகளில் மாற்றலாம்).';

  @override
  String get rvReadingWithCloud => 'கிளவுட் AI படிக்கிறது…';

  @override
  String get rvReadWithCloud => 'கிளவுட் AI மூலம் படி';

  @override
  String rvWhereFrom(String label) {
    return '\"$label\" எங்கிருந்து வந்தது';
  }

  @override
  String get rvNotInDocumentText =>
      'இந்த எழுத்துகள் ஆவணத்தில் அப்படியே இல்லை. இது தட்டச்சு செய்யப்பட்டிருக்கலாம், பல வரிகளிலிருந்து படிக்கப்பட்டிருக்கலாம், அல்லது ஸ்கேனில் வேறுவிதமாகப் படிக்கப்பட்டிருக்கலாம். அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String rvLineOfText(int n) {
    return 'ஆவண எழுத்துகளில் வரி $n';
  }

  @override
  String get rvProblemUnreadable =>
      'இந்தக் கோப்பை PDF ஆகப் படிக்க முடியவில்லை; அது சேதமடைந்திருக்கலாம் அல்லது கடவுச்சொல்லால் பூட்டப்பட்டிருக்கலாம். இருந்தாலும் சேமித்து, விவரங்களை நீங்களே நிரப்பலாம்.';

  @override
  String get rvProblemEmpty => 'இந்த PDF-இல் பக்கங்கள் இல்லை.';

  @override
  String get rvProblemNoText =>
      'படிக்கக்கூடிய எழுத்துகள் எதுவும் இல்லை. விவரங்களை நீங்களே நிரப்புங்கள்.';

  @override
  String get rvProblemOcrFailed =>
      'எழுத்துகளைப் படிக்க முடியவில்லை, அல்லது இந்த போனில் அந்த வசதி இல்லை. விவரங்களை நீங்களே நிரப்புங்கள்.';

  @override
  String get rvEnterManually => 'விவரங்களை நீங்களே நிரப்புங்கள்.';

  @override
  String rvSourceCloudPhoto(String model) {
    return 'நீங்கள் அனுப்பிய புகைப்படத்திலிருந்து கிளவுட் AI$model படித்த விவரங்கள். ஒவ்வொன்றையும் அசல் ஆவணத்துடன் ஒப்பிட வேண்டும்.';
  }

  @override
  String get rvSourceOcr =>
      'போனிலேயே எழுத்து அறிதல் (OCR) மூலம் படிக்கப்பட்டது.';

  @override
  String get rvSourcePdf => 'PDF எழுத்துகளிலிருந்து படிக்கப்பட்டது.';

  @override
  String get rvSourceOnDeviceAi =>
      'போனில் உள்ள AI பரிந்துரைத்த விவரங்கள்; எதுவும் போனை விட்டு வெளியே போகவில்லை.';

  @override
  String rvSourceCloudText(String model) {
    return 'நீங்கள் அனுப்பிய எழுத்துகளிலிருந்து கிளவுட் AI$model படித்த விவரங்கள்; அவற்றுடன் ஒப்பிட்டுச் சரிபார்க்கப்பட்டன.';
  }

  @override
  String get rvSourceRules => 'ஆப்பின் சொந்த முறை பரிந்துரைத்த விவரங்கள்.';

  @override
  String get rvSourceHybrid =>
      'ஆப்பின் சொந்த முறையும் போனில் உள்ள AI-யும் பரிந்துரைத்த விவரங்கள், ஆவணத்துடன் ஒப்பிடப்பட்டன; எதுவும் போனை விட்டு வெளியே போகவில்லை.';

  @override
  String rvRejectedAiValues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ஆவணத்தில் எழுதப்படாததால் $count AI பரிந்துரைகள் நீக்கப்பட்டன.',
      one: 'ஆவணத்தில் எழுதப்படாததால் 1 AI பரிந்துரை நீக்கப்பட்டது.',
    );
    return '$_temp0';
  }

  @override
  String get rvTruncated =>
      'ஆவணம் நீளமாக இருந்ததால், அதன் தொடக்கத்தை மட்டுமே AI படித்தது.';

  @override
  String get rvPoorQuality =>
      'ஸ்கேன் படிக்கக் கடினமாக உள்ளது; மதிப்புகளைக் கவனமாகச் சரிபாருங்கள்.';

  @override
  String rvPagesRead(int read, int total) {
    return '$total பக்கங்களில் முதல் $read மட்டுமே படிக்கப்பட்டன.';
  }

  @override
  String get rvNoDetails =>
      'எந்த விவரத்தையும் கண்டறிய முடியவில்லை; நீங்களே நிரப்புங்கள்.';

  @override
  String get rvExtractFailedHeadline =>
      'தகவல்களைத் தானாகப் படிக்க முடியவில்லை.';

  @override
  String get rvVerifyHeadline =>
      'சேமிக்கும் முன் படித்த தகவல்களைச் சரிபாருங்கள்.';

  @override
  String get rvDetails => 'விவரங்கள்';

  @override
  String get rvHideDetails => 'படித்த விவரங்களை மறை';

  @override
  String get rvShowDetails => 'படித்த விவரங்களைக் காட்டு';

  @override
  String get rvHintImporting => 'இந்த போனில் தனிப்பட்ட நகல் எடுக்கப்படுகிறது.';

  @override
  String get rvHintExtracting =>
      'ஒவ்வொரு பக்கத்திலும் உள்ள சொற்கள் தேடப்படுகின்றன.';

  @override
  String get rvHintAnalyzing =>
      'தேதிகள், டாக்டர்கள், முடிவுகள், மருந்துகள் தேடப்படுகின்றன.';

  @override
  String get rvHintPreparing => 'நீங்கள் சரிபார்க்கப் படிவம் நிரப்பப்படுகிறது.';

  @override
  String get rvHintReady => 'நீங்கள் சரிபார்க்கத் தயார்.';

  @override
  String get rvReadingDocument => 'உங்கள் ஆவணம் படிக்கப்படுகிறது';

  @override
  String get rvNothingSavedUntil =>
      'விவரங்களைச் சரிபார்த்து \"சேமி\" என்பதைத் தட்டும் வரை எதுவும் சேமிக்கப்படாது.';

  @override
  String get rvPreviewPdf =>
      'தேர்ந்தெடுத்த PDF-இன் முதல் பக்கத்தின் முன்னோட்டம்';

  @override
  String get rvPreviewImage => 'தேர்ந்தெடுத்த படத்தின் முன்னோட்டம்';

  @override
  String get rvPreviewUnavailable => 'முன்னோட்டம் இல்லை';

  @override
  String get rvOriginalDocument => 'அசல் ஆவணம்';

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
