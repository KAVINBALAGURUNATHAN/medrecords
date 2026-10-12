# Tamil glossary (தமிழ் சொற்பட்டியல்)

**Status: machine-drafted. A native Tamil speaker must review all Tamil strings
(`l10n_parts/*_ta.arb`) before release.**

Style used for the Tamil strings:

- Simple, spoken-friendly formal Tamil for older readers; polite imperative
  ("…செய்யுங்கள்") in sentences, short verb forms on buttons ("சேமி", "நீக்கு").
- Avoid heavy Sanskritised words. Where Tamil speakers normally use the
  English medical word, the transliteration is used (டாக்டர், ரிப்போர்ட், ஸ்கேன், டோஸ்).
- Numbers and times in Western digits (10, 9:30). Times: "முற்பகல் 9:30" / "பிற்பகல் 4:30".
- Not translated: anything read from documents (medicine and test names, values,
  units, doctor and hospital names, extracted text), text the user typed, the
  medicine-name list, and prescription abbreviations such as "BD", "1-0-1".
- The app name "MedRecords" stays in English.
- Technical names (SQLCipher, AES-256, Android Keystore, PIN, AI, PDF) stay in English.

## Key terms

| English | Tamil | Notes |
|---|---|---|
| Medical records | மருத்துவப் பதிவுகள் | |
| Record | பதிவு (pl. பதிவுகள்) | bottom tab "பதிவுகள்" |
| Document | ஆவணம் | |
| Appointment | டாக்டர் சந்திப்பு / சந்திப்பு | |
| Visit (tab) | வருகைகள் | short tab label |
| Reminder | நினைவூட்டல் | |
| Notification | அறிவிப்பு | |
| Medicine | மருந்து (pl. மருந்துகள்) | |
| Dose | டோஸ் | "மருந்து அளவு" for strength/amount |
| Taken | எடுத்தேன் (button) / எடுக்கப்பட்டது (status) | |
| Skip / Skipped | தவிர் (button) / தவிர்க்கப்பட்டது (status) | |
| Missed | தவறியது; missed dose = தவறிய டோஸ் | |
| Lab report | லேப் ரிப்போர்ட் | clearer than "ஆய்வக அறிக்கை" |
| Report | ரிப்போர்ட் | |
| Test (lab test) | பரிசோதனை | |
| Prescription | மருந்துச் சீட்டு | |
| Bill | பில் | |
| Scan | ஸ்கேன் | |
| Discharge summary | டிஸ்சார்ஜ் சுருக்கம் | |
| Follow-up (visit) | மறு வருகை | |
| Doctor | டாக்டர் | |
| Hospital | மருத்துவமனை | |
| Emergency card | அவசர அட்டை | |
| Blood group | இரத்த வகை | |
| Allergy | ஒவ்வாமை (அலர்ஜி) | |
| Family member | குடும்ப உறுப்பினர் | |
| Settings | அமைப்புகள் | |
| Backup | பேக்கப் | |
| Restore | மீட்டெடு | |
| Password | கடவுச்சொல் | |
| App lock | ஆப் பூட்டு | |
| Encrypted | பூட்டப்பட்டது (encrypted) | |
| Today | இன்று | bottom tab |
| More | மேலும் | bottom tab |
| Trends | மாற்றங்கள் | |
| Share with doctor | டாக்டரிடம் பகிர் | |
| Search | தேடு | |
| Save / Delete / Edit / Cancel | சேமி / நீக்கு / திருத்து / ரத்து செய் | |
| Morning / Afternoon / Evening / Night | காலை / மதியம் / மாலை / இரவு | parts of the day |
| Before food / After food | சாப்பாட்டுக்கு முன் / சாப்பாட்டுக்குப் பின் | |
| Tablet / Capsule / Syrup | மாத்திரை / கேப்ஸ்யூல் / சிரப் | |
| Check (verify) | சரிபார் | |
| Language | மொழி | the row title is "Language / மொழி" in both languages |

## Records, review and processing terms

