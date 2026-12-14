"""Cloud model providers behind one interface.

    Provider.extract(system, user_text, images | None) -> dict

`images` is a list of page images in order (one photo is a list of one). For
backward compatibility a single ImageInput is accepted too.

Errors are raised as ProviderError subclasses that carry ONLY an error code.
Never attach document text, model output or provider error bodies to them,
and never log them (main.py logs the code only).
"""

from __future__ import annotations

import json
import logging
import os
import threading
from dataclasses import dataclass
from typing import Any, Optional, Sequence, Union

from .schema import REPLY_JSON_SCHEMA, TRANSCRIPT_JSON_SCHEMA, InvalidReply, validate_reply
from .verify import VERIFY_JSON_SCHEMA
from .field_verify import FIELD_VERIFY_JSON_SCHEMA
from .classify import CLASSIFY_JSON_SCHEMA
from .instructions import INSTRUCTIONS_JSON_SCHEMA

log = logging.getLogger("backend.providers")


# --------------------------------------------------------------------------- errors


class ProviderError(Exception):
    code = "model_error"
    status = 502

    def __init__(self, detail: str = ""):
        # `detail` must be a short, content-free description (e.g. "http 400").
        super().__init__(detail)


class RateLimited(ProviderError):
    code = "rate_limited"
    status = 429


class ModelUnavailable(ProviderError):
    code = "model_unavailable"
    status = 503


class ModelError(ProviderError):
    code = "model_error"
    status = 502


# --------------------------------------------------------------------------- types


@dataclass(frozen=True)
class ImageInput:
    mime_type: str
    data: bytes  # decoded bytes
    b64: str  # the original base64 string (avoids re-encoding)


Images = Union[None, ImageInput, Sequence[ImageInput]]


def image_list(images: Images) -> list[ImageInput]:
    """None -> [], one ImageInput -> [it], a sequence -> list."""
    if images is None:
        return []
    if isinstance(images, ImageInput):
        return [images]
    return list(images)


class Provider:
    name: str = ""
    model: str = ""

    def extract(self, system: str, user_text: str, images: Images) -> dict:
        raise NotImplementedError

    def verify(self, system: str, user_text: str, images: Images) -> dict:
        """Page verification (/v1/verify): same call, the verification
        schema; returns the parsed JSON object (checked by app/verify.py)."""
        raise NotImplementedError

    def verify_fields(self, system: str, user_text: str, images: Images) -> dict:
        """Field verification (/v1/verify_fields): same call, the field
        verification schema; checked by app/field_verify.py."""
        raise NotImplementedError

    def transcribe(self, system: str, user_text: str, images: Images) -> dict:
        """Developer-only completeness audit (/v1/transcribe): every printed line."""
        raise NotImplementedError

    def classify(self, system: str, user_text: str, images: Images) -> dict:
        """Type and printed date only (/v1/classify); checked by app/classify.py."""
        raise NotImplementedError

    def read_instructions(self, system: str, user_text: str, images: Images) -> dict:
        """Medicines, follow-up, instructions and precautions (/v1/instructions);
        checked by app/instructions.py."""
        raise NotImplementedError

    def search_grounded(self, system: str, user_text: str) -> "GroundedReply":
        """Text-only call with web search grounding (/v1/verify-medicine-names);
        checked by app/medicine_names.py. Providers without search grounding
        leave this unimplemented (the endpoint then answers "unclear")."""
        raise NotImplementedError


@dataclass(frozen=True)
class GroundedReply:
    """Raw model text plus the search grounding metadata that backs it."""
    text: str
    chunks: list  # [{"title": str, "uri": str}], indexed like groundingChunks
    supports: list  # [{"start": int|None, "end": int|None, "text": str, "chunks": [int]}]


def parse_object(text: str) -> dict:
    """json.loads + must-be-object (verification replies). Any failure ->
    ModelError (no content kept)."""
    try:
        parsed = json.loads(text)
    except ValueError:
        raise ModelError("unparseable reply") from None
    if not isinstance(parsed, dict):
        raise ModelError("unparseable reply")
    return parsed


def parse_reply(text: str) -> dict:
    """json.loads + must-be-object. Any failure -> ModelError (no content kept)."""
    try:
        parsed = json.loads(text)
        return validate_reply(parsed)
    except (ValueError, InvalidReply):
        raise ModelError("unparseable reply") from None


# --------------------------------------------------------------------------- gemini

GEMINI_AISTUDIO_URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
GEMINI_VERTEX_URL = (
    "https://{location}-aiplatform.googleapis.com/v1/projects/{project}/locations/{location}"
    "/publishers/google/models/{model}:generateContent"
)


