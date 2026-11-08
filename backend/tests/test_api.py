import base64
import logging
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app import main, prompt, schema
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
    system, user_text, images = fake.calls[0]
    assert images is None
    assert system == prompt.SYSTEM_PROMPT
    assert user_text == (
        prompt.SCHEMA_DESCRIPTION + "\n\nDocument text between the markers:\n<<<DOCUMENT\nRx Tab Dolo 650\nDOCUMENT>>>"
    )


def test_image_path_passes_image_and_photo_prompt(fake, client):
    raw = b"\x89PNG\r\n\x1a\n some png bytes"
    r = client.post("/v1/extract", json=image_body(raw, "image/png"), headers=AUTH)
    assert r.status_code == 200
    system, user_text, images = fake.calls[0]
    assert len(images) == 1
    assert images[0].mime_type == "image/png" and images[0].data == raw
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


# ---------------------------------------------------------------- page images (optional, schema_version 1)


def pages_body(pages):
    return {
        "schema_version": 1,
        "input": {
            "type": "image",
            "images": [{"mime_type": m, "data": base64.b64encode(d).decode()} for d, m in pages],
        },
    }


def test_images_list_passes_every_page_in_order(fake, client):
    pages = [(b"\xff\xd8\xff page one", "image/jpeg"), (b"\xff\xd8\xff page two", "image/jpeg")]
    r = client.post("/v1/extract", json=pages_body(pages), headers=AUTH)
    assert r.status_code == 200
    system, user_text, images = fake.calls[0]
    assert [i.data for i in images] == [d for d, _ in pages]
    assert "(often Indian; here a PHOTO, possibly handwritten)" in system
    assert "The document is the 2 attached page images, in order (page 1 first)." in user_text
    assert "evidence_box" in user_text and "[x0, y0, x1, y1]" in user_text


def test_single_image_still_works_and_mentions_boxes(fake, client):
    r = client.post("/v1/extract", json=image_body(), headers=AUTH)
    assert r.status_code == 200
    _, user_text, images = fake.calls[0]
    assert len(images) == 1
    assert "The document is the attached photo." in user_text
    assert "evidence_box" in user_text


@pytest.mark.parametrize(
    "inp",
    [
        {"type": "image", "images": []},
        {"type": "image", "images": "AAAA"},
        {"type": "image", "images": ["AAAA"]},
        {"type": "image", "images": [{"mime_type": "image/gif", "data": "AAAA"}]},
        {"type": "image", "images": [{"mime_type": "image/png", "data": "!!notbase64!!"}]},
        {"type": "image", "images": [{"mime_type": "image/png", "data": ""}]},
        # Both forms at once is ambiguous.
        {"type": "image", "mime_type": "image/png", "data": "AAAA", "images": [{"mime_type": "image/png", "data": "AAAA"}]},
    ],
)
def test_bad_images_list_400(fake, client, inp):
    r = client.post("/v1/extract", json={"schema_version": 1, "input": inp}, headers=AUTH)
    assert r.status_code == 400 and r.json() == {"error": "bad_request"}
    assert fake.calls == []


def test_too_many_pages_413(fake, client):
    pages = [(b"\xff\xd8\xff p", "image/jpeg")] * (main.MAX_IMAGES + 1)
    r = client.post("/v1/extract", json=pages_body(pages), headers=AUTH)
    assert r.status_code == 413 and r.json() == {"error": "too_large"}
    assert fake.calls == []