| English | Tamil | Notes |
|---|---|---|
| Check this (chip) | சரிபாருங்கள் | review screen; the handwriting consent text quotes it |
| Confirm (button) | உறுதிசெய் | |
| Found in document / Not found in document | ஆவணத்தில் உள்ளது / ஆவணத்தில் இல்லை | |
| Original (document) | அசல் ஆவணம் | "compare with the original" = அசல் ஆவணத்துடன் ஒப்பிட்டுப் பாருங்கள் |
| Cloud AI | கிளவுட் AI | |
| Built-in rules | ஆப்பின் சொந்த முறை | the on-phone reader, not "rules" literally |
| Handwriting | கையெழுத்து | |
| Page | பக்கம் | |
| Photo / Image | புகைப்படம் / படம் | |
| File | கோப்பு | |
| Result / Unit / Method | முடிவு / அலகு / முறை | lab table columns |
| Reference range (on report) | ரிப்போர்ட்டில் உள்ள அளவு; short: ரேஞ்ச் | |
| High / Low | அதிகம் / குறைவு | |
| Within range | அளவுக்குள் உள்ளது | |
| Diagnosis | நோய் கண்டறிதல் | |
| Sample (collection) date | மாதிரி எடுத்த தேதி | |
| Follow-up instructions | மறு வருகை அறிவுரைகள் | |
| Dosage / Frequency / Duration | மருந்து அளவு / எத்தனை முறை / எத்தனை நாள் | |
| Once / Twice / 3 times a day | தினமும் ஒரு முறை / 2 முறை / 3 முறை | |
| Every other day | ஒரு நாள் விட்டு ஒரு நாள் | |
| Only when needed | தேவைப்படும்போது மட்டும் | "(SOS)" kept |
| At bedtime | தூங்கும் முன் | |
| On an empty stomach | வெறும் வயிற்றில் | |
| Injection / Ointment / Eye drops | ஊசி / களிம்பு / கண் சொட்டு மருந்து | other forms transliterated: கிரீம், ஜெல், லோஷன், இன்ஹேலர், சாஷே |
| Vaccination / Referral | தடுப்பூசி / பரிந்துரைக் கடிதம் | document types |
| Filter (records) | வடிகட்டு | |
| Discard | விட்டுவிடு | |
| Unassigned | யாருக்கும் ஒதுக்கப்படவில்லை | |

Sentences built from parts (medicine schedules) use Tamil word order: the time
of day comes before the amount ("காலையில் 1 மாத்திரை, இரவில் 1"). A stored
default title that only repeats the English type name ("Lab Report") is shown
as the Tamil type name; typed or extracted titles are shown as written.

## Appointments, people, emergency card, summary, backup and security

| English | Tamil | Notes |
|---|---|---|
| Unassigned (records of no one) | ஒதுக்கப்படாதவை | "Unassigned records" = ஒதுக்கப்படாத பதிவுகள் |
| Upcoming / Past | வரவிருப்பவை / முடிந்தவை | appointment list headers |
| Schedule appointment | சந்திப்பை ஏற்பாடு செய் | |
| Source document | மூல ஆவணம் | |
| Me / Mother / Father | நான் / அம்மா / அப்பா | relation suggestions; the tapped label is stored as typed. "Me" and "நான்" both mark the user |
| Grandmother / Grandfather | பாட்டி / தாத்தா | |
| Spouse / Son / Daughter | கணவன் / மனைவி / மகன் / மகள் | |
| Brother / Sister | சகோதரன் / சகோதரி | |
| Emergency contact | அவசரத் தொடர்பு | |
| Conditions | உடல்நலப் பிரச்சினைகள் | emergency card |
| Implants / devices | உடலில் பொருத்திய கருவிகள் | |
| Age / Sex / Gender | வயது / பாலினம் | |
| Diagnosis | நோயறிதல் (pl. நோயறிதல்கள்) | |
| Health summary | உடல்நலச் சுருக்கம் | doctor-summary PDF title |
| Flag High / Low | அதிகம் / குறைவு | |
| Range (reference) | வரம்பு | |
| Privacy policy | தனியுரிமைக் கொள்கை | in-app only; docs/privacy_policy.md stays English |
| Open-source licences | ஓப்பன்-சோர்ஸ் உரிமங்கள் | |
| Screen lock | திரைப் பூட்டு | |
| Unlock | திற | |
| Hide in recent apps | சமீபத்திய ஆப்ஸ் பட்டியலில் மறை | |
| Share / Copy | பகிர் / நகலெடு | |
| Clear | அழி | |

Notification wording: "நாளை முற்பகல் 10:30 மணிக்கு டாக்டர் சந்திப்பு உள்ளது." Phone menu names
(Settings → Safety & emergency …) and buttons of other apps stay in English.

| Due (dose) | எடுக்க வேண்டும் | "Due at 9:00 AM" = "முற்பகல் 9:00-க்கு எடுக்க வேண்டும்" |
| Overdue | தாமதம் | "Overdue since …" = "… முதல் தாமதம்" |
| As needed (SOS) | தேவைப்படும்போது | "SOS" itself is not translated |
| Once a day / 3 times a day | நாளுக்கு ஒரு முறை / நாளுக்கு 3 முறை | |
| Dose history | டோஸ் வரலாறு | |
| Pause / Resume reminders | நினைவூட்டல்களை நிறுத்திவை / மீண்டும் தொடங்கு | |
| Course finished | மருந்து காலம் முடிந்தது | |
| Alarm mode | அலாரம் முறை | |
| On: … / Off: … (setting descriptions) | இயக்கப்பட்டது: … / அணைக்கப்பட்டது: … | |
| Turn on | இயக்கு | |
| Undo | செயல்தவிர் | |
| Repeat test | மீண்டும் பரிசோதனை | |
| Reference range | சாதாரண அளவு | |
| Result (test) | முடிவு (pl. முடிவுகள்) | |
| Upcoming | வரவிருப்பவை | |
| Everyone (person filter) | அனைவரும் | |
| Prescribed (as prescribed by Dr X) | எழுதியபடி ("Dr X எழுதியபடி") | |
| Weekday / month names | from intl (`ta` locale) | e.g. "வெள்ளி, 2 அக்டோபர் 2026" |
