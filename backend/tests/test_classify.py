"""/v1/classify: type, printed date and printed patient name only. Synthetic data only."""
import base64
import logging

from fastapi.testclient import TestClient

from app import classify, main
from app.providers import GeminiProvider, Provider, RateLimited

TOKEN = "test-token-123"
AUTH = {"Authorization": f"Bearer {TOKEN}"}
SENTINEL = "ZZ_SENTINEL_PATIENT_TEST_9f3a"
NAME = "ZZ_SYNTH_ASHA_KUMAR_77"
PNG = base64.b64encode(b"\x89PNG\r\n\x1a\nsynthetic").decode()


def body(n=1):
    return {"schema_version": 1, "input": {"type": "image", "images": [{"mime_type": "image/png", "data": PNG}] * n}}


class FakeProvider(Provider):
    name = "gemini"
    model = "fake-model-1"

    def __init__(self, result=None, raises=None):
        self.calls = []
        self.result = result
        self.raises = raises

    def classify(self, system, user_text, images):
        self.calls.append((system, user_text, images))
        if self.raises:
            raise self.raises
        return self.result


def client(monkeypatch, provider):
    monkeypatch.setenv("APP_TOKEN", TOKEN)
    monkeypatch.setattr(main, "get_provider", lambda: provider)
    return TestClient(main.app)


GOOD = {
    "document_type": {"status": "FOUND", "value": "lab_report"},
    "document_date": {"status": "FOUND", "value": "2026-09-14", "evidence": "Report date: 14 Sep 2026"},
    "date_label": {"status": "FOUND", "value": "Report date"},
    "patient": {"status": "FOUND", "value": SENTINEL, "evidence": SENTINEL},
    "patient_name": {"status": "FOUND", "value": "  " + NAME + " "},
}


def test_returns_only_type_date_and_printed_name(monkeypatch):
    p = FakeProvider(GOOD)
    r = client(monkeypatch, p).post("/v1/classify", json=body(2), headers=AUTH)
    assert r.status_code == 200
    reply = r.json()["reply"]
    assert set(reply) == {"document_type", "document_date", "date_label", "patient_name"}
    assert reply["patient_name"] == {"status": "FOUND", "value": NAME}
    assert reply["document_type"] == {"status": "FOUND", "value": "lab_report"}
    assert reply["document_date"]["value"] == "2026-09-14"
    assert SENTINEL not in r.text
    system, user_text, images = p.calls[0]
    assert system == classify.CLASSIFY_SYSTEM_PROMPT
    assert len(images) == 2 and "2 attached page images" in user_text


def test_unsure_or_unknown_never_becomes_found(monkeypatch):
    p = FakeProvider({
        "document_type": {"status": "UNCERTAIN", "value": "prescription"},
        "document_date": {"status": "FOUND", "value": "2026-09-14", "evidence": None},
        "date_label": {"status": "FOUND", "value": "Date"},
    })
    reply = client(monkeypatch, p).post("/v1/classify", json=body(), headers=AUTH).json()["reply"]
    assert reply["document_type"] == {"status": "UNCERTAIN", "value": "other"}
    assert reply["document_date"] == {"status": "UNCERTAIN", "value": None, "evidence": None}
    assert reply["date_label"] == {"status": "UNCERTAIN", "value": None}
    assert reply["patient_name"] == {"status": "UNCERTAIN", "value": None}


def test_unsure_or_blank_name_is_never_found():
    for n in ({"status": "UNCERTAIN", "value": "Asha Kumar"}, {"status": "FOUND", "value": "  "}, {"status": "FOUND", "value": 5}, "Asha"):
        assert classify.clean_reply({"patient_name": n})["patient_name"] == {"status": "UNCERTAIN", "value": None}


def test_no_file_name_reaches_the_model(monkeypatch):
    """The request carries page images only: a file name in the body is
    never passed on, so the name can only come from the printed page."""
    p = FakeProvider(GOOD)
    b = body()
    b["input"]["file_name"] = "Report_" + SENTINEL + ".pdf"
    b["input"]["images"] = [dict(b["input"]["images"][0], name="Report_" + SENTINEL + ".png")]
    client(monkeypatch, p).post("/v1/classify", json=b, headers=AUTH)
    system, user_text, images = p.calls[0]
    assert SENTINEL not in system and SENTINEL not in user_text and SENTINEL not in repr(images)


def test_type_outside_the_list_is_other():
    out = classify.clean_reply({"document_type": {"status": "FOUND", "value": "x-ray film"}})
    assert out["document_type"] == {"status": "UNCERTAIN", "value": "other"}


def test_not_an_object_is_model_error(monkeypatch):
    r = client(monkeypatch, FakeProvider(["no"])).post("/v1/classify", json=body(), headers=AUTH)
    assert r.status_code == 502 and r.json() == {"error": "model_error"}


def test_auth_text_input_and_rate_limit(monkeypatch):
    c = client(monkeypatch, FakeProvider(GOOD))
    assert c.post("/v1/classify", json=body()).status_code == 401
    text = {"schema_version": 1, "input": {"type": "text", "text": "synthetic"}}
    assert c.post("/v1/classify", json=text, headers=AUTH).status_code == 400
    c = client(monkeypatch, FakeProvider(raises=RateLimited("http 429")))
    assert c.post("/v1/classify", json=body(), headers=AUTH).status_code == 429


def test_no_content_logged(monkeypatch, caplog):
    caplog.set_level(logging.DEBUG)
    client(monkeypatch, FakeProvider(GOOD)).post("/v1/classify", json=body(), headers=AUTH)
    assert SENTINEL not in caplog.text and NAME not in caplog.text and PNG not in caplog.text


def test_gemini_asks_for_json_without_a_schema_so_no_400_retry(monkeypatch):
    g = GeminiProvider.__new__(GeminiProvider)
    bodies = []

    class Resp:
        status_code = 200

        def json(self):
            text = '{"document_type": {"status": "FOUND", "value": "bill"}}'
            return {"candidates": [{"finishReason": "STOP", "content": {"parts": [{"text": text}]}}]}

    monkeypatch.setattr(g, "_body", lambda *a, **k: bodies.append(a) or {})
    monkeypatch.setattr(g, "_post", lambda body: Resp())
    out = g.classify("s", "u", None)
    assert out["document_type"]["value"] == "bill"
    assert len(bodies) == 1 and bodies[0][3] is False  # with_schema off on the first request
