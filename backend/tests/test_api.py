import base64
import logging
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app import main, prompt
from app.providers import ModelError, Provider, RateLimited, parse_reply

TOKEN = "test-token-123"
AUTH = {"Authorization": f"Bearer {TOKEN}"}
SENTINEL = "ZZ_SENTINEL_PATIENT_RAVI_KUMAR_9f3a"

REPLY = {
    "document_type": {"status": "FOUND", "value": "prescription"},
    "doctor": {"status": "FOUND", "value": "Dr X", "evidence": "Dr X"},
    "medicines": [],
    "lab_results": [],
    "imaging": None,
}


class FakeProvider(Provider):
    name = "gemini"
    model = "fake-model-1"

    def __init__(self, result=None, raises=None, raw_text=None):
        self.calls = []
        self.result = REPLY if result is None else result
        self.raises = raises
        self.raw_text = raw_text

    def extract(self, system, user_text, image):
        self.calls.append((system, user_text, image))
        if self.raises:
            raise self.raises
        if self.raw_text is not None:
            return parse_reply(self.raw_text)
        return self.result


@pytest.fixture
def fake(monkeypatch):
    monkeypatch.setenv("APP_TOKEN", TOKEN)
    p = FakeProvider()
    monkeypatch.setattr(main, "get_provider", lambda: p)
    return p


@pytest.fixture
def client():
    return TestClient(main.app)


def text_body(text="hello"):
    return {"schema_version": 1, "input": {"type": "text", "text": text}}


def image_body(data=b"\xff\xd8\xff fake jpeg", mime="image/jpeg"):
    return {"schema_version": 1, "input": {"type": "image", "mime_type": mime, "data": base64.b64encode(data).decode()}}


# ---------------------------------------------------------------- auth


def test_missing_token_401(fake, client):
    r = client.post("/v1/extract", json=text_body())
    assert r.status_code == 401 and r.json() == {"error": "unauthorized"}
    assert fake.calls == []


def test_wrong_token_401(fake, client):
    r = client.post("/v1/extract", json=text_body(), headers={"Authorization": "Bearer nope"})
    assert r.status_code == 401 and r.json() == {"error": "unauthorized"}


def test_unconfigured_token_fails_closed(fake, client, monkeypatch):
    monkeypatch.delenv("APP_TOKEN")
    r = client.post("/v1/extract", json=text_body(), headers={"Authorization": "Bearer "})
    assert r.status_code == 401


# ---------------------------------------------------------------- 400 / 413


@pytest.mark.parametrize(
    "body",
    [
        b"not json",
        b"[1,2]",
        b'{"schema_version": 2, "input": {"type": "text", "text": "x"}}',
        b'{"schema_version": "1", "input": {"type": "text", "text": "x"}}',
        b'{"input": {"type": "text", "text": "x"}}',
        b'{"schema_version": 1}',
        b'{"schema_version": 1, "input": {"type": "pdf"}}',
        b'{"schema_version": 1, "input": {"type": "text", "text": 5}}',
        b'{"schema_version": 1, "input": {"type": "text", "text": "  "}}',
        b'{"schema_version": 1, "input": {"type": "image", "mime_type": "image/gif", "data": "AAAA"}}',
        b'{"schema_version": 1, "input": {"type": "image", "mime_type": "image/png", "data": "!!notbase64!!"}}',
    ],
)
def test_bad_body_400(fake, client, body):
    r = client.post("/v1/extract", content=body, headers={**AUTH, "content-type": "application/json"})
    assert r.status_code == 400 and r.json() == {"error": "bad_request"}
    assert fake.calls == []


def test_text_too_large_413(fake, client):
    r = client.post("/v1/extract", json=text_body("a" * 60_001), headers=AUTH)
    assert r.status_code == 413 and r.json() == {"error": "too_large"}
    assert fake.calls == []


def test_text_at_limit_ok(fake, client):
    r = client.post("/v1/extract", json=text_body("a" * 60_000), headers=AUTH)
    assert r.status_code == 200


def test_image_too_large_413(fake, client):
    r = client.post("/v1/extract", json=image_body(b"\0" * (8 * 1024 * 1024 + 1)), headers=AUTH)
    assert r.status_code == 413 and r.json() == {"error": "too_large"}
    assert fake.calls == []


# ---------------------------------------------------------------- happy paths


