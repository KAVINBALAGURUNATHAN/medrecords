"""Medical-records extraction backend.

POST /v1/extract  -> one document (text, a photo or its page images) in, structured fields out.
POST /v1/verify   -> page images + the phone's OCR rows and fields in, what each page image shows out.
POST /v1/verify-medicine-names -> medicine names in, web-search-checked hints out.
GET  /healthz     -> {"ok": true, "provider": ..., "model": ...}

Privacy: request bodies are held in memory only for the duration of the request,
nothing is stored, and logs carry only method, path, status, latency, provider,
model, input type and a size bucket. Never document text, model output,
provider error bodies or keys.
"""

from __future__ import annotations

import base64
import binascii
import hmac
import json
import logging
import os
import threading
import time
from typing import Any, Optional

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from starlette.concurrency import run_in_threadpool

from . import classify, field_verify, instructions, medicine_names, prompt, verify
from .providers import ImageInput, Provider, ProviderError, build_provider, configured
from .schema import sanitize_boxes

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s %(message)s")
log = logging.getLogger("backend")

SCHEMA_VERSION = 1
MAX_TEXT_CHARS = 60_000
MAX_IMAGE_BYTES = 8 * 1024 * 1024  # one photo, or all pages of one document together
MAX_IMAGES = 6  # pages of one document in a single request
ALLOWED_MIME = {"image/jpeg", "image/png", "image/webp"}
# Hard cap on the raw request body: 8 MB as base64 (~10.7 MB) plus JSON overhead.
MAX_BODY_BYTES = 12 * 1024 * 1024

app = FastAPI(title="medrecords-extract", docs_url=None, redoc_url=None, openapi_url=None)


# --------------------------------------------------------------------------- provider

_provider: Optional[Provider] = None
_provider_lock = threading.Lock()


def get_provider() -> Provider:
    """Lazily build the env-configured provider (tests monkeypatch this)."""
    global _provider
    with _provider_lock:
        if _provider is None:
            _provider = build_provider()
        return _provider


# --------------------------------------------------------------------------- helpers


class ApiError(Exception):
    def __init__(self, status: int, code: str):
        self.status = status
        self.code = code


def _err(status: int, code: str) -> JSONResponse:
    return JSONResponse({"error": code}, status_code=status)


def _authorized(request: Request) -> bool:
    expected = os.environ.get("APP_TOKEN") or ""
    if not expected:
        return False  # fail closed when not configured
    header = request.headers.get("authorization") or ""
    scheme, _, token = header.partition(" ")
    if scheme.lower() != "bearer" or not token:
        return False
    return hmac.compare_digest(token.strip().encode(), expected.encode())


def _bucket(n: int, kind: str) -> str:
    if kind == "text":
        edges = [(1_000, "<1k"), (10_000, "1k-10k"), (MAX_TEXT_CHARS + 1, "10k-60k")]
        over = ">60k"
    else:
        edges = [(512 * 1024, "<512KB"), (2 * 1024 * 1024, "512KB-2MB"), (MAX_IMAGE_BYTES + 1, "2-8MB")]
        over = ">8MB"
    for edge, label in edges:
        if n < edge:
            return label
    return over


async def _read_body(request: Request) -> bytes:
    declared = request.headers.get("content-length")
    if declared and declared.isdigit() and int(declared) > MAX_BODY_BYTES:
        raise ApiError(413, "too_large")
    chunks = []
    size = 0
    async for chunk in request.stream():
        size += len(chunk)
        if size > MAX_BODY_BYTES:
            raise ApiError(413, "too_large")
        chunks.append(chunk)
    return b"".join(chunks)


