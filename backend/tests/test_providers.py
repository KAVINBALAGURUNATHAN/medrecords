"""Provider adapters with fake transports. No real network calls."""

import json
from types import SimpleNamespace

import anthropic
import httpx
import pytest

from app import providers
from app.providers import (
    ClaudeProvider,
    GeminiProvider,
    ImageInput,
    ModelError,
    ModelUnavailable,
    RateLimited,
)
from app.schema import REPLY_JSON_SCHEMA

REPLY = {"document_type": {"status": "FOUND", "value": "other"}}


# ---------------------------------------------------------------- gemini


class FakeResp:
    def __init__(self, status, data=None):
        self.status_code = status
        self._data = data

    def json(self):
        if self._data is None:
            raise ValueError("no json")
        return self._data


class FakeSession:
    def __init__(self, responses):
        self.responses = list(responses)
        self.posts = []

    def post(self, url, headers=None, json=None, timeout=None):
        self.posts.append({"url": url, "headers": headers, "json": json})
        return self.responses.pop(0)


def ok(parts, finish="STOP"):
    return FakeResp(200, {"candidates": [{"finishReason": finish, "content": {"parts": parts}}]})


def gemini(responses, **kw):
    s = FakeSession(responses)
    p = GeminiProvider(model="gemini-x", mode="aistudio", api_key="k-secret", session=s, **kw)
    return p, s


def test_gemini_request_shape_and_thought_skipping():
    p, s = gemini([ok([{"text": "thinking...", "thought": True}, {"text": json.dumps(REPLY)}])])
    img = ImageInput("image/jpeg", b"abc", "YWJj")
    assert p.extract("SYS", "USER", img) == REPLY
    post = s.posts[0]
    assert post["url"] == "https://generativelanguage.googleapis.com/v1beta/models/gemini-x:generateContent"
    assert post["headers"]["x-goog-api-key"] == "k-secret"
    body = post["json"]
    assert body["systemInstruction"] == {"parts": [{"text": "SYS"}]}
    assert body["contents"][0]["parts"] == [
        {"inline_data": {"mime_type": "image/jpeg", "data": "YWJj"}},
        {"text": "USER"},
    ]
    gen = body["generationConfig"]
    assert gen["temperature"] == 0 and gen["responseMimeType"] == "application/json"
    assert gen["responseJsonSchema"] == REPLY_JSON_SCHEMA
    assert gen["maxOutputTokens"] >= 16000


def test_gemini_schema_rejected_falls_back_to_mime_only():
    p, s = gemini([FakeResp(400), ok([{"text": json.dumps(REPLY)}])])
    assert p.extract("S", "U", None) == REPLY
    assert "responseJsonSchema" in s.posts[0]["json"]["generationConfig"]
    assert "responseJsonSchema" not in s.posts[1]["json"]["generationConfig"]
    assert s.posts[1]["json"]["generationConfig"]["responseMimeType"] == "application/json"


def test_gemini_400_twice_is_model_error():
    p, _ = gemini([FakeResp(400), FakeResp(400)])
    with pytest.raises(ModelError):
        p.extract("S", "U", None)


def test_gemini_finish_reason_not_stop():
    p, _ = gemini([ok([{"text": json.dumps(REPLY)}], finish="MAX_TOKENS")])
    with pytest.raises(ModelError):
        p.extract("S", "U", None)


def test_gemini_429():
    p, _ = gemini([FakeResp(429)])
    with pytest.raises(RateLimited):
        p.extract("S", "U", None)


def test_gemini_5xx_retries_once_then_unavailable():
    p, s = gemini([FakeResp(503), FakeResp(500)])
    with pytest.raises(ModelUnavailable):
        p.extract("S", "U", None)
    assert len(s.posts) == 2


def test_gemini_5xx_then_success():
    p, _ = gemini([FakeResp(500), ok([{"text": json.dumps(REPLY)}])])
    assert p.extract("S", "U", None) == REPLY


def test_gemini_non_object_reply():
    p, _ = gemini([ok([{"text": "[]"}])])
    with pytest.raises(ModelError):
        p.extract("S", "U", None)


def test_gemini_vertex_url_and_token(monkeypatch):
    s = FakeSession([ok([{"text": json.dumps(REPLY)}])])
    p = GeminiProvider(model="gemini-x", mode="vertex", project="proj", location="asia-south1", session=s)
    monkeypatch.setattr(p, "_vertex_token", lambda: "tok")
    p.extract("S", "U", None)
    assert s.posts[0]["url"] == (
        "https://asia-south1-aiplatform.googleapis.com/v1/projects/proj/locations/asia-south1"
        "/publishers/google/models/gemini-x:generateContent"
    )
    assert s.posts[0]["headers"]["authorization"] == "Bearer tok"


