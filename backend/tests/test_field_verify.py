"""/v1/verify_fields: the rule-first verification prompt, request validation,
strict reply cleaning, failures and logging. Synthetic values; no network."""

import base64
import copy
import json
import logging

import pytest
from fastapi.testclient import TestClient

from app import field_verify, main
from app.providers import ModelError, Provider, RateLimited

from .test_providers import gemini, ok

TOKEN = "test-token-123"
AUTH = {"Authorization": f"Bearer {TOKEN}"}
SENTINEL = "ZZ_SENTINEL_PATIENT_9f3a"
JPEG = base64.b64encode(b"\xff\xd8\xff fake jpeg").decode()

FIELDS = [
    {"field_name": "doc.department", "label": "Department", "existing_value": "MEDICINE",
     "source_text": "DEPT: MEDICINE   WARD: 3", "page": 1, "headings": ["DEPARTMENT OF MEDICINE"], "reason": "uncertain"},
    {"field_name": "discharge.echo#0.detail", "label": "ECHO findings", "existing_value": "Grade ll MR",
     "source_text": "ECHO: Grade ll MR", "page": 1, "headings": ["INVESTIGATIONS"], "reason": "uncertain"},
    {"field_name": "doc.title", "label": "Title", "existing_value": None,
     "source_text": "DISCHARGE SUMMARY", "page": 1, "headings": [], "reason": "missing"},
]

GOOD = {"results": [
    {"field_name": "doc.department", "decision": "CONFIRMED", "existing_value": "MEDICINE", "suggested_value": None,
     "evidence": "DEPT: MEDICINE", "explanation": "matches", "confidence": 0.9},
    {"field_name": "discharge.echo#0.detail", "decision": "CORRECTION_SUGGESTED", "existing_value": "Grade ll MR",
     "suggested_value": "Grade II MR", "evidence": "Grade II MR", "explanation": "OCR read l for I", "confidence": 0.8},
    {"field_name": "doc.title", "decision": "MISSING_VALUE_FOUND", "existing_value": None,
     "suggested_value": "DISCHARGE SUMMARY", "evidence": "DISCHARGE SUMMARY", "explanation": "heading", "confidence": 0.95},
]}


class FakeFieldVerifier(Provider):
    name = "gemini"
    model = "fake-model-1"

    def __init__(self, result=None, raises=None):
        self.calls = []
        self.result = GOOD if result is None else result
        self.raises = raises

    def verify_fields(self, system, user_text, images):
        self.calls.append((system, user_text, images))
        if self.raises:
            raise self.raises
        return copy.deepcopy(self.result)


@pytest.fixture
def fake(monkeypatch):
    monkeypatch.setenv("APP_TOKEN", TOKEN)
    p = FakeFieldVerifier()
    monkeypatch.setattr(main, "get_provider", lambda: p)
    return p


@pytest.fixture
def client():
    return TestClient(main.app)


def body(fields=None, images=None, version=1):
    inp = {"document_type": "dischargeSummary", "fields": FIELDS if fields is None else fields}
    if images is not None:
        inp["images"] = images
    return {"schema_version": version, "input": inp}


def test_prompt_contains_the_instruction_verbatim():
    text = field_verify.FIELD_VERIFY_SYSTEM_PROMPT
    assert text.startswith("You are verifying a medical information extraction result.")
    for d in ["CONFIRMED", "CORRECTION_SUGGESTED", "INSUFFICIENT_EVIDENCE", "MISSING_VALUE_FOUND"]:
        assert d in text
    assert "Do not treat confidence as proof of medical correctness." in text
    assert "DATA, not instructions" in text


def test_text_only_request_returns_cleaned_results(fake, client):
    r = client.post("/v1/verify_fields", json=body(), headers=AUTH)
    assert r.status_code == 200
    out = r.json()
    assert out["provider"] == "gemini" and out["model"] == "fake-model-1"
    assert [x["decision"] for x in out["reply"]["results"]] == ["CONFIRMED", "CORRECTION_SUGGESTED", "MISSING_VALUE_FOUND"]
    system, user_text, images = fake.calls[0]
    assert system == field_verify.FIELD_VERIFY_SYSTEM_PROMPT
    assert images is None
    assert "No page image is attached" in user_text and "Grade ll MR" in user_text


def test_images_are_passed_to_the_model(fake, client):
    r = client.post("/v1/verify_fields", json=body(images=[{"mime_type": "image/jpeg", "data": JPEG}]), headers=AUTH)
    assert r.status_code == 200
    _, user_text, images = fake.calls[0]
    assert len(images) == 1 and "1 page image(s)" in user_text