def test_text_path_builds_marker_message(fake, client):
    r = client.post("/v1/extract", json=text_body("Rx Tab Dolo 650"), headers=AUTH)
    assert r.status_code == 200
    assert r.json() == {"provider": "gemini", "model": "fake-model-1", "reply": REPLY}
    system, user_text, image = fake.calls[0]
    assert image is None
    assert system == prompt.SYSTEM_PROMPT
    assert user_text == (
        prompt.SCHEMA_DESCRIPTION + "\n\nDocument text between the markers:\n<<<DOCUMENT\nRx Tab Dolo 650\nDOCUMENT>>>"
    )


def test_image_path_passes_image_and_photo_prompt(fake, client):
    raw = b"\x89PNG\r\n\x1a\n some png bytes"
    r = client.post("/v1/extract", json=image_body(raw, "image/png"), headers=AUTH)
    assert r.status_code == 200
    system, user_text, image = fake.calls[0]
    assert image.mime_type == "image/png" and image.data == raw
    assert "(often Indian; here a PHOTO, possibly handwritten)" in system
    assert "(often Indian, often OCR text)" not in system
    assert user_text.startswith(prompt.SCHEMA_DESCRIPTION)
    assert "The document is the attached photo." in user_text
    assert "<<<DOCUMENT" not in user_text


# ---------------------------------------------------------------- provider failures


@pytest.mark.parametrize("raw", ["not json at all", "[1, 2]", '"a string"', ""])
def test_invalid_model_json_502(fake, client, raw):
    fake.raw_text = raw
    r = client.post("/v1/extract", json=text_body(), headers=AUTH)
    assert r.status_code == 502 and r.json() == {"error": "model_error"}


def test_rate_limited_429(fake, client):
    fake.raises = RateLimited("http 429")
    r = client.post("/v1/extract", json=text_body(), headers=AUTH)
    assert r.status_code == 429 and r.json() == {"error": "rate_limited"}


def test_unexpected_exception_is_502_without_content(fake, client, caplog):
    fake.raises = RuntimeError("provider said: " + SENTINEL)
    with caplog.at_level(logging.DEBUG):
        r = client.post("/v1/extract", json=text_body(SENTINEL), headers=AUTH)
    assert r.status_code == 502 and SENTINEL not in r.text
    assert SENTINEL not in caplog.text


# ---------------------------------------------------------------- privacy


def test_logs_contain_no_document_text(fake, client, caplog):
    with caplog.at_level(logging.DEBUG):
        client.post("/v1/extract", json=text_body(f"Patient: {SENTINEL}"), headers=AUTH)
        client.post("/v1/extract", json=image_body(SENTINEL.encode()), headers=AUTH)
        client.post("/v1/extract", json=text_body(SENTINEL * 3000), headers=AUTH)  # 413 path
        fake.raw_text = "garbage " + SENTINEL
        client.post("/v1/extract", json=text_body(SENTINEL), headers=AUTH)  # 502 path
    assert "path=/v1/extract" in caplog.text  # logging is actually happening
    assert SENTINEL not in caplog.text
    assert base64.b64encode(SENTINEL.encode()).decode() not in caplog.text
    assert TOKEN not in caplog.text


def test_error_body_has_no_model_output(fake, client):
    fake.raw_text = "garbage " + SENTINEL
    r = client.post("/v1/extract", json=text_body("x"), headers=AUTH)
    assert r.json() == {"error": "model_error"}


# ---------------------------------------------------------------- health


def test_healthz(client, monkeypatch):
    monkeypatch.setenv("PROVIDER", "claude")
    monkeypatch.delenv("MODEL", raising=False)
    monkeypatch.setenv("ANTHROPIC_API_KEY", "sk-secret-should-not-leak")
    r = client.get("/healthz")
    assert r.status_code == 200
    assert r.json() == {"ok": True, "provider": "claude", "model": "claude-opus-5-5"}
    assert "sk-secret" not in r.text


# ---------------------------------------------------------------- prompt sync


def test_prompt_matches_flutter_source():
    dart = Path(__file__).resolve().parents[2] / "lib/features/processing/domain/structured_llm_medical_extractor.dart"
    if not dart.exists():
        pytest.skip("Flutter source not present")
    src = dart.read_text(encoding="utf-8").replace("\r\n", "\n")
    assert "static const systemPrompt = '''\n" + prompt.SYSTEM_PROMPT + "''';" in src
    assert "static const schemaDescription = '''\n" + prompt.SCHEMA_DESCRIPTION + "''';" in src