class GeminiProvider(Provider):
    name = "gemini"

    def __init__(self, model: str, mode: str = "aistudio", api_key: Optional[str] = None,
                 project: Optional[str] = None, location: str = "asia-south1",
                 max_output_tokens: int = 32768, timeout: float = 120.0, session: Any = None):
        import requests

        if not model:
            raise ModelUnavailable("MODEL not set")
        self.model = model
        self.mode = mode
        self.max_output_tokens = max_output_tokens
        self.timeout = timeout
        self._session = session or requests.Session()
        self._creds = None
        self._creds_lock = threading.Lock()
        if mode == "aistudio":
            if not api_key:
                raise ModelUnavailable("GEMINI_API_KEY not set")
            self._api_key = api_key
            self._url = GEMINI_AISTUDIO_URL.format(model=model)
        elif mode == "vertex":
            if not project:
                raise ModelUnavailable("GCP_PROJECT not set")
            self._api_key = None
            self._url = GEMINI_VERTEX_URL.format(location=location, project=project, model=model)
        else:
            raise ModelUnavailable("GEMINI_MODE must be aistudio or vertex")

    # -- auth
    def _headers(self) -> dict[str, str]:
        headers = {"content-type": "application/json"}
        if self.mode == "aistudio":
            headers["x-goog-api-key"] = self._api_key  # type: ignore[assignment]
        else:
            headers["authorization"] = "Bearer " + self._vertex_token()
        return headers

    def _vertex_token(self) -> str:
        import google.auth
        import google.auth.transport.requests

        with self._creds_lock:
            try:
                if self._creds is None:
                    self._creds, _ = google.auth.default(
                        scopes=["https://www.googleapis.com/auth/cloud-platform"]
                    )
                if not self._creds.valid:
                    self._creds.refresh(google.auth.transport.requests.Request())
                return self._creds.token
            except Exception as e:  # noqa: BLE001 - never surface credential details
                raise ModelUnavailable("adc: " + type(e).__name__) from None

    # -- request
    def _body(self, system: str, user_text: str, images: Images, with_schema: bool,
              schema: Optional[dict] = None) -> dict:
        parts: list[dict] = []
        for image in image_list(images):
            parts.append({"inline_data": {"mime_type": image.mime_type, "data": image.b64}})
        parts.append({"text": user_text})
        gen: dict[str, Any] = {
            "temperature": 0,
            "responseMimeType": "application/json",
            "maxOutputTokens": self.max_output_tokens,
        }
        if with_schema:
            gen["responseJsonSchema"] = schema or REPLY_JSON_SCHEMA
        return {
            "systemInstruction": {"parts": [{"text": system}]},
            "contents": [{"role": "user", "parts": parts}],
            "generationConfig": gen,
        }

    def _post(self, body: dict):
        import requests

        try:
            return self._session.post(self._url, headers=self._headers(), json=body, timeout=self.timeout)
        except requests.RequestException as e:
            raise ModelUnavailable("connection: " + type(e).__name__) from None

    def extract(self, system: str, user_text: str, images: Images) -> dict:
        return self._generate(system, user_text, images, REPLY_JSON_SCHEMA, parse_reply)

    def verify(self, system: str, user_text: str, images: Images) -> dict:
        return self._generate(system, user_text, images, VERIFY_JSON_SCHEMA, parse_object)

    def verify_fields(self, system: str, user_text: str, images: Images) -> dict:
        return self._generate(system, user_text, images, FIELD_VERIFY_JSON_SCHEMA, parse_object)

    def transcribe(self, system: str, user_text: str, images: Images) -> dict:
        return self._generate(system, user_text, images, TRANSCRIPT_JSON_SCHEMA, parse_object)

    def classify(self, system: str, user_text: str, images: Images) -> dict:
        # JSON mode without responseJsonSchema from the start: a schema Gemini
        # rejects costs a whole second request (HTTP 400, then retried).
        return self._generate(system, user_text, images, CLASSIFY_JSON_SCHEMA, parse_object, use_schema=False)

    def read_instructions(self, system: str, user_text: str, images: Images) -> dict:
        # JSON mode only, like classify: no schema Gemini could reject (400).
        return self._generate(system, user_text, images, INSTRUCTIONS_JSON_SCHEMA, parse_object, use_schema=False)

    def _generate(self, system: str, user_text: str, images: Images, schema: dict, parse,
                  use_schema: bool = True) -> dict:
        with_schema = use_schema
        retried_5xx = False
        while True:
            resp = self._post(self._body(system, user_text, images, with_schema, schema))
            status = resp.status_code
            if status == 200:
                break
            if status == 429:
                raise RateLimited("http 429")
            if status >= 500:
                if not retried_5xx:
                    retried_5xx = True
                    continue
                raise ModelUnavailable(f"http {status}")
            if status == 400 and with_schema:
                # The API rejected the request; most likely responseJsonSchema
                # (unsupported keyword for this model/endpoint). Fall back to
                # responseMimeType=application/json only, once.
                log.warning("gemini rejected responseJsonSchema (http 400); retrying with responseMimeType only")
                with_schema = False
                continue
            raise ModelError(f"http {status}")

        try:
            data = resp.json()
            cand = data["candidates"][0]
        except (ValueError, KeyError, IndexError, TypeError):
            raise ModelError("no candidate") from None
        if cand.get("finishReason") != "STOP":
            raise ModelError("finishReason " + str(cand.get("finishReason"))[:32])
        parts = (cand.get("content") or {}).get("parts") or []
        text = "".join(p.get("text", "") for p in parts if isinstance(p, dict) and not p.get("thought"))
        return parse(text)

    # -- search grounding (/v1/verify-medicine-names)
    retry_sleep_s = 2.0

    def search_grounded(self, system: str, user_text: str) -> GroundedReply:
        """One text-only call with the google_search tool. JSON mode is asked
        for first; if the API rejects tools + JSON mode (HTTP 400) the call is
        repeated once without it and the caller parses JSON from free text.
        429/5xx: one short retry, then RateLimited/ModelUnavailable."""
        import time as _time

        json_mode = True
        retried = False
        while True:
            gen: dict[str, Any] = {"temperature": 0, "maxOutputTokens": self.max_output_tokens}
            if json_mode:
                gen["responseMimeType"] = "application/json"
            body = {
                "systemInstruction": {"parts": [{"text": system}]},
                "contents": [{"role": "user", "parts": [{"text": user_text}]}],
                "tools": [{"google_search": {}}],
                "generationConfig": gen,
            }
            resp = self._post(body)
            status = resp.status_code
            if status == 200:
                break
            if status == 429 or status >= 500:
                if not retried:
                    retried = True
                    _time.sleep(self.retry_sleep_s)
                    continue
                if status == 429:
                    raise RateLimited("http 429")
                raise ModelUnavailable(f"http {status}")
            if status == 400 and json_mode:
                log.warning("gemini rejected google_search + JSON mode (http 400); retrying as plain text")
                json_mode = False
                continue
            raise ModelError(f"http {status}")

        try:
            data = resp.json()
            cand = data["candidates"][0]
        except (ValueError, KeyError, IndexError, TypeError):
            raise ModelError("no candidate") from None
        if cand.get("finishReason") != "STOP":
            raise ModelError("finishReason " + str(cand.get("finishReason"))[:32])
        parts = (cand.get("content") or {}).get("parts") or []
        text = "".join(p.get("text", "") for p in parts if isinstance(p, dict) and not p.get("thought"))
        meta = cand.get("groundingMetadata") or {}
        chunks = []
        for c in meta.get("groundingChunks") or []:
            web = (c or {}).get("web") if isinstance(c, dict) else None
            web = web if isinstance(web, dict) else {}
            chunks.append({"title": str(web.get("title") or ""), "uri": str(web.get("uri") or "")})
        supports = []
        for s in meta.get("groundingSupports") or []:
            if not isinstance(s, dict):
                continue
            seg = s.get("segment") if isinstance(s.get("segment"), dict) else {}
            idx = [i for i in (s.get("groundingChunkIndices") or []) if type(i) is int]
            supports.append({
                "start": seg.get("startIndex") if type(seg.get("startIndex")) is int else None,
                "end": seg.get("endIndex") if type(seg.get("endIndex")) is int else None,
                "text": str(seg.get("text") or ""),
                "chunks": idx,
            })
        return GroundedReply(text=text, chunks=chunks, supports=supports)

    def resolve_redirect(self, uri: str, timeout: float = 5.0) -> Optional[str]:
        """The Location of one grounding redirect URL (no body fetched), or None."""
        import requests

        try:
            r = self._session.head(uri, allow_redirects=False, timeout=timeout)
        except requests.RequestException:
            return None
        loc = r.headers.get("location") if 300 <= r.status_code < 400 else None
        return loc if isinstance(loc, str) else None


