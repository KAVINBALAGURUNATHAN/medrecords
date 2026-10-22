# Medical Records (local-first)

A privacy-focused personal medical records app built with Flutter. All data stays on the device.

Import a PDF or photo, store it encrypted, and let the app suggest its details (date, doctor, tests, medicines) for you to check before saving. There is no account and no sync.

**AI reading = rules on the device + optional cloud reading.** Text comes from the PDF itself or from on-device OCR (ML Kit text recognition, bundled). Built-in rules then suggest the details; nothing leaves the phone. Builds that enable it (`--dart-define=CLOUD_AI=true` plus `CLOUD_BACKEND_URL`) also offer a per-document, consented "Read with cloud AI" through the app's own service in `backend/`, and every value it returns is checked against the document text. The earlier on-device language model (flutter_gemma) was removed on 2026-10-06: it was off by default, added about 300 MB to the APK, and scored worse than the rules on the held-out benchmark (`test_messy/REPORT_COMPARISON_heldout.md`).

## Architecture

```
UI (presentation)  ──►  DocumentRepository (domain interface)
                              │
                 DriftDocumentRepository (data)
                    │                    │
              AppDatabase           DocumentFileStore (interface)
              (Drift/SQLite)        LocalDocumentFileStore
```

```
lib/
  main.dart                  wiring: storage dir, DB, repository
  app.dart / app_scope.dart  MaterialApp + dependency hand-off to widgets
  core/
    database/                AppDatabase, schema version, migrations
    storage/                 DocumentFileStore interface, EncryptedDocumentFileStore
                             (AES-256-GCM), plain LocalDocumentFileStore (tests)
    security/                AppLogger (no-PHI logging policy), SecretStore,
                             EncryptionKeyManager, SecureStartup
    theme/                   AppTheme (colours, shapes, component styles)
    widgets/                 shared UI: buttons, MetadataRow, Empty/Error/
                             Loading states, AppSearchBar, chips, dialogs
    utils/                   date formatting
  features/
    documents/
      domain/                MedicalDocument, DocumentType, DocumentRepository,
                             DocumentQuery (filters + text), DocumentSearch
      data/                  Drift table + repository, LocalDocumentSearch,
                             DocumentPicker (file picker / camera, temp cleanup)
      presentation/          Add-record flow, Review, Details, Viewer screens,
                             widgets/DocumentCard
    processing/              Reading documents: PDF text / ML Kit OCR, classifier,
                             RuleBasedMedicalExtractor (production), grounding,
                             CloudDocumentReader (optional cloud reading), and the
                             LLM plumbing used by cloud reading and the benchmarks
    timeline/presentation/   Timeline (home) screen + filter sheet
    search/presentation/     Search screen (uses DocumentSearch only)
    settings/presentation/   Settings (privacy statement, security section)
    security/                App lock (local_auth), lock screen, FLAG_SECURE
    backup/                  Encrypted backup/restore (.mrbak)
    summary/                 "Share with doctor": DoctorSummary (domain),
                             PDF builder + OS share (data), preview screen
    emergency/               Emergency card per person: EmergencyDetails,
                             EmergencyCard + plain text (domain), Drift repo,
                             tel:/share/clipboard seams (data), card/edit screens
drift_schemas/               exported schema snapshots (one per version)
```

Rules:
- Screens only use `DocumentRepository`. They never import Drift or `dart:io`.
- File bytes go through `DocumentFileStore`. The UI never sees a filesystem path.
- The database stores an opaque file reference (random name), not an absolute path. iOS changes the container path between installs.

## Run

Flutter SDK location: `~/development/flutter` (add `~/development/flutter/bin` to PATH, or call it by full path).

```bash
flutter pub get
flutter run              # with an Android emulator/device connected
flutter test             # data-layer tests
flutter analyze
```

After changing any Drift table, regenerate code:

```bash
dart run build_runner build
```

## Release build

`pubspec.yaml` `version: 1.0.0+1` sets `versionName` (1.0.0) and `versionCode` (1). Increase the `+N` for every Play upload.

Release builds are shrunk with R8 (`isMinifyEnabled`, `isShrinkResources`; keep rules in `android/app/proguard-rules.pro`, kept resources in `android/app/src/main/res/raw/keep.xml`).

**Signing.** Create an upload keystore once, outside the repo:

