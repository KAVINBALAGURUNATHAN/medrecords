# Medical Records (local-first)

A privacy-focused personal medical records app built with Flutter. All data stays on the device.

**Phase 1 scope:** import a PDF or image, store it privately, save its metadata in SQLite, show it on a timeline, and open the original. There is no OCR, AI, cloud, or sync.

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
    storage/                 DocumentFileStore interface + local impl
    security/                AppLogger (no-PHI logging policy)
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
    timeline/presentation/   Timeline (home) screen + filter sheet
    search/presentation/     Search screen (uses DocumentSearch only)
    settings/presentation/   Settings (privacy statement)
    summary/                 "Share with doctor": DoctorSummary (domain),
                             PDF builder + OS share (data), preview screen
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

## Changing the database schema

Existing records must survive every upgrade.

1. Edit the table, then bump `schemaVersion` in `lib/core/database/app_database.dart`.
2. Run `dart run drift_dev make-migrations`. This snapshots the new schema into `drift_schemas/` and generates `app_database.steps.dart` and migration tests under `test/drift/`.
3. Implement the step in `onUpgrade` (e.g. `from1To2: (m, schema) => m.addColumn(...)`).
4. Run `flutter test`. Never drop or recreate tables that hold user data.

## Security model (Phase 1)

| Concern | What the app does |
|---|---|
| Storage location | DB and files live in app-private storage (`getApplicationSupportDirectory`): Android `/data/data/<app>/files`, iOS `Library/Application Support`. Not visible to other apps or the iOS Files app. |
| File names | Stored files get random 128-bit names, so original file names (which often contain patient names) are not kept on disk. |
| Original integrity | Import copies byte-for-byte. The source and stored copy are never modified. |
| Viewing | PDFs and images render **inside the app** from bytes. Files are never handed to other apps. |
| Picker temp copies | The file picker's cache copy is cleared after import or cancel. |
| Path traversal | The file store only accepts references it generated. |
| Android backup | `allowBackup=false` and data-extraction rules exclude all data from cloud backup and device transfer. |
| Logging | Only `AppLogger`, which logs nothing in release builds and never logs user data or exception messages. |
| Network | The app makes no network calls. |
| Git | `.gitignore` blocks PDFs, databases, keys, and `.env` files. Never commit real documents, even as test fixtures. |

### Share with doctor

Timeline overflow menu → **Share with doctor** → choose the person → preview → **Share PDF**.

- The summary (`DoctorSummary`) is built only from saved records, copied as written: latest age/gender with its document date, test results (latest + up to 4 earlier values; units never mixed; High/Low only when the value and range are plain numbers), medicines from prescriptions dated in the last 180 days ("as prescribed on <date>"), diagnoses written in documents, and the list of documents. Nothing is interpreted.
- The PDF is written to `<temp>/doctor_summary/` (earlier summaries deleted first) and handed to the OS share sheet (`share_plus`); the user chooses the recipient. The app uploads nothing. Platforms without file sharing (Linux, web) show the preview only.
- **Font limitation:** the PDF uses only the built-in Helvetica fonts (no bundled font). They cover Latin-1 text and common typographic marks only; other scripts (for example Tamil or Hindi) appear as `?` in the PDF, with a note to check the originals. The in-app preview shows them correctly. Bundling a Noto font as a `fontFallback` would remove this limitation.

### Encryption: planned seams

- **Files:** add an `EncryptedDocumentFileStore implements DocumentFileStore` (e.g. AES-GCM per file). Swap it in `main.dart`. Callers already work with bytes only.
- **Database:** `AppDatabase.open()` is the only place a connection is created. Switch it to SQLCipher there.
- **Keys:** generate a random data key and store it with `flutter_secure_storage` (Android Keystore / iOS Keychain), injected into the two classes above.

### Known gaps (to address before real-world use)

- Data is **not encrypted at rest** beyond OS-level device encryption.
- iOS: Application Support is included in iCloud/iTunes backups by default. It should be marked excluded from backup, or the files encrypted.
- No app lock (biometric/PIN). Screenshots and the app switcher preview are not blocked.