def test_gemini_missing_key_unavailable():
    with pytest.raises(ModelUnavailable):
        GeminiProvider(model="m", mode="aistudio", api_key=None, session=FakeSession([]))


# ---------------------------------------------------------------- claude


class FakeMessages:
    def __init__(self, result=None, raises=None):
        self.result = result
        self.raises = raises
        self.kwargs = None

    def create(self, **kwargs):
        self.kwargs = kwargs
        if self.raises:
            raise self.raises
        return self.result


def claude(result=None, raises=None):
    msgs = FakeMessages(result, raises)
    return ClaudeProvider(model="claude-opus-5-5", client=SimpleNamespace(messages=msgs)), msgs


def message(text, stop="end_turn"):
    return SimpleNamespace(
        stop_reason=stop,
        content=[SimpleNamespace(type="thinking", thinking="..."), SimpleNamespace(type="text", text=text)],
    )


def _req():
    return httpx.Request("POST", "https://api.anthropic.com/v1/messages")


def test_claude_request_shape():
    p, m = claude(message(json.dumps(REPLY)))
    img = ImageInput("image/webp", b"abc", "YWJj")
    assert p.extract("SYS", "USER", img) == REPLY
    k = m.kwargs
    assert k["model"] == "claude-opus-5-5"
    assert k["system"] == "SYS"
    assert k["max_tokens"] == 16000
    assert k["thinking"] == {"type": "adaptive"}
    assert k["output_config"] == {"effort": "medium", "format": {"type": "json_schema", "schema": REPLY_JSON_SCHEMA}}
    assert k["messages"] == [{
        "role": "user",
        "content": [
            {"type": "image", "source": {"type": "base64", "media_type": "image/webp", "data": "YWJj"}},
            {"type": "text", "text": "USER"},
        ],
    }]


@pytest.mark.parametrize("stop", ["refusal", "max_tokens"])
def test_claude_bad_stop_reason(stop):
    p, _ = claude(message(json.dumps(REPLY), stop=stop))
    with pytest.raises(ModelError):
        p.extract("S", "U", None)


def test_claude_invalid_json():
    p, _ = claude(message("nope"))
    with pytest.raises(ModelError):
        p.extract("S", "U", None)


def test_claude_error_mapping():
    rate = anthropic.RateLimitError("x", response=httpx.Response(429, request=_req()), body=None)
    p, _ = claude(raises=rate)
    with pytest.raises(RateLimited):
        p.extract("S", "U", None)

    overloaded = anthropic.APIStatusError("x", response=httpx.Response(529, request=_req()), body=None)
    p, _ = claude(raises=overloaded)
    with pytest.raises(ModelUnavailable):
        p.extract("S", "U", None)

    p, _ = claude(raises=anthropic.APIConnectionError(request=_req()))
    with pytest.raises(ModelUnavailable):
        p.extract("S", "U", None)

    bad = anthropic.BadRequestError("x", response=httpx.Response(400, request=_req()), body=None)
    p, _ = claude(raises=bad)
    with pytest.raises(ModelError):
        p.extract("S", "U", None)


def test_claude_requires_key(monkeypatch):
    monkeypatch.delenv("ANTHROPIC_API_KEY", raising=False)
    with pytest.raises(ModelUnavailable):
        ClaudeProvider()


def test_build_provider_from_env(monkeypatch):
    monkeypatch.setenv("PROVIDER", "claude")
    monkeypatch.delenv("MODEL", raising=False)
    monkeypatch.setenv("ANTHROPIC_API_KEY", "sk-test")
    p = providers.build_provider()
    assert p.name == "claude" and p.model == "claude-opus-5-5"

    monkeypatch.setenv("PROVIDER", "gemini")
    monkeypatch.setenv("MODEL", "gemini-x")
    monkeypatch.setenv("GEMINI_API_KEY", "k")
    p = providers.build_provider()
    assert p.name == "gemini" and p.model == "gemini-x"

    monkeypatch.setenv("PROVIDER", "openai")
    with pytest.raises(ModelUnavailable):
        providers.build_provider()


# ---------------------------------------------------------------- schema


