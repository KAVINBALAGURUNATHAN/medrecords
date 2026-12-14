// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get reminderOffsetSameDay => 'அதே நாள்';

  @override
  String get reminderOffsetDayBefore => '1 நாள் முன்';

  @override
  String get reminderOffsetCustom => 'வேறு நாள், நேரம்';

  @override
  String get apptReminderOff => 'நினைவூட்டல் இல்லை';

  @override
  String apptReminderSummarySameDay(String time) {
    return 'நினைவூட்டல்: அதே நாள், $time';
  }

  @override
  String apptReminderSummaryDayBefore(String time) {
    return 'நினைவூட்டல்: 1 நாள் முன், $time';
  }

  @override
  String apptReminderSummaryCustom(String date, String time) {
    return 'நினைவூட்டல்: $date, $time';
  }

  @override
  String get apptNotifWhenToday => 'இன்று';

  @override
  String get apptNotifWhenTomorrow => 'நாளை';

  @override
  String apptNotifWhenOn(String date) {
    return '$date அன்று';
  }

  @override
  String apptNotifBody(String when, String who) {
    return '$when டாக்டர் சந்திப்பு உள்ளது$who.';
  }

  @override
  String apptNotifBodyAt(String when, String time, String who) {
    return '$when $time மணிக்கு டாக்டர் சந்திப்பு உள்ளது$who.';
  }

  @override
  String get apptWarnBeforeDocTitle => 'ஆவணத் தேதிக்கு முன்';

  @override
  String apptWarnBeforeDoc(String date) {
    return 'இந்த வருகை ஆவணத் தேதிக்கு ($date) முன் உள்ளது. இருந்தாலும் சேமிக்கவா?';
  }

  @override
  String get apptSaveAnyway => 'இருந்தாலும் சேமி';

  @override
  String get apptWarnPastTitle => 'தேதி கடந்துவிட்டது';

  @override
  String get apptWarnPast =>
      'இந்தத் தேதி கடந்துவிட்டது. முடிந்த வருகையாகச் சேமிக்கவா?';

  @override
  String get apptSaveAsPast => 'முடிந்ததாகச் சேமி';

  @override
  String get apptReminderPassed =>
      'நினைவூட்டல் நேரம் ஏற்கெனவே கடந்துவிட்டது; அறிவிப்பு எதுவும் வராது.';

  @override
  String get apptDateNotSpecified => 'தேதி குறிப்பிடப்படவில்லை';

  @override
  String apptFollowUpFrom(String source) {
    return 'மறு வருகை — $source';
  }

  @override
  String apptSuggestionNote(String basis) {
    return 'பரிந்துரைக்கப்பட்ட தேதி. $basis. உங்கள் டாக்டரிடம் கேட்டு உறுதிசெய்யுங்கள்.';
  }

  @override
  String apptNextVisit(String when) {
    return 'அடுத்த வருகை: $when';
  }

  @override
  String apptSuggestedDate(String date) {
    return 'பரிந்துரைக்கப்பட்ட தேதி: $date';
  }

  @override
  String get apptSuggestionUnavailable =>
      'பரிந்துரைக்கப்பட்ட தேதி இல்லை — ஆவணத்தின் தேதி தெரியவில்லை';

  @override
  String get apptFollowUp => 'மறு வருகை';

  @override
  String apptAsWritten(String text) {
    return 'எழுதியபடி: “$text”';
  }

  @override
  String get apptCheckOriginal => 'இதை அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get apptSchedule => 'வருகையை அமை';

  @override
  String get apptNoFollowUp => 'இந்தப் பதிவில் அடுத்த வருகை எழுதப்படவில்லை';

  @override
  String apptScheduled(String when) {
    return 'வருகை அமைக்கப்பட்டது: $when';
  }

  @override
  String get apptViewAppointment => 'அமைத்த வருகையைப் பார்';

  @override
  String get apptTitle => 'வருகை அட்டவணை';

  @override
  String get apptNew => 'வருகையை அமை';

  @override
  String get apptNewTooltip => 'புதிய டாக்டர் வருகையை அமை';

  @override
  String get apptLoadError => 'உங்கள் வருகை அட்டவணையைக் காட்ட முடியவில்லை.';

  @override
  String get apptEmptyTitle => 'இன்னும் வருகைகள் அமைக்கப்படவில்லை';

  @override
  String apptEmptyFor(String name) {
    return '$name-க்கு வருகைகள் அமைக்கப்படவில்லை';
  }

  @override
  String get apptEmptyMessage =>
      'இங்கே ஒரு வருகையை அமையுங்கள், அல்லது ஒரு பதிவைத் திறந்து “வருகையை அமை” என்பதைத் தட்டுங்கள்.';

  @override
  String get apptUpcoming => 'வரவிருப்பவை';

  @override
  String get apptPast => 'முடிந்தவை';

  @override
  String get apptNoUpcoming => 'வரவிருக்கும் வருகைகள் இல்லை.';

  @override
  String get apptTimeNotSet => 'நேரம் அமைக்கவில்லை';

  @override
  String apptForPerson(String name) {
    return '$name-க்கு';
  }

  @override
  String get apptNoReminder => 'நினைவூட்டல் இல்லை';

  @override
  String apptViewOn(String date) {
    return '$date வருகையைப் பார்';
  }

  @override
  String get apptView => 'பார்';

  @override
  String get apptDeleteTitle => 'இந்த அமைத்த வருகையை நீக்கவா?';

  @override
  String get apptDeleteWithReminder =>
      'அமைத்த வருகையும் அதன் நினைவூட்டலும் நீக்கப்படும். உங்கள் பதிவுகள் மாறாது.';

  @override
  String get apptDeleteMessage =>
      'அமைத்த வருகை நீக்கப்படும். உங்கள் பதிவுகள் மாறாது.';

  @override
  String get apptDeleted => 'அமைத்த வருகை நீக்கப்பட்டது.';

  @override
  String get apptDeleteFailed =>
      'நீக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get apptLoadOneError => 'இந்த அமைத்த வருகையைக் காட்ட முடியவில்லை.';

  @override
  String get apptSingle => 'அமைத்த வருகை';

  @override
  String get apptNotFound => 'அமைத்த வருகை கிடைக்கவில்லை';

  @override
  String get apptMaybeDeleted => 'அது நீக்கப்பட்டிருக்கலாம்.';

  @override
  String get apptDoctor => 'டாக்டர்';

  @override
  String get apptHospital => 'மருத்துவமனை / கிளினிக்';

  @override
  String get apptNotes => 'குறிப்புகள்';

  @override
  String get apptEdit => 'அமைத்த வருகையைத் திருத்து';

  @override
  String get apptMoreOptions => 'மேலும் விருப்பங்கள்';

  @override
  String get apptDeleteAction => 'அமைத்த வருகையை நீக்கு';

  @override
  String get apptNoReminderSet => 'நினைவூட்டல் அமைக்கவில்லை';

  @override
  String get apptSetReminder => 'நினைவூட்டல் அமை';

  @override
  String get apptChangeReminder => 'நினைவூட்டலை மாற்று';

  @override
  String get apptSourceDeleted => 'மூல ஆவணம் நீக்கப்பட்டது';

  @override
  String get apptAddedByYou => 'நீங்கள் சேர்த்தது (மூல ஆவணம் இல்லை)';

  @override
  String get apptOpenRecord => 'பதிவைத் திற';

  @override
  String get apptViewOriginal => 'அசல் ஆவணத்தைப் பார்';

  @override
  String get apptDateHelp => 'வருகைத் தேதி';

  @override
  String get apptTimeHelp => 'வருகை நேரம்';

  @override
  String get apptReminderTimeHelp => 'நினைவூட்டல் நேரம்';

  @override
  String get apptReminderDateHelp => 'நினைவூட்டல் தேதி';

  @override
  String get apptSaved => 'வருகை அமைக்கப்பட்டது.';

  @override
  String get apptChangesSaved => 'மாற்றங்கள் சேமிக்கப்பட்டன.';

  @override
  String get apptNotificationsOff =>
      'இந்த ஆப்புக்கு அறிவிப்புகள் அணைக்கப்பட்டுள்ளன, எனவே நினைவூட்டல் இங்கே மட்டும் காட்டப்படும்.';

  @override
  String get apptSaveFailed =>
      'சேமிக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get apptDate => 'தேதி';

  @override
  String get apptChooseADate => 'தேதியைத் தேர்ந்தெடுங்கள்';

  @override
  String get apptChooseDate => 'தேதியைத் தேர்ந்தெடு';

  @override
  String get apptChangeDate => 'தேதியை மாற்று';

  @override
  String get apptDateError => 'வருகைத் தேதியைத் தேர்ந்தெடுங்கள்.';

  @override
  String get apptTime => 'நேரம்';

  @override
  String get apptNotSet => 'அமைக்கவில்லை';

  @override
  String get apptSetTime => 'நேரம் அமை';

  @override
  String get apptChangeTime => 'நேரத்தை மாற்று';

  @override
  String get apptClear => 'அழி';

  @override
  String get apptChangePerson => 'குடும்ப உறுப்பினரை மாற்று';

  @override
  String get apptSave => 'வருகையைச் சேமி';

  @override
  String get apptReminder => 'நினைவூட்டல்';

  @override
  String get apptReminderOnSubtitle => 'வருகைக்கு முன் ஒரு அறிவிப்பு';

  @override
  String get apptOff => 'இல்லை';

  @override
  String get apptChooseDateTime => 'தேதி, நேரத்தைத் தேர்ந்தெடுங்கள்';

  @override
  String apptReminderTimeIs(String time) {
    return 'நினைவூட்டல் நேரம்: $time';
  }

  @override
  String get apptOnTheDay => 'வருகை நாளன்று';

  @override
  String get apptTheDayBefore => 'முந்தைய நாள்';

  @override
  String get peopleAll => 'அனைவரும்';

  @override
  String get peopleUnassigned => 'ஒதுக்கப்படாதவை';

  @override
  String get peopleUnknown => 'தெரியவில்லை';

  @override
  String get peopleFamilyMember => 'குடும்ப உறுப்பினர்';

  @override
  String get peopleAddPerson => 'நபரைச் சேர்';

  @override
  String get peopleAddTooltip => 'குடும்ப உறுப்பினரைச் சேர்';

  @override
  String get peopleEditPeople => 'நபர்களைத் திருத்து';

  @override
  String get peopleEditTooltip =>
      'குடும்ப உறுப்பினர்களின் பெயரை மாற்று அல்லது நீக்கு';

  @override
  String get peopleAddTitle => 'குடும்ப உறுப்பினரைச் சேர்';

  @override
  String get peopleEditTitle => 'குடும்ப உறுப்பினரைத் திருத்து';

  @override
  String get peopleName => 'பெயர்';

  @override
  String get peopleEnterName => 'பெயரை எழுதுங்கள்';

  @override
  String get peopleRelationOptional => 'உறவு (விருப்பப்பட்டால்)';

  @override
  String get peopleRelationHint => 'எ.கா. நான், அம்மா';

  @override
  String peopleRelationTooltip(String relation) {
    return 'உறவு: $relation';
  }

  @override
  String get relationMe => 'நான்';

  @override
  String get relationMother => 'அம்மா';

  @override
  String get relationFather => 'அப்பா';

  @override
  String get relationGrandmother => 'பாட்டி';

  @override
  String get relationGrandfather => 'தாத்தா';

  @override
  String get relationSpouse => 'கணவன் / மனைவி';

  @override
  String get relationSon => 'மகன்';

  @override
  String get relationDaughter => 'மகள்';

  @override
  String get relationBrother => 'சகோதரன்';

  @override
  String get relationSister => 'சகோதரி';

  @override
  String get peopleAddFailed =>
      'இவரைச் சேர்க்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get peopleDuplicateName =>
      'இந்த நபர் ஏற்கெனவே உள்ளார். ஏற்கெனவே உள்ள குடும்ப உறுப்பினரைத் தேர்வு செய்யவும்.';

  @override
  String get peopleDuplicatesTitle => 'ஒரே பெயருள்ள குடும்ப உறுப்பினர்கள்';

  @override
  String peopleDuplicatesGroup(String names) {
    return 'ஒரே பெயர்: $names';
  }

  @override
  String get peopleDuplicatesHint =>
      'அவர்களில் ஒருவரின் பெயரை மாற்றவும் அல்லது நீக்கவும். அவர்களின் பதிவுகள் வைக்கப்படும்.';

  @override
  String get peopleFamilyMembers => 'குடும்ப உறுப்பினர்கள்';

  @override
  String get peopleRemovingNote =>
      'ஒருவரை நீக்கினாலும் அவரது பதிவுகள் இருக்கும்; அவை “ஒதுக்கப்படாதவை” பகுதிக்குச் செல்லும்.';

  @override
  String peopleRename(String name) {
    return '$name — பெயரை மாற்று';
  }

  @override
  String peopleRemove(String name) {
    return '$name — நீக்கு';
  }

  @override
  String peopleRemoveTitle(String name) {
    return '$name அவர்களை நீக்கவா?';
  }

  @override
  String get peopleRemoveMessage =>
      'அவரது பதிவுகள் ஆப்பில் இருக்கும்; அவை “ஒதுக்கப்படாதவை” பகுதிக்குச் செல்லும். அவசர அட்டை இருந்தால் அது நீக்கப்படும்.';

  @override
  String get peopleSelected => 'தேர்ந்தெடுக்கப்பட்டது';

  @override
  String get peopleWhoseRecord => 'இது யாருடைய பதிவு?';

  @override
  String get emergCallFailed =>
      'போன் ஆப்பைத் திறக்க முடியவில்லை. எண் அட்டையில் உள்ளது.';

  @override
  String get emergShareTitle => 'அட்டையைப் பகிர்';

  @override
  String get emergShareIntro =>
      'பகிரப்படும் தகவல் இதுதான். அடுத்த படியில் ஆப்பையும் நபரையும் நீங்களே தேர்ந்தெடுப்பீர்கள். MedRecords எதையும் வெளியே அனுப்பாது.';

  @override
  String get emergShare => 'பகிர்';

  @override
  String get emergShareSubject => 'அவசரத் தகவல்';

  @override
  String get emergCopyTitle => 'போனின் அவசரத் தகவலுக்கு நகலெடு';

  @override
  String get emergCopyIntro =>
      'MedRecords உங்கள் போனின் அவசரத் தகவலை மாற்ற முடியாது. இந்தத் தகவலை நகலெடுத்து, அங்கே நீங்களே ஒட்டுங்கள்:';

  @override
  String get emergCopy => 'நகலெடு';

  @override
  String get emergCopied =>
      'நகலெடுக்கப்பட்டது. இப்போது உங்கள் போனின் அவசரத் தகவலில் ஒட்டுங்கள்.';

  @override
  String get emergLoadError => 'அவசர அட்டையைக் காட்ட முடியவில்லை.';

  @override
  String get emergNoPeopleTitle => 'முதலில் ஒரு குடும்ப உறுப்பினரைச் சேருங்கள்';

  @override
  String get emergNoPeopleMessage =>
      'ஒரு அவசர அட்டை ஒருவருக்கு மட்டுமே. உங்களை (உறவு “நான்”) அல்லது ஒரு குடும்ப உறுப்பினரைச் சேருங்கள்.';

  @override
  String get emergWhoseCard => 'யாருடைய அட்டை';

  @override
  String get emergFillIn => 'அவசர அட்டையை நிரப்பு';

  @override
  String get emergEditCard => 'அட்டையைத் திருத்து';

  @override
  String get emergTitle => 'அவசர அட்டை';

  @override
  String get emergEditTooltip => 'அவசர அட்டையைத் திருத்து';

  @override
  String get emergHeader => 'அவசரம்';

  @override
  String get emergAge => 'வயது';

  @override
  String get emergSex => 'பாலினம்';

  @override
  String get emergBloodGroup => 'இரத்த வகை';

  @override
  String get emergConditions => 'உடல்நலப் பிரச்சினைகள்';

  @override
  String get emergCurrentMedicines => 'இப்போதைய மருந்துகள்';

  @override
  String get emergRecentlyPrescribed => 'சமீபத்தில் எழுதப்பட்ட மருந்துகள்';

  @override
  String emergRecentSource(int days) {
    return 'சேமித்த மருந்துச் சீட்டுகளிலிருந்து (கடந்த $days நாட்கள்)';
  }

  @override
  String get emergImplants => 'உடலில் பொருத்திய கருவிகள்';

  @override
  String emergContactN(int n) {
    return 'அவசரத் தொடர்பு $n';
  }

  @override
  String get emergContact => 'அவசரத் தொடர்பு';

  @override
  String get emergDoctor => 'டாக்டர்';

  @override
  String get emergNotes => 'குறிப்புகள்';

  @override
  String get emergEmpty => 'இன்னும் அவசரத் தகவல் எதுவும் எழுதவில்லை.';

  @override
  String get emergAsWrittenUndated => 'தேதி இல்லாத ஆவணத்தில் எழுதியபடி';

  @override
  String emergAsWrittenOn(String date) {
    return '$date அன்று எழுதியபடி';
  }

  @override
  String emergAllergy(String text) {
    return 'ஒவ்வாமை: $text';
  }

  @override
  String get emergAllergies => 'ஒவ்வாமைகள் (அலர்ஜி)';

  @override
  String emergPhoneOf(String who, String phone) {
    return '$who — போன் எண்: $phone';
  }

  @override
  String get emergCall => 'அழை';

  @override
  String emergCallWho(String who, String phone) {
    return '$who அவர்களை அழை, $phone';
  }

  @override
  String get emergCurrentSource =>
      'MedRecords-இல் அமைத்த மருந்துத் திட்டங்களிலிருந்து';

  @override
  String emergRecentlyPrescribedSource(int days) {
    return 'சமீபத்தில் எழுதப்பட்ட மருந்துகள் (கடந்த $days நாட்கள்), சேமித்த மருந்துச் சீட்டுகளிலிருந்து';
  }

  @override
  String get emergFooter =>
      'MedRecords-இல் பயனர் எழுதியது. டாக்டர் சரிபார்க்கவில்லை.';

  @override
  String emergLastUpdated(String date) {
    return 'கடைசியாக மாற்றியது: $date';
  }

  @override
  String emergAsPrescribedOn(String date) {
    return '($date அன்று எழுதியபடி)';
  }

  @override
  String get emergTextHeading => 'அவசரத் தகவல்';

  @override
  String get emergTextAllergies => 'ஒவ்வாமைகள் (அலர்ஜி)';

  @override
  String get emergTextCurrent =>
      'இப்போதைய மருந்துகள் (MedRecords-இல் அமைத்த மருந்துத் திட்டங்களிலிருந்து):';

  @override
  String get emergTextContacts => 'அவசரத் தொடர்புகள்:';

  @override
  String get emergOnlyWhenNeeded => 'தேவைப்படும்போது மட்டும்';

  @override
  String get emergStep1 => 'கீழே உள்ள “நகலெடு” பட்டனைத் தட்டுங்கள்.';

  @override
  String get emergStep2 =>
      'போனின் Settings → Safety & emergency → Medical information-ஐத் திறங்கள் (சில போன்களில்: Settings → About phone → Emergency information; iPhone-இல் Health ஆப்பின் Medical ID).';

  @override
  String get emergStep3 =>
      'வேண்டிய இடத்தில் (உதாரணமாக Medical notes) ஒட்டி, சேமியுங்கள்.';

  @override
  String get emergActionFailed => 'முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get emergSaved => 'அவசர அட்டை சேமிக்கப்பட்டது';

  @override
  String get emergClearTitle => 'அவசர அட்டையை அழிக்கவா?';

  @override
  String emergClearMessage(String name) {
    return '$name அவர்களுக்கு நீங்கள் எழுதிய எல்லாத் தகவலும் அழிக்கப்படும். பதிவுகளும் மருந்துகளும் மாறாது.';
  }

  @override
  String get emergClear => 'அழி';

  @override
  String emergEditTitle(String name) {
    return 'அவசர அட்டை — $name';
  }

  @override
  String get emergClearAll => 'எல்லாம் அழி';

  @override
  String get emergEditIntro =>
      'நீங்கள் இங்கே எழுதுவது மட்டுமே அட்டையில் தெரியும். ஒரு பகுதியை மறைக்க அதைக் காலியாக விடுங்கள்.';

  @override
  String emergBloodGroupTooltip(String group) {
    return 'இரத்த வகை $group';
  }

  @override
  String get emergNotSet => 'குறிப்பிடவில்லை';

  @override
  String get emergBloodNotSet => 'இரத்த வகை குறிப்பிடவில்லை';

  @override
  String get emergBloodUnknown => 'தெரியாது';

  @override
  String get emergHealth => 'உடல்நலம்';

  @override
  String get emergAllergiesHint => 'எ.கா. Penicillin';

  @override
  String get emergConditionsHint => 'எ.கா. சர்க்கரை நோய் (Type 2)';

  @override
  String get emergImplantsHint => 'எ.கா. பேஸ்மேக்கர்';

  @override
  String get emergPhone => 'போன் எண்';

  @override
  String get emergRelation => 'உறவு';

  @override
  String get emergDoctorName => 'டாக்டரின் பெயர்';

  @override
  String get emergDoctorPhone => 'டாக்டரின் போன் எண்';

  @override
  String get emergSaving => 'சேமிக்கிறது…';

  @override
  String apptLinkedRecord(String label) {
    return 'இணைக்கப்பட்ட பதிவு: $label';
  }

  @override
  String get apptDateOriginExact => 'ஆவணத்தில் எழுதப்பட்ட தேதி';

  @override
  String apptDateOriginSuggested(String basis) {
    return '“$basis” என்பதிலிருந்து பரிந்துரைக்கப்பட்ட தேதி';
  }

  @override
  String get apptDateOriginSuggestedGeneral =>
      'ஆவணத்தின் மறு வருகைக் குறிப்பிலிருந்து பரிந்துரைக்கப்பட்ட தேதி';

  @override
  String get apptDateOriginUser => 'நீங்கள் தேர்ந்தெடுத்த தேதி';

  @override
  String apptReminderAlsoMorning(String time) {
    return 'சந்திப்பு நாளிலும், $time';
  }

  @override
  String apptMorningAlertOption(String time) {
    return 'சந்திப்பு நாளிலும் $time மணிக்கு நினைவூட்டல்';
  }

  @override
  String get todayAppointmentToday => 'இன்றைய வருகை';

  @override
  String get todayTodayTimeNotSet => 'இன்று, நேரம் அமைக்கவில்லை';

  @override
  String get apptDupTitle => 'இந்த வருகை ஏற்கெனவே அமைக்கப்பட்டிருக்கலாம்';

  @override
  String get apptDupMessage =>
      'அதே நபருக்கு, அதே நாளில், அதே இடத்தில் ஒரு வருகை உங்கள் வருகை அட்டவணையில் ஏற்கெனவே உள்ளது:';

  @override
  String get apptDupOpenExisting => 'இருப்பதைத் திற';

  @override
  String get apptDupScheduleAnyway => 'இருந்தாலும் அமை';

  @override
  String get apptAlreadyLinkedTitle =>
      'இந்தப் பதிவிலிருந்து ஏற்கெனவே ஒரு வருகை அமைக்கப்பட்டுள்ளது';

  @override
  String get apptAlreadyLinkedMessage =>
      'இன்னொரு வருகையை அமைப்பதற்குப் பதிலாக அதைத் திறக்கவா?';

  @override
  String apptReminderPassedAt(String date, String time) {
    return 'நினைவூட்டல் நேரம் கடந்துவிட்டது: $date, $time. அந்த நேரத்துக்கு அறிவிப்பு எதுவும் வராது.';
  }

  @override
  String apptReminderWillFire(String date, String time) {
    return '$date அன்று $time மணிக்கு உங்களுக்கு நினைவூட்டப்படும்.';
  }

  @override
  String apptReminderDayOfWillFire(String date, String time) {
    return 'வருகை நாளான $date அன்றும் $time மணிக்கு நினைவூட்டப்படும்.';
  }

  @override
  String apptReminderDayOfStillSet(String date, String time) {
    return 'வருகை நாளுக்கான நினைவூட்டல் இன்னும் அமைக்கப்பட்டுள்ளது: $date, $time.';
  }

  @override
  String apptReminderDayOfPassed(String date, String time) {
    return 'வருகை நாளுக்கான நினைவூட்டல் நேரம் கடந்துவிட்டது: $date, $time. அந்த நேரத்துக்கு அறிவிப்பு எதுவும் வராது.';
  }

  @override
  String apptReminderSuggestOnDay(String date, String time) {
    return 'பதிலாக $date அன்று $time மணிக்கு நினைவூட்டு';
  }

  @override
  String apptReminderPassedDayOfStill(String date, String time) {
    return 'முதல் நினைவூட்டல் நேரம் கடந்துவிட்டது; $date அன்று $time மணிக்கு இன்னும் நினைவூட்டப்படும்.';
  }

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
  String get hdTitle => 'கலப்பு பிரித்தெடுப்பு பிழைத்திருத்தி';

  @override
  String get hdRecentRuns => 'பிரித்தெடுப்பு ஓட்டங்கள்';

  @override
  String get hdNoRuns =>
      'இன்னும் பிரித்தெடுப்பு ஓட்டங்கள் இல்லை. டெவலப்பர் விருப்பங்கள் இயக்கத்தில் இருந்தால், பதிவைச் சேமிக்கும்போது ஓட்டங்கள் வைக்கப்படும்.';

  @override
  String get hdRun => 'ஓட்டம்';

  @override
  String get hdTabOverview => 'சுருக்கம்';

  @override
  String get hdTabOcr => 'OCR';

  @override
  String get hdTabRules => 'விதிகள்';

  @override
  String get hdTabVerification => 'உள்ளூர் சரிபார்ப்பு';

  @override
  String get hdTabGemini => 'Gemini';

  @override
  String get hdTabReconciliation => 'ஒத்திசைவு';

  @override
  String get hdModePhone => 'போனில் மட்டும்';

  @override
  String get hdModeHybrid => 'விதிகள் + கிளவுட் AI';

  @override
  String get hdDocument => 'ஆவணம்';

  @override
  String get hdDocumentType => 'ஆவண வகை';

  @override
  String get hdInput => 'உள்ளீடு';

  @override
  String get hdStatus => 'நிலை';

  @override
  String get hdRunId => 'ஓட்ட அடையாளம்';

  @override
  String get hdModel => 'மாடல்';

  @override
  String get hdTotalTime => 'மொத்த நேரம்';

  @override
  String get hdFields => 'புலங்கள்';

  @override
  String get hdUncertain => 'உறுதியற்றவை';

  @override
  String get hdConflicting => 'முரண்படுபவை';

  @override
  String get hdPreserved => 'வைக்கப்பட்டவை';

  @override
  String get hdModified => 'மாற்றப்பட்டவை';

  @override
  String get hdRemoved => 'நீக்கப்பட்டவை';

  @override
  String get hdAdded => 'சேர்க்கப்பட்டவை';

  @override
  String get hdMissing => 'இல்லாதவை';

  @override
  String get hdStages => 'நிலைகள்';

  @override
  String hdStageFailed(String error) {
    return 'தோல்வி: $error';
  }

  @override
  String hdMs(int ms) {
    return '$ms மி.வி.';
  }

  @override
  String get hdNotRecorded =>
      'இந்த ஓட்டத்தில் இந்த நிலை பதிவு செய்யப்படவில்லை.';

  @override
  String get hdRawText => 'மூல எழுத்து';

  @override
  String get hdLinesAndBoxes => 'வரிகளும் பெட்டிகளும்';

  @override
  String get hdConfidenceNative => 'நம்பகத்தன்மை (இயந்திரம் தெரிவித்தது)';

  @override
  String get hdConfidenceApp => 'எழுத்துத் தரம் (ஆப் கணக்கிட்டது)';

  @override
  String get hdNoConfidence => 'நம்பகத்தன்மை தெரிவிக்கப்படவில்லை';

  @override
  String get hdFindings => 'கண்டவை (Findings)';

  @override
  String get hdNoFindings => 'உள்ளூர் சரிபார்ப்பு எதையும் தெரிவிக்கவில்லை.';

  @override
  String get hdRequest => 'கோரிக்கை';

  @override
  String get hdRawResponse => 'மூல பதில் (அடையாள எண்கள் நீக்கப்பட்டன)';

  @override
  String get hdParsed => 'பிரித்துப் படித்தது';

  @override
  String get hdTokenUsage =>
      'டோக்கன் பயன்பாடும் செலவும் சேவையால் தெரிவிக்கப்படவில்லை.';

  @override
  String get hdColField => 'புலம்';

  @override
  String get hdColRule => 'விதிகள்';

  @override
  String get hdColGemini => 'Gemini';

  @override
  String get hdColFinal => 'இறுதி';

  @override
  String get hdColDecision => 'முடிவு';

  @override
  String get hdIssues => 'சிக்கல்கள்';

  @override
  String get hdHistory => 'வரலாறு';

  @override
  String get hdSummary => 'சுருக்கம்';

  @override
  String get evTitle => 'கலப்பு மதிப்பீடு';

  @override
  String get evIntro =>
      'ஒரு பதிவின் சேமிக்கப்பட்ட போன்-மட்டும் மற்றும் கலப்பு ஓட்டங்களை உண்மைத் தரவுக் கோப்புடன் (benchmark annotation JSON) ஒப்பிடுகிறது. மதிப்பெண் முறை PC benchmark போலவே.';

  @override
  String get evUncertainNote =>
      'உறுதியற்ற மதிப்புகள் சரிபார்ப்புத் திரையில் காட்டப்படும் மதிப்பின்படி மற்ற மதிப்புகளைப் போலவே மதிப்பிடப்படுகின்றன; தனியாகவும் எண்ணப்படுகின்றன.';

  @override
  String get evLoadGroundTruth => 'உண்மைத் தரவை ஏற்று';

  @override
  String get evGroundTruthInvalid => 'இந்தக் கோப்பு benchmark annotation அல்ல.';

  @override
  String get evNoDocuments => 'சேமிக்கப்பட்ட ஓட்டங்களுடன் பதிவுகள் இல்லை.';

  @override
  String get evNeedsBothRuns =>
      'போன்-மட்டும் மற்றும் கலப்பு ஓட்டம் இரண்டும் தேவை.';

  @override
  String get evNoGroundTruth => 'உண்மைத் தரவு ஏற்றப்படவில்லை';

  @override
  String get evFilterAll => 'அனைத்தும்';

  @override
  String get evFilterDischarge => 'டிஸ்சார்ஜ்';

  @override
  String get evFilterLab => 'லேப்';

  @override
  String get evFilterPhoto => 'புகைப்படம்';

  @override
  String get evFilterPdf => 'டிஜிட்டல் PDF';

  @override
  String get evPhoneOnly => 'போனில் மட்டும்';

  @override
  String get evHybrid => 'கலப்பு';

  @override
  String get evAccuracy => 'துல்லியம்';

  @override
  String get evPrecision => 'Precision';

  @override
  String get evRecall => 'Recall';

  @override
  String get evF1 => 'F1';

  @override
  String get evMissingRate => 'இல்லாதவை';

  @override
  String get evIncorrectRate => 'தவறானவை';

  @override
  String get evUncertainRate => 'உறுதியற்றவை';

  @override
  String get evLost => 'போனில் சரி, கலப்பில் இழந்தவை';

  @override
  String get evCorrected => 'போனில் தவறு, கலப்பில் திருத்தப்பட்டவை';

  @override
  String get evProcessingTime => 'செயலாக்க நேரம்';

  @override
  String get evErrorDistribution => 'புல முடிவுகள்';

  @override
  String get evCorrectBoth => 'இரண்டிலும் சரி';

  @override
  String get evOnlyPhone => 'போனில் மட்டும் சரி';

  @override
  String get evOnlyHybrid => 'கலப்பில் மட்டும் சரி';

  @override
  String get evWrongBoth => 'இரண்டிலும் தவறு';

  @override
  String get evMissingBoth => 'இரண்டிலும் இல்லை';

  @override
  String evDocumentsScored(int n) {
    return '$n ஆவணங்கள் மதிப்பிடப்பட்டன';
  }

  @override
  String evUncertainCounts(int phone, int hybrid) {
    return 'உறுதியற்றவை: போன் $phone, கலப்பு $hybrid';
  }

  @override
  String get iaPageHeading => 'பக்கத் தலைப்பு';

  @override
  String get iaDocumentNote => 'ஆவணத்தில் உள்ள குறிப்பு';

  @override
  String get hdTabFields => 'புலங்கள்';

  @override
  String get hdSentToGemini => 'கிளவுட் AI-க்கு அனுப்பியது';

  @override
  String get hdPhoneValuesSent => 'போனின் மதிப்புகள் அனுப்பப்பட்டதா';

  @override
  String get hdIndependentReply => 'கிளவுட் AI-இன் தனி பதில்';

  @override
  String get hdCleanedReply => 'சுத்தம் செய்த பதில்';

  @override
  String get hdCleanupLog => 'சுத்தம் செய்ததில் மாறியவை';

  @override
  String get hdCompleteness => 'முழுமைச் சரிபார்ப்பு';

  @override
  String get hdLinesNotCaptured => 'எந்தப் புலத்திலும் இல்லாத அச்சிட்ட வரிகள்';

  @override
  String get hdFilterAll => 'அனைத்தும்';

  @override
  String get hdAgreement => 'ஒத்துப்போகிறது';

  @override
  String get hdPhoneOnly => 'போனில் மட்டும்';

  @override
  String get hdGeminiOnly => 'கிளவுட் AI மட்டும்';

  @override
  String get hdConflict => 'முரண்பாடு';

  @override
  String get hdNotExtracted => 'எடுக்கப்படவில்லை';

  @override
  String get hdPhoneValue => 'போன் வாசிப்பு';

  @override
  String get hdGeminiOriginal => 'கிளவுட் AI, வந்தபடி';

  @override
  String get hdGeminiCleaned => 'கிளவுட் AI, சுத்தம் செய்தது';

  @override
  String get hdEvidence => 'ஆதாரம்';

  @override
  String get hdAction => 'முடிவு';

  @override
  String get hdReason => 'காரணம்';

  @override
  String get hdSectionName => 'பிரிவு';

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
  String get medTillNextVisit => 'அடுத்த வருகை வரை';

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
    return '$date-இலிருந்து $interval கணக்கிடப்பட்டது';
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
      'பரிந்துரைக்கப்பட்ட தேதி இல்லை — ஆவணத்தின் தேதி தெரியவில்லை';

  @override
  String docNextVisit(String when) {
    return 'அடுத்த வருகை: $when';
  }

  @override
  String docSuggestedDate(String date) {
    return 'பரிந்துரைக்கப்பட்ட தேதி: $date';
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
  String get docScheduleAppointment => 'வருகையை அமை';

  @override
  String get docNoFollowUp => 'இந்தப் பதிவில் அடுத்த வருகை எழுதப்படவில்லை';

  @override
  String docAppointmentScheduled(String when) {
    return 'வருகை அமைக்கப்பட்டது: $when';
  }

  @override
  String get docViewAppointment => 'அமைத்த வருகையைப் பார்';

  @override
  String get dateFilterAll => 'எல்லாக் காலமும்';

  @override
  String get dateFilterThisMonth => 'இந்த மாதம்';

  @override
  String get dateFilterLast3Months => 'கடந்த 3 மாதங்கள்';

  @override
  String get dateFilterThisYear => 'இந்த ஆண்டு';

  @override
  String get dateFilterCustom => 'தேர்ந்தெடுத்த தேதிகள்';

  @override
  String get docFileImage => 'படம்';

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
    return 'ரிப்போர்ட்டில் உள்ள வரம்பு $range';
  }

  @override
  String get labSemHigh => 'அச்சிட்ட வரம்பை விட அதிகம்';

  @override
  String get labSemLow => 'அச்சிட்ட வரம்பை விடக் குறைவு';

  @override
  String get labSemWithin => 'அச்சிட்ட வரம்புக்குள் உள்ளது';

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
  String get labColRange => 'ரிப்போர்ட்டில் உள்ள வரம்பு';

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
  String get labWithinRange => 'வரம்புக்குள் உள்ளது';

  @override
  String labRangeOnReport(String range) {
    return 'ரிப்போர்ட்டில் உள்ள வரம்பு: $range';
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
  String get detDiagnosis => 'நோயறிதல்';

  @override
  String get detTestResults => 'பரிசோதனை முடிவுகள்';

  @override
  String get detSeeTrends => 'உடல்நல நுண்ணறிவில் பார்';

  @override
  String get detTestHistory => 'வரலாற்றைப் பார்';

  @override
  String detTestHistorySem(String test) {
    return 'உடல்நலம் பகுதியில் $test வரலாற்றைப் பார்';
  }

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
  String get detEnteredManually => 'விவரங்களை நீங்களே எழுதினீர்கள்.';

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
      'பதிவு விவரங்கள், ஆவணத்திலிருந்து படித்த எழுத்துகள்';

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
  String get tlLoadError => 'உங்கள் பதிவுகளைக் காட்ட முடியவில்லை.';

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
  String tlFilterViewing(String name) {
    return 'பார்ப்பது: $name';
  }

  @override
  String get tlAddRecord => 'பதிவைச் சேர்';

  @override
  String get tlAddRecordTooltip => 'மருத்துவப் பதிவைச் சேர்';

  @override
  String get tlEmptyTitle => 'உங்கள் மருத்துவ வரலாறு';

  @override
  String get tlEmptyMessage =>
      'உங்கள் மருத்துவ ரிப்போர்ட்டுகள் தேதி வாரியாக இங்கே காட்டப்படும்';

  @override
  String get tlAddReport => 'ரிப்போர்ட்டைச் சேர்';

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
  String get tlClearAll => 'எல்லாம் அழி';

  @override
  String get tlEmergency => 'அவசரம்';

  @override
  String get tlOpenEmergency => 'அவசர அட்டையைத் திற';

  @override
  String get tlTimeNotSet => 'நேரம் அமைக்கவில்லை';

  @override
  String get tlSelectDateRange => 'தேதி வரம்பைத் தேர்ந்தெடு';

  @override
  String get tlTypeOfRecord => 'பதிவின் வகை';

  @override
  String get tlAll => 'எல்லாம்';

  @override
  String get tlCustomEllipsis => 'தேதிகளைத் தேர்ந்தெடு…';

  @override
  String get tlReset => 'மீட்டமை';

  @override
  String get tlShowResults => 'முடிவுகளைக் காட்டு';

  @override
  String get srchEmptyTitle => 'உங்கள் பதிவுகளில் தேடுங்கள்';

  @override
  String get srchEmptyHint =>
      'டாக்டர், மருத்துவமனை, பரிசோதனை அல்லது மருந்தின் பெயரை, அல்லது பதிவில் உள்ள எந்தச் சொல்லையும் எழுதுங்கள்.';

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
  String detReferenceInfo(int count) {
    return 'இந்த ரிப்போர்ட்டில் உள்ள ஒப்பீட்டுத் தகவல் ($count)';
  }

  @override
  String get detReferenceInfoHint =>
      'ஒப்பிட்டுப் பார்க்க லேப் அச்சிட்டது. இவை உங்கள் முடிவுகள் அல்ல.';

  @override
  String get detRefColCategory => 'வகை';

  @override
  String get detRefColDescription => 'விவரம்';

  @override
  String get detRefColRange => 'வரம்பு';

  @override
  String detRefColRangeUnit(String unit) {
    return 'வரம்பு ($unit)';
  }

  @override
  String get detPrintedTitle => 'அச்சிடப்பட்ட தலைப்பு';

  @override
  String detDateLine(String kind, String date) {
    return '$kind: $date';
  }

  @override
  String get detConfirmPatient => 'நோயாளியை உறுதிசெய்';

  @override
  String detPatientMismatch(String docName, String name) {
    return 'இந்த ஆவணத்தில் உள்ள பெயர் ($docName) $name அவர்களின் சுயவிவரப் பெயரிலிருந்து வேறுபடுகிறது.';
  }

  @override
  String get detInvestigations => 'பரிசோதனைகள்';

  @override
  String get detShowMore => 'மேலும் காட்டு';

  @override
  String get detShowLess => 'குறைவாகக் காட்டு';

  @override
  String get detKindEcg => 'ECG';

  @override
  String get detKindEcho => 'ECHO';

  @override
  String get anzAnalyze => 'பகுப்பாய்வு செய்யுங்கள்';

  @override
  String get anzNotAnalyzed => 'பகுப்பாய்வு செய்யப்படவில்லை';

  @override
  String get anzProcessing => 'பகுப்பாய்வு நடக்கிறது…';

  @override
  String get anzCompleted => 'பகுப்பாய்வு முடிந்தது';

  @override
  String get anzFailed => 'பகுப்பாய்வு தோல்வியடைந்தது';

  @override
  String get anzFailedBody =>
      'இந்த ஆவணத்திலிருந்து விவரங்களைப் படிக்க முடியவில்லை. உங்கள் அசல் கோப்பு பாதுகாப்பாக உள்ளது.';

  @override
  String get anzFileMissing =>
      'சேமித்த கோப்பைத் திறக்க முடியவில்லை. அது காணாமல் போயிருக்கலாம் அல்லது சேதமடைந்திருக்கலாம்.';

  @override
  String get anzSavedHint =>
      'விவரங்களைப் படிக்க பகுப்பாய்வு செய்யுங்கள் என்பதைத் தட்டுங்கள்.';

  @override
  String get anzSavedForOther =>
      'இதே கோப்பு வேறொருவருக்காக அல்லது யாருக்கும் ஒதுக்கப்படாமல் ஏற்கெனவே சேமிக்கப்பட்டுள்ளது. மீண்டும் சேர்க்கவா?';

  @override
  String get foAiRead => 'AI படித்தது';

  @override
  String get foSearchHint => 'பதிவின் வகை அல்லது தேதியைக் கொண்டு தேடுங்கள்.';

  @override
  String get foReading =>
      'வகையும் தேதியும் படிக்கப்படுகின்றன… இதற்கு ஓரிரு நிமிடங்கள் ஆகலாம்.';

  @override
  String get foReadRetry =>
      'வகையையும் தேதியையும் இன்னும் படிக்க முடியவில்லை. மீண்டும் முயற்சிக்கப்படும்.';

  @override
  String get foReadConsentTitle => 'வகையையும் தேதியையும் AI மூலம் படிக்கவா?';

  @override
  String foReadConsentIntro(String appName) {
    return 'நீங்கள் சேர்க்கும் ஒவ்வொரு ஆவணமும் எந்த வகை, அதன் தேதி என்ன என்பதைக் கண்டறிய $appName அதை ஒரு கிளவுட் AI சேவைக்கு (Google Gemini) அனுப்பலாம்.';
  }

  @override
  String get foReadConsentWhat =>
      'அனுப்பப்படுவது: நீங்கள் சேர்க்கும் ஒவ்வொரு ஆவணத்தின் முதல் பக்கங்கள், உள்ளபடியே. எதுவும் மறைக்கப்படாது: பக்கத்தில் உள்ள பெயர்கள், மருத்துவமனை எண்கள், பரிசோதனை முடிவுகள் அனுப்பப்படும்.';

  @override
  String get foReadConsentKept =>
      'வகை, தேதி, அதில் அச்சிடப்பட்ட நோயாளியின் பெயர் ஆகியவை மட்டுமே இந்தத் தொலைபேசியில் சேமிக்கப்படும். பெயர் இது யாருடைய பதிவு எனக் கேட்க மட்டுமே பயன்படும்; நீங்கள் உறுதிசெய்யும் வரை எதுவும் ஒதுக்கப்படாது. AI படிக்கும் வேறு எதுவும் சேமிக்கப்படவோ காட்டப்படவோ மாட்டாது. உங்கள் அசல் கோப்பு ஒருபோதும் மாற்றப்படாது.';

  @override
  String get foReadConsentLimits =>
      'AI தவறு செய்யலாம். அது படிக்கும் வகை அல்லது தேதி “AI படித்தது” எனக் குறிக்கப்படும். உறுதியாகத் தெரியாதபோது பதிவு “மற்றவை” அல்லது “தேதி தெரியவில்லை” என்றே இருக்கும்.';

  @override
  String get foReadConsentNotNow => 'இப்போது வேண்டாம்';

  @override
  String get foReadSetting => 'வகையையும் தேதியையும் AI மூலம் படி';

  @override
  String get foReadSettingHint =>
      'நீங்கள் சேர்க்கும் ஒவ்வொரு ஆவணத்தின் முதல் பக்கங்களையும் உள்ளபடியே Google Gemini-க்கு அனுப்பும். வகை, தேதி, அச்சிடப்பட்ட நோயாளியின் பெயர் மட்டுமே சேமிக்கப்படும்.';

  @override
  String get frCheckValue => 'இந்த மதிப்பைச் சரிபாருங்கள்.';

  @override
  String get frUnreadable =>
      'இதைப் படிக்க முடியவில்லை. தெளிவான புகைப்படம் எடுங்கள், அல்லது மதிப்பைத் தட்டச்சு செய்யுங்கள்.';

  @override
  String get frReasonNoRowEvidence =>
      'இந்த மதிப்பைச் சரிபாருங்கள். இது சோதனைப் பெயருக்கு அருகில் அச்சிடப்படவில்லை.';

  @override
  String get frReasonFarOutsideRange =>
      'இந்த மதிப்பைச் சரிபாருங்கள். இது அச்சிடப்பட்ட வரம்பிலிருந்து மிகவும் விலகி உள்ளது.';

  @override
  String get frReasonLowConfidence =>
      'இந்த மதிப்பைச் சரிபாருங்கள். இந்த வரியைப் படிப்பது கடினமாக இருந்தது.';

  @override
  String get frTwoReadings =>
      'இரண்டு வேறுபட்ட வாசிப்புகள். ஒன்றைத் தேர்ந்தெடுங்கள், அல்லது மதிப்பைத் தட்டச்சு செய்யுங்கள்.';

  @override
  String get frStatePassed => 'சரிபார்க்கப்பட்டது';

  @override
  String get frStateNeedsReview => 'சரிபாருங்கள்';

  @override
  String get frStateConflicting => 'இரண்டு வாசிப்புகள்';

  @override
  String get frStateUnreadable => 'படிக்க முடியவில்லை';

  @override
  String get frStateAutoCorrected => 'தானாகத் திருத்தப்பட்டது';

  @override
  String get frStateUserVerified => 'நீங்கள் உறுதிசெய்தீர்கள்';

  @override
  String get frStateUserCorrected => 'நீங்கள் மாற்றியது';

  @override
  String get frStateNotFound => 'கிடைக்கவில்லை';

  @override
  String frAutoCorrectedSwap(String first, String second) {
    return '$first மற்றும் $second முடிவுகள் இடம் மாறியதாகத் தெரிந்தது. இப்போது அவை ரிப்போர்ட்டில் அச்சிடப்பட்ட வரம்புகளுடன் பொருந்துகின்றன.';
  }

  @override
  String frAutoCorrectedGlyph(String from, String to) {
    return 'தவறாகப் படிக்கப்பட்ட எழுத்து திருத்தப்பட்டது: $from இப்போது $to.';
  }

  @override
  String frAutoCorrectedUnit(String from, String to) {
    return 'அலகு சீரமைக்கப்பட்டது: $from இப்போது $to.';
  }

  @override
  String get frUndo => 'செயல்தவிர்';

  @override
  String get frUndoDone => 'படித்தபடியே உள்ள மதிப்புக்கு மாற்றப்பட்டது.';

  @override
  String get frDetails => 'தொழில்நுட்ப விவரங்கள்';

  @override
  String get frLeaveUnresolved => 'தீர்க்காமல் விடு';

  @override
  String get frLeftUnresolved =>
      'தீர்க்காமல் விடப்பட்டது. சோதனை முடிவுகள், வரைபடங்கள், சுருக்கங்களில் பயன்படுத்தப்படாது.';

  @override
  String get frCheckNow => 'இப்போது சரிபார்';

  @override
  String get frUseThis => 'இதைப் பயன்படுத்து';

  @override
  String frReadBy(String source, String value) {
    return '$source: $value';
  }

  @override
  String get frSourceRules => 'இந்த போனில் படித்தது';

  @override
  String get frSourceCloud => 'கிளவுட் AI மூலம் படிக்கப்பட்டது';

  @override
  String get frDetailOriginal => 'படித்தபடி';

  @override
  String get frDetailSuggested => 'பரிந்துரை';

  @override
  String get frDetailFinal => 'சேமித்த மதிப்பு';

  @override
  String get frDetailEvidence => 'ஆவணத்திலிருந்து';

  @override
  String frDetailPage(int page) {
    return 'பக்கம் $page';
  }

  @override
  String get frDetailMethod => 'எப்படிப் படிக்கப்பட்டது';

  @override
  String get frDetailReason => 'ஏன் குறிக்கப்பட்டது';

  @override
  String get frDetailAction => 'நீங்கள் செய்தது';

  @override
  String get frDetailWhen => 'எப்போது';

  @override
  String get frActionConfirmed => 'உறுதிசெய்யப்பட்டது';

  @override
  String get frActionEdited => 'திருத்தப்பட்டது';

  @override
  String get frActionAccepted => 'பரிந்துரை ஏற்கப்பட்டது';

  @override
  String get frActionRejected => 'பரிந்துரை நிராகரிக்கப்பட்டது';

  @override
  String get frActionLeft => 'தீர்க்காமல் விடப்பட்டது';

  @override
  String frValuesToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'சரிபார்க்க $count மதிப்புகள்',
      one: 'சரிபார்க்க 1 மதிப்பு',
    );
    return '$_temp0';
  }

  @override
  String get frReviewHistory => 'சரிபார்ப்பு வரலாறு';

  @override
  String get frReviewHistoryHint =>
      'சரிபார்க்கப்பட்ட அல்லது மாற்றப்பட்ட மதிப்புகள், முதலில் படித்தபடி.';

  @override
  String get frUnresolvedResults => 'சரிபார்க்க வேண்டிய முடிவுகள்';

  @override
  String get frUnresolvedResultsHint =>
      'இந்த முடிவுகள் தீர்க்காமல் விடப்பட்டன. சோதனை முடிவுகள், வரைபடங்கள், சுருக்கங்களில் பயன்படுத்தப்படாது. சரிபார்க்க பதிவைத் திருத்துங்கள்.';

  @override
  String frFieldLabValue(String test) {
    return '$test: முடிவு';
  }

  @override
  String frFieldLabUnit(String test) {
    return '$test: அலகு';
  }

  @override
  String frFieldLabRow(String test) {
    return '$test';
  }

  @override
  String fndBannerTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'சரிபார்க்க $count உருப்படிகள்',
      one: 'சரிபார்க்க 1 உருப்படி',
    );
    return '$_temp0';
  }

  @override
  String get fndBannerBody =>
      'உங்கள் ஆவணங்களிலிருந்து AI படித்த மருந்துகளும் மறு வருகைகளும்.';

  @override
  String get fndSectionToReview => 'சரிபார்க்க வேண்டியவை';

  @override
  String get fndScreenTitle => 'சரிபார்க்க வேண்டியவை';

  @override
  String get fndScreenIntro =>
      'மூல ஆவணங்களிலிருந்து AI படித்தவை. எதையும் அமைப்பதற்கு முன் ஒவ்வொன்றையும் மூல ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள். நீங்கள் உறுதிசெய்யும் வரை எதுவும் உருவாக்கப்படாது.';

  @override
  String get fndEmptyTitle => 'சரிபார்க்க எதுவும் இல்லை';

  @override
  String get fndEmptyMessage =>
      'புதிய ஆவணங்களிலிருந்து படிக்கப்பட்ட மருந்துகளும் மறு வருகைகளும் நீங்கள் சரிபார்க்க இங்கே தோன்றும்.';

  @override
  String get fndUnassignedGroup => 'குடும்ப உறுப்பினருக்கு ஒதுக்கப்படவில்லை';

  @override
  String fndViewSource(int page) {
    return 'மூலத்தைப் பார் (பக்கம் $page)';
  }

  @override
  String get fndViewSourceNoPage => 'மூலத்தைப் பார்';

  @override
  String fndFrom(String type, String date) {
    return 'மூலம்: $type, $date';
  }

  @override
  String fndFromPage(String type, String date, int page) {
    return 'மூலம்: $type, $date, பக்கம் $page';
  }

  @override
  String get fndDateUnknown => 'தேதி தெரியவில்லை';

  @override
  String get fndAiLabel => 'AI படித்தது — மூல ஆவணத்துடன் சரிபார்க்கவும்';

  @override
  String get fndHandwritten => 'கையால் எழுதப்பட்டது — சரிபார்க்கப்படவில்லை';

  @override
  String get fndUnclear => 'தெளிவில்லை — சரிபார்க்கப்படவில்லை';

  @override
  String get fndConflict => 'ஆவணத்தில் முரண்பட்ட அறிவுரைகள்';

  @override
  String get fndHistorical => 'முன்பு எடுத்த மருந்தாகக் குறிப்பிடப்பட்டுள்ளது';

  @override
  String get fndDiscontinued =>
      'ஆவணத்தில் நிறுத்தப்பட்டதாகக் குறிக்கப்பட்டுள்ளது';

  @override
  String get fndPastNote =>
      'இந்த மருந்து தற்போதைய பரிந்துரையாக அல்ல, முன்பு எடுத்தது அல்லது நிறுத்தப்பட்டது எனக் குறிப்பிடப்பட்டுள்ளது. எனவே இதிலிருந்து நினைவூட்டல் அமைக்க முடியாது. இதை நிராகரிக்கலாம்.';

  @override
  String get fndFieldName => 'மருந்தின் பெயர்';

  @override
  String get fndFieldStrength => 'வலிமை';

  @override
  String get fndFieldDose => 'அளவு';

  @override
  String get fndFieldFrequency => 'எத்தனை முறை';

  @override
  String get fndFieldDuration => 'எத்தனை நாள் (விருப்பத்தேர்வு)';

  @override
  String get fndDurationOptional => 'எழுதப்படவில்லை என்றால் காலியாக விடவும்';

  @override
  String get fndStrengthOptional =>
      'விருப்பத்தேர்வு. எழுதப்படவில்லை என்றால் காலியாக விடவும்.';

  @override
  String get fndRequired => 'தேவை';

  @override
  String get fndStartDate => 'தொடங்கும் தேதி';

  @override
  String get fndChooseStart =>
      'எப்போது தொடங்குவது என்று தேர்வு செய்யவும் (தேவை)';

  @override
  String get fndFillRequired =>
      'நினைவூட்டலை அமைக்க, மருந்தின் பெயர், எத்தனை முறை என்பதை நிரப்பி, தொடங்கும் தேதியைத் தேர்வு செய்து, மேலே உள்ள பெட்டியைக் குறிக்கவும்.';

  @override
  String get fndCheckedAll =>
      'மேலே உள்ள எல்லா விவரங்களையும் மூல மருந்துச்சீட்டுடன் சரிபார்த்தேன்.';

  @override
  String get fndCheckedAllUnverified =>
      'கையெழுத்து அல்லது தெளிவில்லாத எழுத்திலிருந்து படிக்கப்பட்டது: மூல ஆவணத்தில் சரிபார்த்து இந்தப் பெட்டியைக் குறிக்கும் வரை இது சரிபார்க்கப்படாததாகவே இருக்கும்.';

  @override
  String get fndSectionSource => 'மூல ஆவணம்';

  @override
  String get fndSectionRead => 'AI படித்தது';

  @override
  String get fndSectionReminder => 'நினைவூட்டல் விவரங்கள்';

  @override
  String fndSourceTitle(String type, String date) {
    return '$type · $date';
  }

  @override
  String fndOwnerAndPage(String owner, int page) {
    return '$owner · பக்கம் $page';
  }

  @override
  String get fndViewOriginal => 'அசலைப் பார்';

  @override
  String fndViewOriginalPage(int page) {
    return 'அசலைப் பார் (பக்கம் $page)';
  }

  @override
  String get fndWrittenOnPrescription => 'மருந்துச்சீட்டில் எழுதப்பட்டது';

  @override
  String get fndFieldNameRequired => 'மருந்தின் பெயர் (கட்டாயம்)';

  @override
  String get fndFieldStrengthOptional => 'வலிமை (விருப்பத்தேர்வு)';

  @override
  String get fndFieldDoseRequired => 'அளவு (கட்டாயம்)';

  @override
  String get fndFieldDoseOptional => 'மருந்து அளவு (விருப்பப்பட்டால்)';

  @override
  String get fndFieldFrequencyRequired => 'எத்தனை முறை (கட்டாயம்)';

  @override
  String get fndFieldDurationShort => 'எத்தனை நாள்';

  @override
  String get fndStartDateRequired => 'தொடங்கும் தேதி (கட்டாயம்)';

  @override
  String get fndChooseDate => 'தேதியைத் தேர்ந்தெடுங்கள்';

  @override
  String get fndCheckedAllHint =>
      'குறிப்பதற்கு முன் ஒவ்வொரு விவரத்தையும் மூல ஆவணத்துடன் ஒப்பிடவும்.';

  @override
  String fndCheckedFields(String fields) {
    return 'சரிபார்த்தவை: $fields';
  }

  @override
  String get fndNotWritten => 'எழுதப்படவில்லை';

  @override
  String get fndMatchesOriginal => 'மூல ஆவணத்துடன் இதைச் சரிபார்த்தேன்';

  @override
  String get fndCheckAllFirst =>
      'நினைவூட்டல் அமைப்பதற்கு முன் ஒவ்வொரு விவரத்தையும் மூல ஆவணத்துடன் சரிபார்க்கவும்.';

  @override
  String fndOldDocument(String date) {
    return 'இந்தப் பரிந்துரை $date தேதியிட்டது — இது இன்னும் நடைமுறையில் உள்ளதா?';
  }

  @override
  String get fndStillCurrent => 'ஆம், இதை இப்போது எடுக்க வேண்டும்';

  @override
  String get fndOwnerFirst => 'முதலில் இது யாருடைய பதிவு என உறுதிசெய்யவும்';

  @override
  String get fndSetUpReminder => 'மருந்து நினைவூட்டல் அமை';

  @override
  String get fndDismiss => 'நீக்கு';

  @override
  String get fndDismissed => 'நிராகரிக்கப்பட்டது';

  @override
  String get fndReminderSet => 'மருந்து நினைவூட்டல் அமைக்கப்பட்டது';

  @override
  String get fndMedicineTitle => 'மருந்தைச் சரிபார்';

  @override
  String get fndFollowUpTitle => 'மறு வருகையைச் சரிபார்';

  @override
  String get fndFollowUpLabel => 'மறு வருகை';

  @override
  String fndFollowUpExplicit(String date) {
    return 'எழுதப்பட்ட தேதி: $date';
  }

  @override
  String fndFollowUpRelative(String timing) {
    return 'எழுதப்பட்ட காலம்: $timing';
  }

  @override
  String get fndFollowUpNoDate => 'தேதி இல்லாமல் மறு வருகை எழுதப்பட்டுள்ளது';

  @override
  String get fndFollowUpUnclear =>
      'தேதி அல்லது காலத்தைத் தெளிவாகப் படிக்க முடியவில்லை';

  @override
  String get fndPickDateNote =>
      'தேதி எழுதப்படவில்லை. அடுத்த படியில் நீங்கள் தேதியைத் தேர்வுசெய்வீர்கள்.';

  @override
  String get fndFieldDoctor => 'டாக்டர்';

  @override
  String get fndFieldDepartment => 'பிரிவு';

  @override
  String get fndFieldHospital => 'மருத்துவமனை அல்லது கிளினிக்';

  @override
  String get fndFieldInstructions => 'அறிவுரைகள்';

  @override
  String get fndScheduleVisit => 'சந்திப்பை அமை';

  @override
  String get fndScheduled => 'சந்திப்பு அமைக்கப்பட்டது';

  @override
  String get fndSaveFailed =>
      'சேமிக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get fndAiExtracted => 'AI எடுத்தது · சரிபார்க்கப்படவில்லை';

  @override
  String get fndNotExtracted => 'எடுக்கப்படவில்லை';

  @override
  String fndNotExtractedFields(String fields) {
    return 'எடுக்கப்படவில்லை: $fields';
  }

  @override
  String get fndNoDetailsExtracted => 'விவரங்கள் எடுக்கப்படவில்லை';

  @override
  String get fndStatusVerified => 'சரிபார்க்கப்பட்டது';

  @override
  String get fndStatusNeedsReview => 'சரிபார்க்க வேண்டும்';

  @override
  String get fndStatusMismatch => 'பொருந்தவில்லை';

  @override
  String get fndOpensCheck => 'மருந்தைச் சரிபார்க்கும் திரையைத் திறக்கும்';

  @override
  String get fndNameCheck => 'பெயர் சரிபார்ப்பு';

  @override
  String get fndNameChecking => 'பெயரை ஆன்லைனில் சரிபார்க்கிறது…';

  @override
  String fndNameFound(String name) {
    return 'ஆன்லைனில் கிடைத்தது: $name';
  }

  @override
  String fndNameFoundGeneric(String name, String generic) {
    return 'ஆன்லைனில் கிடைத்தது: $name ($generic)';
  }

  @override
  String fndNameDidYouMean(String name) {
    return '$name என்பதா?';
  }

  @override
  String get fndNameUseSuggestion => 'இந்தப் பெயரைப் பயன்படுத்து';

  @override
  String get fndNameNotFound =>
      'ஆன்லைனில் கிடைக்கவில்லை — மூல ஆவணத்துடன் எழுத்துக்கூட்டலைச் சரிபார்க்கவும்';

  @override
  String get fndNameUnclear => 'பெயரை ஆன்லைனில் சரிபார்க்க முடியவில்லை';

  @override
  String get fndNameHintOnly =>
      'இது ஒரு குறிப்பு மட்டுமே. மூல ஆவணத்தைச் சரிபார்த்து கீழே உள்ள பெட்டியைக் குறிக்கவும்.';

  @override
  String fndNameOpenSource(String site) {
    return '$site தளத்தைத் திற';
  }

  @override
  String dsPrompt(String date) {
    return 'தேதி உறுதிசெய்யப்படவில்லை — $date தானா?';
  }

  @override
  String dsWritten(String text) {
    return 'ஆவணத்தில் எழுதப்பட்டது: “$text”';
  }

  @override
  String dsWrittenByHand(String text) {
    return 'ஆவணத்தில் கையால் எழுதப்பட்டது: “$text”';
  }

  @override
  String get dsYes => 'ஆம்';

  @override
  String dsYesSemantics(String date) {
    return 'ஆம், தேதி $date';
  }

  @override
  String get dsChange => 'மாற்று';

  @override
  String get dsNotKnown => 'தெரியாது';

  @override
  String get dsPickTitle => 'இந்த ஆவணத்தின் தேதி';

  @override
  String get dsSaved => 'தேதி சேமிக்கப்பட்டது';

  @override
  String get dsKeptUnknown => '“தேதி தெரியவில்லை” என்றே வைக்கப்பட்டது';

  @override
  String get dsSaveFailed =>
      'சேமிக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get navToday => 'இன்று';

  @override
  String get navRecords => 'பதிவுகள்';

  @override
  String get navReminders => 'நினைவூட்டல்';

  @override
  String get navMore => 'மேலும்';

  @override
  String get moreTitle => 'மேலும்';

  @override
  String get moreTrends => 'உடல்நலம்';

  @override
  String get moreAppointments => 'வருகை அட்டவணை';

  @override
  String get moreMedicineHistory => 'மருந்து வரலாறு';

  @override
  String get moreEmergencyCard => 'அவசர அட்டை';

  @override
  String get moreShareWithDoctor => 'டாக்டரிடம் பகிர்';

  @override
  String get recordsScreenTitle => 'பதிவுகள்';

  @override
  String idNameOnDocument(String name) {
    return 'ஆவணத்தில் உள்ள பெயர்: $name';
  }

  @override
  String idSelectedPerson(String name) {
    return 'தேர்ந்தெடுத்தவர்: $name';
  }

  @override
  String get idMatchesProfile => 'சுயவிவரப் பெயருடன் பொருந்துகிறது';

  @override
  String get idMismatchTitle => 'நோயாளியின் பெயர் பொருந்தவில்லை';

  @override
  String get idMismatchBody =>
      'இந்த ஆவணம் வேறொருவருடையதாகத் தெரிகிறது. சேமிப்பதற்கு முன் சரியான குடும்ப உறுப்பினரைத் தேர்ந்தெடுங்கள்.';

  @override
  String get idChooseAnother => 'வேறு குடும்ப உறுப்பினருக்கு ஒதுக்கு';

  @override
  String get idCancelImport => 'சேர்ப்பதை ரத்து செய்';

  @override
  String idConfirmDespite(String name) {
    return 'பெயர் வேறுபட்டாலும் $name அவர்களுக்கே வைத்திரு';
  }

  @override
  String idMoveAnyway(String name) {
    return 'பெயர் வேறுபட்டாலும் $name அவர்களுக்கு நகர்த்து';
  }

  @override
  String idConfirmTitle(String name) {
    return '$name பெயரில் சேமிக்கவா?';
  }

  @override
  String idConfirmBody(String docName, String name) {
    return 'ஆவணத்தில் உள்ள பெயர் ($docName) $name அவர்களின் சுயவிவரத்தில் உள்ள பெயரிலிருந்து வேறுபடுகிறது. இது $name அவர்களின் பதிவு என்று உறுதியாகத் தெரிந்தால் மட்டுமே தொடருங்கள் (எ.கா. மருத்துவமனை பெயரை வேறு விதமாக எழுதியிருந்தால்).';
  }

  @override
  String idConfirmYes(String name) {
    return 'ஆம், இது $name அவர்களின் பதிவு';
  }

  @override
  String idConfirmedDespite(String name) {
    return 'இது $name அவர்களின் பதிவு என்று நீங்கள் உறுதிசெய்தீர்கள்.';
  }

  @override
  String get idNotFoundTitle => 'ஆவணத்தில் நோயாளியின் பெயர் இல்லை';

  @override
  String get idUnclearTitle =>
      'நோயாளியின் பெயரைத் தெளிவாகப் படிக்க முடியவில்லை';

  @override
  String idReadAs(String name) {
    return 'படித்தது: $name';
  }

  @override
  String get idCheckPersonHint =>
      'சேமிப்பதற்கு முன் இந்தப் பதிவு சரியான நபருடையதா என்று பாருங்கள்.';

  @override
  String idThisIsFor(String name) {
    return 'இது $name அவர்களுக்கானது';
  }

  @override
  String idConfirmedFor(String name) {
    return 'உறுதிசெய்யப்பட்டது: இந்தப் பதிவு $name அவர்களுக்கானது.';
  }

  @override
  String get idSaveBlocked =>
      'சேமிப்பதற்கு முன் இது யாருடைய பதிவு என்று உறுதிசெய்யுங்கள்.';

  @override
  String get idNameMatches => 'பெயர் பொருந்துகிறது';

  @override
  String idMoveBody(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count பதிவுகளில் உள்ள பெயர்கள் $name அவர்களின் சுயவிவரப் பெயரிலிருந்து வேறுபடுகின்றன.',
      one:
          'இந்தப் பதிவில் உள்ள பெயர் $name அவர்களின் சுயவிவரப் பெயரிலிருந்து வேறுபடுகிறது.',
    );
    return '$_temp0';
  }

  @override
  String idBelongsTo(String docPerson, String person) {
    return 'இந்த ஆவணம் $docPerson அவர்களுடையதாகத் தெரிகிறது, ஆனால் நீங்கள் $person அவர்களின் பதிவுகளைப் பார்க்கிறீர்கள்.';
  }

  @override
  String idSwitchTo(String name) {
    return '$name அவர்களுக்கு மாற்று';
  }

  @override
  String get idSeveralMatch =>
      'இந்த ஆவணத்தில் உள்ள பெயர் ஒன்றுக்கு மேற்பட்ட குடும்ப உறுப்பினர்களுடன் பொருந்துகிறது. இது யாருடையது என்று தேர்ந்தெடுங்கள்.';

  @override
  String get dupAlreadySavedTitle => 'ஏற்கெனவே சேமிக்கப்பட்டுள்ளது';

  @override
  String dupAlreadySavedFor(String name) {
    return 'இந்தக் கோப்பு ஏற்கெனவே $name அவர்களுக்குச் சேமிக்கப்பட்டுள்ளது.';
  }

  @override
  String get dupOpenExisting => 'ஏற்கெனவே உள்ள பதிவைத் திற';

  @override
  String dupSavedForOther(String name) {
    return 'இதே கோப்பு ஏற்கெனவே $name அவர்களுக்குச் சேமிக்கப்பட்டுள்ளது. இதை வேறொருவருக்குச் சேமிப்பது தவறாக இருக்கலாம் (எ.கா. தவறான உரையாடலில் பகிரப்பட்ட கோப்பு).';
  }

  @override
  String get dupNearTitle => 'ஏற்கெனவே சேமித்த ஆவணமாக இருக்கலாம்';

  @override
  String dupNearBody(String date, String title) {
    return 'இது $date அன்று நீங்கள் ஏற்கெனவே சேமித்த ஆவணம் ($title) போலத் தெரிகிறது.';
  }

  @override
  String get dupSaveAnyway => 'இருந்தாலும் சேமி';

  @override
  String idAutoAssigned(String name, String docName) {
    return '$name அவர்களுக்குச் சேர்க்கப்பட்டது — ஆவணத்தில் உள்ள பெயர்: $docName';
  }

  @override
  String idAutoUnassigned(String docName) {
    return 'ஒதுக்கப்படாதவையில் சேமிக்கப்படுகிறது — நோயாளி உறுதிசெய்யப்படவில்லை (ஆவணத்தில் உள்ள பெயர்: $docName)';
  }

  @override
  String get idAutoUnassignedNoName =>
      'ஒதுக்கப்படாதவையில் சேமிக்கப்படுகிறது — நோயாளி உறுதிசெய்யப்படவில்லை (பெயர் கிடைக்கவில்லை)';

  @override
  String get idChoosePerson => 'நபரைத் தேர்ந்தெடு';

  @override
  String get idPatientNotConfirmed => 'நோயாளி உறுதிசெய்யப்படவில்லை';

  @override
  String idOwnerConfirmQuestion(String docName, String member) {
    return 'இந்த ரிப்போர்ட் $docName அவர்களுக்கானது. இதை $member அவர்களின் பதிவுகளில் சேமிக்கவா?';
  }

  @override
  String idOwnerConfirmYes(String name) {
    return 'ஆம், $name';
  }

  @override
  String get idOwnerChooseAnother => 'வேறு நபரைத் தேர்ந்தெடு';

  @override
  String get idOwnerConfirmNeeded =>
      'இந்தப் பதிவு யாருக்கானது என்று உறுதிசெய்யுங்கள்';

  @override
  String get idConfirmOwner => 'இது யாருடைய பதிவு என உறுதிசெய்யவும்';

  @override
  String idDocumentSays(String name) {
    return 'ஆவணத்தில் உள்ள பெயர்: $name';
  }

  @override
  String get idLeaveUnassigned => 'ஒதுக்காமல் விடு';

  @override
  String idOwnerMismatchFlag(String name) {
    return 'ஆவணத்தில் உள்ள பெயர் $name அவர்களுடன் பொருந்தவில்லை — சரிபார்க்கவும்';
  }

  @override
  String get idOwnerNameFound =>
      'இந்த ஆவணத்தில் நோயாளியின் பெயர் உள்ளது. நீங்கள் உறுதிசெய்யும் வரை எதுவும் ஒதுக்கப்படாது.';

  @override
  String get idKeptUnassigned => 'ஒதுக்கப்படாதவை பகுதியிலேயே வைக்கப்பட்டது';

  @override
  String get idMovedToUnassigned => 'ஒதுக்கப்படாதவை பகுதிக்கு நகர்த்தப்பட்டது';

  @override
  String get foSavedUnassigned =>
      'ஒதுக்கப்படாதவை பகுதியில் சேமிக்கப்பட்டது. படிக்கப்பட்ட பிறகு, இது யாருடைய பதிவு என உறுதிசெய்யக் கேட்கப்படும்.';

  @override
  String get medDoseStatusTaken => 'எடுக்கப்பட்டது';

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
  String medDoseChartSummary(int days, int taken, int missed) {
    return 'கடந்த $days நாட்கள்: $taken எடுக்கப்பட்டது, $missed தவறியது';
  }

  @override
  String medTakenOfTotal(int taken, int total) {
    return '$total-இல் $taken எடுக்கப்பட்டது';
  }

  @override
  String medWeekCountsLine(String week, int taken, int total) {
    return '$week தொடங்கும் வாரம்: $total-இல் $taken';
  }

  @override
  String medNoMissedInLastDays(int days) {
    return 'கடந்த $days நாட்களில் தவறிய டோஸ் எதுவும் இல்லை.';
  }

  @override
  String get medReminderKindFollowUp => 'சந்திப்பு';

  @override
  String get medReminderKindRepeatTest => 'லேப் பரிசோதனை';

  @override
  String get medReminderKindCustom => 'மற்றவை';

  @override
  String get medNotifMedicineTitle => 'மருந்து நினைவூட்டல்';

  @override
  String get medNotifHiddenMedicineBody =>
      'மருந்து எடுக்கும் நேரம். எந்த மருந்து என்று பார்க்க ஆப்பைத் திறங்கள்.';

  @override
  String get medNotifReminderTitle => 'உடல்நல நினைவூட்டல்';

  @override
  String get medNotifHiddenReminderBody =>
      'உங்களுக்கு ஒரு நினைவூட்டல் உள்ளது. பார்க்க ஆப்பைத் திறங்கள்.';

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
          'இன்று $count டோஸ் எடுத்ததாகக் குறிக்கப்படவில்லை. எவை என்று பார்க்க ஆப்பைத் திறங்கள்.',
      one: 'இன்று 1 டோஸ் எடுத்ததாகக் குறிக்கப்படவில்லை. எது என்று பார்க்க ஆப்பைத் திறங்கள்.',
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
    return '$time மணிக்கு எடுக்கப்பட்டது';
  }

  @override
  String medDueAt(String time) {
    return '$time மணிக்கு எடுக்க வேண்டும்';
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
      'மருந்து எடுக்கும் நேரத்தில் நினைவூட்டல் பெற, ஒரு மருந்தைச் சேருங்கள்.';

  @override
  String get medNoRemindersSetUpHint =>
      'கீழே சமீபத்தில் எழுதப்பட்ட மருந்தில் “நினைவூட்டல் அமை” என்பதைத் தட்டுங்கள், அல்லது நீங்களே ஒன்றைச் சேருங்கள்.';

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
  String get medCourseFinishedQuestion => 'மருந்து முடிந்ததா?';

  @override
  String medCourseFinishedMessage(String name) {
    return '$name-க்கான நினைவூட்டல்கள் நிற்கும். இது \"முடிந்தவை\" பகுதிக்குச் செல்லும்.';
  }

  @override
  String get medCourseFinished => 'மருந்து முடிந்தது';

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
  String medPlanTimesADay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'தினமும் $count முறை',
      one: 'தினமும் ஒரு முறை',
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
  String get medDoseAdherence => 'டோஸ் எடுத்த விகிதம்';

  @override
  String medMissedRule(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other:
          'குறித்த நேரத்திலிருந்து $hours மணி நேரத்துக்குள் உறுதிசெய்யப்படாத டோஸ் தவறியதாகக் குறிக்கப்படும்.',
      one: 'குறித்த நேரத்திலிருந்து 1 மணி நேரத்துக்குள் உறுதிசெய்யப்படாத டோஸ் தவறியதாகக் குறிக்கப்படும்.',
    );
    return '$_temp0';
  }

  @override
  String medDoseCountPill(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count டோஸ்கள்',
      one: '1 டோஸ்',
    );
    return '$_temp0';
  }

  @override
  String medNoDosesDueLastDays(int days) {
    return 'கடந்த $days நாட்களில் எந்த டோஸும் வரவில்லை';
  }

  @override
  String get medDoseTrackingError => 'டோஸ் பதிவுகளை ஏற்ற முடியவில்லை';

  @override
  String get medDoseTrackingLoading => 'ஏற்றுகிறது…';

  @override
  String get medDoseHistoryHint =>
      'ஒவ்வொரு மருந்தின் எடுத்த மற்றும் தவிர்த்த டோஸ்கள்';

  @override
  String medStartedOn(String date) {
    return '$date முதல்';
  }

  @override
  String medEndsOn(String date) {
    return '$date வரை';
  }

  @override
  String get medStatusActive => 'செயலில்';

  @override
  String get medStatusPaused => 'நிறுத்திவைக்கப்பட்டது';

  @override
  String get medViewPdf => 'அசலைப் பார்';

  @override
  String medSourcePage(int page) {
    return 'பக்கம் $page';
  }

  @override
  String get medDoseTrackingSection => 'டோஸ் கண்காணிப்பு';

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
      'இங்கே ஒன்றைச் சேருங்கள். அடுத்த வருகைத் தேதி அல்லது பரிசோதனை முடிவுகள் உள்ள பதிவிலிருந்தும் சேர்க்கலாம்.';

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
      other: '$months மாதம் கழித்து',
      one: '1 மாதம் கழித்து',
    );
    return '$_temp0';
  }

  @override
  String get medRepeatTestNote =>
      'எப்போது நினைவூட்ட வேண்டும் என்று தேர்ந்தெடுங்கள். இந்தப் பரிசோதனையை எப்போது மீண்டும் செய்ய வேண்டும் என்று உங்கள் டாக்டரிடம் கேளுங்கள்.';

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
      'இனி வரும் ஒரு தேதியையும் நேரத்தையும் தேர்ந்தெடுங்கள்.';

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
  String get medDoseOptional => 'மருந்து அளவு (விருப்பப்பட்டால்)';

  @override
  String get medDoseHint => 'எ.கா. 1 மாத்திரை';

  @override
  String get medInstructionsOptional => 'அறிவுரைகள் (விருப்பப்பட்டால்)';

  @override
  String get medInstructionsHint => 'எ.கா. சாப்பாட்டுக்குப் பின்';

  @override
  String get medPlanOnlyWhenNeeded => 'தேவைப்படும்போது மட்டும் (SOS)';

  @override
  String get medOnlyWhenNeededSubtitle =>
      'நினைவூட்டல் இல்லை; மருந்து “தேவைப்படும்போது” என்று காட்டப்படும்.';

  @override
  String get medReminderTimesSuggested => 'நினைவூட்டல் நேரங்கள் (பரிந்துரை)';

  @override
  String get medReminderTimes => 'நினைவூட்டல் நேரங்கள்';

  @override
  String get medNoTimesYet =>
      'இன்னும் நேரம் இல்லை. நினைவூட்டல் பெற, இந்த மருந்தை எடுக்கும் நேரங்களைச் சேருங்கள்.';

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
    return '$week தொடங்கும் வாரம்: ';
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
  String medPlanUntilDate(String date) {
    return '$date வரை';
  }

  @override
  String get medTimesNotClear =>
      'மருந்துச் சீட்டில் நேரங்கள் தெளிவாக இல்லை. “நேரம் அமை” என்பதைத் தட்டுங்கள்.';

  @override
  String get medFollowUp => 'மறு வருகை';

  @override
  String get medSetRemindersTitle => 'நினைவூட்டல் அமை';

  @override
  String get medFoundInRecordReminders =>
      'இந்தப் பதிவில் கிடைத்தவை. வேண்டாதவற்றின் டிக்கை எடுத்துவிடுங்கள்; மாற்ற, அதைத் தட்டுங்கள்.';

  @override
  String get medFoundInRecordFollowUp =>
      'இந்தப் பதிவில் கிடைத்தது. இதற்கு ஒரு வருகையை அமைக்கலாம்.';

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
  String get medScheduleAppointment => 'வருகையை அமை';

  @override
  String get medSetTimes => 'நேரம் அமை';

  @override
  String get medStatTaken => 'எடுத்தவை';

  @override
  String get medStatMissed => 'தவறியவை';

  @override
  String get medStillDue => 'இன்னும் எடுக்க வேண்டியவை';

  @override
  String medShowMoreCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'மேலும் $count காட்டு',
      one: 'மேலும் 1 காட்டு',
    );
    return '$_temp0';
  }

  @override
  String get medShowFewer => 'குறைவாகக் காட்டு';

  @override
  String get medDayDetailsHint => 'இந்த நாளின் டோஸ்களைக் காட்டு';

  @override
  String get medWhenTakeIt => 'எப்போது எடுக்கிறீர்கள்?';

  @override
  String medSlotTileSemantics(String part, String time) {
    return '$part, $time';
  }

  @override
  String medChangeSlotTime(String part, String time) {
    return '$part நேரத்தை மாற்று, $time';
  }

  @override
  String medTimesSummary(String times) {
    return '$times மணிக்கு நினைவூட்டல்கள்';
  }

  @override
  String medTimesSummaryDetails(String times, String details) {
    return '$times மணிக்கு நினைவூட்டல்கள் ($details)';
  }

  @override
  String get medNoTimesChosenHint =>
      'குறைந்தது ஒரு நேரத்தைத் தேர்வு செய்யுங்கள், அல்லது “தேவைப்படும்போது மட்டும் (SOS)” என்பதை இயக்குங்கள்.';

  @override
  String get medOtherTime => 'வேறு நேரம்…';

  @override
  String get medOtherTimesLabel => 'வேறு நேரங்கள்';

  @override
  String get medAmountEachTime => 'ஒவ்வொரு முறையும் அளவு (விருப்பப்பட்டால்)';

  @override
  String get medFoodQuestion => 'சாப்பாடு';

  @override
  String get medFoodNoMatter => 'முக்கியமில்லை';

  @override
  String get medUsualTimesTitle => 'வழக்கமான நேரங்கள்';

  @override
  String get medUsualTimesSubtitle =>
      'புதிய மருந்தை அமைக்கும்போது இவை பயன்படும். ஏற்கெனவே சேமித்த மருந்துகளின் நேரங்கள் மாறாது.';

  @override
  String medUsualTimeOutOfRange(String part, String from, String to) {
    return '$part நேரம் $from முதல் $to வரை இருக்க வேண்டும்.';
  }

  @override
  String medUsualTimeSaved(String part, String time) {
    return '$part: $time. புதிய மருந்துகளுக்கு இந்த நேரம் பயன்படும்.';
  }

  @override
  String medNotifMedicineTitleAt(String time) {
    return 'மருந்து நினைவூட்டல் · $time';
  }

  @override
  String medChooseTimeFor(String part) {
    return '$part நேரத்தைத் தேர்ந்தெடுங்கள்';
  }

  @override
  String get medTapToChooseTime => 'நேரம் தேர்ந்தெடுக்கத் தட்டுங்கள்';

  @override
  String get medTimeNeeded => 'நேரத்தைத் தேர்ந்தெடுங்கள்';

  @override
  String medPendingTimesHint(String parts) {
    return 'மருந்துச் சீட்டில் $parts என்று உள்ளது. ஒவ்வொன்றையும் தட்டி சரியான நேரத்தைத் தேர்ந்தெடுங்கள்.';
  }

  @override
  String get medReminderKindDocument => 'ஆவணம்';

  @override
  String get medNotifActionSnooze => '1 மணி நேரம் தள்ளிவை';

  @override
  String get medReminderDateMissing => 'கெடு தேதியைத் தேர்ந்தெடுங்கள்.';

  @override
  String get medReminderPastDateError =>
      'இன்று அல்லது அதற்குப் பிறகு வரும் தேதியைத் தேர்ந்தெடுங்கள்.';

  @override
  String medReminderTooLong(int max) {
    return '$max எழுத்துகளுக்குள் எழுதுங்கள்.';
  }

  @override
  String get medRemindersViewGeneral => 'பொது';

  @override
  String get medNewReminder => 'புதிய நினைவூட்டல்';

  @override
  String get medEditReminder => 'நினைவூட்டலைத் திருத்து';

  @override
  String get medReminderTitleField => 'தலைப்பு';

  @override
  String get medReminderDescriptionField => 'விவரம் (விருப்பப்பட்டால்)';

  @override
  String get medReminderCategory => 'வகை';

  @override
  String get medDueDate => 'கெடு தேதி';

  @override
  String get medChooseADate => 'தேதியைத் தேர்ந்தெடுங்கள்';

  @override
  String get medNoTimeSet => 'நேரம் அமைக்கவில்லை';

  @override
  String get medTimeOptional => 'நேரம் (விருப்பப்பட்டால்)';

  @override
  String get medSetTime => 'நேரம் அமை';

  @override
  String get medUntimedNoAlertHint =>
      'நேரம் இல்லையென்றால், அமைப்புகளில் நேரம் இல்லாத நினைவூட்டல்களுக்கான அறிவிப்பு நேரத்தைத் தேர்ந்தெடுக்கும் வரை அறிவிப்பு வராது.';

  @override
  String medUntimedAlertHint(String time) {
    return 'நேரம் இல்லையென்றால், கெடு தேதியன்று $time-க்கு அறிவிப்பு வரும்.';
  }

  @override
  String get medReminderFor => 'யாருக்கு';

  @override
  String get medReminderHospital =>
      'மருத்துவமனை அல்லது கிளினிக் (விருப்பப்பட்டால்)';

  @override
  String get medNotChosen => 'தேர்ந்தெடுக்கவில்லை';

  @override
  String get medReminderCompleted => 'முடிக்கப்பட்டது';

  @override
  String get medSnooze => 'தள்ளிவை';

  @override
  String get medSnoozeTitle => 'எப்போது வரை தள்ளிவைக்க';

  @override
  String get medSnoozeOneHour => '1 மணி நேரம்';

  @override
  String get medSnoozeTomorrow => 'நாளை';

  @override
  String get medSnoozePick => 'நேரத்தைத் தேர்ந்தெடு';

  @override
  String get medSnoozeNeedsSetting =>
      'முதலில் அமைப்புகளில் நேரம் இல்லாத நினைவூட்டல்களுக்கான அறிவிப்பு நேரத்தைத் தேர்ந்தெடுங்கள்.';

  @override
  String medSnoozedUntil(String when) {
    return '$when வரை தள்ளிவைக்கப்பட்டது';
  }

  @override
  String get medSnoozePastError => 'இனி வரும் ஒரு நேரத்தைத் தேர்ந்தெடுங்கள்.';

  @override
  String get medUntimedAlertTitle =>
      'நேரம் இல்லாத நினைவூட்டல்களுக்கான அறிவிப்பு நேரம்';

  @override
  String get medUntimedAlertNotSet =>
      'அமைக்கவில்லை: நேரம் இல்லாத நினைவூட்டல்களுக்கு அறிவிப்பு வராது.';

  @override
  String medUntimedAlertSetTo(String time) {
    return 'கெடு தேதியன்று $time.';
  }

  @override
  String dhDayCounts(int taken, int missed) {
    return '$taken எடுத்தது · $missed தவறியது';
  }

  @override
  String get sumIntro =>
      'MedRecords-இல் சேமித்த பதிவுகளிலிருந்து தயாரிக்கப்பட்டது. மதிப்புகள் அசல் ரிப்போர்ட்டுகளிலிருந்து நகலெடுக்கப்பட்டவை; விவரங்களுக்கு அசல்களைப் பாருங்கள்.';

  @override
  String get sumDisclaimer =>
      'இது மருத்துவ ஆலோசனை அல்ல. முடிவுகளைப் பற்றி உங்கள் டாக்டரிடம் பேசுங்கள்.';

  @override
  String get sumDateNotWritten => 'தேதி எழுதப்படவில்லை';

  @override
  String sumGeneratedOn(String date) {
    return 'தயாரித்த நாள்: $date';
  }

  @override
  String sumWrittenUndated(String value) {
    return '$value (தேதி இல்லாத ஆவணத்தில் எழுதியபடி)';
  }

  @override
  String sumWrittenOn(String value, String date) {
    return '$value ($date அன்று எழுதியபடி)';
  }

  @override
  String sumPrescribedOn(String date) {
    return '$date அன்று எழுதியபடி';
  }

  @override
  String sumPrescribedOnBy(String date, String doctor) {
    return '$date அன்று $doctor எழுதியபடி';
  }

  @override
  String sumCountTestResults(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n பரிசோதனை முடிவுகள்',
      one: '1 பரிசோதனை முடிவு',
    );
    return '$_temp0';
  }

  @override
  String sumCountMedicines(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n மருந்துகள்',
      one: '1 மருந்து',
    );
    return '$_temp0';
  }

  @override
  String sumCountDiagnoses(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n நோயறிதல்கள்',
      one: '1 நோயறிதல்',
    );
    return '$_temp0';
  }

  @override
  String sumCountDocuments(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ஆவணங்கள்',
      one: '1 ஆவணம்',
    );
    return '$_temp0';
  }

  @override
  String sumCountRecords(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n பதிவுகள்',
      one: '1 பதிவு',
    );
    return '$_temp0';
  }

  @override
  String sumIncludedNote(
    String tests,
    String medicines,
    int days,
    String diagnoses,
    String documents,
  ) {
    return 'PDF-இல் இருப்பவை: எழுதியபடி நோயாளி விவரங்கள், $tests, கடந்த $days நாட்களில் எழுதப்பட்ட $medicines, ஆவணங்களில் எழுதிய $diagnoses, மற்றும் $documents பட்டியல். அசல் கோப்புகள் இணைக்கப்படாது.';
  }

  @override
  String get sumItemPatient => 'எழுதியபடி நோயாளி விவரங்கள்';

  @override
  String sumItemMedicines(String medicines, int days) {
    return 'கடந்த $days நாட்களில் எழுதப்பட்ட $medicines';
  }

  @override
  String sumItemRecords(String records) {
    return '$records — பட்டியல்';
  }

  @override
  String sumUndatedLab(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          '$n ரிப்போர்ட்டுகளில் முடிவுகள் உள்ளன, ஆனால் தேதி இல்லை; எனவே அவற்றின் மதிப்புகள் இந்த அட்டவணையில் இல்லை. “சேர்க்கப்பட்ட ஆவணங்கள்” பகுதியைப் பாருங்கள்.',
      one: '1 ரிப்போர்ட்டில் முடிவுகள் உள்ளன, ஆனால் தேதி இல்லை; எனவே அதன் மதிப்புகள் இந்த அட்டவணையில் இல்லை. “சேர்க்கப்பட்ட ஆவணங்கள்” பகுதியைப் பாருங்கள்.',
    );
    return '$_temp0';
  }

  @override
  String sumUndatedRx(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n மருந்துச் சீட்டுகளில் தேதி இல்லை; அவை இங்கே காட்டப்படவில்லை.',
      one: '1 மருந்துச் சீட்டில் தேதி இல்லை; அது இங்கே காட்டப்படவில்லை.',
    );
    return '$_temp0';
  }

  @override
  String sumMissedLine(String name, int missed, int total) {
    return '$name: $total டோஸில் $missed தவறியது';
  }

  @override
  String get sumMissedHeading => 'மருந்து வாரியாகத் தவறிய டோஸ்';

  @override
  String get sumDoseSourceNote =>
      'ஆப்பின் மருந்து நினைவூட்டல்களில் குறித்த டோஸ்களிலிருந்து கணக்கிடப்பட்டது. நேரத்திலிருந்து 2 மணி நேரத்திற்குள் குறிக்காத டோஸ் தவறியதாகக் கணக்கிடப்படும்.';

  @override
  String get sumFlagHigh => 'அதிகம்';

  @override
  String get sumFlagLow => 'குறைவு';

  @override
  String get sumUnassignedRecords => 'ஒதுக்கப்படாத பதிவுகள்';

  @override
  String get sumAllRecords => 'எல்லாப் பதிவுகளும்';

  @override
  String sumTitle(String name) {
    return 'உடல்நலச் சுருக்கம் — $name';
  }

  @override
  String get sumHealthSummary => 'உடல்நலச் சுருக்கம்';

  @override
  String get sumWhoFor => 'இந்தச் சுருக்கம் யாருக்கு?';

  @override
  String get sumPreviewFirst =>
      'எதையும் பகிர்வதற்கு முன் ஒரு முன்னோட்டம் காட்டப்படும்.';

  @override
  String get sumPdfFailed =>
      'PDF உருவாக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get sumLoadError => 'உங்கள் பதிவுகளைக் காட்ட முடியவில்லை.';

  @override
  String sumNoRecordsFor(String name) {
    return '$name-க்கு பதிவுகள் இல்லை';
  }

  @override
  String sumNoRecordsMessage(String name) {
    return 'சுருக்கம் உருவாக்க, ஒரு பதிவைச் சேருங்கள் அல்லது இருக்கும் பதிவுகளை $name அவர்களுக்கு ஒதுக்குங்கள்.';
  }

  @override
  String get sumScreenTitle => 'டாக்டரிடம் பகிர்';

  @override
  String get sumSharePdf => 'PDF-ஐப் பகிர்';

  @override
  String get sumPreparingPdf => 'PDF தயாராகிறது…';

  @override
  String get sumPdfWillInclude => 'PDF-இல் இருப்பவை:';

  @override
  String get sumOriginalsNotAttached => 'அசல் கோப்புகள் இணைக்கப்படாது.';

  @override
  String get sumNothingUploaded =>
      'எதுவும் வெளியே அனுப்பப்படாது. “PDF-ஐப் பகிர்” உங்கள் போனின் பகிர்வு மெனுவைத் திறக்கும்; யாருக்கு அனுப்புவது என்பதை நீங்களே தேர்ந்தெடுப்பீர்கள்.';

  @override
  String get sumSharingUnavailable =>
      'இந்த போனில் பகிர முடியாது. சுருக்கத்தில் என்ன இருக்கும் என்பதை இந்த முன்னோட்டம் காட்டுகிறது.';

  @override
  String get sumPatient => 'நோயாளி';

  @override
  String get sumName => 'பெயர்';

  @override
  String get sumRelation => 'உறவு';

  @override
  String get sumAge => 'வயது';

  @override
  String get sumGender => 'பாலினம்';

  @override
  String get sumNotWritten => 'ஆவணங்களில் எழுதப்படவில்லை';

  @override
  String get sumRecordsDated => 'பதிவுகளின் தேதிகள்';

  @override
  String get sumNoDated => 'தேதியுள்ள ஆவணங்கள் இல்லை';

  @override
  String get sumRecentTests => 'சமீபத்திய பரிசோதனை முடிவுகள்';

  @override
  String get sumNoTests =>
      'தேதியுள்ள ரிப்போர்ட்டுகளில் பரிசோதனை முடிவுகள் இல்லை.';

  @override
  String get sumFlagNote =>
      'குறி: மதிப்பும் அச்சிட்ட வரம்பும் எண்களாக இருந்தால் மட்டுமே அதிகம் / குறைவு காட்டப்படும். வரம்புகள் கடைசி ரிப்போர்ட்டிலிருந்து எடுக்கப்பட்டவை; லேப்புக்கு லேப் மாறலாம்.';

  @override
  String get sumMedicinesRecent => 'சமீபத்தில் எழுதப்பட்ட மருந்துகள்';

  @override
  String sumMedicinesNote(int days) {
    return 'கடந்த $days நாட்களில் தேதியிட்ட மருந்துச் சீட்டுகளிலிருந்து. இவை இன்னும் எடுக்கப்படுகின்றனவா என்பதை இது காட்டாது.';
  }

  @override
  String sumNoMedicines(int days) {
    return 'கடந்த $days நாட்களின் மருந்துச் சீட்டுகளில் மருந்துகள் இல்லை.';
  }

  @override
  String get sumDiagnoses => 'ஆவணங்களில் எழுதிய நோயறிதல்கள்';

  @override
  String get sumNoDiagnoses =>
      'சேமித்த ஆவணங்களில் நோயறிதல் எதுவும் எழுதப்படவில்லை.';

  @override
  String get sumDocumentsIncluded => 'சேர்க்கப்பட்ட ஆவணங்கள்';

  @override
  String sumRange(String range) {
    return 'வரம்பு: $range';
  }

  @override
  String sumPrevious(String values) {
    return 'முந்தையவை: $values';
  }

  @override
  String get sumColTest => 'பரிசோதனை';

  @override
  String get sumColLatest => 'கடைசி மதிப்பு';

  @override
  String get sumColRange => 'வரம்பு';

  @override
  String get sumColFlag => 'குறி';

  @override
  String get sumColPrevious => 'முந்தைய மதிப்புகள்';

  @override
  String get sumColDate => 'தேதி';

  @override
  String get sumColType => 'வகை';

  @override
  String get sumColTitle => 'தலைப்பு';

  @override
  String get sumColHospital => 'மருத்துவமனை / லேப்';

  @override
  String sumFontNote(String placeholder) {
    return 'சில எழுத்துகளை (உதாரணமாக எமோஜி அல்லது சில மொழி எழுத்துகள்) இந்த PDF-இல் காட்ட முடியாது; அவை \"$placeholder\" ஆகத் தெரியும். அசல் ஆவணங்களை அல்லது ஆப்பைப் பாருங்கள்.';
  }

  @override
  String sumPage(int page, int pages) {
    return 'பக்கம் $page/$pages';
  }

  @override
  String get aboutPrivacyPolicy => 'தனியுரிமைக் கொள்கை';

  @override
  String get aboutPrivacySubtitle => 'ஆப் எதைச் சேமிக்கிறது, எங்கே';

  @override
  String get aboutLicences => 'ஓப்பன்-சோர்ஸ் உரிமங்கள்';

  @override
  String aboutVersion(String version) {
    return 'பதிப்பு $version';
  }

  @override
  String ppTitle(String app) {
    return '$app தனியுரிமைக் கொள்கை';
  }

  @override
  String ppLastUpdated(String date) {
    return 'கடைசியாக மாற்றியது: $date';
  }

  @override
  String get ppPermissionsHeading => 'அனுமதிகள் (Android)';

  @override
  String get ppPermissionsIntro =>
      'கேமரா, சேமிப்பகம், இருப்பிடம், தொடர்புகள் ஆகிய அனுமதிகளை ஆப் கேட்பதில்லை. புகைப்படங்களும் கோப்புகளும் போனின் சொந்த கேமரா மற்றும் கோப்புத் தேர்வு மூலம் வருகின்றன; நீங்கள் தேர்ந்தெடுப்பது மட்டுமே ஆப்புக்குக் கிடைக்கும்.';

  @override
  String get permInternetLabel => 'இணையம்';

  @override
  String get permInternetReason =>
      'கிளவுட் வாசிப்பு உள்ள பதிப்புகளில் மட்டும், நீங்கள் தேர்ந்தெடுத்த ஒரு ஆவணத்தைக் கிளவுட்டில் படிக்க அனுப்பப் பயன்படுகிறது. வேறு எப்போதும் உங்கள் பதிவுகள் அனுப்பப்படுவதில்லை.';

  @override
  String get permNetworkLabel => 'நெட்வொர்க் இணைப்புகளைப் பார்த்தல்';

  @override
  String get permNetworkReason =>
      'Google-இன் ML Kit எழுத்து அறியும் லைப்ரரி (அதன் data-transport பகுதி) இதைச் சேர்த்தது; போன் இணையத்தில் உள்ளதா என்று அது பார்க்கலாம். ஆப் இதைப் பயன்படுத்துவதில்லை.';

  @override
  String get permBiometricLabel => 'கைரேகை / முகம் மூலம் திறத்தல்';

  @override
  String get permBiometricReason =>
      'விருப்பமான ஆப் பூட்டுக்காக. உங்கள் கைரேகை, முகம், PIN அல்லது பேட்டர்ன்-ஐ போன் சரிபார்க்கிறது; ஆப் அவற்றைப் பார்ப்பதோ சேமிப்பதோ இல்லை.';

  @override
  String get permFingerprintLabel => 'கைரேகை மூலம் திறத்தல் (பழைய Android)';

  @override
  String get permFingerprintReason =>
      'Android-இன் biometric லைப்ரரி சேர்த்தது: பழைய Android பதிப்புகளில் விருப்பமான ஆப் பூட்டுக்குக் கைரேகை. உங்கள் கைரேகையை போன் சரிபார்க்கிறது; ஆப் அதைப் பார்ப்பதோ சேமிப்பதோ இல்லை.';

  @override
  String get permNotificationsLabel => 'அறிவிப்புகள்';

  @override
  String get permNotificationsReason =>
      'நீங்கள் அமைக்கும் மருந்து மற்றும் மறு வருகை நினைவூட்டல்களுக்காக. இதை மறுக்கலாம்; அப்போது நினைவூட்டல்கள் ஆப்பில் மட்டும் காட்டப்படும்.';

  @override
  String get permBootLabel => 'போன் தொடங்கும்போது இயங்குதல்';

  @override
  String get permBootReason =>
      'போன் மீண்டும் தொடங்கிய பின் உங்கள் நினைவூட்டல்களை மீண்டும் அமைக்கிறது. வேறு எதுவும் இயங்காது.';

  @override
  String get permFullScreenLabel => 'முழுத் திரை எச்சரிக்கைகள்';

  @override
  String get permFullScreenReason =>
      'விருப்பமான மருந்து அலாரம் முறைக்கு மட்டும் (இயல்பாக அணைந்திருக்கும்): மருந்து நினைவூட்டல் முழுத் திரையில் தெரிந்து, “எடுத்தேன்” அல்லது “தவிர்” தட்டும் வரை ஒலிக்கும். அலாரம் முறையை இயக்கும்போது மட்டுமே கேட்கப்படும். போனைத் திறக்கும் முன் உங்கள் பதிவுகளிலிருந்து எதுவும் காட்டப்படாது.';

  @override
  String get permVibrateLabel => 'அதிர்வு';

  @override
  String get permVibrateReason =>
      'நினைவூட்டல் வரும்போது போன் அதிர, அறிவிப்பு (notifications) லைப்ரரி இதைச் சேர்த்தது.';

  @override
  String get ppShortTitle => 'சுருக்கமாக';

  @override
  String ppShort1(String app) {
    return '$app உங்கள் குடும்பத்தின் மருத்துவப் பதிவுகளை இந்த போனிலேயே வைக்கிறது. கணக்கு இல்லை, விளம்பரம் இல்லை, பயன்பாட்டுக் கண்காணிப்பு இல்லை. நாங்கள் (டெவலப்பர்) உங்கள் பதிவுகளைப் பார்க்க முடியாது.';
  }

  @override
  String get ppStoredTitle => 'எது சேமிக்கப்படுகிறது, எங்கே';

  @override
  String get ppStored1 =>
      'நீங்கள் சேர்க்கும் ஆவணங்கள் (புகைப்படங்கள், PDF-கள், மற்ற ஆப்புகளிலிருந்து பகிர்ந்த கோப்புகள்), நீங்களோ ஆப்போ நிரப்பும் விவரங்கள் (தேதிகள், டாக்டர்கள், பரிசோதனைகள், மருந்துகள்), குடும்ப உறுப்பினர்கள், அவசர அட்டைகள், நினைவூட்டல்கள், எடுத்த / தவிர்த்த டோஸ் — இவை அனைத்தும் இந்த போனில் இந்த ஆப்பின் தனிப்பட்ட சேமிப்பில் மட்டுமே சேமிக்கப்படும்.';

  @override
  String get ppStored2 =>
      'டேட்டாபேஸ் SQLCipher மூலமும், ஒவ்வொரு ஆவணக் கோப்பும் AES-256-GCM மூலமும் பூட்டப்பட்டுள்ளன (encrypted). சாவிகள் போனின் பாதுகாப்பான சாவி சேமிப்பில் (Android Keystore, iOS Keychain) பாதுகாக்கப்படுகின்றன.';

  @override
  String get ppStored3 =>
      'போன் தானாக எடுக்கும் பேக்கப்புகளில் (போனிலோ கிளவுடிலோ) பதிவுகள் சேர்க்கப்படுவதில்லை. root / jailbreak செய்யப்பட்ட அல்லது பாதுகாப்பு உடைந்த போனில் பூட்டு (encryption) பதிவுகளைப் பாதுகாக்க முடியாது.';

  @override
  String get ppReadingTitle => 'ஆவணங்கள் எப்படிப் படிக்கப்படுகின்றன';

  @override
  String get ppReading1 =>
      'ஆவணங்களிலிருந்து எழுத்துகள் போனிலேயே படிக்கப்படுகின்றன: PDF எழுத்து நேரடியாக, புகைப்படங்கள் போனுக்குள் இருக்கும் எழுத்து அறிதல் மூலம். பிறகு நீங்கள் சரிபார்க்க ஆப் விவரங்களைப் பரிந்துரைக்கிறது.';

  @override
  String get ppReadingCloud =>
      'கிளவுட் சரிபார்ப்பும் கிளவுட் வாசிப்பும்: அமைப்பின்போது நீங்கள் ஒப்புக்கொண்ட பிறகு, பக்கங்கள் Google Gemini மூலம் சரிபார்க்க டெவலப்பரின் சர்வருக்கு அனுப்பப்படும்: போன் படிக்கக் கடினமாக இருந்த பக்கங்கள், மற்றும் லேப் ரிப்போர்ட்டுகள், மருந்துச் சீட்டுகள், டிஸ்சார்ஜ் சுருக்கங்களின் பக்கங்கள். என்ன அனுப்பப்படுகிறது: பக்கத்தின் புகைப்படமும், அதிலிருந்து போன் படித்த உரையும். மருத்துவமனை அடையாள எண்கள் உள்ள வரிகள், போன் கண்டறியும் இடங்களில் கருப்பாக மறைக்கப்படும்; பெயர்கள் போன்ற மற்ற விவரங்கள் தெரியக்கூடும். சர்வர் தற்போது Google-இன் இலவச Gemini அடுக்கைப் பயன்படுத்துகிறது: அனுப்பப்படுவதை Google தன் சேவைகளை மேம்படுத்தப் பயன்படுத்தலாம்; Google-இல் உள்ளவர்கள் அதைப் பார்க்கவும் கூடும். ஒரு ஆவணத்தைக் கிளவுடில் படிக்க “கிளவுட் AI மூலம் படி” என்பதையும் தட்டலாம். சர்வர் ஆவணங்களைச் சேமிப்பதில்லை, அவற்றின் உள்ளடக்கத்தைப் பதிவு (log) செய்வதுமில்லை. கிளவுட் AI-யும் தவறு செய்யலாம்: முக்கியமான மதிப்புகளுக்கு அதன் வாசிப்பு நீங்கள் உறுதிசெய்வதற்கான பரிந்துரை மட்டுமே.';

  @override
  String get ppReadingNoCloud =>
      'இந்தப் பதிப்பில் கிளவுட் வாசிப்பு இல்லை: படிப்பதற்காக எந்த ஆவணமும் போனை விட்டு வெளியே செல்லாது.';

  @override
  String get ppBackupsTitle => 'பேக்கப்';

  @override
  String get ppBackups1 =>
      'நீங்கள் கேட்கும்போது மட்டுமே பேக்கப் எடுக்கப்படும். பேக்கப் என்பது நீங்கள் தேர்ந்தெடுக்கும் கடவுச்சொல்லால் பூட்டப்பட்ட (Argon2id, AES-256-GCM) ஒரு .mrbak கோப்பு. அது எங்கே போகும் என்பதை நீங்களே தேர்ந்தெடுக்கிறீர்கள்: போனில் சேமிக்கலாம் அல்லது நீங்கள் தேர்ந்தெடுக்கும் ஆப் / இடத்திற்குப் பகிரலாம். கோப்பும் கடவுச்சொல்லும் உள்ள எவரும் அதைத் திறக்கலாம்; மறந்த கடவுச்சொல்லை டெவலப்பரால் மீட்க முடியாது.';

  @override
  String get ppLockTitle => 'ஆப் பூட்டு';

  @override
  String get ppLock1 =>
      'ஆப் பூட்டு விருப்பமானது, இயல்பாக அணைந்திருக்கும். அது போனின் சொந்த கைரேகை, முகம், PIN அல்லது பேட்டர்ன்-ஐப் பயன்படுத்துகிறது. ஆப் அவற்றைப் பார்ப்பதோ சேமிப்பதோ இல்லை. சமீபத்திய ஆப்ஸ் பட்டியலில் ஆப்பை மறைக்கவும், Android-இல் ஸ்கிரீன்ஷாட்டைத் தடுக்கவும் முடியும்.';

  @override
  String get ppNotificationsTitle => 'அறிவிப்புகள்';

  @override
  String get ppNotifications1 =>
      'நினைவூட்டல்கள் போன் அறிவிப்புகளாகக் காட்டப்படும்; அவை பூட்டுத் திரையிலும் தெரியலாம். இயல்பாக அறிவிப்புகளில் மருந்துப் பெயர்கள் மறைக்கப்படும்; அமைப்புகளில் அவற்றைக் காட்டத் தேர்ந்தெடுக்கலாம்.';

  @override
  String get ppNotifications2 =>
      'மருந்து நினைவூட்டல்களில் “எடுத்தேன்”, “தவிர்” பட்டன்கள் உள்ளன. ஆப் மூடியிருக்கும்போது அவற்றைத் தட்டினால், அடுத்த முறை ஆப் திறக்கும் வரை அது போனின் பாதுகாப்பான சேமிப்பில் வைக்கப்படும் (எந்த நினைவூட்டல், எப்போது என்பது மட்டும்; பெயர்கள் இல்லை).';

  @override
  String get ppSharingTitle => 'பகிர்தல்';

  @override
  String get ppSharing1 =>
      'நீங்கள் “பகிர்” தட்டும்போது மட்டுமே ஆப் எதையும் பகிரும்: உதாரணமாக டாக்டருக்கான சுருக்க PDF, அவசர அட்டை அல்லது பேக்கப் கோப்பு. யாருக்கு அனுப்புவது என்பதை போனின் பகிர்வு மெனுவில் நீங்களே தேர்ந்தெடுக்கிறீர்கள்.';

  @override
  String get ppTrackingTitle => 'கண்காணிப்பு இல்லை';

  @override
  String get ppTracking1 =>
      'ஆப்பில் விளம்பரம், பயன்பாட்டுக் கண்காணிப்பு, crash-reporting சேவைகள் எதுவும் இல்லை; வெளியிடப்பட்ட பதிப்புகளில் பதிவுக் குறிப்புகள் (logs) வைக்கப்படுவதில்லை.';

  @override
  String get ppAdviceTitle => 'இது மருத்துவ ஆலோசனை அல்ல';

  @override
  String ppAdvice1(String app) {
    return '$app உங்கள் ஆவணங்களில் உள்ளதைச் சேமித்து ஒழுங்குபடுத்துகிறது. இது நோயைக் கண்டறிவதோ மருத்துவ ஆலோசனை தருவதோ இல்லை. எப்போதும் உங்கள் டாக்டரிடம் கேளுங்கள்.';
  }

  @override
  String get ppDeletingTitle => 'உங்கள் தகவல்களை நீக்குதல்';

  @override
  String get ppDeleting1 =>
      'ஒரு பதிவை நீக்கினால் அதுவும் அதன் கோப்பும் போனிலிருந்து நீங்கும். ஆப்பை அன்இன்ஸ்டால் செய்தால் அதில் உள்ள எல்லாப் பதிவுகளும் நீங்கும். வேறு இடத்தில் சேமித்த பேக்கப் கோப்புகள் அங்கேயே இருக்கும்.';

  @override
  String get ppChildrenTitle => 'குழந்தைகள்';

  @override
  String get ppChildren1 =>
      'பெற்றோரும் பராமரிப்பவர்களும் குழந்தைகளின் பதிவுகளை வைக்கலாம். மேலே சொன்னபடி அனைத்தும் போனிலேயே இருக்கும்.';

  @override
  String get ppContactTitle => 'தொடர்பு';

  @override
  String ppContact1(String contact) {
    return 'தனியுரிமை பற்றிய கேள்விகளுக்கு: $contact. இந்தக் கொள்கை மாறினால், புதிய பதிப்பு ஆப்பிலும் அதே இணைய முகவரியிலும் இருக்கும்.';
  }

  @override
  String get bkEncrypting => 'பேக்கப் பூட்டப்படுகிறது…';

  @override
  String get bkCreateFailed =>
      'பேக்கப் உருவாக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get bkShareFailed =>
      'பகிர முடியவில்லை. பதிலாக “போனில் சேமி” என்பதை முயற்சி செய்யுங்கள்.';

  @override
  String get bkSaved => 'பேக்கப் சேமிக்கப்பட்டது.';

  @override
  String get bkSaveFailed =>
      'சேமிக்க முடியவில்லை. பதிலாக “பகிர்” என்பதை முயற்சி செய்யுங்கள்.';

  @override
  String get bkFileOpenFailed => 'கோப்பைத் திறக்க முடியவில்லை.';

  @override
  String get bkChecking => 'பேக்கப் சரிபார்க்கப்படுகிறது…';

  @override
  String get bkWrongPasswordTitle => 'தவறான கடவுச்சொல்';

  @override
  String get bkWrongPasswordBody =>
      'அந்தக் கடவுச்சொல்லால் இந்த பேக்கப்பைத் திறக்க முடியவில்லை. சரிபார்த்து மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get bkRestoring => 'மீட்டெடுக்கப்படுகிறது…';

  @override
  String bkRestoreComplete(String counts) {
    return 'மீட்டெடுப்பு முடிந்தது: $counts.';
  }

  @override
  String get bkRestoreFailed =>
      'மீட்டெடுக்க முடியவில்லை. உங்கள் தற்போதைய பதிவுகள் மாறவில்லை.';

  @override
  String get bkTitle => 'பேக்கப் & மீட்டெடுப்பு';

  @override
  String get bkBackupHeader => 'பேக்கப்';

  @override
  String get bkBackupIntro =>
      'எல்லாப் பதிவுகள், குடும்ப உறுப்பினர்கள், ஆவணக் கோப்புகளை ஒரே கோப்பில் சேமிக்கிறது; நீங்கள் தேர்ந்தெடுக்கும் கடவுச்சொல்லால் அது பூட்டப்படும். அதைப் பாதுகாப்பான இடத்தில் வையுங்கள், உதாரணமாகக் கணினியில் அல்லது USB டிரைவில். ஆப் அதை எங்கும் அனுப்பாது.';

  @override
  String get bkCreate => 'பேக்கப் உருவாக்கு';

  @override
  String bkReady(String file) {
    return 'பேக்கப் தயார்: $file';
  }

  @override
  String get bkShare => 'பகிர்…';

  @override
  String get bkSaveToDevice => 'போனில் சேமி…';

  @override
  String get bkRestoreHeader => 'மீட்டெடு';

  @override
  String get bkRestoreIntro =>
      '.mrbak பேக்கப் கோப்பைத் திறக்கிறது. எதுவும் மாறுவதற்கு முன் அதில் என்ன உள்ளது என்று காட்டப்படும். மீட்டெடுத்தால், இந்த போனில் இப்போது உள்ள எல்லாப் பதிவுகளுக்கும் பதிலாகப் பேக்கப்பில் உள்ளவை வைக்கப்படும்.';

  @override
  String get bkRestoreButton => 'பேக்கப்பிலிருந்து மீட்டெடு…';

  @override
  String bkCountPeople(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n குடும்ப உறுப்பினர்கள்',
      one: '1 குடும்ப உறுப்பினர்',
    );
    return '$_temp0';
  }

  @override
  String bkCountFiles(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ஆவணக் கோப்புகள்',
      one: '1 ஆவணக் கோப்பு',
    );
    return '$_temp0';
  }

  @override
  String get bkErrWrongPassword =>
      'தவறான கடவுச்சொல். சரிபார்த்து மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get bkErrDamaged =>
      'இந்த பேக்கப் கோப்பு சேதமடைந்துள்ளது அல்லது மாற்றப்பட்டுள்ளது; அதனால் மீட்டெடுக்க முடியாது. உங்கள் தற்போதைய பதிவுகள் மாறவில்லை.';

  @override
  String get bkErrNewer =>
      'இந்த பேக்கப் Medical Records-இன் புதிய பதிப்பில் எடுக்கப்பட்டது. ஆப்பைப் புதுப்பித்து, பிறகு மீட்டெடுங்கள்.';

  @override
  String get bkErrInvalid => 'இது Medical Records பேக்கப் கோப்பு அல்ல.';

  @override
  String get bkErrUnreadable =>
      'பேக்கப்பைப் படிக்க முடியவில்லை. உங்கள் தற்போதைய பதிவுகள் மாறவில்லை.';

  @override
  String get bkReplaceTitle =>
      'எல்லாப் பதிவுகளுக்கும் பதிலாகப் பேக்கப்பை வைக்கவா?';

  @override
  String bkContains(String date) {
    return '$date அன்று எடுத்த பேக்கப்பில் இருப்பவை:';
  }

  @override
  String get bkReplaceWarning =>
      'இந்த போனில் உள்ள எல்லாப் பதிவுகளுக்கும் பதிலாகப் பேக்கப்பில் உள்ளவை வைக்கப்படும். பேக்கப் எடுத்த பிறகு சேர்த்த பதிவுகள் நீக்கப்படும்.';

  @override
  String get bkReplace => 'மாற்று';

  @override
  String get bkChoosePassword => 'பேக்கப் கடவுச்சொல்லைத் தேர்ந்தெடுங்கள்';

  @override
  String get bkPasswordWarning =>
      'இந்தக் கடவுச்சொல்லை மீட்க முடியாது. அது இல்லாமல் நீங்களோ வேறு யாருமோ பேக்கப்பைத் திறக்க முடியாது. அதைத் தெரிந்த எவரும் பேக்கப்பைத் திறக்கலாம்.';

  @override
  String get bkPasswordLabel => 'கடவுச்சொல் (குறைந்தது 8 எழுத்துகள்)';

  @override
  String get bkShowPassword => 'கடவுச்சொல்லைக் காட்டு';

  @override
  String get bkHidePassword => 'கடவுச்சொல்லை மறை';

  @override
  String bkPasswordTooShort(int n) {
    return 'குறைந்தது $n எழுத்துகள் வேண்டும்';
  }

  @override
  String get bkPasswordRepeat => 'கடவுச்சொல்லை மீண்டும் எழுதுங்கள்';

  @override
  String get bkPasswordMismatch => 'கடவுச்சொற்கள் ஒன்றாக இல்லை';

  @override
  String get bkPasswordTitle => 'பேக்கப் கடவுச்சொல்';

  @override
  String get bkPasswordUsed => 'இந்த பேக்கப்புக்குப் பயன்படுத்திய கடவுச்சொல்';

  @override
  String get bkOpen => 'பேக்கப்பைத் திற';

  @override
  String get bkShareTitle => 'MedRecords பேக்கப்';

  @override
  String get bkSaveDialogTitle => 'பேக்கப்பைச் சேமி';

  @override
  String get lockDelayImmediately => 'உடனே';

  @override
  String get lockDelayOneMinute => '1 நிமிடம் கழித்து';

  @override
  String get lockDelayFiveMinutes => '5 நிமிடம் கழித்து';

  @override
  String get lockReasonEnable => 'ஆப் பூட்டை இயக்க உறுதிசெய்யுங்கள்';

  @override
  String get lockReasonDisable => 'ஆப் பூட்டை அணைக்க உறுதிசெய்யுங்கள்';

  @override
  String get lockReasonUnlock => 'Medical Records-ஐத் திற';

  @override
  String get secBackupTitle => 'பேக்கப் & மீட்டெடுப்பு';

  @override
  String get secBackupSubtitle =>
      'நீங்கள் தேர்ந்தெடுக்கும் கடவுச்சொல்லால் பூட்டப்படும்';

  @override
  String get secNoScreenLockTitle => 'முதலில் திரைப் பூட்டை அமையுங்கள்';

  @override
  String get secNoScreenLockBody =>
      'ஆப் பூட்டு உங்கள் போனின் சொந்த கைரேகை, முகம், PIN, பேட்டர்ன் அல்லது கடவுச்சொல்லைப் பயன்படுத்துகிறது. இந்த போனில் எதுவும் அமைக்கப்படவில்லை, அதனால் ஆப் பூட்டு இயக்கப்படவில்லை.\n\nபோனின் Settings-இல் திரைப் பூட்டைச் சேர்த்து, மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get secTooManyAttempts =>
      'பல முறை முயன்றுவிட்டீர்கள். சிறிது நேரம் கழித்து மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get secEnableFailed =>
      'ஆப் பூட்டை இயக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get secAppLock => 'ஆப் பூட்டு';

  @override
  String get secAppLockSubtitle =>
      'கைரேகை, முகம், அல்லது போன் PIN / பேட்டர்ன் மூலம் திறக்கலாம்';

  @override
  String get secLockAgain => 'ஆப்பை விட்டு வெளியேறிய பின் மீண்டும் பூட்டு';

  @override
  String get secHideRecents => 'சமீபத்திய ஆப்ஸ் பட்டியலில் மறை';

  @override
  String get secHideRecentsIos =>
      'ஆப் மாற்றும் திரையில் ஆப்பை மறைக்கிறது. iPhone-இல் ஸ்கிரீன்ஷாட் தடுக்கப்படாது.';

  @override
  String get secHideRecentsAndroid =>
      'சமீபத்திய ஆப்ஸ் பட்டியலில் வெற்று முன்னோட்டம் காட்டி, ஸ்கிரீன்ஷாட்டைத் தடுக்கிறது.';

  @override
  String get lockTooManyAttempts =>
      'பல முறை முயன்றுவிட்டீர்கள். சிறிது காத்திருங்கள், அல்லது முதலில் போனைத் திறந்து, பிறகு மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get lockNoScreenLock =>
      'இந்த போனில் இப்போது திரைப் பூட்டு இல்லை. திறக்க, போனின் Settings-இல் PIN, பேட்டர்ன் அல்லது கடவுச்சொல்லை அமையுங்கள்.';

  @override
  String get lockCheckFailed =>
      'உங்களைச் சரிபார்க்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get lockTitle => 'Medical Records பூட்டப்பட்டுள்ளது';

  @override
  String get lockBody =>
      'உங்கள் பதிவுகளைத் திறக்க கைரேகை, முகம், அல்லது போன் PIN, பேட்டர்ன், கடவுச்சொல்லைப் பயன்படுத்துங்கள்.';

  @override
  String get lockUnlock => 'திற';

  @override
  String get lockUnlocking => 'திறக்கிறது…';

  @override
  String onboardingWelcomeTitle(String appName) {
    return '$appName-க்கு வரவேற்கிறோம்';
  }

  @override
  String get onboardingWelcomeBody =>
      'உங்கள் குடும்பத்தின் எல்லா மருத்துவப் பதிவுகளையும் ஒரே இடத்தில் வையுங்கள்: ரிப்போர்ட்டுகள், மருந்துச் சீட்டுகள், பில்கள், ஸ்கேன்கள் — நபர் வாரியாகவும் தேதி வாரியாகவும்.';

  @override
  String get onboardingPrivateTitle => 'முழுக்க உங்களுக்கு மட்டும்';

  @override
  String get onboardingPrivateBodyCloud =>
      'உங்கள் பதிவுகள் இந்த போனில் மட்டுமே, பூட்டப்பட்டு (encrypted) சேமிக்கப்படும். கணக்கு (account) எதுவும் இல்லை. ஆவணங்கள் போனிலேயே படிக்கப்படும்; சில பக்கங்கள் கிளவுட் AI மூலமும் சரிபார்க்கப்படும் (அடுத்த படியில் விளக்கப்பட்டுள்ளது).';

  @override
  String get onboardingPrivateBodyLocal =>
      'உங்கள் பதிவுகள் இந்த போனில் மட்டுமே, பூட்டப்பட்டு (encrypted) சேமிக்கப்படும். கணக்கு (account) எதுவும் இல்லை, எதுவும் அனுப்பப்படுவதில்லை. ஆவணங்கள் போனிலேயே படிக்கப்படும்.';

  @override
  String get onboardingAdviceTitle => 'இது மருத்துவ ஆலோசனை அல்ல';

  @override
  String onboardingAdviceBody(String appName) {
    return '$appName உங்கள் ஆவணங்களில் உள்ளதைச் சேமித்து ஒழுங்குபடுத்துகிறது. இது நோயைக் கண்டறிவதோ மருத்துவ ஆலோசனை தருவதோ இல்லை. எப்போதும் உங்கள் டாக்டரிடம் கேளுங்கள்.';
  }

  @override
  String get onboardingSetupTitle => 'இது யாருக்கு?';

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
  String get onboardingNameLabel => 'உங்கள் பெயர் (விருப்பப்பட்டால்)';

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
      'விருப்பப்பட்டால்: ஒவ்வொரு முறை ஆப்பைத் திறக்கும்போதும் உங்கள் கைரேகை, முகம் அல்லது போன் PIN கேட்கும்.';

  @override
  String get onboardingLockTurnOn => 'ஆப் பூட்டை இயக்கு';

  @override
  String pagesReadingPage(int page, int total) {
    return 'பக்கம் $page / $total படிக்கப்படுகிறது';
  }

  @override
  String pagesCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n பக்கங்கள்',
      one: '1 பக்கம்',
    );
    return '$_temp0';
  }

  @override
  String pagesPageN(int n) {
    return 'பக்கம் $n';
  }

  @override
  String pagesPageOf(int page, int total) {
    return 'பக்கம் $page / $total';
  }

  @override
  String get pagesTitle => 'இந்த ஆவணத்தின் பக்கங்கள்';

  @override
  String get pagesHint =>
      'பக்கங்களை வரிசைப்படுத்துங்கள். இந்த ஆவணத்தில் சேராத புகைப்படத்தை நீக்குங்கள்.';

  @override
  String get pagesAddCamera => 'இன்னொரு பக்கம் சேர்';

  @override
  String get pagesAddGallery => 'கேலரியிலிருந்து புகைப்படங்கள் சேர்';

  @override
  String get pagesCombine => 'ஒரே ஆவணமாகச் சேர்';

  @override
  String pagesMoveUp(int n) {
    return 'பக்கம் $n-ஐ மேலே நகர்த்து';
  }

  @override
  String pagesMoveDown(int n) {
    return 'பக்கம் $n-ஐ கீழே நகர்த்து';
  }

  @override
  String pagesRemove(int n) {
    return 'பக்கம் $n-ஐ நீக்கு';
  }

  @override
  String get pagesGroupTitle => 'இந்தப் பக்கங்கள் ஒரே ஆவணமா?';

  @override
  String get pagesGroupBody =>
      'இந்தப் பக்கங்கள் வெவ்வேறு ஆவணங்களாக இருக்கலாம்:';

  @override
  String get pagesReasonPatients =>
      'வெவ்வேறு பக்கங்களில் வெவ்வேறு நோயாளி பெயர்கள்.';

  @override
  String get pagesReasonHospitals => 'வெவ்வேறு மருத்துவமனைகள் அல்லது லேப்கள்.';

  @override
  String get pagesReasonDates => 'வெவ்வேறு பக்கங்களில் வெவ்வேறு தேதிகள்.';

  @override
  String get pagesReasonTypes =>
      'வெவ்வேறு வகை ஆவணங்கள் (உதாரணம்: மருந்துச் சீட்டும் லேப் ரிப்போர்ட்டும்).';

  @override
  String get pagesReasonPageNumbers => 'அச்சிட்ட பக்க எண்கள் வரிசையாக இல்லை.';

  @override
  String get pagesReasonEachComplete =>
      'ஒவ்வொரு பக்கமும் தனி முழு ஆவணமாகத் தெரிகிறது.';

  @override
  String get pagesReasonUnclear =>
      'பக்கங்கள் ஒன்றாகச் சேருமா என்று ஆப்பால் சொல்ல முடியவில்லை.';

  @override
  String get pagesKeepOne => 'ஒரே ஆவணமாக வை';

  @override
  String get pagesSaveSeparately => 'தனித்தனி ஆவணங்களாகச் சேமி';

  @override
  String get pagesDuplicateTitle => 'ஒரே பக்கம் இரண்டு முறையா?';

  @override
  String pagesDuplicateBody(int page, int same) {
    return 'பக்கம் $page, பக்கம் $same போலவே தெரிகிறது.';
  }

  @override
  String get pagesRemoveDuplicate => 'மீண்டும் வந்த பக்கத்தை நீக்கு';

  @override
  String get pagesKeepBoth => 'இரண்டையும் வை';

  @override
  String pagesSeparateProgress(int n, int total) {
    return 'ஆவணம் $n / $total';
  }

  @override
  String get pagesRotate => 'பக்கத்தைச் சுழற்று';

  @override
  String get pagesReorder => 'பக்க வரிசையை மாற்று';

  @override
  String get pagesReorderDone => 'முடிந்தது';

  @override
  String get pagesPrevious => 'முந்தைய பக்கம்';

  @override
  String get pagesNext => 'அடுத்த பக்கம்';

  @override
  String get pagesOpenFailed => 'இந்தப் பக்கத்தைத் திறக்க முடியவில்லை.';

  @override
  String get combineAction => 'வேறொரு பதிவுடன் சேர்';

  @override
  String get combinePickTitle => 'சேர்க்க வேண்டிய பதிவைத் தேர்ந்தெடுங்கள்';

  @override
  String get combinePickHint =>
      'இவரின் பதிவுகள் மட்டும் காட்டப்படுகின்றன. அதன் பக்கங்கள் இந்தப் பதிவின் பக்கங்களுக்குப் பின் சேர்க்கப்படும்.';

  @override
  String get combineNone => 'சேர்க்க இவரின் வேறு பதிவு எதுவும் இல்லை.';

  @override
  String get combineConfirmTitle => 'இந்தப் பதிவுகளைச் சேர்க்கவா?';

  @override
  String get combineConfirmKept => 'விவரங்களுடன் வைக்கப்படும்';

  @override
  String get combineConfirmAdded => 'இதன் பக்கங்கள் சேர்க்கப்படும்';

  @override
  String get combineConfirmBody =>
      'இரண்டாவது பதிவின் பரிசோதனை முடிவுகள், மருந்துகள், பட்டியலிட்ட விவரங்கள் சேர்க்கப்படும் (மீண்டும் வருபவை தவிர). அதன் மற்ற விவரங்கள் (தலைப்பு, தேதி, டாக்டர், மருத்துவமனை, நோயறிதல், குறிப்புகள்) நீக்கப்படும். இதைத் திரும்பப் பெற முடியாது.';

  @override
  String get combineButton => 'சேர்';

  @override
  String get combineDone => 'பதிவுகள் சேர்க்கப்பட்டன.';

  @override
  String get combineFailed => 'பதிவுகளைச் சேர்க்க முடியவில்லை.';

  @override
  String recordsTitleFor(String name) {
    return 'பதிவுகள் — $name';
  }

  @override
  String peopleViewing(String name) {
    return 'பார்ப்பது: $name';
  }

  @override
  String peopleViewingSemantics(String name) {
    return 'பார்ப்பது: $name. மாற்ற தட்டுங்கள்';
  }

  @override
  String get peopleUnassignedHint => 'இன்னும் யாருக்கும் ஒதுக்கப்படாத பதிவுகள்';

  @override
  String get peopleSwitchTitle => 'யாருடைய பதிவுகளைக் காட்ட வேண்டும்?';

  @override
  String get peopleSwitchHint =>
      'யாருடைய பதிவுகளைப் பார்க்க வேண்டும் என்று தேர்ந்தெடுங்கள்.';

  @override
  String peopleForPerson(String name) {
    return 'யாருக்கு: $name';
  }

  @override
  String peopleForSemantics(String name) {
    return 'இந்தப் பதிவு $name அவர்களுக்கு. மாற்ற தட்டுங்கள்';
  }

  @override
  String get peopleWhoIsThisFor => 'இது யாருக்கு?';

  @override
  String get peopleWhoIsThisForHint =>
      'குடும்ப உறுப்பினரைத் தேர்ந்தெடுங்கள். பதிவு அவரது பதிவுகளில் சேமிக்கப்படும்.';

  @override
  String get peopleDecideLater => 'தெரியவில்லை — பிறகு சொல்கிறேன்';

  @override
  String peopleSavedTo(String name) {
    return '$name அவர்களின் பதிவுகளில் சேமிக்கப்பட்டது';
  }

  @override
  String get peopleSavedUnassigned =>
      'சேமிக்கப்பட்டது · இன்னும் யாருக்கும் ஒதுக்கப்படவில்லை';

  @override
  String get peopleAssign => 'ஒதுக்கு';

  @override
  String get peopleAssignTitle => 'பதிவுகளை ஒதுக்கு';

  @override
  String get peopleAssignHint =>
      'பதிவுகளைத் தேர்ந்தெடுங்கள், பிறகு அவை யாருடையவை என்று தேர்ந்தெடுங்கள்.';

  @override
  String get peopleSelectAll => 'எல்லாம் தேர்ந்தெடு';

  @override
  String peopleAssignCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பதிவுகளை ஒதுக்கு',
      one: '1 பதிவை ஒதுக்கு',
    );
    return '$_temp0';
  }

  @override
  String get peopleAssignWho => 'யாருக்கு ஒதுக்க வேண்டும்?';

  @override
  String peopleAssigned(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பதிவுகள் $name அவர்களுக்கு ஒதுக்கப்பட்டன',
      one: '1 பதிவு $name அவர்களுக்கு ஒதுக்கப்பட்டது',
    );
    return '$_temp0';
  }

  @override
  String get peopleAssignFailed =>
      'பதிவுகளை ஒதுக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get peopleNothingToAssign =>
      'எல்லாப் பதிவுகளும் யாருக்காவது ஒதுக்கப்பட்டுள்ளன.';

  @override
  String peopleSuggestCard(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பதிவுகள் $name அவர்களுடையதாக இருக்கலாம்',
      one: '1 பதிவு $name அவர்களுடையதாக இருக்கலாம்',
    );
    return '$_temp0';
  }

  @override
  String get peopleSuggestReview => 'சரிபார்';

  @override
  String peopleSuggestTitle(String name) {
    return '$name அவர்களின் பதிவுகளா?';
  }

  @override
  String peopleSuggestHint(String name) {
    return 'இந்தப் பதிவுகளில் உள்ள பெயர் $name அவர்களின் பெயருடன் பொருந்துகிறது. ஒவ்வொன்றையும் நீங்கள் உறுதிசெய்யும் வரை எதுவும் மாற்றப்படாது.';
  }

  @override
  String get peopleSuggestKeep => 'ஒதுக்காமல் வை';

  @override
  String get peopleSuggestDone => 'சரிபார்க்க எதுவும் இல்லை.';

  @override
  String get peopleSuggestNoDate => 'தேதி இல்லை';

  @override
  String get recViewByCategory => 'வகைப்படி';

  @override
  String get recViewTimeline => 'காலவரிசை';

  @override
  String get recViewSwitchLabel => 'பதிவுகளை எப்படிக் காட்ட வேண்டும்';

  @override
  String get recCatLabTests => 'லேப் ரிப்போர்ட்டுகள்';

  @override
  String get recCatLabTestsHint =>
      'இரத்தம், சிறுநீர் மற்றும் பிற பரிசோதனை முடிவுகள்';

  @override
  String get recCatImaging => 'ஸ்கேன் & எக்ஸ்-ரே';

  @override
  String get recCatImagingHint => 'எக்ஸ்-ரே, அல்ட்ராசவுண்ட், CT, MRI';

  @override
  String get recCatBills => 'பில் & ரசீதுகள்';

  @override
  String get recCatBillsHint => 'மருத்துவமனை பில், மருந்தகம் ரசீது';

  @override
  String get recCatPrescriptions => 'மருந்துச் சீட்டுகள்';

  @override
  String get recCatPrescriptionsHint => 'டாக்டர் எழுதிய மருந்துகள்';

  @override
  String get recCatConsultations => 'டாக்டர் ஆலோசனைக் குறிப்புகள்';

  @override
  String get recCatConsultationsHint =>
      'மருந்துகள் இல்லாத டாக்டர் வருகைக் குறிப்புகள்';

  @override
  String get recCatDischarge => 'டிஸ்சார்ஜ் சுருக்கங்கள்';

  @override
  String get recCatDischargeHint => 'மருத்துவமனையில் தங்கியதன் சுருக்கம்';

  @override
  String get recCatVaccinations => 'தடுப்பூசிப் பதிவுகள்';

  @override
  String get recCatVaccinationsHint => 'தடுப்பூசிகள், தடுப்பூசி அட்டைகள்';

  @override
  String get recCatOther => 'மற்ற ஆவணங்கள்';

  @override
  String get recCatOtherHint =>
      'பரிந்துரைக் கடிதம், சந்திப்புச் சீட்டு, வகை தெரியாத ஆவணங்கள்';

  @override
  String get recUnassignedHeader =>
      'பார்ப்பது: ஒதுக்கப்படாதவை — இன்னும் எந்தக் குடும்ப உறுப்பினருக்கும் ஒதுக்கப்படாத பதிவுகள்';

  @override
  String recAssignRecord(String title) {
    return '$title பதிவைக் குடும்ப உறுப்பினருக்கு ஒதுக்கு';
  }

  @override
  String recCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பதிவுகள்',
      one: '1 பதிவு',
      zero: 'பதிவுகள் இல்லை',
    );
    return '$_temp0';
  }

  @override
  String get recHospitalUnknown => 'மருத்துவமனை தெரியவில்லை';

  @override
  String get recHospitalUnknownHint =>
      'இந்தப் பதிவுகளில் மருத்துவமனைப் பெயர் இல்லை';

  @override
  String recLatest(String date) {
    return 'சமீபத்தியது: $date';
  }

  @override
  String get recDateUnknown => 'தேதி தெரியவில்லை';

  @override
  String get recDateUnknownHint => 'இந்தப் பதிவுகளில் தேதி இல்லை';

  @override
  String get recKindCollection => 'மாதிரி எடுத்த தேதி';

  @override
  String get recKindReport => 'ரிப்போர்ட் தேதி';

  @override
  String get recKindBill => 'பில் தேதி';

  @override
  String get recKindAppointment => 'சந்திப்பு தேதி';

  @override
  String get recKindPrinted => 'ஆவணத்தில் உள்ள தேதி';

  @override
  String recAddedOn(String date) {
    return '$date அன்று சேர்க்கப்பட்டது';
  }

  @override
  String get recSourcePdf => 'PDF உரையிலிருந்து படிக்கப்பட்டது';

  @override
  String get recSourceOcr => 'இந்த போனில் உரை அறிதல் மூலம் படிக்கப்பட்டது';

  @override
  String get recSourceCloud => 'கிளவுட் AI மூலம் படிக்கப்பட்டது';

  @override
  String get recSourceManual => 'நீங்கள் எழுதியது';

  @override
  String get recCheckedByYou => 'நீங்கள் சரிபார்த்தது';

  @override
  String recPartOfVisit(String name) {
    return 'வருகையின் பகுதி · $name';
  }

  @override
  String get recVisitUnnamed => 'வருகை';

  @override
  String get recEmptyTitle => 'இன்னும் பதிவுகள் இல்லை';

  @override
  String get recEmptyHint =>
      'ஒரு பதிவைச் சேருங்கள். அது வகை, மருத்துவமனை, தேதி வாரியாக இங்கே பிரிக்கப்படும்.';

  @override
  String get recEmptyCategory => 'இந்த வகையில் இன்னும் பதிவுகள் இல்லை';

  @override
  String get recEmptyCategoryHint => 'இந்த வகைப் பதிவுகள் இங்கே தெரியும்.';

  @override
  String get recEmptyHere => 'இங்கே பதிவுகள் இல்லை';

  @override
  String get recEmptyHereHint =>
      'அவை மாற்றப்பட்டிருக்கலாம் அல்லது நீக்கப்பட்டிருக்கலாம்.';

  @override
  String get recFamilyTitle => 'குடும்பம்';

  @override
  String recSuggestVisit(int count, String hospital, String date) {
    return '$date அன்று $hospital-இல் உள்ள $count பதிவுகள் ஒரே வருகை போலத் தெரிகின்றன';
  }

  @override
  String get recLink => 'இணை';

  @override
  String get recLinkConfirmTitle => 'இந்தப் பதிவுகளை ஒரே வருகையாக இணைக்கவா?';

  @override
  String get recLinkConfirmBody =>
      'பிறகு பதிவுகளை வருகையிலிருந்து வெளியே எடுக்கலாம். எந்தப் பதிவும் நீக்கப்படாது.';

  @override
  String get recVisitLinked => 'ஒரே வருகையாக இணைக்கப்பட்டது';

  @override
  String get recCreateVisit => 'இந்தப் பதிவுகளை ஒரு வருகையாக்கு';

  @override
  String get recVisitCreated => 'வருகை உருவாக்கப்பட்டது';

  @override
  String get recVisitTitle => 'மருத்துவமனை வருகை';

  @override
  String get recVisitRecords => 'இந்த வருகையில் உள்ள பதிவுகள்';

  @override
  String get recVisitScheduled => 'உங்கள் வருகை அட்டவணையிலிருந்து';

  @override
  String get recVisitDelete => 'வருகையை நீக்கு';

  @override
  String get recVisitDeleteTitle => 'இந்த வருகையை நீக்கவா?';

  @override
  String get recVisitDeleteBody =>
      'பதிவுகள் உங்கள் பதிவுகளில் அப்படியே இருக்கும். இந்த வருகையிலிருந்து மட்டும் வெளியே எடுக்கப்படும்.';

  @override
  String get recVisitDeleted => 'வருகை நீக்கப்பட்டது. பதிவுகள் வைக்கப்பட்டன.';

  @override
  String get recVisitEmpty => 'இந்த வருகையில் பதிவுகள் இல்லை';

  @override
  String get recVisitEmptyHint =>
      'ஒரு பதிவைத் திறந்து “வருகையில் சேர்…” என்பதைத் தட்டுங்கள்.';

  @override
  String get recVisitGone => 'இந்த வருகை இப்போது இல்லை.';

  @override
  String get recVisitRemove => 'வருகையிலிருந்து எடு';

  @override
  String get recEditVisit => 'வருகையைத் திருத்து';

  @override
  String get recChooseDate => 'தேதியைத் தேர்ந்தெடு';

  @override
  String recSameVisit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'அதே வருகை: $count பதிவுகள்',
      one: 'அதே வருகை: 1 பதிவு',
    );
    return '$_temp0';
  }

  @override
  String get recAddToVisit => 'வருகையில் சேர்…';

  @override
  String get recAddToVisitTitle => 'எந்த வருகையில் சேர்க்க வேண்டும்?';

  @override
  String get recNewVisit => 'புதிய வருகை';

  @override
  String get recAddedToVisit => 'வருகையில் சேர்க்கப்பட்டது';

  @override
  String get recNoVisitsYet =>
      'இன்னும் வருகைகள் இல்லை. புதிய வருகையைத் தொடங்குங்கள்.';

  @override
  String get recCrossPatient =>
      'இந்தப் பதிவு வேறொருவருடையது. அவருடைய வருகைகளில் மட்டுமே சேர்க்க முடியும்.';

  @override
  String get recNeedsPerson =>
      'முதலில் இந்தப் பதிவை ஒரு குடும்ப உறுப்பினருக்கு ஒதுக்குங்கள்.';

  @override
  String get recVisitFailed =>
      'வருகையை மாற்ற முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get recPickHospital => 'மருத்துவமனையைத் தேர்ந்தெடு';

  @override
  String get recSearchHospitals => 'மருத்துவமனை, கிளினிக்கைத் தேடுங்கள்';

  @override
  String get recAddNewHospital => 'புதிதாகச் சேர்';

  @override
  String get recNewHospitalTitle => 'புதிய மருத்துவமனை அல்லது கிளினிக்';

  @override
  String get recHospitalName => 'மருத்துவமனை அல்லது கிளினிக் பெயர்';

  @override
  String get recHospitalLocation => 'இடம் (விருப்பப்பட்டால்)';

  @override
  String recLooksLike(String name) {
    return 'இது $name போலத் தெரிகிறது — அதையே பயன்படுத்தவா?';
  }

  @override
  String get recUseIt => 'பயன்படுத்து';

  @override
  String recPrintedOnDocument(String text) {
    return 'ஆவணத்தில் அச்சிடப்பட்டது: $text';
  }

  @override
  String recUseNameOnRecord(String name) {
    return 'இந்தப் பதிவிலும் மருத்துவமனைப் பெயராக “$name” என்று எழுது';
  }

  @override
  String recFiledUnder(String name) {
    return 'வைக்கப்பட்ட இடம்: $name';
  }

  @override
  String get recNoHospitalsYet => 'இன்னும் மருத்துவமனைகள் சேமிக்கப்படவில்லை.';

  @override
  String get recNoHospitalMatch => 'சேமித்த மருத்துவமனை எதுவும் பொருந்தவில்லை.';

  @override
  String get recHospitalsTitle => 'மருத்துவமனைகள் & கிளினிக்குகள்';

  @override
  String get recByHospitalTitle => 'மருத்துவமனை வாரியாக எல்லாப் பதிவுகளும்';

  @override
  String get recByHospitalHint =>
      'எல்லா வகைகளும், மருத்துவமனை அல்லது கிளினிக் வாரியாக';

  @override
  String get recHospitalsSubtitle => 'பெயர்களைத் திருத்து, நகல்களை ஒன்றாக்கு';

  @override
  String get recHospitalsHint =>
      'பதிவுகள் இந்தப் பெயர்களின் கீழ் பிரிக்கப்படுகின்றன. பதிவுகளில் அச்சிட்ட பெயர்கள் மாறாது.';

  @override
  String get recHospitalsEmpty => 'இன்னும் மருத்துவமனைகள் இல்லை';

  @override
  String get recHospitalsEmptyHint =>
      'உங்கள் பதிவுகள், வருகை அட்டவணையிலிருந்து மருத்துவமனைகள் சேர்க்கப்படும்.';

  @override
  String get recEditHospital => 'மருத்துவமனையைத் திருத்து';

  @override
  String get recMergeDuplicates => 'நகல்களை ஒன்றாக்கு';

  @override
  String get recMergeSelectHint =>
      'ஒரே இடமான மருத்துவமனைகளைத் தேர்ந்தெடுங்கள்.';

  @override
  String get recMergeChooseTarget => 'எந்தப் பெயரை வைக்க வேண்டும்?';

  @override
  String get recMergeTargetHint =>
      'மற்றவை இதனுடன் ஒன்றாக்கப்படும். அவற்றின் பதிவுகளும் இதற்கு வரும்.';

  @override
  String get recMerge => 'ஒன்றாக்கு';

  @override
  String get recMerged => 'மருத்துவமனைகள் ஒன்றாக்கப்பட்டன';

  @override
  String recNameConflictTitle(String name) {
    return '$name ஏற்கெனவே உள்ளது';
  }

  @override
  String get recNameConflictBody =>
      'இரண்டின் பதிவுகளும் ஒன்றாக இருக்க அவற்றை ஒன்றாக்கவா?';

  @override
  String recDeleteHospitalTitle(String name) {
    return '$name-ஐ நீக்கவா?';
  }

  @override
  String get recDeleteHospitalBody =>
      'அதன் பதிவுகள் வைக்கப்படும். நீங்கள் வேறு மருத்துவமனையைத் தேர்ந்தெடுக்கும் வரை அவை “மருத்துவமனை தெரியவில்லை” என்பதன் கீழ் தெரியும்.';

  @override
  String get recHospitalDeleted =>
      'மருத்துவமனை நீக்கப்பட்டது. பதிவுகள் வைக்கப்பட்டன.';

  @override
  String get recHospitalSaved => 'மருத்துவமனை சேமிக்கப்பட்டது';

  @override
  String get recHospitalFailed =>
      'மருத்துவமனையை மாற்ற முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get recNameRequired => 'ஒரு பெயரை எழுதுங்கள்';

  @override
  String get recFilterCategory => 'வகை';

  @override
  String get recFilterHospital => 'மருத்துவமனை அல்லது கிளினிக்';

  @override
  String get recAnyHospital => 'எந்த மருத்துவமனையும்';

  @override
  String get recKindConsultation => 'டாக்டரைப் பார்த்த தேதி';

  @override
  String get recKindPrescription => 'மருந்துச் சீட்டுத் தேதி';

  @override
  String get recKindStudy => 'ஸ்கேன் எடுத்த தேதி';

  @override
  String get recKindDischarge => 'டிஸ்சார்ஜ் தேதி';

  @override
  String recNameOnDocument(String name) {
    return 'ஆவணத்தில் உள்ள பெயர்: $name';
  }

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
      'ரிப்போர்ட்டில் உள்ள வரம்பு வழக்கத்துக்கு மாறாகத் தெரிகிறது. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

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
    return 'பக்கம் $page-இலும் எழுதப்பட்டுள்ளது.';
  }

  @override
  String rvAlsoOnPageDifferentDose(int page) {
    return 'பக்கம் $page-இலும் வேறு டோஸுடன் எழுதப்பட்டுள்ளது. எது சரி எனச் சரிபாருங்கள்.';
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
  String get rvReasonOcrSplitDate =>
      'ஸ்கேனில் தேதி பிரிந்து படிக்கப்பட்டது; சரிபாருங்கள்.';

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
  String get rvFieldRange => 'வரம்பு';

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
      'இது \"impression\" பகுதியிலிருந்து எடுக்கப்பட்டது; நோயறிதல் என்று குறிக்கப்படவில்லை. சரிபாருங்கள்.';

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
  String get rvDiagnosisLabel => 'நோயறிதல் (ஆவணத்தில் எழுதியிருந்தால் மட்டும்)';

  @override
  String get rvNextVisitLabel => 'அடுத்த வருகை (மறு வருகைத் தேதி)';

  @override
  String get rvNextVisitHelp => 'அடுத்த வருகை';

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
  String get rvVisitTimeHelp => 'வருகை நேரம்';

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
      'இந்த எழுத்துகள் ஆவணத்தில் அப்படியே இல்லை. இது டைப் செய்து சேர்க்கப்பட்டிருக்கலாம், பல வரிகளிலிருந்து படிக்கப்பட்டிருக்கலாம், அல்லது ஸ்கேனில் வேறுவிதமாகப் படிக்கப்பட்டிருக்கலாம். அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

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
  String get rvReferenceInfo => 'இந்த ரிப்போர்ட்டில் உள்ள ஒப்பீட்டுத் தகவல்';

  @override
  String get rvReferenceInfoHint =>
      'ஒப்பிட்டுப் பார்க்க லேப் அச்சிட்டது. உங்கள் முடிவுகளாகச் சேமிக்கப்படாது.';

  @override
  String get rvKeepAsReference => 'ஒப்பீட்டுத் தகவலாக வை';

  @override
  String get rvTheseAreMyResults => 'இவை என் முடிவுகள்';

  @override
  String get rvMoveToReference => 'ஒப்பீட்டுத் தகவலுக்கு மாற்று';

  @override
  String get rvReasonMaybeReferenceTable =>
      'இது ஒப்பிட்டுப் பார்க்க லேப் அச்சிட்ட அட்டவணையாக இருக்கலாம், உங்கள் முடிவு அல்ல. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonRangeBelowResult =>
      'இந்த வரம்பு முடிவுக்குக் கீழே உள்ள வரியில் அச்சிடப்பட்டுள்ளது. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonCheckReferenceInfo =>
      'இது ஒப்பிட்டுப் பார்க்க லேப் அச்சிட்ட தகவல் போலத் தெரிகிறது. இவை உங்கள் முடிவுகள் அல்ல என்பதைச் சரிபாருங்கள்.';

  @override
  String get rvReasonReferenceTableUnclear =>
      'இந்த அட்டவணையின் சில வரிகள் தெளிவாகப் படிக்கப்படவில்லை. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String rvDateKindAsPrinted(String kind) {
    return '$kind (ஆவணத்தில் உள்ளபடி)';
  }

  @override
  String get rvDateKindLabel => 'தேதியின் வகை';

  @override
  String get rvDateKindHint =>
      'விருப்பம் இருந்தால் மட்டும். இந்தத் தேதி எதைக் குறிக்கிறது என்று தெரிந்தால் தேர்வு செய்யுங்கள்.';

  @override
  String rvReasonConflictingDates(String dates) {
    return 'இதற்கு வெவ்வேறு தேதிகள் அச்சிடப்பட்டுள்ளன ($dates). எது சரி எனச் சரிபாருங்கள்.';
  }

  @override
  String get rvReasonAbbreviationAmbiguous =>
      'இந்தச் சுருக்கெழுத்துக்குப் பல பொருள்கள் இருக்கலாம். அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get rvReasonAbbreviationUnknown =>
      'தெரியாத சுருக்கெழுத்து; எழுதியபடியே வைக்கப்பட்டுள்ளது. அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள்.';

  @override
  String get dsClinicalSummary => 'மருத்துவச் சுருக்கம்';

  @override
  String get dsAdmissionDate => 'மருத்துவமனையில் சேர்ந்த தேதி';

  @override
  String get dsDischargeDate => 'டிஸ்சார்ஜ் தேதி';

  @override
  String get dsWard => 'வார்டு';

  @override
  String get dsBriefHistory => 'சுருக்கமான வரலாறு';

  @override
  String get dsPresentingComplaints => 'வந்தபோது இருந்த பிரச்சினைகள்';

  @override
  String get dsPastHistory => 'முந்தைய உடல்நல வரலாறு';

  @override
  String get dsHospitalCourse => 'மருத்துவமனையில் அளித்த சிகிச்சை';

  @override
  String get dsExamination => 'பரிசோதனையில் கண்டவை';

  @override
  String get dsVitals => 'முக்கிய உடல் அளவீடுகள் (BP, நாடி)';

  @override
  String get dsDischargeCondition => 'டிஸ்சார்ஜின்போது இருந்த நிலை';

  @override
  String get dsDiagnoses => 'நோயறிதல்கள்';

  @override
  String dsDiagnosisN(int n) {
    return 'நோயறிதல் $n';
  }

  @override
  String get dsProcedures => 'செய்யப்பட்ட சிகிச்சை முறைகள்';

  @override
  String dsProcedureN(int n) {
    return 'சிகிச்சை முறை $n';
  }

  @override
  String get dsEcgEcho => 'ECG மற்றும் ECHO';

  @override
  String dsEcgN(int n) {
    return 'ECG $n';
  }

  @override
  String dsEchoN(int n) {
    return 'ECHO $n';
  }

  @override
  String get dsInvestigations => 'பிற பரிசோதனைகள்';

  @override
  String dsInvestigationN(int n) {
    return 'பரிசோதனை $n';
  }

  @override
  String get dsFollowUpInstructions => 'மறு வருகை அறிவுரைகள்';

  @override
  String dsInstructionN(int n) {
    return 'அறிவுரை $n';
  }

  @override
  String get dsMedicinesAtDischarge => 'டிஸ்சார்ஜின்போது தந்த மருந்துகள்';

  @override
  String get dsAsWritten => 'எழுதியபடி';

  @override
  String get dsFindings => 'கண்டவை (Findings)';

  @override
  String get dsItemDate => 'தேதி';

  @override
  String get dsStageAdmission => 'சேர்ந்தபோது';

  @override
  String get dsStageProvisional => 'தற்காலிகம்';

  @override
  String get dsStageFinal => 'இறுதி';

  @override
  String get dsStageLabel => 'நோயறிதல் வகை';

  @override
  String get dsAddDiagnosis => 'நோயறிதலைச் சேர்';

  @override
  String get dsAddProcedure => 'சிகிச்சை முறையைச் சேர்';

  @override
  String get dsAddEcg => 'ECG சேர்';

  @override
  String get dsAddEcho => 'ECHO சேர்';

  @override
  String get dsAddInvestigation => 'பரிசோதனையைச் சேர்';

  @override
  String get dsAddInstruction => 'அறிவுரையைச் சேர்';

  @override
  String get dsAddVitals => 'முக்கிய உடல் அளவீடுகளைச் சேர்';

  @override
  String get dsNoneFound =>
      'ஆவணத்தில் எதுவும் கிடைக்கவில்லை. எழுதியிருந்தால் சேருங்கள்.';

  @override
  String get dsRoute => 'எடுக்கும் வழி';

  @override
  String get rvReasonOtherDetailUnrecognised =>
      'செயலிக்குத் தெரியாத தலைப்பிலிருந்து படிக்கப்பட்டது. சரிபாருங்கள் அல்லது நீக்குங்கள்.';

  @override
  String get odOtherDetails => 'கண்டறிந்த பிற விவரங்கள்';

  @override
  String get odOtherDetailsHelp =>
      'ஆவணத்தில் உள்ள, தனிப் புலம் இல்லாத விவரங்கள். வைத்திருக்க வேண்டாதவற்றைத் திருத்துங்கள் அல்லது நீக்குங்கள்.';

  @override
  String get odLabel => 'தலைப்பு';

  @override
  String get odValue => 'மதிப்பு';

  @override
  String get odAdd => 'விவரத்தைச் சேர்';

  @override
  String get odRemove => 'விவரத்தை நீக்கு';

  @override
  String get rvChooseWhoFor =>
      'சேமிக்க, இந்தப் பதிவு யாருக்கு என்று தேர்ந்தெடுங்கள்.';

  @override
  String get rvShowMe => 'காட்டு';

  @override
  String get rvSaveStorageFailed =>
      'கோப்பை இந்த போனில் சேமிக்க முடியவில்லை. இடம் உள்ளதா எனப் பார்த்து மீண்டும் முயற்சி செய்யுங்கள்.';

  @override
  String get rfCheckReason =>
      'கிளவுட் AI இந்த மதிப்பை உறுதிப்படுத்த முடியவில்லை. மூல ஆவணத்துடன் சரிபாருங்கள்.';

  @override
  String rfSuggestionReason(String value) {
    return 'கிளவுட் AI வேறு மதிப்பைப் பரிந்துரைக்கிறது: $value. நீங்கள் தேர்வு செய்யும் வரை இந்த போனில் படித்த மதிப்பே வைக்கப்படும்.';
  }

  @override
  String get rfFoundReason =>
      'இந்த போனில் படிக்கப்படவில்லை. கிளவுட் AI இதை ஆவணத்தில் கண்டது. மூலத்துடன் பொருந்தினால் மட்டும் வைத்திருங்கள்.';

  @override
  String get rfFoundTitle => 'கிளவுட் AI கண்டது';

  @override
  String get rfAccept => 'ஏற்கவும்';

  @override
  String get rfDismiss => 'நீக்கு';

  @override
  String get rfNothingToCheck =>
      'எல்லா மதிப்புகளும் இந்த போனில் தெளிவாகப் படிக்கப்பட்டன. கிளவுட் AI-க்கு எதுவும் அனுப்பப்படவில்லை.';

  @override
  String rfSummary(int sent, int confirmed, int suggested, int found) {
    return 'கிளவுட் AI $sent மதிப்புகளைச் சரிபார்த்தது: $confirmed உறுதி, $suggested பரிந்துரைகள் சரிபார்க்க, $found விடுபட்ட மதிப்புகள் கண்டறியப்பட்டன.';
  }

  @override
  String get rfAddedReason =>
      'ஆவணத்தை கிளவுட் AI தானாகப் படித்ததில் இருந்து சேர்க்கப்பட்டது; இந்த போனில் படிக்கப்படவில்லை. மூலத்துடன் பொருந்தினால் மட்டும் வைத்திருங்கள்.';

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
      'பதிவுகளும் ஆவணக் கோப்புகளும் இந்த ஆப்பின் தனிப்பட்ட சேமிப்பில் வைக்கப்பட்டு, இந்த போனில் பூட்டப்பட்டு (encrypted) இருக்கும். அவற்றின் சாவிகள் போனின் பாதுகாப்பான சாவி சேமிப்பில் இருக்கும்.';

  @override
  String get privacyPointNoBackups =>
      'இவை போன் பேக்கப்பிலோ கிளவுட் பேக்கப்பிலோ சேர்க்கப்படாது. கணக்கு (account) எதுவும் இல்லை.';

  @override
  String get privacyPointUploadCloud =>
      'அமைப்பின்போது நீங்கள் ஒப்புக்கொண்டபடி, சில பக்கங்கள் Google Gemini மூலம் சரிபார்க்க இந்த ஆப்பின் கிளவுட் சேவைக்கு அனுப்பப்படும் (பக்கப் புகைப்படமும் அதிலிருந்து படித்த உரையும்; கண்டறியப்பட்ட அடையாள எண் வரிகள் கருப்பாக மறைக்கப்படும்). ஒரு ஆவணத்திற்கு “கிளவுட் AI மூலம் படி” என்பதையும் தட்டலாம். ஆப்பின் கிளவுட் சேவை அவற்றைச் சேமிப்பதில்லை.';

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
  String get cloudAiTitle => 'கிளவுட் AI மூலம் படி (விருப்பப்பட்டால்)';

  @override
  String get cloudAiWhat =>
      'ஆப் போனிலேயே படிக்கும்போது சில விவரங்கள் விடுபட்டால் அல்லது புகைப்படம் தெளிவாக இல்லாவிட்டால், அந்த ஒரு ஆவணத்தை மட்டும் படித்து விவரங்களைப் பரிந்துரைக்கும்படி கிளவுட் AI-யிடம் கேட்கலாம். சேமிப்பதற்கு முன் எல்லாவற்றையும் நீங்களே சரிபார்த்து உறுதிசெய்வீர்கள்.';

  @override
  String get cloudAiWhen =>
      'ஒரு ஆவணத்தில் “கிளவுட் AI மூலம் படி” (அல்லது “கிளவுட் AI மூலம் கையெழுத்தைப் படி”) என்பதைத் தட்டினால் மட்டுமே முழு ஆவணமும் இவ்வாறு படிக்கப்படும். இதைத் தவிர, அமைப்பின்போது நீங்கள் ஒப்புக்கொண்ட கிளவுட் சரிபார்ப்பு, சில பக்கங்களை Google Gemini மூலம் சரிபார்க்கத் தானாக அனுப்பும்.';

  @override
  String get cloudAiSent =>
      'அனுப்பப்படுவது: இந்த போனில் ஆவணத்திலிருந்து படித்த எழுத்து மட்டும்; அந்த எழுத்து பயன்படாவிட்டால் அல்லது ஆவணம் கையெழுத்து / ஸ்கேன் போலத் தெரிந்தால், அதன் புகைப்படம் அல்லது பக்கங்களின் படங்கள் (6 வரை). இது இந்த ஆப்பின் கிளவுட் AI சேவைக்குச் சென்று, ஆப் உரிமையாளர் தேர்ந்தெடுத்த AI நிறுவனத்திற்கு அனுப்பப்படும். ஆப் அதைச் சேமிப்பதில்லை.';

  @override
  String get cloudAiAskTitle => 'கையெழுத்தை அனுப்பும் முன் கேள்';

  @override
  String get cloudAiAskSubtitle =>
      'பக்கப் படங்கள் இந்த போனை விட்டுச் செல்லும் முன், என்ன அனுப்பப்படும், யாருக்கு என்று காட்டு (பரிந்துரைக்கப்படுகிறது).';

  @override
  String get devModeOn => 'டெவலப்பர் விருப்பங்கள் இயக்கப்பட்டன';

  @override
  String get devModeOff => 'டெவலப்பர் விருப்பங்கள் நிறுத்தப்பட்டன';

  @override
  String get devShowReadText => 'படித்த எழுத்தைக் காட்டு';

  @override
  String get devReadTextTitle => 'படித்த எழுத்து';

  @override
  String get devReadTextWarning =>
      'டெவலப்பர் பார்வை — மருத்துவ விவரங்கள் உள்ளன. இது இந்த போனிலேயே இருக்கும்; எதுவும் அனுப்பப்படாது.';

  @override
  String get devReadTextStoredNote =>
      'பதிவுடன் சேமித்த எழுத்து (மருத்துவமனை அடையாள எண்கள் நீக்கப்பட்டன).';

  @override
  String get devReadTextMethodPdf => 'முறை: PDF எழுத்து';

  @override
  String get devReadTextMethodOcr => 'முறை: OCR';

  @override
  String devReadTextQuality(int percent) {
    return 'எழுத்துத் தரம்: $percent%';
  }

  @override
  String devReadTextPages(int read, int total) {
    return 'பக்கங்கள்: $total-இல் $read';
  }

  @override
  String devReadTextLines(int count) {
    return 'வரிகள்: $count';
  }

  @override
  String devReadTextLowConfidence(int count) {
    return 'குறியிட்டவை: OCR உறுதியாக இல்லாத வரிகள் ($count)';
  }

  @override
  String devReadTextPage(int page) {
    return 'பக்கம் $page';
  }

  @override
  String get devReadTextEmpty =>
      'இந்த ஆவணத்திலிருந்து எழுத்து எதுவும் படிக்கப்படவில்லை.';

  @override
  String get devCopyAll => 'எல்லாவற்றையும் நகலெடு';

  @override
  String get devTextCopied => 'எழுத்து நகலெடுக்கப்பட்டது';

  @override
  String get todayTitle => 'இன்று';

  @override
  String todayTitleFor(String name) {
    return 'இன்று — $name';
  }

  @override
  String get todayLoadError => 'இன்றைய திட்டத்தைக் காட்ட முடியவில்லை.';

  @override
  String get todayMedicinesToday => 'இன்றைய மருந்து நினைவூட்டல்கள்';

  @override
  String get todayNoMedicineReminders =>
      'இன்றைக்கு மருந்து நினைவூட்டல்கள் எதுவும் அமைக்கப்படவில்லை.';

  @override
  String get todayManageReminders => 'நினைவூட்டல்களை அமை';

  @override
  String get todaySetMedicineReminders => 'மருந்து நினைவூட்டல் அமை';

  @override
  String get todayThisWeek => 'இந்த வாரம்';

  @override
  String get todayNextAppointment => 'அடுத்த வருகை';

  @override
  String get todayViewAll => 'எல்லாம் பார்';

  @override
  String get todayViewAllAppointmentsSemantics => 'வருகை அட்டவணையைப் பார்';

  @override
  String get todayDueSoon => 'விரைவில் வருபவை';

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
    return '$time மணிக்கான $name: எடுத்ததாகக் குறி';
  }

  @override
  String todayUndoDose(String name, String time) {
    return '$time மணிக்கான $name: செயல்தவிர்';
  }

  @override
  String get todayUndoButton => 'செயல்தவிர்';

  @override
  String get todayTimeNotSet => 'நேரம் அமைக்கவில்லை';

  @override
  String get todayView => 'பார்';

  @override
  String get todayNoUpcomingAppointments => 'வரவிருக்கும் வருகைகள் இல்லை';

  @override
  String get todayAddAppointmentAction => 'வருகையை அமை';

  @override
  String get todayAddReport => 'ரிப்போர்ட்டைச் சேர்';

  @override
  String get todayAddReportText =>
      'மருந்துச் சீட்டு அல்லது லேப் ரிப்போர்ட்டைப் புகைப்படம் எடுங்கள், அல்லது ஒரு PDF-ஐத் தேர்ந்தெடுங்கள்.';

  @override
  String get todaySetRemindersText =>
      'ஒவ்வொரு நேரத்திலும் நினைவூட்டல் பெறுங்கள், எடுத்த டோஸை இங்கே குறியுங்கள்.';

  @override
  String get todayAddAppointment => 'வருகையை அமை';

  @override
  String get todayAddAppointmentText =>
      'அடுத்த டாக்டர் சந்திப்பை ஒரே இடத்தில் குறித்து வையுங்கள்.';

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
  String get todayRemindersToday => 'இன்றைய நினைவூட்டல்கள்';

  @override
  String get todayReminderAnyTime => 'எந்த நேரத்திலும்';

  @override
  String get todayReminderOverdue => 'நேரம் கடந்துவிட்டது';

  @override
  String todayReminderOnDay(String date, String time) {
    return '$date · $time';
  }

  @override
  String get todayViewAllRemindersSemantics => 'எல்லா நினைவூட்டல்களையும் பார்';

  @override
  String get todayFamilyHint =>
      'யாருடைய பதிவுகளைப் பார்க்க வேண்டும் என்று தேர்ந்தெடுங்கள்.';

  @override
  String get todayAddMember => 'உறுப்பினரைச் சேர்';

  @override
  String get todayDosePending => 'எடுக்க வேண்டியது';

  @override
  String get todayViewDetails => 'விவரங்களைப் பார்';

  @override
  String get todayViewAllMedicinesSemantics =>
      'எல்லா மருந்து நினைவூட்டல்களையும் பார்';

  @override
  String get todayMarkTakenButton => 'எடுத்ததாகக் குறி';

  @override
  String get trShowInTamil => 'தமிழில் காட்டு';

  @override
  String get trHideTranslation => 'மொழிபெயர்ப்பை மறை';

  @override
  String get trMachineLabel => 'இயந்திர மொழிபெயர்ப்பு — தவறாக இருக்கலாம்';

  @override
  String get trUnsafe => 'இந்த உரையை பாதுகாப்பாக மொழிபெயர்க்க முடியவில்லை';

  @override
  String get trFailed => 'மொழிபெயர்க்க முடியவில்லை. பிறகு மீண்டும் முயலுங்கள்.';

  @override
  String get trTranslating => 'இந்த போனிலேயே மொழிபெயர்க்கிறது…';

  @override
  String get trDownloading =>
      'தமிழ் மாதிரி பதிவிறக்கப்படுகிறது (சுமார் 30 MB)…';

  @override
  String get trDownloadFailed =>
      'தமிழ் மாதிரியைப் பதிவிறக்க முடியவில்லை. இணைய இணைப்பைச் சரிபார்த்து மீண்டும் முயலுங்கள்.';

  @override
  String get trKeptAsWritten =>
      'மருந்துப் பெயர்கள், எண்கள், டோஸ், தேதிகள், பரிசோதனைப் பெயர்கள் எழுதியபடியே வைக்கப்படும்.';

  @override
  String get trConsentTitle => 'தமிழ் மொழிபெயர்ப்பு மாதிரியைப் பதிவிறக்கவா?';

  @override
  String get trConsentSize =>
      'மொழிபெயர்க்க, Google ML Kit-இன் தமிழ் மொழி மாதிரி போனில் தேவை. இது ஒரு முறை மட்டும் பதிவிறக்கப்படும் (சுமார் 30 MB). Wi-Fi பயன்படுத்துவது நல்லது.';

  @override
  String get trConsentOnPhone =>
      'அதன் பிறகு மொழிபெயர்ப்பு இந்த போனிலேயே நடக்கும். உங்கள் பதிவுகளின் உரை எங்கும் அனுப்பப்படாது.';

  @override
  String get trConsentAccuracy =>
      'இயந்திர மொழிபெயர்ப்பு தவறாக இருக்கலாம். அசல் உரை எப்போதும் திரையில் இருக்கும்; டாக்டரிடம் சரிபாருங்கள்.';

  @override
  String get trConsentDelete =>
      'அமைப்புகள் → மொழி பகுதியில் இந்த மாதிரியை நீக்கலாம்.';

  @override
  String get trConsentDownload => 'பதிவிறக்கு';

  @override
  String get trConsentNotNow => 'இப்போது வேண்டாம்';

  @override
  String get trMedicalWords => 'மருத்துவச் சொற்கள்';

  @override
  String trNameOnReport(String name) {
    return 'ரிப்போர்ட்டில் உள்ள பெயர்: $name';
  }

  @override
  String get trMeaningTitle => 'இதன் பொருள்';

  @override
  String get trGlossaryNote =>
      'இது இந்தச் சொல்லுக்கான பொது விளக்கம், உங்கள் முடிவைப் பற்றியது அல்ல. உங்கள் முடிவுகளைப் பற்றி டாக்டரிடம் கேளுங்கள்.';

  @override
  String trGlossarySemantics(String tamil) {
    return 'தமிழ்ப் பெயர்: $tamil. பொருளைப் பார்க்கத் தொடவும்.';
  }

  @override
  String get trModelTitle => 'தமிழ் மொழிபெயர்ப்பு மாதிரி';

  @override
  String get trModelDownloaded =>
      'பதிவிறக்கப்பட்டது, இந்த போனில் உள்ளது (சுமார் 30 MB).';

  @override
  String get trModelNotDownloaded =>
      'பதிவிறக்கப்படவில்லை. “தமிழில் காட்டு” தொட்டு நீங்கள் ஒப்புக்கொண்டால் மட்டுமே பதிவிறக்கப்படும்.';

  @override
  String get trModelDelete => 'நீக்கு';

  @override
  String get trModelDeleteTitle => 'தமிழ் மொழிபெயர்ப்பு மாதிரியை நீக்கவா?';

  @override
  String get trModelDeleteMessage =>
      'சுமார் 30 MB இடம் கிடைக்கும். உங்கள் பதிவுகள் மாறாது. “தமிழில் காட்டு” மூலம் மீண்டும் பதிவிறக்கலாம்.';

  @override
  String get trModelDeleted => 'தமிழ் மொழிபெயர்ப்பு மாதிரி நீக்கப்பட்டது';

  @override
  String get trModelDeleteFailed => 'தமிழ் மாதிரியை நீக்க முடியவில்லை';

  @override
  String get ppTranslateTitle => 'தமிழ் மொழிபெயர்ப்பு';

  @override
  String get ppTranslate1 =>
      'ஆப் தமிழில் இருக்கும்போது, ஆவணத்தின் உரைக்குக் கீழே “தமிழில் காட்டு” தொடலாம். முதல் முறை, நீங்கள் ஒப்புக்கொண்ட பிறகு மட்டும், போன் Google ML Kit-இலிருந்து தமிழ் மொழி மாதிரியைப் பதிவிறக்கும் (சுமார் 30 MB). அதன் பிறகு மொழிபெயர்ப்பு போனிலேயே நடக்கும்: உங்கள் பதிவுகளின் உரை எங்கும் அனுப்பப்படாது. மருந்து, பரிசோதனைப் பெயர்கள், எண்கள், டோஸ், தேதிகள் எழுதியபடியே வைக்கப்படும்; அசல் உரை எப்போதும் காட்டப்படும்; மொழிபெயர்ப்புகள் ஆப் மூடும் வரை நினைவகத்தில் மட்டும் இருக்கும். அமைப்புகள் → மொழி பகுதியில் மாதிரியை நீக்கலாம்.';

  @override
  String get permInternetReasonTr =>
      'நீங்கள் ஒப்புக்கொண்ட பிறகு தமிழ் மொழிபெயர்ப்பு மாதிரியை ஒரு முறை பதிவிறக்க, மற்றும் கிளவுட் AI வசதி உள்ள பதிப்புகளில் நீங்கள் தேர்ந்தெடுத்த ஒரு ஆவணத்தை அனுப்ப மட்டும் பயன்படுகிறது. இல்லையெனில் உங்கள் பதிவுகள் ஒருபோதும் வெளியே அனுப்பப்படாது.';

  @override
  String get permNetworkReasonTr =>
      'Google-இன் ML Kit நூலகங்கள் (உரை அறிதல், மொழிபெயர்ப்பு) சேர்த்தது; உதாரணமாக தமிழ் மாதிரியைப் பதிவிறக்கும் முன் போன் இணையத்தில் உள்ளதா என்று பார்க்கும். ஆப் தானாக இதைப் பயன்படுத்துவதில்லை.';

  @override
  String get trendsTitle => 'உடல்நலம்';

  @override
  String get trendsTestResultsTab => 'உடல்நல நுண்ணறிவு';

  @override
  String get trendsMedicinesTakenTab => 'எடுத்த மருந்துகள்';

  @override
  String get trendsLoadError => 'உங்கள் பதிவுகளைக் காட்ட முடியவில்லை.';

  @override
  String get trendsEmptyTitle => 'இன்னும் பரிசோதனை முடிவுகள் இல்லை';

  @override
  String get trendsEmptyMessage =>
      'பதிவுகளில் லேப் ரிப்போர்ட்டைச் சேர்த்து, அதன் முடிவுகளைச் சரிபார்த்த பிறகு, உடல்நல நுண்ணறிவு இங்கே தோன்றும்.';

  @override
  String get trendsAddRecord => 'பதிவைச் சேர்';

  @override
  String get trendsFootnote =>
      'தேதி உள்ள ரிப்போர்ட்டுகளில் எண்ணாக எழுதிய முடிவுகள் மட்டுமே வரைபடத்தில் காட்டப்படும். ரிப்போர்ட்டில் உள்ள வரம்பு லேபுக்கு லேப் மாறலாம்.';

  @override
  String get trendsOpenReport => 'ரிப்போர்ட்டைத் திற';

  @override
  String get trendsDateUnknownHint =>
      'இந்த ரிப்போர்ட்டுகளில் தேதி இல்லை, அதனால் இவை வரைபடத்தில் இல்லை.';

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
    return 'நிழலிட்ட பகுதி: கடைசி ரிப்போர்ட்டில் உள்ள வரம்பு ($range)';
  }

  @override
  String trendsLatestRange(String range) {
    return 'கடைசி ரிப்போர்ட்டில் உள்ள வரம்பு: $range';
  }

  @override
  String trendsChartSemantics(String name, int count, String from, String to) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$name வரைபடம்: $from முதல் $to வரை $count முடிவுகள். மதிப்புகள் கீழே உள்ளன.',
      one:
          '$name வரைபடம்: $from முதல் $to வரை 1 முடிவு. மதிப்புகள் கீழே உள்ளன.',
    );
    return '$_temp0';
  }

  @override
  String get trendsDoseHistoryLoadError => 'டோஸ் வரலாற்றைக் காட்ட முடியவில்லை.';

  @override
  String get trendsNoDosesTitle => 'காட்ட இன்னும் டோஸ் இல்லை';

  @override
  String get trendsNoDosesMessage =>
      'நினைவூட்டல் நேரம் உள்ள ஒவ்வொரு மருந்தும், ஒவ்வொரு வாரமும் எத்தனை டோஸ் எடுத்தீர்கள் என்பதுடன் இங்கே தோன்றும்.';

  @override
  String get trendsNoDosesDueTitle => 'இன்னும் எந்த மருந்து அளவும் வரவில்லை';

  @override
  String get trendsNoDosesDueMessage =>
      'முதல் மருந்து நேரம் வந்த பிறகு உங்கள் மருந்துகள் இங்கே தோன்றும். உங்கள் நினைவூட்டல்களை நினைவூட்டல்கள் பகுதியில் பார்க்கவும்.';

  @override
  String get trendsSeeReminders => 'நினைவூட்டல்களைப் பார்';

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

  @override
  String get trendsSearchHint => 'பரிசோதனை அல்லது உடல் பகுதியைத் தேடு';

  @override
  String get trendsLast6Months => 'கடந்த 6 மாதங்கள்';

  @override
  String get trendsLast12Months => 'கடந்த 12 மாதங்கள்';

  @override
  String get trendsNoMatchTitle => 'பொருந்தும் பரிசோதனை முடிவுகள் இல்லை';

  @override
  String get trendsNoMatchMessage =>
      'வேறு பெயர் அல்லது தேதி வரம்பை முயற்சி செய்யுங்கள்.';

  @override
  String get trendsClearFilters => 'தேடலையும் தேதிகளையும் அழி';

  @override
  String get trendsAllResultsOfTest => 'அனைத்து முடிவுகள்';

  @override
  String get trendsChartNeedsTwoDates =>
      'வரைபடத்துக்கு, 2 அல்லது அதற்கு மேற்பட்ட தேதிகளில் எண்ணாக எழுதிய முடிவுகள் தேவை.';

  @override
  String get trendsGroupBloodCount => 'இரத்த அணுக்கள்';

  @override
  String get trendsGroupSugar => 'இரத்தச் சர்க்கரை';

  @override
  String get trendsGroupKidney => 'சிறுநீரகச் செயல்பாடு';

  @override
  String get trendsGroupLiver => 'கல்லீரல் செயல்பாடு';

  @override
  String get trendsGroupThyroid => 'தைராய்டு';

  @override
  String get trendsGroupElectrolytes => 'எலக்ட்ரோலைட்டுகள் (உப்புகள்)';

  @override
  String get trendsGroupCholesterol => 'லிப்பிட் (கொழுப்பு) பரிசோதனை';

  @override
  String get trendsGroupUrine => 'சிறுநீர்';

  @override
  String get trendsGroupVitaminsMinerals => 'வைட்டமின்கள், தாதுக்கள்';

  @override
  String get trendsGroupBloodChemistry => 'இரத்த வேதியியல்';

  @override
  String get trendsGroupOther => 'மற்ற பரிசோதனைகள்';

  @override
  String trendsGroupTestCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பரிசோதனைகள்',
      one: '1 பரிசோதனை',
    );
    return '$_temp0';
  }

  @override
  String trendsResultDate(String kind, String date) {
    return '$kind: $date';
  }

  @override
  String trendsResultHospital(String name) {
    return 'மருத்துவமனை: $name';
  }

  @override
  String trendsResultFromReport(String title) {
    return 'ரிப்போர்ட்: $title';
  }

  @override
  String trendsGroupByTestName(String group) {
    return 'குழு: $group (பரிசோதனையின் பெயரை வைத்து)';
  }

  @override
  String trendsGroupByPanel(String group) {
    return 'குழு: $group (ரிப்போர்ட்டில் உள்ள பகுதித் தலைப்பை வைத்து)';
  }

  @override
  String trendsGroupShared(String group) {
    return 'குழு: $group (பல பகுதிகளில் வரும் பரிசோதனை; ரிப்போர்ட்டில் பகுதி அச்சிடப்படவில்லை)';
  }

  @override
  String get trendsGroupInferredNote =>
      'குழுக்களை ஆப் சேர்க்கிறது. அவை ரிப்போர்ட்டில் அச்சிடப்பட்டவை அல்ல.';

  @override
  String get trendsGroupBloodChemistryHint => 'பல பகுதிகளில் வரும் பரிசோதனைகள்';

  @override
  String get trendsLatestResult => 'சமீபத்திய முடிவு';

  @override
  String get trendsNoRangePrinted =>
      'இந்த ரிப்போர்ட்டில் வரம்பு அச்சிடப்படவில்லை';

  @override
  String trendsUnit(String unit) {
    return 'அலகு: $unit';
  }

  @override
  String get trendsOtherUnitsTitle => 'வேறு அலகிலும் பதிவாகியுள்ளது';

  @override
  String get trendsOtherUnitsHint =>
      'வெவ்வேறு அலகுகளில் உள்ள மதிப்புகள் தனியாகக் காட்டப்படும்; ஒரே வரைபடத்தில் சேர்க்கப்படுவதில்லை.';

  @override
  String trendsMedicineInstructions(String text) {
    return 'சேமித்த வழிமுறைகள்: $text';
  }

  @override
  String get trendsOvReports => 'லேப் ரிப்போர்ட்டுகள்';

  @override
  String get trendsOvTests => 'பரிசோதனைகள்';

  @override
  String get trendsOvLatest => 'சமீபத்திய ரிப்போர்ட்';

  @override
  String get trendsOvOutside => 'அச்சிட்ட வரம்புக்கு வெளியே';

  @override
  String get trendsOverviewSemantics => 'சுருக்கம்';

  @override
  String trendsOneReportNote(String name) {
    return '$name பெயரில் இன்னொரு லேப் ரிப்போர்ட்டைச் சேர்த்தால், காலப்போக்கிலான ஒப்பீடுகள் இங்கே தோன்றும்.';
  }

  @override
  String get trendsOneReportNoteNoName =>
      'இன்னொரு லேப் ரிப்போர்ட்டைச் சேர்த்தால், காலப்போக்கிலான ஒப்பீடுகள் இங்கே தோன்றும்.';

  @override
  String get trendsOutsideTitle => 'ரிப்போர்ட்டின் வரம்புக்கு வெளியே';

  @override
  String get trendsOutsideHint =>
      'ஒவ்வொரு முடிவும் அதன் சொந்த ரிப்போர்ட்டில் அச்சிட்ட வரம்புடன் மட்டுமே ஒப்பிடப்படுகிறது.';

  @override
  String get trendsAboveRange => 'ரிப்போர்ட்டின் வரம்பை விட அதிகம்';

  @override
  String get trendsBelowRange => 'ரிப்போர்ட்டின் வரம்பை விட குறைவு';

  @override
  String get trendsChangesTitle => 'காலப்போக்கில் மாற்றங்கள்';

  @override
  String get trendsChangesHint =>
      'தேதி உள்ள 2 அல்லது அதற்கு மேற்பட்ட ரிப்போர்ட்டுகளில், ஒரே அலகில் எண்ணாக உள்ள பரிசோதனைகள்.';

  @override
  String trendsLatestLine(String value, String date) {
    return 'சமீபத்தியது: $value · $date';
  }

  @override
  String trendsPreviousLine(String value, String date) {
    return 'முந்தையது: $value · $date';
  }

  @override
  String get trendsLatestResultsTitle => 'சமீபத்திய முடிவுகள்';

  @override
  String get trendsOpenHistory => 'வரலாற்றைத் திற';

  @override
  String get frStateGeminiVerified => 'கிளவுட் AI சரிபார்த்தது';

  @override
  String get frStateVerificationFailed => 'இந்த போனில் சரிபார்க்கப்பட்டது';

  @override
  String get cvConsentTitle => 'உங்கள் ஆவணங்களின் கிளவுட் சரிபார்ப்பு';

  @override
  String cvConsentIntro(String appName) {
    return 'படிப்பதில் ஏற்படும் தவறுகளைக் கண்டறிய, $appName சில பக்கங்களை இரண்டாவது முறை பார்க்க ஒரு கிளவுட் AI சேவைக்கு (Google Gemini) அனுப்புகிறது.';
  }

  @override
  String get cvConsentWhen =>
      'எப்போது: போன் படிக்கக் கடினமாக இருந்த பக்கங்கள், மற்றும் லேப் ரிப்போர்ட்டுகள், மருந்துச் சீட்டுகள், டிஸ்சார்ஜ் சுருக்கங்களின் பக்கங்கள்.';

  @override
  String get cvConsentWhat =>
      'என்ன அனுப்பப்படுகிறது: பக்கத்தின் புகைப்படமும், அதிலிருந்து போன் படித்த உரையும். மருத்துவமனை அடையாள எண்கள் (UHID, MR எண் போன்றவை) உள்ள வரிகள், போன் கண்டறியும் இடங்களில் கருப்பாக மறைக்கப்படும். பெயர்கள் போன்ற பக்கத்தின் மற்ற விவரங்கள் தெரியக்கூடும்.';

  @override
  String get cvConsentFreeTier =>
      'இந்தக் கிளவுட் சேவை தற்போது Google-இன் இலவச Gemini அடுக்கைப் பயன்படுத்துகிறது. அனுப்பப்படுவதை Google தன் சேவைகளை மேம்படுத்தப் பயன்படுத்தலாம்; Google-இல் உள்ளவர்கள் அதைப் பார்க்கவும் கூடும்.';

  @override
  String get cvConsentLimits =>
      'கிளவுட் AI-யும் தவறு செய்யலாம். முக்கியமான மதிப்புகளுக்கு அதன் வாசிப்பு நீங்கள் உறுதிசெய்வதற்கான பரிந்துரை மட்டுமே. எதுவும் உறுதியாகச் சரி என்று குறிக்கப்படாது.';

  @override
  String get cvConsentStored =>
      'உங்கள் பதிவுகள் இந்த போனில் மட்டுமே சேமிக்கப்படும். பெறுவதை ஆப்பின் கிளவுட் சேவை வைத்திருக்காது.';

  @override
  String get cvConsentAgree => 'ஒப்புக்கொண்டு தொடரவும்';

  @override
  String get cvConsentUpdateTitle =>
      'புதியது: உங்கள் ஆவணங்களின் கிளவுட் சரிபார்ப்பு';

  @override
  String get cvChecking => 'கிளவுட் AI மூலம் சரிபார்க்கிறது…';

  @override
  String cvCheckingPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count பக்கங்களை கிளவுட் AI மூலம் சரிபார்க்கிறது…',
      one: '1 பக்கத்தை கிளவுட் AI மூலம் சரிபார்க்கிறது…',
    );
    return '$_temp0';
  }

  @override
  String get cvSkip => 'தவிர்';

  @override
  String get cvSkipHint =>
      'தவிர்க்கலாம்: சரிபார்ப்பு பின்னர் முடியும்; நீங்கள் சேமிப்பது உங்களுக்குத் தெரியாமல் மாறாது.';

  @override
  String get cvReviewChecked =>
      'கிளவுட் AI சரிபார்த்தது. அதுவும் தவறு செய்யலாம், எனவே மதிப்புகளைப் பாருங்கள்.';

  @override
  String get cvReviewPending =>
      'கிளவுட் சரிபார்ப்பு முடியவில்லை. பின்னர் இயங்கும்; அது கண்டறிவது நீங்கள் சரிபார்க்கப் பதிவில் காட்டப்படும்.';

  @override
  String get cvReviewUnavailable =>
      'கிளவுட் சரிபார்ப்பு இப்போது கிடைக்கவில்லை. மதிப்புகள் இந்த போனில் மட்டுமே சரிபார்க்கப்பட்டன.';

  @override
  String cvReviewFindings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'சரிபார்க்க $count விஷயங்களை கிளவுட் AI கண்டறிந்தது.',
      one: 'சரிபார்க்க 1 விஷயத்தை கிளவுட் AI கண்டறிந்தது.',
    );
    return '$_temp0';
  }

  @override
  String cvReasonDiffers(String value) {
    return 'பக்கத்தில் “$value” என்று கிளவுட் AI படித்தது. சரிபாருங்கள்.';
  }

  @override
  String get cvReasonUnreadable =>
      'பக்கத்தில் இதை கிளவுட் AI-ஆல் படிக்க முடியவில்லை. சரிபாருங்கள்.';

  @override
  String get cvReasonNotFound =>
      'இந்த மதிப்பு பக்கத்தில் கிளவுட் AI-க்குக் கிடைக்கவில்லை. சரிபாருங்கள்.';

  @override
  String cvReasonAmbiguous(String what) {
    return '$what குறித்து கிளவுட் AI-க்கு உறுதியில்லை. சரிபாருங்கள்.';
  }

  @override
  String get cvAmbDecimal => 'தசமப் புள்ளி';

  @override
  String get cvAmbUnit => 'அலகு';

  @override
  String get cvAmbDosage => 'அளவு';

  @override
  String get cvAmbNegation => '“இல்லை” என்ற சொல்';

  @override
  String get cvAmbAssociation => 'இந்த மதிப்பு எந்தப் பெயருக்குரியது என்பது';

  @override
  String get cvAmbOther => 'வாசிப்பு';

  @override
  String cvAutoCorrected(String from, String to) {
    return 'பக்கத்தில் “$to” என்று கிளவுட் AI படித்தது (போன் “$from” என்று படித்தது).';
  }

  @override
  String get cvMissingTitle => 'கிளவுட் AI: சரிபார்க்க வேண்டிய உரை';

  @override
  String cvMissingItem(int page, String text) {
    return 'பக்கம் $page: “$text” பக்கத்தில் உள்ளது, ஆனால் போன் படிக்கவில்லை.';
  }

  @override
  String cvRowDiffersItem(int page, String ocr, String image) {
    return 'பக்கம் $page: போன் “$ocr” என்று படித்தது, கிளவுட் AI “$image” என்று படித்தது.';
  }

  @override
  String get cvAddToNotes => 'குறிப்புகளில் சேர்';

  @override
  String get cvDismiss => 'நீக்கு';

  @override
  String get cvAddedToNotes => 'குறிப்புகளில் சேர்க்கப்பட்டது.';

  @override
  String get cvStatusCloudChecked => 'கிளவுட் AI சரிபார்த்தது';

  @override
  String get cvStatusPending => 'கிளவுட் சரிபார்ப்பு நிலுவையில்';

  @override
  String get cvStatusFailed =>
      'கிளவுட் சரிபார்ப்பு முடியவில்லை. மதிப்புகள் இந்த போனில் சரிபார்க்கப்பட்டன.';

  @override
  String get cvStatusUnavailable =>
      'கிளவுட் சரிபார்ப்பு கிடைக்கவில்லை. மதிப்புகள் இந்த போனில் சரிபார்க்கப்பட்டன.';

  @override
  String get cvStatusNotChecked =>
      'கிளவுட் சரிபார்ப்புக்கு முன் சேமிக்கப்பட்டது';

  @override
  String get cvStatusLocal => 'இந்த போனில் சரிபார்க்கப்பட்டது';

  @override
  String cvValuesToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'சரிபார்க்க $count மதிப்புகள்',
      one: 'சரிபார்க்க 1 மதிப்பு',
    );
    return '$_temp0';
  }

  @override
  String get cvValuesToCheckBody =>
      'சேமித்ததிலிருந்து வேறுபட்டு இவற்றை கிளவுட் சரிபார்ப்பு படித்தது. சேமித்த மதிப்புகள் மாற்றப்படவில்லை.';

  @override
  String get cvUseCloudReading => 'கிளவுட் வாசிப்பைப் பயன்படுத்து';

  @override
  String get cvKeepSaved => 'சேமித்த மதிப்பை வை';

  @override
  String cvSavedValue(String value) {
    return 'சேமித்தது: $value';
  }

  @override
  String cvCloudValue(String value) {
    return 'கிளவுட் AI: $value';
  }

  @override
  String get cvUpdated => 'புதுப்பிக்கப்பட்டது.';

  @override
  String get cvDevModeTitle => 'கிளவுட் சரிபார்ப்பு முறை';

  @override
  String get cvModeEconomy =>
      'சிக்கனம்: சந்தேகமான பக்கங்களும் மதிப்புகளும் மட்டும்';

  @override
  String get cvModeBalanced =>
      'சமநிலை: சந்தேகமானவை, மற்றும் முழு லேப் ரிப்போர்ட்டுகள், மருந்துச் சீட்டுகள், டிஸ்சார்ஜ் சுருக்கங்கள்';

  @override
  String get cvModeHigh => 'உயர் துல்லியம்: ஒவ்வொரு பக்கமும்';
}