# --------------------------------------------------------------------------- claude

CLAUDE_DEFAULT_MODEL = "claude-opus-5-5"


class ClaudeProvider(Provider):
    name = "claude"

    def __init__(self, model: str = CLAUDE_DEFAULT_MODEL, platform: str = "anthropic",
                 project: Optional[str] = None, region: Optional[str] = None,
                 max_tokens: int = 16000, timeout: float = 120.0, client: Any = None):
        import anthropic

        self.model = model or CLAUDE_DEFAULT_MODEL
        self.max_tokens = max_tokens
        if client is not None:
            self._client = client
        elif platform == "vertex":
            if not project or not region:
                raise ModelUnavailable("GCP_PROJECT / CLAUDE_VERTEX_REGION not set")
            self._client = anthropic.AnthropicVertex(project_id=project, region=region,
                                                     timeout=timeout, max_retries=1)
        elif platform == "anthropic":
            if not os.environ.get("ANTHROPIC_API_KEY"):
                raise ModelUnavailable("ANTHROPIC_API_KEY not set")
            # The SDK reads ANTHROPIC_API_KEY from the environment itself.
            self._client = anthropic.Anthropic(timeout=timeout, max_retries=1)
        else:
            raise ModelUnavailable("CLAUDE_PLATFORM must be anthropic or vertex")

    def extract(self, system: str, user_text: str, images: Images) -> dict:
        return self._generate(system, user_text, images, REPLY_JSON_SCHEMA, parse_reply)

    def verify(self, system: str, user_text: str, images: Images) -> dict:
        return self._generate(system, user_text, images, VERIFY_JSON_SCHEMA, parse_object)

    def verify_fields(self, system: str, user_text: str, images: Images) -> dict:
        return self._generate(system, user_text, images, FIELD_VERIFY_JSON_SCHEMA, parse_object)

    def transcribe(self, system: str, user_text: str, images: Images) -> dict:
        return self._generate(system, user_text, images, TRANSCRIPT_JSON_SCHEMA, parse_object)

    def classify(self, system: str, user_text: str, images: Images) -> dict:
        return self._generate(system, user_text, images, CLASSIFY_JSON_SCHEMA, parse_object)

    def read_instructions(self, system: str, user_text: str, images: Images) -> dict:
        return self._generate(system, user_text, images, INSTRUCTIONS_JSON_SCHEMA, parse_object)

    def _generate(self, system: str, user_text: str, images: Images, schema: dict, parse) -> dict:
        import anthropic

        content: list[dict] = []
        for image in image_list(images):
            content.append({
                "type": "image",
                "source": {"type": "base64", "media_type": image.mime_type, "data": image.b64},
            })
        content.append({"type": "text", "text": user_text})
        try:
            resp = self._client.messages.create(
                model=self.model,
                max_tokens=self.max_tokens,
                system=system,
                messages=[{"role": "user", "content": content}],
                thinking={"type": "adaptive"},
                output_config={
                    "effort": "medium",
                    "format": {"type": "json_schema", "schema": schema},
                },
            )
        except anthropic.RateLimitError:
            raise RateLimited("rate limit") from None
        except anthropic.APIStatusError as e:
            if e.status_code >= 500:
                raise ModelUnavailable(f"http {e.status_code}") from None
            raise ModelError(f"http {e.status_code}") from None
        except anthropic.APIConnectionError as e:
            raise ModelUnavailable("connection: " + type(e).__name__) from None

        if resp.stop_reason in ("refusal", "max_tokens"):
            raise ModelError("stop_reason " + str(resp.stop_reason))
        text = "".join(b.text for b in resp.content if getattr(b, "type", None) == "text")
        return parse(text)


