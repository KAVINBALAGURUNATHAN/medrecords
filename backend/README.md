# medrecords extraction backend

A small stateless service so the Flutter app never holds an AI API key. After the
user consents for a specific document, the app sends that ONE document (extracted
text or a photo) to `POST /v1/extract`; the service calls the configured cloud
model and returns structured fields.

The provider (Gemini or Claude) and model are server configuration. The app
contract does not change when the owner switches them.

## Privacy guarantees

- **No storage.** Nothing is written to disk, a database or a cache. The request
  body is held in memory only while the request is handled, then discarded.
- **No content in logs.** Each request logs only: method, path, status, latency,
  provider, model, input type (`text`/`image`) and a size bucket (e.g. `1k-10k`,
  `512KB-2MB`). Document text, image bytes, model output, provider error bodies
  and keys are never logged and never returned in errors. Unexpected exceptions
  are logged by class name only. Uvicorn's own access log is disabled in the
  Docker image. A test (`tests/test_api.py::test_logs_contain_no_document_text`)
  checks this with a sentinel string.
- **Keys from env only.** API keys come from environment variables (Secret
  Manager on Cloud Run). No keys in files; `/healthz` exposes no secrets.
- FastAPI docs/OpenAPI endpoints are disabled.

Note: the chosen cloud provider still receives the document. Check its data-use
and retention terms (and region) before going live.

## API

```
POST /v1/extract
Authorization: Bearer <APP_TOKEN>
content-type: application/json

{"schema_version": 1, "input": {"type": "text", "text": "<document text>"}}
{"schema_version": 1, "input": {"type": "image", "mime_type": "image/jpeg|image/png|image/webp", "data": "<base64>"}}
{"schema_version": 1, "input": {"type": "image", "images": [{"mime_type": "image/jpeg", "data": "<base64>"}, ...]}}
```

- 200: `{"provider": "gemini"|"claude", "model": "<model id>", "reply": {...}}`
  where `reply` follows the extraction schema (`app/prompt.py`, `app/schema.py`).
  `follow_up_time` (visit time, value `HH:mm`) was added later as an OPTIONAL
  field: `schema_version` stays 1 and replies without it are still valid.
- Page images (added later, optional, `schema_version` stays 1): `input.images` is a list of 1-6
  images of ONE document in page order (whole pages; the app renders scanned PDF pages at a 1600 px
  long edge, JPEG 80). The single `mime_type`/`data` form still works; sending both forms is
  `bad_request`. All images together count against the 8 MB limit.
- Evidence boxes (optional, image input only): any F field, medicine or lab result in `reply` may carry
  `"evidence_box": {"page": <1-based>, "box": [x0, y0, x1, y1]}` (left, top, right, bottom; integers
  0-1000 of that page image). The server drops a box that is not valid for the images sent (page out
  of range, coordinates outside 0-1000, inverted, a side under 4, or more than 60% of the page) and
  every box on text input; values are never changed. The app validates boxes again. The existing
  `evidence` string (the text as read) is unchanged.
- Errors are `{"error": "<code>"}`:

| code | status | when |
|---|---|---|
| `unauthorized` | 401 | missing/wrong bearer token, or `APP_TOKEN` not set on the server |
| `bad_request` | 400 | not JSON, `schema_version` != 1, unknown input type, empty text, bad mime type, invalid base64, empty or malformed `images` |
| `too_large` | 413 | text > 60,000 chars, image(s) > 8 MB decoded in total, more than 6 page images, raw body > 12 MB |
| `rate_limited` | 429 | the provider returned 429 |
| `model_unavailable` | 503 | provider 5xx (after one retry for Gemini, `max_retries=1` for the Claude SDK), connection failure, or server misconfiguration (no provider/key) |
| `model_error` | 502 | other provider 4xx, finish/stop reason not normal (Gemini `finishReason != STOP`; Claude `refusal`/`max_tokens`), or the reply is not a JSON object |

`GET /healthz` returns `{"ok": true, "provider": ..., "model": ...}` (or
`ok: false` with status 503 when `PROVIDER`/`MODEL` are not configured).