def _parse(raw: bytes, request: Request) -> tuple[str, str, Optional[list[ImageInput]]]:
    """Validate the body. Returns (system, user_text, images|None)."""
    try:
        body = json.loads(raw)
    except ValueError:
        raise ApiError(400, "bad_request") from None
    if not isinstance(body, dict):
        raise ApiError(400, "bad_request")
    version = body.get("schema_version")
    if type(version) is not int or version != SCHEMA_VERSION:
        raise ApiError(400, "bad_request")
    inp = body.get("input")
    if not isinstance(inp, dict):
        raise ApiError(400, "bad_request")
    kind = inp.get("type")

    if kind == "text":
        text = inp.get("text")
        if not isinstance(text, str) or not text.strip():
            raise ApiError(400, "bad_request")
        request.state.input_type = "text"
        request.state.size_bucket = _bucket(len(text), "text")
        if len(text) > MAX_TEXT_CHARS:
            raise ApiError(413, "too_large")
        return prompt.SYSTEM_PROMPT, prompt.text_user_message(text), None

    if kind == "image":
        # Either one image ({"mime_type", "data"}, the original contract) or
        # the pages of one document ({"images": [{"mime_type", "data"}, ...]},
        # added later as an optional form; schema_version stays 1).
        if "images" in inp:
            pages = inp.get("images")
            if "data" in inp or not isinstance(pages, list) or not pages:
                raise ApiError(400, "bad_request")
            if len(pages) > MAX_IMAGES:
                raise ApiError(413, "too_large")
        else:
            pages = [inp]
        request.state.input_type = "image" if len(pages) == 1 else f"images{len(pages)}"
        images: list[ImageInput] = []
        total = 0
        for page in pages:
            if not isinstance(page, dict):
                raise ApiError(400, "bad_request")
            mime = page.get("mime_type")
            data = page.get("data")
            if mime not in ALLOWED_MIME or not isinstance(data, str) or not data:
                raise ApiError(400, "bad_request")
            # Cheap pre-check before decoding: base64 is 4 chars per 3 bytes.
            if total + (len(data) // 4) * 3 > MAX_IMAGE_BYTES + 3:
                request.state.size_bucket = ">8MB"
                raise ApiError(413, "too_large")
            try:
                decoded = base64.b64decode(data, validate=True)
            except (binascii.Error, ValueError):
                raise ApiError(400, "bad_request") from None
            if not decoded:
                raise ApiError(400, "bad_request")
            total += len(decoded)
            request.state.size_bucket = _bucket(total, "image")
            if total > MAX_IMAGE_BYTES:
                raise ApiError(413, "too_large")
            images.append(ImageInput(mime_type=mime, data=decoded, b64=data))
        return prompt.IMAGE_SYSTEM_PROMPT, prompt.image_user_message(len(images)), images

    raise ApiError(400, "bad_request")


def _parse_verify(raw: bytes, request: Request) -> tuple[list[dict[str, Any]], list[ImageInput]]:
    """Validate a /v1/verify body. Returns (pages with rows/targets, images)."""
    try:
        body = json.loads(raw)
    except ValueError:
        raise ApiError(400, "bad_request") from None
    if not isinstance(body, dict) or type(body.get("schema_version")) is not int:
        raise ApiError(400, "bad_request")
    if body["schema_version"] != SCHEMA_VERSION:
        raise ApiError(400, "bad_request")
    inp = body.get("input")
    if not isinstance(inp, dict) or not isinstance(inp.get("pages"), list) or not inp["pages"]:
        raise ApiError(400, "bad_request")
    raw_pages = inp["pages"]
    if len(raw_pages) > MAX_IMAGES:
        raise ApiError(413, "too_large")
    request.state.input_type = f"verify{len(raw_pages)}"
    pages: list[dict[str, Any]] = []
    images: list[ImageInput] = []
    total = 0
    ocr_chars = 0
    numbers: set[int] = set()
    for page in raw_pages:
        if not isinstance(page, dict):
            raise ApiError(400, "bad_request")
        try:
            parsed = verify.parse_targets(page)
        except verify.VerifyTooLarge:
            raise ApiError(413, "too_large") from None
        except verify.BadVerifyRequest:
            raise ApiError(400, "bad_request") from None
        if parsed["page"] in numbers:
            raise ApiError(400, "bad_request")
        numbers.add(parsed["page"])
        ocr_chars += sum(len(r["text"]) for r in parsed["rows"])
        if ocr_chars > verify.MAX_OCR_CHARS:
            raise ApiError(413, "too_large")
        mime = page.get("mime_type")
        data = page.get("data")
        if mime not in ALLOWED_MIME or not isinstance(data, str) or not data:
            raise ApiError(400, "bad_request")
        if total + (len(data) // 4) * 3 > MAX_IMAGE_BYTES + 3:
            request.state.size_bucket = ">8MB"
            raise ApiError(413, "too_large")
        try:
            decoded = base64.b64decode(data, validate=True)
        except (binascii.Error, ValueError):
            raise ApiError(400, "bad_request") from None
        if not decoded:
            raise ApiError(400, "bad_request")
        total += len(decoded)
        request.state.size_bucket = _bucket(total, "image")
        if total > MAX_IMAGE_BYTES:
            raise ApiError(413, "too_large")
        pages.append(parsed)
        images.append(ImageInput(mime_type=mime, data=decoded, b64=data))
    if sum(len(p["fields"]) for p in pages) > verify.MAX_FIELDS:
        raise ApiError(413, "too_large")
    return pages, images


def _parse_verify_fields(raw: bytes, request: Request) -> tuple[dict[str, Any], list[ImageInput]]:
    """Validate a /v1/verify_fields body. Returns (fields request, images)."""
    try:
        body = json.loads(raw)
    except ValueError:
        raise ApiError(400, "bad_request") from None
    if not isinstance(body, dict) or type(body.get("schema_version")) is not int:
        raise ApiError(400, "bad_request")
    if body["schema_version"] != SCHEMA_VERSION:
        raise ApiError(400, "bad_request")
    inp = body.get("input")
    try:
        req = field_verify.parse_request(inp)
    except field_verify.FieldRequestTooLarge:
        raise ApiError(413, "too_large") from None
    except field_verify.BadFieldRequest:
        raise ApiError(400, "bad_request") from None
    raw_images = inp.get("images") or []
    if not isinstance(raw_images, list):
        raise ApiError(400, "bad_request")
    if len(raw_images) > MAX_IMAGES:
        raise ApiError(413, "too_large")
    request.state.input_type = f"fields{len(req['fields'])}" + (f"+img{len(raw_images)}" if raw_images else "")
    images: list[ImageInput] = []
    total = 0
    for page in raw_images:
        if not isinstance(page, dict):
            raise ApiError(400, "bad_request")
        mime = page.get("mime_type")
        data = page.get("data")
        if mime not in ALLOWED_MIME or not isinstance(data, str) or not data:
            raise ApiError(400, "bad_request")
        if total + (len(data) // 4) * 3 > MAX_IMAGE_BYTES + 3:
            request.state.size_bucket = ">8MB"
            raise ApiError(413, "too_large")
        try:
            decoded = base64.b64decode(data, validate=True)
        except (binascii.Error, ValueError):
            raise ApiError(400, "bad_request") from None
        if not decoded:
            raise ApiError(400, "bad_request")
        total += len(decoded)
        request.state.size_bucket = _bucket(total, "image")
        if total > MAX_IMAGE_BYTES:
            raise ApiError(413, "too_large")
        images.append(ImageInput(mime_type=mime, data=decoded, b64=data))
    if not images:
        request.state.size_bucket = _bucket(sum(len(f["source_text"]) for f in req["fields"]), "text")
    return req, images


# --------------------------------------------------------------------------- logging


@app.middleware("http")
async def access_log(request: Request, call_next):
    start = time.perf_counter()
    status = 500
    try:
        response = await call_next(request)
        status = response.status_code
        return response
    finally:
        st = request.state
        log.info(
            "request method=%s path=%s status=%d latency_ms=%d provider=%s model=%s input=%s size=%s",
            request.method,
            request.url.path,
            status,
            int((time.perf_counter() - start) * 1000),
            getattr(st, "provider", "-"),
            getattr(st, "model", "-"),
            getattr(st, "input_type", "-"),
            getattr(st, "size_bucket", "-"),
        )


# --------------------------------------------------------------------------- routes


@app.get("/healthz")
def healthz() -> JSONResponse:
    cfg = configured()
    ok = cfg.provider is not None and cfg.model is not None
    return JSONResponse({"ok": ok, "provider": cfg.provider, "model": cfg.model}, status_code=200 if ok else 503)


@app.post("/v1/extract")
async def extract(request: Request) -> JSONResponse:
    if not _authorized(request):
        return _err(401, "unauthorized")
    try:
        raw = await _read_body(request)
        system, user_text, images = _parse(raw, request)
        del raw
        try:
            provider = get_provider()
        except ProviderError as e:
            log.error("provider init failed: %s", e.code)
            raise ApiError(e.status, e.code) from None
        request.state.provider = provider.name
        request.state.model = provider.model
        try:
            reply: Any = await run_in_threadpool(provider.extract, system, user_text, images)
        except ProviderError as e:
            raise ApiError(e.status, e.code) from None
        except Exception as e:  # noqa: BLE001 - unknown failure; log the class name only
            log.error("provider failure: %s", type(e).__name__)
            raise ApiError(502, "model_error") from None
        if not isinstance(reply, dict):
            raise ApiError(502, "model_error")
        # Boxes are only meaningful for the images sent; anything else is dropped.
        reply = sanitize_boxes(reply, len(images) if images else 0)
        return JSONResponse({"provider": provider.name, "model": provider.model, "reply": reply})
    except ApiError as e:
        return _err(e.status, e.code)


@app.post("/v1/verify")
async def verify_pages(request: Request) -> JSONResponse:
    if not _authorized(request):
        return _err(401, "unauthorized")
    try:
        raw = await _read_body(request)
        pages, images = _parse_verify(raw, request)
        del raw
        try:
            provider = get_provider()
        except ProviderError as e:
            log.error("provider init failed: %s", e.code)
            raise ApiError(e.status, e.code) from None
        request.state.provider = provider.name
        request.state.model = provider.model
        user_text = verify.user_message(pages)
        try:
            reply: Any = await run_in_threadpool(provider.verify, verify.VERIFY_SYSTEM_PROMPT, user_text, images)
        except ProviderError as e:
            raise ApiError(e.status, e.code) from None
        except Exception as e:  # noqa: BLE001 - unknown failure; log the class name only
            log.error("provider failure: %s", type(e).__name__)
            raise ApiError(502, "model_error") from None
        try:
            reply = verify.clean_verify_reply(reply, pages)
        except verify.InvalidVerifyReply:
            raise ApiError(502, "model_error") from None
        return JSONResponse({"provider": provider.name, "model": provider.model, "reply": reply})
    except ApiError as e:
        return _err(e.status, e.code)


@app.post("/v1/verify_fields")
async def verify_fields(request: Request) -> JSONResponse:
    if not _authorized(request):
        return _err(401, "unauthorized")
    try:
        raw = await _read_body(request)
        req, images = _parse_verify_fields(raw, request)
        del raw
        try:
            provider = get_provider()
        except ProviderError as e:
            log.error("provider init failed: %s", e.code)
            raise ApiError(e.status, e.code) from None
        request.state.provider = provider.name
        request.state.model = provider.model
        user_text = field_verify.user_message(req, len(images))
        try:
            reply: Any = await run_in_threadpool(
                provider.verify_fields, field_verify.FIELD_VERIFY_SYSTEM_PROMPT, user_text, images or None
            )
        except ProviderError as e:
            raise ApiError(e.status, e.code) from None
        except Exception as e:  # noqa: BLE001 - unknown failure; log the class name only
            log.error("provider failure: %s", type(e).__name__)
            raise ApiError(502, "model_error") from None
        try:
            reply = field_verify.clean_reply(reply, req)
        except field_verify.InvalidFieldReply:
            raise ApiError(502, "model_error") from None
        return JSONResponse({"provider": provider.name, "model": provider.model, "reply": reply})
    except ApiError as e:
        return _err(e.status, e.code)


@app.post("/v1/transcribe")
async def transcribe(request: Request) -> JSONResponse:
    """Developer-only completeness audit: every printed line of up to
    MAX_IMAGES page images, kept apart from the extraction reply. Nothing is
    stored; no content is logged."""
    if not _authorized(request):
        return _err(401, "unauthorized")
    try:
        raw = await _read_body(request)
        _, _, images = _parse(raw, request)
        del raw
        if not images:
            raise ApiError(400, "bad_request")
        try:
            provider = get_provider()
        except ProviderError as e:
            log.error("provider init failed: %s", e.code)
            raise ApiError(e.status, e.code) from None
        request.state.provider = provider.name
        request.state.model = provider.model
        try:
            reply: Any = await run_in_threadpool(
                provider.transcribe, prompt.TRANSCRIBE_SYSTEM_PROMPT, prompt.transcribe_user_message(len(images)), images
            )
        except ProviderError as e:
            raise ApiError(e.status, e.code) from None
        except Exception as e:  # noqa: BLE001 - unknown failure; log the class name only
            log.error("provider failure: %s", type(e).__name__)
            raise ApiError(502, "model_error") from None
        if not isinstance(reply, dict) or not isinstance(reply.get("pages"), list):
            raise ApiError(502, "model_error")
        return JSONResponse({"provider": provider.name, "model": provider.model, "reply": reply})
    except ApiError as e:
        return _err(e.status, e.code)


@app.post("/v1/classify")
async def classify_document(request: Request) -> JSONResponse:
    """Document type, printed medical date and printed patient name only,
    from up to MAX_IMAGES page images (background reading). No medical
    values are asked for or returned; nothing is stored; no content is
    logged."""
    if not _authorized(request):
        return _err(401, "unauthorized")
    try:
        raw = await _read_body(request)
        _, _, images = _parse(raw, request)
        del raw
        if not images:
            raise ApiError(400, "bad_request")
        try:
            provider = get_provider()
        except ProviderError as e:
            log.error("provider init failed: %s", e.code)
            raise ApiError(e.status, e.code) from None
        request.state.provider = provider.name
        request.state.model = provider.model
        try:
            reply: Any = await run_in_threadpool(
                provider.classify, classify.CLASSIFY_SYSTEM_PROMPT, classify.user_message(len(images)), images
            )
        except ProviderError as e:
            raise ApiError(e.status, e.code) from None
        except Exception as e:  # noqa: BLE001 - unknown failure; log the class name only
            log.error("provider failure: %s", type(e).__name__)
            raise ApiError(502, "model_error") from None
        try:
            reply = classify.clean_reply(reply)
        except classify.InvalidClassifyReply:
            raise ApiError(502, "model_error") from None
        return JSONResponse({"provider": provider.name, "model": provider.model, "reply": reply})
    except ApiError as e:
        return _err(e.status, e.code)



@app.post("/v1/instructions")
async def read_instructions(request: Request) -> JSONResponse:
    """Medicines, follow-up, other instructions and return precautions of
    one document, from up to MAX_IMAGES page images (one batch of the
    app's background full reading). Every item has a state, a page and
    its exact supporting text; nothing is inferred, stored or logged."""
    if not _authorized(request):
        return _err(401, "unauthorized")
    try:
        raw = await _read_body(request)
        _, _, images = _parse(raw, request)
        del raw
        if not images:
            raise ApiError(400, "bad_request")
        try:
            provider = get_provider()
        except ProviderError as e:
            log.error("provider init failed: %s", e.code)
            raise ApiError(e.status, e.code) from None
        request.state.provider = provider.name
        request.state.model = provider.model
        try:
            reply: Any = await run_in_threadpool(
                provider.read_instructions,
                instructions.INSTRUCTIONS_SYSTEM_PROMPT,
                instructions.user_message(len(images)),
                images,
            )
        except ProviderError as e:
            raise ApiError(e.status, e.code) from None
        except Exception as e:  # noqa: BLE001 - unknown failure; log the class name only
            log.error("provider failure: %s", type(e).__name__)
            raise ApiError(502, "model_error") from None
        try:
            reply = instructions.clean_reply(reply, len(images))
        except instructions.InvalidInstructionsReply:
            raise ApiError(502, "model_error") from None
        return JSONResponse({"provider": provider.name, "model": provider.model, "reply": reply})
    except ApiError as e:
        return _err(e.status, e.code)


MAX_NAMES_BODY_BYTES = 64 * 1024


@app.post("/v1/verify-medicine-names")
async def verify_medicine_names(request: Request) -> JSONResponse:
    """Whether medicine NAMES read from prescriptions are medicines sold in
    India, checked with web search grounding. Only the name strings go to the
    model; a hint only (no doses, no advice). Rate limits and model failures
    answer "unclear" with HTTP 200. Logs carry counts only."""
    if not _authorized(request):
        return _err(401, "unauthorized")
    try:
        raw = await _read_body(request)
    except ApiError as e:
        return _err(e.status, e.code)
    if len(raw) > MAX_NAMES_BODY_BYTES:
        return _err(413, "too_large")
    try:
        names = medicine_names.parse_request(json.loads(raw))
    except (ValueError, medicine_names.BadNamesRequest):
        return _err(422, "bad_request")
    del raw
    request.state.input_type = f"names{len(names)}"

    queries = [medicine_names.strip_prefix(n) for n in names]
    keys = [q.lower() for q in queries]
    found: dict[str, dict] = {}
    pending: list[str] = []  # unique keys to ask the model about
    for q, k in zip(queries, keys):
        if not q or k in found or k in pending:
            continue
        hit = medicine_names.CACHE.get(k)
        if hit is not None:
            found[k] = hit
        else:
            pending.append(k)
    cached = len(found)

    outcome = "ok"
    if pending:
        pending_queries = [queries[keys.index(k)] for k in pending]
        try:
            provider = get_provider()
            request.state.provider = provider.name
            request.state.model = provider.model
            reply = await run_in_threadpool(
                provider.search_grounded, medicine_names.SYSTEM_PROMPT, medicine_names.user_message(pending_queries)
            )
            checked = medicine_names.build_results(pending_queries, reply)
            resolver = getattr(provider, "resolve_redirect", None)
            await run_in_threadpool(medicine_names.resolve_sources, checked, resolver)
            for k, entry in zip(pending, checked):
                entry = {f: entry[f] for f in ("status", "matched_name", "generic", "form", "sources")}
                found[k] = entry
                if entry["status"] != "unclear":
                    medicine_names.CACHE.put(k, entry)
        except NotImplementedError:
            outcome = "no_grounding"
        except ProviderError as e:
            outcome = e.code
        except Exception as e:  # noqa: BLE001 - unknown failure; log the class name only
            outcome = "error_" + type(e).__name__

    results = []
    for name, k in zip(names, keys):
        entry = found.get(k) if k else None
        if entry is None:
            results.append(medicine_names.unclear(name))
        else:
            results.append({"input": name, **{f: entry[f] for f in ("status", "matched_name", "generic", "form")},
                            "sources": [dict(s) for s in entry["sources"]]})
    counts = {s: 0 for s in medicine_names.STATUSES}
    for r in results:
        counts[r["status"]] += 1
    log.info(
        "verify-medicine-names names=%d cached=%d asked=%d outcome=%s found=%d different_spelling=%d "
        "not_found=%d unclear=%d",
        len(names), cached, len(pending), outcome, counts["found"], counts["different_spelling"],
        counts["not_found"], counts["unclear"],
    )
    return JSONResponse({"results": results})


__all__ = ["app", "get_provider"]