```bash
keytool -genkey -v -keystore ~/keys/medrecords-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then copy `android/key.properties.example` to `android/key.properties` and fill in `storePassword`, `keyPassword`, `keyAlias` (`upload`) and `storeFile` (path to the `.jks`). `key.properties`, `*.jks` and `*.keystore` are ignored by version control; never commit them.

> **Back up the keystore and its passwords** (for example a password manager plus an offline copy). If you lose them you cannot publish updates to the app under the same listing (with Play App Signing the upload key can be reset through Play support, but that takes time; without it the app can never be updated).

```bash
flutter build appbundle --release   # build/app/outputs/bundle/release/app-release.aab (for Play)
flutter build apk --release         # build/app/outputs/flutter-apk/app-release.apk
```

Without `android/key.properties` the release build is **signed with the debug key** and Gradle prints a warning. That is fine for local testing only: such a build cannot be uploaded to Play, and Android will not install it over a build signed with a different key (or the other way round) unless the app is uninstalled first, which deletes all its data.

## Changing the database schema

Existing records must survive every upgrade.

1. Edit the table, then bump `schemaVersion` in `lib/core/database/app_database.dart`.
2. Run `dart run drift_dev make-migrations`. This snapshots the new schema into `drift_schemas/` and generates `app_database.steps.dart` and migration tests under `test/drift/`.
3. Implement the step in `onUpgrade` (e.g. `from1To2: (m, schema) => m.addColumn(...)`).
4. Run `flutter test`. Never drop or recreate tables that hold user data.

Schema v10 adds indexes only (no data changes): `document_id` on `lab_results`, `medicines`, `bill_items`; `person_id` and `document_id` on `medication_plans` and `reminders`; `documents(person_id)`; and `documents(document_date, created_at)` for the timeline order, replacing the index on `document_date` alone.

Schema v11 adds a nullable `page` column to `lab_results` and `medicines`: the page of the original the row was read from (PDF text and OCR pages are joined with a blank line; `TextExtractionResult.pageStartLines` records where each page starts). Rows saved before v11 keep `NULL`; nothing is guessed.

### Extraction safety (rules + AI)

- `RecordChecks` (every extractor): a document date far in the future (except appointment slips), a follow-up before the document date, a non-numeric result where a numeric range is printed, a unit neither written nor known, and a range with numbers but no range form are made UNCERTAIN. Lab rows / medicines get their page.
- `HybridMedicalExtractor` (benchmarks, and the app's cloud text reading via `HybridMedicalExtractor.merge`): per field and per list row (rows matched by normalised test name): agree -> FOUND; rules only -> kept if written, else UNCERTAIN; AI only -> kept only if written (dates: the same calendar date must be written), else dropped; disagree -> the written one wins; both written -> UNCERTAIN with the AI reading named in the reason; neither -> the rules' value UNCERTAIN, the AI value never shown. A timeout or malformed reply falls back to the rules (`ExtractorOutput.llmFailure`).
- `GroundingValidator`: numbers match as whole numbers; OCR digit look-alikes (O/0, l/1) only ever give UNCERTAIN.
- Lab results on the details screen: exact repeats (same test and specimen, result, unit, and range/method when both printed) are shown once with "Printed twice in this report" / "Also printed on page N"; different measurements of the same test are shown separately. All rows stay stored.

### Handwriting (cloud page images)

On-device OCR reads print, not handwriting. In builds with cloud reading:

- **What is sent.** `DocumentProcessingService.cloudInputFor`: a photo is sent as the photo; a PDF is sent as **whole rendered pages** (`PdfPageImageRenderer`: long edge 1600 px, JPEG 80, at most 6 pages; the UI says when more pages exist) when it is a scan (OCR text or no text) or its text yields few details (`handwritingLikely`: poor text, a prescription without medicines, or 3 of date/doctor/hospital/patient missing); otherwise only the extracted text, as before. Pages are rendered only after consent and kept in memory only.
- **Consent.** The review screen shows "Read handwriting with cloud AI" when page images would be sent. The first tap per document opens a sheet saying what is sent (the photo / N page pictures), to whom (your app's server, then the AI provider its `PROVIDER` names, read from `/healthz`), that the server keeps nothing, and that every value must be checked; with "Always ask" (default) or "Don't ask again on this phone" (`CloudConsentPreference`, OS secure store; Settings → Cloud AI → "Ask before sending handwriting"). Text input keeps the per-document dialog.
- **Evidence boxes.** The service may return `evidence_box: {page, box: [x0, y0, x1, y1]}` (0–1000) per value; boxes are validated on the server and again in the app (`EvidenceBox.tryParse`: on a sent page, ordered, at least 0.4% per side, at most 60% of the page). The review screen shows "From the document:" with a crop of that region (tap to enlarge) only for a valid box. Values read from images stay UNCERTAIN until confirmed (`groundUnverified`).
- **Medicine names.** `MedicineNameMatcher` (on-device, any source) compares an UNCERTAIN medicine name with `assets/data/medicine_names.txt` (~900 common Indian brand names and generic names, **curated by hand for this app from general knowledge; not an authoritative drug database; names only, no dosing**) using an OCR/handwriting-aware edit distance. It shows "Did you mean Mucolite SR?" when close but not exact; tapping fills the name, the row still has to be confirmed. It never auto-replaces, never suggests a different strength (numbers must match), ignores short words, needs a very close match when the first letter differs, and stays silent when two list names are equally close.
- **Cross-check.** `MedicineCrossCheck`: the same medicine (fuzzy name, same numbers) on two pages with a consistent dose becomes one row with "Also written on page N." (still to be confirmed); a different dose keeps both rows and says so.
- **Benchmark (synthetic).** `python test_messy/handwriting/generate.py` draws 18 synthetic handwritten prescriptions (fonts from google/fonts, downloaded, not committed) with `answer_key.json`; `python test_messy/handwriting/run_benchmark.py gemini|ollama` caches replies (`.llm_cache`, git-ignored; `GEMINI_API_KEY` or `GEMINI_API_KEY_FILE`; stops on 429); `flutter test test_messy/handwriting_score_test.dart` scores them through the app pipeline and writes `test_messy/REPORT_HANDWRITING.md`.

Benchmarks (synthetic only): `EXTRACTORS=rules flutter test test_messy/extractor_comparison_test.dart` (main corpus), add `CORPUS=heldout` for the held-out set; engines `ollama`, `ollama-hybrid` (Ollama on this PC), `gemini`, `gemini-hybrid` (`GEMINI_API_KEY` in the environment).

Schema v12 adds the follow-up as document information (`documents.follow_up_kind`, `follow_up_interval_value`, `follow_up_interval_unit`; NULL for older rows, where the kind is worked out from the written follow-up when read) and the `appointments` table (the one appointment system; person and source document links are `ON DELETE SET NULL`). Open follow-up visit reminders are converted into appointments in the same step (earliest per record, same alert time; any second visit reminder stays as it was).

Schema v19 adds discharge summary details: `discharge_details` (one row per record, `document_id` primary key, `ON DELETE CASCADE`: admission and discharge dates, ward, brief history, presenting complaints, past history, course in hospital, examination, vitals, condition at discharge) and `discharge_items` (`document_id` cascade, `kind` diagnosis / procedure / ecg / echo / investigation / follow_up_instruction, `position`, `item_text`, `detail`, `item_date`, `qualifier` admission / provisional / final, `page`), plus `medicines.route`. The treating consultant is the record's doctor, numeric results stay in `lab_results`, discharge medicines in `medicines`; a discharge summary is filed under its discharge date, else its document date. The same step deletes hospital identifiers: `documents.patient_id_number` and `visit_id` are set to NULL for every row (the columns stay, always NULL, so `documents` is not rebuilt) and labelled identifier values in `documents.extracted_text` (UHID, MR / MRD, IP / OP, hospital, registration, patient, visit and order numbers) are replaced by `[removed]`. Encrypted original files are never modified. Restoring an older backup runs the same step.

Schema v15 organises records as Patient → Category → Hospital → Date (data layer in `lib/features/records/`):

- `hospitals` (shared by the family): `name`, `location`, unique `match_key` (`hospitalMatchKey`: lowercase, punctuation removed, OCR look-alikes 0→o / 1,| →l inside words, "hospitals"→"hospital", "centre"→"center", leading "the" and trailing "pvt ltd" / "private limited" / "ltd" dropped).
- `hospital_visits` (per person, created only by the user): `person_id` → `people` `ON DELETE CASCADE`, `hospital_id` `ON DELETE SET NULL`, date-only `visit_date`, `notes`.
- `documents` and `appointments` gain `hospital_id` and `hospital_visit_id` (both `ON DELETE SET NULL`). The printed `hospital` text and `visit_id` are never changed.
- The v14→v15 step creates one hospital per distinct match key from `documents.hospital` (by id) then `appointments.hospital` (first name seen is the display name, first `facility_location` the location) and sets `hospital_id`. No visits are created.
- Saving or editing a document / appointment files it under the hospital with the same match key (created if new); unchanged text keeps its hospital (so merges stick).
- A record can only be in a visit of its own person (`RecordOwnership`, the one place for the rule); unassigned records cannot be linked, and a record moved to another person leaves the old visit.
- Categories (`RecordCategory`, no table): lab reports and scans → Lab reports; invoices → Bills; prescriptions and doctor visits that list medicines → Prescriptions; everything else (incl. appointment slips and doctor visits without medicines) → Other. Scheduled visits (the appointments table) are not records: they are not in Records browse, its counts or the Timeline (only Visit Schedule, Today and a hospital visit's "From your Visit Schedule"). Filed under: lab reports report date, else document date; bills the bill (document) date; appointment slips the appointment date they state, else the printed date; others the document date. Never the import date: no date → "date unknown".

Records organisation UI (`lib/features/records/presentation/`):

- **Records tab**: "By category" (default) | "Timeline" switch under the Viewing pill, remembered in the OS secure store (`RecordsViewMode`, key `records.view`). Timeline is the earlier screen, unchanged.
- **By category**: one person (or Unassigned) → four category tiles with counts → hospitals (location, count, latest date; "Hospital not known" last) → dates newest first with the kind of date ("Report date", "Bill date", "Appointment date", "Date on document"; "Date not known" last) → record cards (hospital, filed date + kind, "Added on", how it was read, "Checked by you", "Part of visit · …"). Documents open record details. App-bar titles are breadcrumbs ("Kanimozhi · Lab reports · Apollo Hospital").
- **Everyone**: a Family list (totals and per-category counts, Unassigned when present). Tapping a person opens their categories on a pushed screen; the app-wide Viewing person is NOT changed (same as Health opened for a person from a record). The Viewing pill is the one place that changes person for every tab.
- **Hospital picker** (review / record edit and appointment form): search, choose, or add new (name + location). Similar saved names are offered ("This looks like Apollo Hospital, Chennai — use it?"); a new name with the same match key reuses the saved hospital. The chosen id is saved (`NewDocumentMetadata.hospitalId`, `AppointmentDraft.hospitalId`); the printed / typed text is kept ("Printed on the document: …") unless the user ticks "Also write … on this record".
- **Visits**: visit screen (hospital, date, notes, documents by category, appointments; edit; delete only unlinks). Entry points: "Part of visit" chip on cards, "Same visit: N records · View" and "Add to a visit…" on record and appointment details, "Create visit from these records" on a Hospital screen date, and a "N records from X on date look like one visit · Link" suggestion on a person's By-category home (linked only after the user confirms). Linking another person's record is refused with a message.
- **Settings → Hospitals & clinics**: edit name/location (a name clash offers to merge), merge duplicates (select, then choose the name to keep), delete (records are kept and show under "Hospital not known").
- **Filters**: the filter sheet (timeline and search) has Category and Hospital; both respect the active person.

Schema v13 adds the `dose_log` table (`plan_id` → `medication_plans` `ON DELETE CASCADE`, nullable `person_id`, `scheduled_at`, `status` taken/skipped/missed, `acted_at`, `created_at`; unique `(plan_id, scheduled_at)`) and `medication_plans.dose_log_from`, set to the upgrade time for existing plans so days before the dose log are never shown as missed.

### Today screen, dose log and notification actions

- **Missed is derived, not written.** A planned dose without a `dose_log` row is "missed" once 2 hours (`DoseSchedule.graceWindow`) have passed. Nothing has to run at the right time (no sweep while the phone is off), marking a dose late just adds the row, and history always matches the current rule. Doses before `dose_log_from` (plan added, resumed after a pause, or the v13 upgrade) and doses of paused plans are not counted; "Course finished" stops counting on its last day. Schedules are daily (the app has no weekly / alternate-day plans).
- **Today** (first tab when medicines are available): today's doses per person (Everyone groups by person) and Morning / Afternoon / Evening / Night, big Taken / Skip buttons, Undo the same day, the next appointment, repeat tests due within 14 days, and "12 of 14 doses taken in the last 7 days". New users get a 3-step guide.
- **Notification buttons.** Dose notifications carry a payload with only the plan id and time (`dose:12:08:00[:2026-10-02]`) and Taken / Skip buttons that do not open the app. The plugin runs them in a background isolate (`onBackgroundNotificationResponse`, `@pragma('vm:entry-point')`), which does **not** open the SQLCipher database (that needs the key, the native library and locking against the running app's connection); it stores the tap in the OS secure store (`PendingDoseActionStore`), and the app applies it on start, on resume and every minute while Today is open. Taps that reach the running app are recorded at once. Tapping the notification body opens Today. A dose already marked is not notified again.
- **Alarm mode** (Settings, off by default, all medicines): a separate channel with the alarm sound, maximum importance, `fullScreenIntent`, category alarm and `FLAG_INSISTENT` (rings until Taken / Skip / dismissed). `USE_FULL_SCREEN_INTENT` is requested only when the user turns it on. Timing stays inexact (no `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM`: a few minutes late is acceptable for a reminder, and those permissions are restricted on Play). The activity has no `showWhenLocked`, so nothing medical is shown before unlocking.

### Lists and search with many records

- Lists (timeline, search, trends, medicines, emergency card, doctor summary) use `DocumentRepository.watchSummaries()`: every record with its details but without the extracted PDF/OCR text, which can be large. The details screen loads the complete record (`findById`) when it opens, so it and the edit screen still show the extracted text.
- Search watches that list once (`LocalDocumentSearch`) and filters it in memory per (debounced) query. Words found only in the extracted text are looked up in the database (`idsWithExtractedTextContaining`: SQLite `instr(lower(...))`, with text whose letters SQLite cannot lowercase checked in Dart), so results match the earlier full-text search (`test/features/documents/search_parity_test.dart`).
- Benchmark: `flutter test test/perf/list_benchmark_test.dart` (500 synthetic records, 20 lab rows each; prints timings).

## Security model

| Concern | What the app does |
|---|---|
| Storage location | DB and files live in app-private storage (`getApplicationSupportDirectory`): Android `/data/data/<app>/files`, iOS `Library/Application Support`. Not visible to other apps or the iOS Files app. |
| Database encryption | SQLCipher (`package:sqlite3` build hook, `source: sqlcipher` in `pubspec.yaml`). A random 256-bit key, created on first run, is applied as a raw key (`PRAGMA key = "x'…'"`) before any other statement; the app refuses to open the DB if the loaded library is not SQLCipher. |
| File encryption | Each original is stored as `MRENC1 \| nonce \| AES-256-GCM ciphertext \| tag` with its own random nonce and the file reference as associated data. A separate random 256-bit file key is used. Viewing decrypts into memory only. |
| Keys | Both keys are kept only in `flutter_secure_storage`: on Android encrypted with a key held in the Android Keystore, on iOS in the Keychain (this device only, not synced). Keys are never written to files, the database or logs. |
| App lock (optional, off by default) | Settings → Security → App lock. Uses the phone's own biometrics or PIN/pattern/password (`local_auth`); cannot be turned on if the phone has no screen lock. Locks on a cold start and after returning from the background (immediately / 1 min / 5 min, default 1 min). The lock screen sits above the navigator, so it also covers screens opened by a share. |
| Hide in recent apps | On by default with the app lock. Android: `FLAG_SECURE` (blank recents preview, screenshots blocked). iOS has no equivalent: the app draws a cover while inactive so the app-switcher snapshot normally shows no records, but screenshots are not blocked and the cover is best-effort. |
| File names | Stored files get random 128-bit names, so original file names (which often contain patient names) are not kept on disk. |
| Original integrity | Import copies byte-for-byte. The source and stored copy are never modified. |
| Viewing | PDFs and images render **inside the app** from bytes. Files are never handed to other apps. |
| Picker temp copies | The file picker's cache copy is cleared after import or cancel. |
| Path traversal | The file store only accepts references it generated. |
| Android backup | `allowBackup=false` and data-extraction rules exclude all data from cloud backup and device transfer. |
| Logging | Only `AppLogger`, which logs nothing in release builds and never logs user data or exception messages. Plugins: `receive_sharing_intent` logs the name of each shared file (`Log.i("FileDirectory", "File name: …")`). Release builds strip `Log.v/d/i/w` calls with R8 (`android/app/proguard-rules.pro`), so that line only reaches logcat in debug builds. |
| Network | No records are uploaded. Network is only used for the optional per-document cloud reading in builds that enable it (see Settings). |
| Git | `.gitignore` blocks PDFs, databases, keys, and `.env` files. Never commit real documents, even as test fixtures. |

### Share with doctor

Timeline overflow menu → **Share with doctor** → choose the person → preview → **Share PDF**.

- The summary (`DoctorSummary`) is built only from saved records, copied as written: latest age/gender with its document date, test results (latest + up to 4 earlier values; units never mixed; High/Low only when the value and range are plain numbers), medicines from prescriptions dated in the last 180 days ("as prescribed on <date>"), diagnoses written in documents, and the list of documents. Nothing is interpreted.
- The PDF is written to `<temp>/doctor_summary/` (earlier summaries deleted first) and handed to the OS share sheet (`share_plus`); the user chooses the recipient. The app uploads nothing. Platforms without file sharing (Linux, web) show the preview only.
- **Fonts:** Latin text uses the PDF built-in Helvetica. Tamil and Devanagari (Hindi, Marathi…) are drawn with bundled **Noto Sans Tamil** and **Noto Sans Devanagari** (Regular + Bold, unhinted static TTFs from the notofonts releases, about 460 KB in total, SIL OFL 1.1; licences in `assets/fonts/` and on the app's licence page), set as the PDF theme's `fontFallback`, so mixed English/Tamil text renders.
- **Complex-script shaping:** the `pdf` package places glyphs one by one (no OpenType shaping), which would put Tamil prefix vowel signs (ெ ே ை) after the consonant and break conjuncts. So every text run (a line, label/value pair or table cell) that contains Tamil or Devanagari is shaped by Flutter's own text engine instead (HarfBuzz via `dart:ui` `Paragraph`, with the bundled Roboto + Noto fonts registered through `FontLoader`): it is laid out at the exact width the PDF layout gives it (so it wraps like PDF text and table columns stay aligned), rasterised at 3x (216 dpi) and embedded as an image (`lib/features/summary/data/shaped_pdf_text.dart`). Latin-only text stays real, searchable PDF text, and an all-English summary contains no images. The PDF is built in passes: pass 1 records each complex-script run and its width (`ShapedTextCache`), the runs are rasterised asynchronously, pass 2 builds the final document from the cache. Each run has one colour, so its image is stored as a constant colour plus an alpha mask (a one-page Tamil summary is about 125 KB, built in under a second). If shaping is not available, runs fall back to the glyph-by-glyph Noto text. Other scripts and emoji appear as `?`, with a note to check the originals.

### Medicines and reminders

Timeline overflow menu → **Medicines** (tabs: Medicines, Reminders), or **Set up reminders** under a medicine on a record, **Remind me** in a record's Follow-up section, **Remind me to repeat this test** under test results.

- Schema v7 adds `medication_plans` and `reminders`. Backups include them (restore copies every table).
- The app only *suggests* reminder times from what is written (OD → morning; BD / 1-0-1 → morning + night; TDS → morning, afternoon, night; QID → four times; HS → night; SOS/PRN → as needed, no reminders; anything unclear → nothing) and an end date from the duration counted from the prescription date. The user confirms or edits everything. Follow-up dates from instructions like "review after 2 weeks" are shown as suggestions.
- Notifications (`flutter_local_notifications`, inexact alarms, rescheduled at app start, after every change and by the plugin after a reboot). Medicines with an end date are scheduled one day at a time for the next 14 days, so no reminder can fire after the course ends; open-ended ones repeat daily.
- Privacy: by default a notification says only "Medicine reminder — Time for a medicine. Open the app to see which." Medicine names appear only with Settings → Reminders → **Show medicine names in notifications**. Patient names and diagnoses are never included. Tapping a notification just opens the app (the app lock shows first).

### Emergency card

Timeline overflow menu → **Emergency card**, or the small red **Emergency** chip at the start of the person row (shown when the selected person — or, with All selected, anyone — has a card). One card per family member; the person picker lists "Me" first.

- Schema v8 adds `emergency_info` (primary key `person_id`, FK to `people` with `ON DELETE CASCADE`): `blood_group` (A+/A-/B+/B-/AB+/AB-/O+/O-/Unknown, enforced by a CHECK), `allergies`, `conditions`, `implants_devices`, two emergency contacts (`emergency_contact_N_name/phone/relation`), `doctor_name/phone`, `notes`, `updated_at`. Removing a person deletes their card. Backups include it.
- Schema v9 adds `documents.follow_up_time` (nullable TEXT, `HH:mm` 24-hour): the time of the next doctor visit when it is written next to the follow-up / appointment date. Existing records keep NULL (no time is guessed). Backups include it.
- Shown as entered: everything the user typed (blood group, allergies — shown first and highlighted, conditions, implants/devices, contacts, doctor, notes, "Last updated"). Empty fields are hidden. The edit screen fills or clears every field; blood group is chosen with chips; a card with nothing left in it is removed.
- App-derived, always labelled with the source: age / sex as last written in a document ("As written on <date>", same rule as the doctor summary); **Current medicines** = the person's active medicine plans (paused and finished plans are left out); **Recently prescribed** = medicines on prescriptions dated in the last 180 days, each "as prescribed on <date>" (names already listed as current are not repeated). Nothing is inferred from diagnoses or results.
- **Call** opens the phone app with the number filled in (`url_launcher`, `tel:` link; the user still taps call; no `CALL_PHONE` permission). Android 11+ needs the `<queries>` entries for `tel` (DIAL / VIEW) in `AndroidManifest.xml`. Numbers are also shown as large selectable text.
- **Share card** shows the exact plain text first, then hands it to the OS share sheet (`share_plus`). **Copy to phone's emergency info** copies the same text to the clipboard with steps to paste it into the phone's emergency information (Settings → Safety & emergency → Medical information on Android; Medical ID on iPhone). The app does **not** and cannot set that information itself.
- The card is behind the app lock like the rest of the app. **Possible future addition:** a lock-screen-accessible card. Android shows "medical info" from system settings on the lock screen; as far as we know there is no public API for an app to write it, so the copy helper is the route today. A lock-screen widget or a separate unlocked card would need its own privacy review.

### Language (English / தமிழ்)

- English (default) and Tamil. Switch in Settings → Language, in More → "Language / மொழி", or with the "English | தமிழ்" toggle on the first onboarding page. Applies at once; saved in the OS secure store (`app.language`); reminders are rescheduled with texts in the new language.
- Strings: per-area fragments in `l10n_parts/<area>_en.arb` / `<area>_ta.arb`, merged by `dart run tool/build_arb.dart` into `lib/l10n/app_en.arb` / `app_ta.arb`, then `flutter gen-l10n`. Widgets use `context.l10n`; code without a context uses `currentL10n`.
- Tamil text is drawn with the bundled Noto Sans Tamil (theme `fontFamilyFallback`).
- The doctor-summary PDF, notifications, the shared emergency-card text and the in-app privacy policy follow the chosen language (`docs/privacy_policy.md` stays English). In the PDF, Tamil (and Devanagari) runs are shaped by Flutter's text engine and embedded as images, so vowel signs and conjuncts look as in the app; Latin text stays PDF text (see Share with doctor → Complex-script shaping). To check by eye: `PDF_PNG_OUT=<dir> flutter test test/dev/summary_pdf_render_test.dart` renders a synthetic Tamil summary to PNG with pdfrx.
- **Tamil strings need native-speaker review before release.** Term choices: `docs/tamil_glossary.md`.

#### Tamil help for document data (`lib/features/translate/`)

Document data is never replaced: Tamil is shown alongside, labelled, and only when the app language is Tamil. English mode is unchanged.

- **Medical word list** `assets/data/medical_terms_ta.json` (~350 entries: common Indian lab tests, scans and clinical words, each with aliases, a Tamil name and a one-line plain meaning of what it measures / means; no interpretation, no advice). **AI-drafted; must be reviewed by a native Tamil speaker and a doctor before release.** `MedicalGlossary` matches with the trends rules (`normalizeTestName`: case, punctuation, trailing specimen ignored); a urine specimen stays part of the key so a urine test is never explained as a blood test; a name shared by two entries is dropped (a test checks there are none). The Tamil name appears under test names on record details, the lab table and record cards; tap (details) opens the meaning and "Name on report: …". Under free text, clinical words found in it are listed with their Tamil names.
- **"Show in Tamil" (தமிழில் காட்டு)** under diagnosis, notes, follow-up instructions, scan impression and medicine instructions: on-device Google ML Kit translation (`google_mlkit_translation`) behind `TextTranslator` (fake in tests). The ~30 MB Tamil model is downloaded only after a one-time consent sheet (Wi-Fi recommended, text stays on the phone); progress is an indeterminate bar (ML Kit reports no percentage). `MlKitTextTranslator.translate` refuses when the model is missing, because the plugin would otherwise download it silently. Settings → Language shows the model and can delete it.
- **Safety guards** (`translation_guard.dart`): numbers, units, dose patterns (1-0-1, ½-0-½), durations (5 days, x 5d), dates, times, and names kept as written (the record's medicines, tests, doctor, hospital, place, patient + the bundled medicine names and glossary test names) are replaced by placeholders `[1]…[n]` before translating. The result is shown only if every placeholder comes back exactly once and no number was added; otherwise "இந்த உரையை பாதுகாப்பாக மொழிபெயர்க்க முடியவில்லை". The translation is shown below the original in a box labelled "இயந்திர மொழிபெயர்ப்பு — தவறாக இருக்கலாம்".
- **Cache:** in memory for the session only (no schema change, nothing extra in backups, nothing left from deleted records).
- **Size / permissions:** ML Kit translation adds a native library `libtranslate_jni.so` (~16.4 MB arm64, ~11.6 MB armeabi-v7a, ~17.4 MB x86_64, stored uncompressed), so ~16 MB per installed phone with per-ABI splits (App Bundle) and ~45 MB in a universal APK; the word list adds ~29 KB compressed. No new Android permissions (merged manifest checked: INTERNET / ACCESS_NETWORK_STATE were already there; their reasons now mention the model download).

### Onboarding, privacy policy, disclaimers

- The app's public name is the single constant `AppInfo.name` (`lib/core/config/app_info.dart`); the privacy contact `AppInfo.privacyContact` is a placeholder (TODO before release).
- First launch shows a short skippable introduction (welcome, private by design, not medical advice, add "Me" / optional app lock). The "seen" flag is `onboarding.done` in the same OS secure store as the other preferences. Installs that already have records skip it automatically.
- Settings → **About & privacy**: in-app privacy policy (`lib/features/about/domain/privacy_policy.dart`, mirrored in `docs/privacy_policy.md` for hosting; update both), version, and open-source licences. `androidPermissions` must list every permission in `AndroidManifest.xml` (a test checks this).
- A quiet "Not medical advice — check with your doctor." line appears on Health, under lab results on record details, on the doctor-summary preview and on the emergency card edit screen.

### Upgrading from an unencrypted install

Done once by `openSecureStorage` (`lib/core/security/secure_startup.dart`) before the app opens:

- **Database:** if `medrecords.sqlite` starts with the plaintext header `SQLite format 3`, it is exported with `ATTACH … KEY` + `sqlcipher_export` into `medrecords.sqlite.encrypting` (with `user_version` copied), every table's row count is compared, then the files are swapped by rename (`→ .plaintext-old`, `.encrypting →`) and the plaintext copy is deleted. An interrupted run is repaired on the next launch (`recover()`: half-written export discarded; a missing DB is put back from `.plaintext-old`). If anything fails the original DB is kept untouched and an error screen is shown (only the error type is logged). An encrypted DB whose key is missing is never "repaired" with a new key.
- **Files:** every stored file without the `MRENC1` header is encrypted to `<ref>.tmp`, decrypted and compared, read back, then atomically renamed over the original. Idempotent and resumable; until converted, a file stays readable.

### Backup & restore

Settings → Security → **Backup & restore**.

- **Backup** writes `MedRecords-backup-YYYY-MM-DD.mrbak` and offers the share sheet or a save dialog. Contents: `manifest.json` (app version, schema version, counts, date, key of the DB copy), a consistent SQLCipher copy of the database (`sqlcipher_export` into a file encrypted with a one-off random key), and every document (decrypted from the store only in memory). Everything is encrypted with the user's password: Argon2id (46 MiB, 2 passes, random salt; parameters stored in the versioned header) → AES-256-GCM in 1 MiB chunks; chunk index in the nonce and a final-chunk flag prevent reordering and truncation, and the header is authenticated. No plaintext DB or document is written to disk; intermediate files are encrypted and deleted afterwards.
- The password needs at least 8 characters, entered twice. **It cannot be recovered.** Anyone who has the backup file *and* the password can read it.
- **Restore** asks for the password (a wrong password is told apart from a damaged file), decrypts and validates everything into an encrypted staging area, refuses backups from a newer schema, runs the normal Drift migrations on older ones, then shows the counts and asks "This replaces all records on this phone". Only then are files moved in and the rows replaced in a single database transaction; if that fails nothing changes. Old, no longer referenced files are deleted last.

### Verified by tests vs. only on a device

Host tests (`flutter test`) run against the real SQLCipher build (Windows/macOS/Linux binaries from `package:sqlite3`): DB migration and swap/recovery, wrong DB key, file encryption and its migration, backup round trip, wrong password, tampering/truncation, newer/older schema, the key manager (in-memory secure store), app-lock logic and the lock/backup screens with fake platform services.

Only verifiable on a phone: Android Keystore / iOS Keychain storage of the keys, drift's background isolate applying the key, `local_auth` prompts (biometrics, PIN fallback, lock-out), `FLAG_SECURE`, the iOS app-switcher cover, the share sheet / save dialog and file picker.

### Known gaps (to address before real-world use)

- A rooted / jailbroken or otherwise compromised phone is out of scope: malware with the app's privileges can use the keys like the app does.
- Short-lived plaintext copies exist outside the encrypted store while importing: the file picker / camera / share-in cache copy (cleared after import or cancel) and OCR page images (deleted right after OCR).
- Decrypted documents are held in memory while viewed.
- iOS: screenshots are not blocked; the app-switcher cover is best-effort.