### POST /v1/verify (page verification)

The app sends pages of a document it has already read on the phone, to check the phone's OCR against
the page images. The app sends a page only after the person has agreed at setup; identifier lines the
phone found are blacked out on the image before upload.

```
{"schema_version": 1, "input": {"pages": [{
  "page": 1, "mime_type": "image/jpeg", "data": "<base64>",
  "ocr_rows": [{"id": "p1r3", "text": "Creatinine 11 mg/dL", "box": [x0,y0,x1,y1] | null, "confidence": 0.6 | null}],
  "targets": {"scope": "page" | "regions", "regions": [[x0,y0,x1,y1], ...],
              "fields": [{"field_key": "lab:creatinine#0.value", "value": "11", "row": "p1r3" | null}]}
}, ...]}}
```

- 1-6 pages; images 8 MB decoded in total; at most 400 OCR rows per page (500 chars each), 60,000 OCR
  characters, 30 regions per page and 200 fields in total. Boxes are 0-1000 of the page image.
- 200: `{"provider", "model", "reply": {"pages": [{"page", "readability": "clear"|"partly"|"unreadable",
  "rows": [{"id", "status": "MATCHES"|"DIFFERS"|"UNREADABLE"|"NOT_ON_PAGE", "image_text", "box"}],
  "missing_text": [{"text", "kind": "word"|"line"|"table_cell"|"table_row", "after_row", "box"}],
  "field_checks": [{"field_key", "status": "MATCHES"|"DIFFERS"|"UNREADABLE"|"NOT_FOUND", "image_value", "evidence", "box"}],
  "ambiguities": [{"kind": "decimal"|"unit"|"dosage"|"negation"|"association"|"other", "row", "field_key", "note", "box"}]}]}}`
- The server drops anything about a page, row or field that was not sent, unknown enum values and
  invalid boxes; it never changes a value. The prompt (`app/verify.py`) forbids filling in or
  correcting anything from medical knowledge; unreadable text must be reported as UNREADABLE.
- Errors as for `/v1/extract`.

Data use: on the free Gemini API (AI Studio) tier Google may use what is sent to improve its
products. For real patient data use the paid tier or `GEMINI_MODE=vertex`.

## Configuration

See `.env.example` for every variable.

| var | meaning |
|---|---|
| `APP_TOKEN` | shared bearer token (temporary, see Auth TODO) |
| `PROVIDER` | `gemini` or `claude` |
| `MODEL` | model id. Required for Gemini. Claude defaults to `claude-opus-5-5` |
| `GEMINI_MODE` | `aistudio` (uses `GEMINI_API_KEY`) or `vertex` (Application Default Credentials, `GCP_PROJECT`, `GCP_LOCATION` default `asia-south1`) |
| `GEMINI_MAX_OUTPUT_TOKENS` | default 32768 (thinking tokens count against it) |
| `ANTHROPIC_API_KEY` | for Claude via the Anthropic API |
| `CLAUDE_PLATFORM` | `anthropic` (default) or `vertex` (`anthropic.AnthropicVertex`, `GCP_PROJECT` + `CLAUDE_VERTEX_REGION` or `GCP_LOCATION`) |

### Switching provider/model

Change `PROVIDER` / `MODEL` (and the matching key secret) and redeploy, for example:

```
gcloud run services update medrecords-extract --region asia-south1 \
  --update-env-vars PROVIDER=claude,MODEL=claude-sonnet-5-5
```

The app needs no change: the response always reports which `provider`/`model` it used.

### Structured output

- **Gemini:** `generationConfig` = `temperature 0`, `responseMimeType
  application/json`, `responseJsonSchema` = `app/schema.py:REPLY_JSON_SCHEMA`.
  If the API rejects the request with HTTP 400 (for example the model or endpoint
  does not support a schema keyword), the service retries **once** with
  `responseMimeType` only and relies on the prompt plus JSON validation. Parts
  marked `"thought": true` are skipped.
