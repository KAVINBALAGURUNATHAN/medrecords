# Real-document benchmark (private)

This kit measures how well the app's automatic reading ("extraction") works on
**your own real medical documents**, using the same scoring as the synthetic
test reports. The documents, your answer keys and the reports stay on this PC
in a folder that git ignores.

## Privacy rules (read first)

1. Real documents go **only** in `test_messy/real/`. That folder is listed in
   `.gitignore` ("real medical documents: never commit"), so git will not pick
   it up. The kit checks this every time it runs and **refuses to run** if the
   folder is not ignored or if any file in it is tracked by git.
2. Never paste these files, the answer keys or the reports into a chat, an
   issue, an email or an AI assistant. They contain names and medical details.
3. The console output shows only file names and counts. Document text and
   values appear only in files inside `test_messy/real/`.
4. Cloud engines (Gemini) would send the document text to an outside service.
   **The kit has no automatic de-identification.** A cloud run on real
   documents is refused unless you set `REAL_ALLOW_CLOUD=1` yourself. Only do
   that for copies from which you have removed names, ID numbers, phone
   numbers and addresses. Local engines (`rules`, `ollama`, `local`) never
   leave this PC; their cached replies are kept in `test_messy/real/.llm_cache/`.
5. Use file names that do not contain a person's name (for example
   `rx_2026_03.pdf`, not `grandma_cardiology.pdf`): file names are printed in
   the console.

## What the PC can read

| File | Readable on the PC? |
|---|---|
| PDF with a text layer (you can select text in a PDF viewer) | Yes, read exactly like the app does |
| Scanned PDF (picture of a page) | No: the app uses OCR (ML Kit), which only runs on Android |
| Photo (`.jpg`, `.jpeg`, `.png`) | No, same reason |

For a scanned PDF or a photo, add a text file with the **same name** and the
ending `.txt`, containing the document's text (for example, copy the text the
app's OCR produced on the phone, or type it). If a `.txt` exists, it is always
used instead of reading the PDF. Documents that cannot be read are skipped with
a notice.

## Folder layout

Per document, in `test_messy/real/`:

| File | What it is |
|---|---|
| `<name>.pdf` / `.jpg` / `.jpeg` / `.png` | the document |
| `<name>.txt` | optional text (required for photos and scanned PDFs) |
| `<name>.answers.draft.json` | a draft answer key written by the kit; **check it** |
| `<name>.answers.json` | your checked answer key; only these documents are scored |

## Step by step

Open Git Bash in the project folder and make Flutter available:

```bash
export PATH="$HOME/development/flutter/bin:$PATH"
```

1. **Copy documents** into `test_messy/real/` (create the folder if needed).
   Add `<name>.txt` for photos and scanned PDFs.
2. **Make drafts:**
   ```bash
   flutter test test_messy/real_draft_test.dart
   ```
   For every document without an answer key, this writes
   `<name>.answers.draft.json`, pre-filled with what the app extracted. Existing
   drafts are kept; to replace them run with `REAL_DRAFT_OVERWRITE=1` in front.
3. **Check and correct every draft** against the document (any text editor).
   The draft is the app's guess and **will contain mistakes**; if you copy it
   unchecked, the score is meaningless. See "Answer key format" below.
4. **Rename** each checked draft from `<name>.answers.draft.json` to
   `<name>.answers.json`.
5. **Run the benchmark:**
   ```bash
   CORPUS=real flutter test test_messy/extractor_comparison_test.dart
   ```
   Optional, the detailed single-extractor report:
   ```bash
   CORPUS=real flutter test test_messy/messy_documents_test.dart
   ```
   Local LLM engines can be added, e.g. `CORPUS=real EXTRACTORS=rules,ollama ...`.
6. **Read the report** in `test_messy/real/REPORT_REAL.md` (comparison) and
   `test_messy/real/REPORT_REAL_RULES.md` (detailed). The console only shows the
   summary numbers.

A different folder can be used with `REAL_DIR=/path/to/folder` in front of any
command. It must be outside any git repository, or ignored by git.

## Answer key format

```json
{
  "document_type": "prescription",
  "type_clear": true,
  "from_ocr": false,
  "doctor":    {"expect": "found",   "value": "<name as written>"},
  "hospital":  {"expect": "found",   "value": "<clinic as written>"},
  "patient":   {"expect": "found",   "value": "<patient as written>"},
  "date":      {"expect": "found",   "value": "2026-03-14"},
  "diagnosis": {"expect": "missing", "value": null},
  "follow_up": {"expect": "found",   "value": "2 weeks"},
  "medicines": [
    {"name_key": "metformin",
     "dosage": {"expect": "found", "value": "500mg"},
     "frequency": {"expect": "found", "value": "1-0-1"},
     "duration": {"expect": "found", "value": "30d"},
     "instructions": {"expect": "missing", "value": null},
     "uncertain": false}
  ],
  "lab_results": null
}
```

- `expect` is one of:
  - `found`: clearly written; `value` is the exact value as written.
  - `missing`: not in the document; anything extracted counts as invented.
  - `uncertain`: present but hard to read or ambiguous; the app should flag it
    for review (`value` = the text as written, may be null).
  - `ignore`: not scored. A field left out of the file is also not scored.
- `document_type`: `prescription`, `labReport`, `doctorVisit`, `scan`,
  `dischargeSummary`, `appointment`, `invoice`, `vaccination`, `referral`,
  `other`. Set `type_clear` to `false` if the document gives too little
  evidence for any type (then "needs review" is the correct answer).
- `from_ocr`: `true` when the text came from OCR (photo/scan `.txt`).
- Dates are `yyyy-mm-dd`. `follow_up` is a date or a written interval
  (`"2 weeks"`).
- `medicines`: one entry per medicine. `name_key` is one lower-case word that
  appears in the medicine name (`"metformin"`). Sub-fields may also be a plain
  text (= found) or `null` (= missing). `uncertain: true` if the line itself is
  hard to read. Add medicines the draft missed; delete rows it invented.
  `null` instead of a list = medicines not scored; `[]` = the document has none.
- `lab_results`: `[{"name_key": "haemoglobin", "value": "13.5", "unit": "g/dL",
  "range": "12.0 - 15.0", "uncertain": false}]`, or `null` (not scored).
- `description` (optional) and the `_instructions` and `"review": true` entries
  from the draft are ignored; the benchmark notes how many review flags remain.

Invalid answer keys stop the run with the file and field name (never the value).

## For developers

- Loader: `test_messy/real_corpus.dart` (`loadRealCorpus()`, `writeDrafts()`,
  `assertPrivate()`). PDF text is read with pdfrx exactly like
  `LocalDocumentTextExtractor` (pages joined by a blank line, fewer than 40
  letters/digits per page = scanned).
- Self-test with synthetic files in the system temp folder (never touches
  `test_messy/real/`): `flutter test test_messy/real_kit_selftest_test.dart`.
- These tests live outside `test/`, so the normal `flutter test` does not run
  them.