# --------------------------------------------------------------------------- config


@dataclass(frozen=True)
class Config:
    provider: Optional[str]
    model: Optional[str]


def configured() -> Config:
    """Provider/model names from env (no secrets; safe for /healthz)."""
    provider = (os.environ.get("PROVIDER") or "").strip().lower() or None
    model = (os.environ.get("MODEL") or "").strip() or None
    if provider == "claude" and not model:
        model = CLAUDE_DEFAULT_MODEL
    if provider not in ("gemini", "claude"):
        provider = None
    return Config(provider, model)


def build_provider() -> Provider:
    cfg = configured()
    if cfg.provider == "gemini":
        return GeminiProvider(
            model=cfg.model or "",
            mode=(os.environ.get("GEMINI_MODE") or "aistudio").strip().lower(),
            api_key=os.environ.get("GEMINI_API_KEY"),
            project=os.environ.get("GCP_PROJECT"),
            location=os.environ.get("GCP_LOCATION") or "asia-south1",
            max_output_tokens=int(os.environ.get("GEMINI_MAX_OUTPUT_TOKENS") or 32768),
            # Seconds to wait for Gemini; the free tier can take over 100 s.
            timeout=float(os.environ.get("GEMINI_TIMEOUT") or 120),
        )
    if cfg.provider == "claude":
        return ClaudeProvider(
            model=cfg.model or CLAUDE_DEFAULT_MODEL,
            platform=(os.environ.get("CLAUDE_PLATFORM") or "anthropic").strip().lower(),
            project=os.environ.get("GCP_PROJECT"),
            region=os.environ.get("CLAUDE_VERTEX_REGION") or os.environ.get("GCP_LOCATION"),
        )
    raise ModelUnavailable("PROVIDER must be gemini or claude")