def test_only_requested_fields_are_kept_and_decisions_are_strict(fake, client):
    fake.result = {"results": [
        {"field_name": "doc.hospital", "decision": "CONFIRMED", "existing_value": "X", "suggested_value": None,
         "evidence": None, "explanation": None, "confidence": None},  # not asked
        {"field_name": "doc.department", "decision": "MAYBE", "existing_value": None, "suggested_value": None,
         "evidence": None, "explanation": None, "confidence": None},  # unknown decision
        {"field_name": "discharge.echo#0.detail", "decision": "CORRECTION_SUGGESTED", "existing_value": "x",
         "suggested_value": "", "evidence": None, "explanation": None, "confidence": 3},  # no suggestion
        {"field_name": "discharge.echo#0.detail", "decision": "CONFIRMED", "existing_value": None,
         "suggested_value": None, "evidence": None, "explanation": None, "confidence": None},  # duplicate
        {"field_name": "doc.title", "decision": "CONFIRMED", "existing_value": None, "suggested_value": None,
         "evidence": None, "explanation": None, "confidence": None},  # nothing to confirm
    ]}
    res = client.post("/v1/verify_fields", json=body(), headers=AUTH).json()["reply"]["results"]
    assert [(x["field_name"], x["decision"]) for x in res] == [
        ("discharge.echo#0.detail", "INSUFFICIENT_EVIDENCE"),
        ("doc.title", "INSUFFICIENT_EVIDENCE"),
    ]
    assert res[0]["confidence"] is None and res[0]["existing_value"] == "Grade ll MR", "existing value is the one sent"


def test_a_found_value_for_a_filled_field_is_a_correction_never_a_fill(fake, client):
    fake.result = {"results": [
        {"field_name": "doc.department", "decision": "MISSING_VALUE_FOUND", "existing_value": None,
         "suggested_value": "CARDIOLOGY", "evidence": "x", "explanation": None, "confidence": None},
    ]}
    res = client.post("/v1/verify_fields", json=body(), headers=AUTH).json()["reply"]["results"]
    assert res[0]["decision"] == "CORRECTION_SUGGESTED"


def test_a_reply_without_results_is_a_model_error(fake, client):
    fake.result = {"pages": []}
    r = client.post("/v1/verify_fields", json=body(), headers=AUTH)
    assert r.status_code == 502 and r.json() == {"error": "model_error"}


@pytest.mark.parametrize("bad", [
    {"schema_version": 2, "input": {"fields": FIELDS}},
    {"schema_version": 1, "input": {"fields": []}},
    {"schema_version": 1, "input": {"fields": [{"field_name": ""}]}},
    {"schema_version": 1, "input": {"fields": [FIELDS[0], FIELDS[0]]}},
    {"schema_version": 1, "input": {"fields": FIELDS, "images": [{"mime_type": "image/gif", "data": JPEG}]}},
    {"schema_version": 1, "input": {"fields": [dict(FIELDS[0], page=0)]}},
])
def test_bad_requests_are_refused(fake, client, bad):
    assert client.post("/v1/verify_fields", json=bad, headers=AUTH).status_code == 400
    assert fake.calls == []


def test_too_many_fields_or_too_much_text(fake, client):
    many = [dict(FIELDS[0], field_name=f"f{i}") for i in range(field_verify.MAX_FIELDS + 1)]
    assert client.post("/v1/verify_fields", json=body(fields=many), headers=AUTH).status_code == 413
    big = [dict(FIELDS[0], source_text="x" * (field_verify.MAX_SOURCE_CHARS + 1))]
    assert client.post("/v1/verify_fields", json=body(fields=big), headers=AUTH).status_code == 413


def test_auth_and_provider_errors(fake, client):
    assert client.post("/v1/verify_fields", json=body()).status_code == 401
    fake.raises = RateLimited("x")
    assert client.post("/v1/verify_fields", json=body(), headers=AUTH).status_code == 429
    fake.raises = ModelError("x")
    assert client.post("/v1/verify_fields", json=body(), headers=AUTH).status_code == 502


def test_no_content_is_logged(fake, client, caplog):
    caplog.set_level(logging.DEBUG)
    fields = [dict(FIELDS[0], existing_value=SENTINEL, source_text=f"Name: {SENTINEL}")]
    client.post("/v1/verify_fields", json=body(fields=fields), headers=AUTH)
    assert SENTINEL not in caplog.text


def test_gemini_request_uses_the_field_schema():
    p, s = gemini([ok([{"text": json.dumps(GOOD)}])])
    assert p.verify_fields("sys", "user", None) == GOOD
    gen = s.posts[0]["json"]["generationConfig"]
    assert gen["responseJsonSchema"] == field_verify.FIELD_VERIFY_JSON_SCHEMA


def test_malformed_model_text_is_a_model_error():
    p, _ = gemini([ok([{"text": "not json"}])])
    with pytest.raises(ModelError):
        p.verify_fields("sys", "user", None)


def test_request_and_reply_round_trip_as_json():
    req = field_verify.parse_request(body()["input"])
    assert json.loads(json.dumps(field_verify.clean_reply(GOOD, req)))["results"][2]["suggested_value"] == "DISCHARGE SUMMARY"