def test_follow_up_time_is_an_optional_field_in_schema_version_1():
    from app.schema import F_FIELDS, OPTIONAL_F_FIELDS, validate_reply

    props = REPLY_JSON_SCHEMA["properties"]
    assert "follow_up_time" in props
    assert props["follow_up_time"] == props["follow_up_date"]
    assert "follow_up_time" not in REPLY_JSON_SCHEMA["required"]
    assert set(F_FIELDS) <= set(REPLY_JSON_SCHEMA["required"])
    assert OPTIONAL_F_FIELDS == ["follow_up_time", "follow_up_kind", "date_label", "patient_id_number", "visit_id"]
    # Replies with and without the new field are both accepted.
    assert validate_reply(REPLY) == REPLY
    with_time = {**REPLY, "follow_up_time": {"status": "FOUND", "value": "10:30", "evidence": "10:30 AM"}}
    assert validate_reply(with_time) == with_time


def test_follow_up_kind_is_an_optional_field_in_schema_version_1():
    from app.schema import validate_reply

    props = REPLY_JSON_SCHEMA["properties"]
    assert props["follow_up_kind"] == props["follow_up_date"]
    assert "follow_up_kind" not in REPLY_JSON_SCHEMA["required"]
    assert validate_reply(REPLY) == REPLY
    with_kind = {
        **REPLY,
        "follow_up_kind": {"status": "FOUND", "value": "conditional", "evidence": "Return if symptoms worsen"},
    }
    assert validate_reply(with_kind) == with_kind


def test_date_label_is_an_optional_field_in_schema_version_1():
    from app.schema import validate_reply

    props = REPLY_JSON_SCHEMA["properties"]
    assert props["date_label"] == props["document_date"]
    assert "date_label" not in REPLY_JSON_SCHEMA["required"]
    assert validate_reply(REPLY) == REPLY
    with_label = {**REPLY, "date_label": {"status": "FOUND", "value": "Collected on", "evidence": "Collected on"}}
    assert validate_reply(with_label) == with_label


def test_gemini_sends_every_page_image_before_the_text():
    p, s = gemini([ok([{"text": json.dumps(REPLY)}])])
    pages = [ImageInput("image/jpeg", b"a", "YQ=="), ImageInput("image/jpeg", b"b", "Yg==")]
    assert p.extract("SYS", "USER", pages) == REPLY
    assert s.posts[0]["json"]["contents"][0]["parts"] == [
        {"inline_data": {"mime_type": "image/jpeg", "data": "YQ=="}},
        {"inline_data": {"mime_type": "image/jpeg", "data": "Yg=="}},
        {"text": "USER"},
    ]


def test_claude_sends_every_page_image_before_the_text():
    p, m = claude(message(json.dumps(REPLY)))
    pages = [ImageInput("image/jpeg", b"a", "YQ=="), ImageInput("image/png", b"b", "Yg==")]
    assert p.extract("SYS", "USER", pages) == REPLY
    content = m.kwargs["messages"][0]["content"]
    assert [c["type"] for c in content] == ["image", "image", "text"]
    assert content[1]["source"]["media_type"] == "image/png"


def test_evidence_box_is_optional_and_nullable_in_schema_version_1():
    from app.schema import EVIDENCE_BOX_SCHEMA, validate_reply

    props = REPLY_JSON_SCHEMA["properties"]
    assert props["doctor"]["properties"]["evidence_box"] == EVIDENCE_BOX_SCHEMA
    assert "evidence_box" not in props["doctor"]["required"]
    med = props["medicines"]["items"]
    assert "evidence_box" in med["properties"] and "evidence_box" not in med["required"]
    lab = props["lab_results"]["items"]
    assert "evidence_box" in lab["properties"] and "evidence_box" not in lab["required"]
    assert {"type": "null"} in EVIDENCE_BOX_SCHEMA["anyOf"]
    assert validate_reply(REPLY) == REPLY


def test_valid_box_rules():
    from app.schema import valid_box

    assert valid_box({"page": 1, "box": [10, 10, 300, 60]}, 1)
    assert valid_box({"page": 1, "box": [10.5, 10, 300, 60.2]}, 1)
    assert not valid_box({"page": 2, "box": [10, 10, 300, 60]}, 1)
    assert not valid_box({"page": 1, "box": [10, 10, 300, 60]}, 0)
    assert not valid_box({"page": 1, "box": [0, 0, 900, 900]}, 1)
    assert not valid_box(None, 1)