def test_pages_total_size_limit_413(fake, client):
    half = b"\0" * (main.MAX_IMAGE_BYTES // 2 + 10)
    r = client.post("/v1/extract", json=pages_body([(half, "image/jpeg"), (half, "image/jpeg")]), headers=AUTH)
    assert r.status_code == 413 and r.json() == {"error": "too_large"}
    assert fake.calls == []


def _boxed(box):
    return {"status": "UNCERTAIN", "value": "Dr X", "evidence": "Dr X", "evidence_box": box}


def test_valid_evidence_boxes_are_returned(fake, client):
    good = {"page": 2, "box": [100, 200, 400, 260]}
    fake.result = {
        **REPLY,
        "doctor": _boxed(good),
        "medicines": [{"name": "Dolo 650", "evidence": "Dolo 650", "status": "UNCERTAIN", "evidence_box": good}],
    }
    pages = [(b"\xff\xd8\xff a", "image/jpeg"), (b"\xff\xd8\xff b", "image/jpeg")]
    r = client.post("/v1/extract", json=pages_body(pages), headers=AUTH)
    reply = r.json()["reply"]
    assert reply["doctor"]["evidence_box"] == good
    assert reply["medicines"][0]["evidence_box"] == good


@pytest.mark.parametrize(
    "box",
    [
        {"page": 3, "box": [100, 200, 400, 260]},  # only 2 pages were sent
        {"page": 0, "box": [100, 200, 400, 260]},
        {"page": "1", "box": [100, 200, 400, 260]},
        {"page": 1, "box": [100, 200, 400]},
        {"page": 1, "box": [400, 200, 100, 260]},  # x0 > x1
        {"page": 1, "box": [100, 260, 400, 200]},  # y0 > y1
        {"page": 1, "box": [-5, 200, 400, 260]},
        {"page": 1, "box": [100, 200, 1400, 260]},
        {"page": 1, "box": [100, 200, 102, 260]},  # too thin
        {"page": 1, "box": [0, 0, 1000, 1000]},  # the whole page
        {"page": 1, "box": [True, 200, 400, 260]},
        "page 1 top left",
    ],
)
def test_invalid_evidence_boxes_are_dropped_values_kept(fake, client, box):
    fake.result = {**REPLY, "doctor": _boxed(box)}
    pages = [(b"\xff\xd8\xff a", "image/jpeg"), (b"\xff\xd8\xff b", "image/jpeg")]
    r = client.post("/v1/extract", json=pages_body(pages), headers=AUTH)
    assert r.status_code == 200
    doctor = r.json()["reply"]["doctor"]
    assert "evidence_box" not in doctor
    assert doctor["value"] == "Dr X"


def test_text_input_never_returns_boxes(fake, client):
    fake.result = {**REPLY, "doctor": _boxed({"page": 1, "box": [100, 200, 400, 260]})}
    r = client.post("/v1/extract", json=text_body(), headers=AUTH)
    assert "evidence_box" not in r.json()["reply"]["doctor"]


def test_hospital_identifiers_are_not_asked_for_but_still_accepted():
    from app import schema

    assert "patient_id_number" not in prompt.SCHEMA_DESCRIPTION
    assert "visit_id" not in prompt.SCHEMA_DESCRIPTION
    assert "Never copy hospital identifiers" in prompt.SYSTEM_PROMPT
    required = schema.REPLY_JSON_SCHEMA["required"]
    assert "patient_id_number" not in required and "visit_id" not in required
    # Replies from older prompts that still carry them stay valid.
    assert "patient_id_number" in schema.REPLY_JSON_SCHEMA["properties"]
    assert "discharge_summary" in schema.DOCUMENT_TYPES


def test_title_and_discharge_sections_are_optional_and_documented():
    from app import schema

    props = schema.REPLY_JSON_SCHEMA["properties"]
    assert "title" in props and "discharge" in props
    assert "title" not in schema.REPLY_JSON_SCHEMA["required"]
    assert "discharge" not in schema.REPLY_JSON_SCHEMA["required"]
    ds = props["discharge"]["anyOf"][1]
    assert set(schema.DISCHARGE_F_FIELDS) <= set(ds["properties"])
    assert ds["properties"]["items"]["items"]["properties"]["kind"]["enum"] == schema.DISCHARGE_ITEM_KINDS
    assert '"discharge": null |' in prompt.SCHEMA_DESCRIPTION and '"title": F' in prompt.SCHEMA_DESCRIPTION
    assert "never the hospital name or a department heading" in prompt.SYSTEM_PROMPT


def test_a_reply_with_discharge_sections_passes_with_boxes_cleaned(fake, client):
    fake.result = {
        "document_type": {"status": "FOUND", "value": "discharge_summary"},
        "title": {"status": "FOUND", "value": "DISCHARGE SUMMARY", "evidence": "DISCHARGE SUMMARY"},
        "discharge": {
            "ward": {"status": "FOUND", "value": "WARD 3", "evidence": "WARD: WARD 3"},
            "items": [{"kind": "echo", "text": "ECHO", "detail": "Grade II MR", "date": "2025-02-02",
                       "evidence": "ECHO: Grade II MR", "status": "FOUND"}],
        },
    }
    r = client.post("/v1/extract", json={"schema_version": 1, "input": {"type": "text", "text": "x"}}, headers=AUTH)
    assert r.status_code == 200
    assert r.json()["reply"]["discharge"]["items"][0]["detail"] == "Grade II MR"


# ---------------------------------------------------------------- open discovery and transcript


def test_reply_schema_has_an_open_discovery_list_and_stays_optional():
    props = schema.REPLY_JSON_SCHEMA["properties"]
    item = props["discovered_fields"]["items"]["properties"]
    assert "discovered_fields" not in schema.REPLY_JSON_SCHEMA["required"]
    assert item["label"]["type"] == ["string", "null"], "an unlabelled discovery has no label"
    assert item["category"]["enum"] == ["labelled", "unlabelled", "heading"]
    assert {"section", "date", "page", "evidence"} <= set(item)
    assert '"discovered_fields": [{' in prompt.SCHEMA_DESCRIPTION
    assert "you are not limited to the named fields" in prompt.SYSTEM_PROMPT
    assert "Never list hospital identifiers" in prompt.SYSTEM_PROMPT


def test_extraction_prompt_never_mentions_existing_values():
    text = (prompt.SYSTEM_PROMPT + prompt.SCHEMA_DESCRIPTION).lower()
    assert "existing_value" not in text and "existing value" not in text


# SHA-256 of lower-cased words from real documents (names, hospitals, an
# identifier): the test must not hold the real values themselves.
_REAL_WORD_HASHES = {
    "452f77c7cd8f6e2c9fa08e81c398d5278b623eb78c6ec27bfb9e52b57ffae473",
    "19404ce9e897c60dde098e25d85dece4f4a6f36b4cc58d805f582d9cea14e6eb",
    "d82522a21faca18db4daae78f23831601d0770b8b0089f7e7a4591862cf810c7",
    "8d3aa1a6f227d714692a9d5a7fbbda496fb09f17f7207a11ffd0a4cca6cf35b7",
    "34efec25bba49b05cf76afd660e9cc4a844d676110f5bd6df102a4481758e061",
}


def test_prompt_examples_are_synthetic():
    import hashlib
    import re

    words = set(re.findall(r"[a-z0-9]+", prompt.SYSTEM_PROMPT.lower()))
    found = {hashlib.sha256(w.encode()).hexdigest() for w in words} & _REAL_WORD_HASHES
    assert not found