- **Claude:** official `anthropic` SDK, `messages.create(..., max_tokens=16000,
  thinking={"type": "adaptive"}, output_config={"effort": "medium", "format":
  {"type": "json_schema", "schema": REPLY_JSON_SCHEMA}})`.
- With either provider, the reply is parsed with `json.loads` and must be a JSON
  object, otherwise the result is `502 model_error`. Field-level grounding against
  the document stays on-device in the app.
- The schema has not yet been checked against the live APIs (no keys were
  available). Check it on the first real call for each provider.

`app/prompt.py` is a verbatim copy of `systemPrompt` / `schemaDescription` from
`lib/features/processing/domain/structured_llm_medical_extractor.dart`. They
must stay in sync; `tests/test_api.py::test_prompt_matches_flutter_source`
fails if they drift.

## Run locally

```bash
cd backend
python -m venv .venv
# Windows: .venv\Scripts\activate    macOS/Linux: source .venv/bin/activate
pip install -r requirements-dev.txt
python -m pytest            # no network calls; uses fake providers

# set env vars in your shell (see .env.example), e.g. bash:
export APP_TOKEN=dev-token PROVIDER=gemini MODEL=<gemini model id> GEMINI_API_KEY=...
uvicorn app.main:app --port 8080

curl -s localhost:8080/healthz
curl -s localhost:8080/v1/extract -H "Authorization: Bearer dev-token" \
  -H "content-type: application/json" \
  -d '{"schema_version":1,"input":{"type":"text","text":"Rx Tab Dolo 650 1-0-1 x 5d"}}'
```

## Deploy to Cloud Run (asia-south1)

Not deployed yet. Outline:

```bash
PROJECT=<your-project>; REGION=asia-south1
gcloud config set project $PROJECT
gcloud services enable run.googleapis.com secretmanager.googleapis.com artifactregistry.googleapis.com
# plus aiplatform.googleapis.com when using Vertex

# Secrets (values are typed in, never committed)
printf '%s' "<app token>"  | gcloud secrets create medrecords-app-token --data-file=-
printf '%s' "<gemini key>" | gcloud secrets create gemini-api-key --data-file=-
#   or: anthropic-api-key

# Runtime service account with only what it needs
gcloud iam service-accounts create medrecords-extract
SA=medrecords-extract@$PROJECT.iam.gserviceaccount.com
for s in medrecords-app-token gemini-api-key; do
  gcloud secrets add-iam-policy-binding $s --member=serviceAccount:$SA --role=roles/secretmanager.secretAccessor
done
# Vertex modes instead: gcloud projects add-iam-policy-binding $PROJECT --member=serviceAccount:$SA --role=roles/aiplatform.user

cd backend
gcloud run deploy medrecords-extract --source . --region $REGION \
  --service-account $SA --allow-unauthenticated \
  --set-env-vars PROVIDER=gemini,MODEL=<model id>,GEMINI_MODE=aistudio \
  --set-secrets APP_TOKEN=medrecords-app-token:latest,GEMINI_API_KEY=gemini-api-key:latest \
  --memory 512Mi --concurrency 20 --timeout 180 --max-instances 3
```

`--allow-unauthenticated` is used because the app authenticates with the bearer
token, not with IAM. For Vertex (`GEMINI_MODE=vertex` or `CLAUDE_PLATFORM=vertex`),
set `GCP_PROJECT` (and `GCP_LOCATION`/`CLAUDE_VERTEX_REGION`) and drop the API-key
secret. The service account's Application Default Credentials are used. The
container runs as a non-root user and listens on `$PORT`.

## Auth TODO (required before production)

> **TODO:** `APP_TOKEN` is a shared secret shipped inside the app binary, so
> anyone can extract it and use this endpoint (and your model quota). Production
> must replace it with **Firebase App Check** (attested app instances) and/or
> real **user authentication** (for example Firebase Auth ID tokens checked
> server-side), plus per-user rate limiting. Until then, keep `--max-instances`
> low, set provider budget alerts, and rotate the token if it leaks.
