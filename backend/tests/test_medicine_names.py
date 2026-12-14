"""/v1/verify-medicine-names: medicine names checked with web search
grounding. Gemini is always faked; synthetic names only."""
import json
import logging

import pytest
from fastapi.testclient import TestClient

from app import main, medicine_names
from app.providers import GeminiProvider, GroundedReply, ModelUnavailable, Provider, RateLimited

TOKEN = "test-token-123"
AUTH = {"Authorization": f"Bearer {TOKEN}"}
URL = "/v1/verify-medicine-names"
REDIRECT = medicine_names.REDIRECT_PREFIX


@pytest.fixture(autouse=True)
def _clear_cache():
    medicine_names.CACHE.clear()
    yield
    medicine_names.CACHE.clear()


def grounded(items, sources_per_item=None, extra_chunks=()):
    """A GroundedReply whose JSON text has one element per item and, for
    item k, a support segment (byte offsets) inside that element pointing at
    sources_per_item[k] (list of (title, uri))."""
    sources_per_item = sources_per_item or [[] for _ in items]
    elems = [json.dumps(it, ensure_ascii=False) for it in items]
    text = '{"results": [' + ", ".join(elems) + "]}"
    chunks, supports = [], []
    for k, srcs in enumerate(sources_per_item):
        if not srcs:
            continue
        ids = []
        for title, uri in srcs:
            ids.append(len(chunks))
            chunks.append({"title": title, "uri": uri})
        seg = elems[k]
        start = text.encode("utf-8").index(seg.encode("utf-8"))
        supports.append({"start": start, "end": start + len(seg.encode("utf-8")), "text": seg, "chunks": ids})
    chunks.extend({"title": t, "uri": u} for t, u in extra_chunks)
    return GroundedReply(text=text, chunks=chunks, supports=supports)


def item(i, name, status, matched=None, generic=None, form=None):
    return {"index": i, "name": name, "status": status, "matched_name": matched, "generic": generic, "form": form}


class FakeProvider(Provider):
    name = "gemini"
    model = "fake-model-1"

    def __init__(self, reply=None, raises=None, resolve=None):
        self.calls = []
        self.reply = reply
        self.raises = raises
        self.resolve = resolve or {}

    def search_grounded(self, system, user_text):
        self.calls.append((system, user_text))
        if self.raises:
            raise self.raises
        return self.reply(user_text) if callable(self.reply) else self.reply

    def resolve_redirect(self, uri):
        return self.resolve.get(uri)


def client(monkeypatch, provider):
    monkeypatch.setenv("APP_TOKEN", TOKEN)
    monkeypatch.setattr(main, "get_provider", lambda: provider)
    return TestClient(main.app)


def sent_names(user_text):
    return [json.loads(line.split(". ", 1)[1]) for line in user_text.splitlines()[1:]]


# ---------------------------------------------------------------- auth + validation


def test_auth_required(monkeypatch):
    p = FakeProvider(grounded([]))
    c = client(monkeypatch, p)
    assert c.post(URL, json={"names": ["Synthol"]}).status_code == 401
    assert c.post(URL, json={"names": ["Synthol"]}, headers={"Authorization": "Bearer wrong"}).status_code == 401
    assert c.post(URL, json={"names": ["Synthol"]}, headers={"Authorization": TOKEN}).status_code == 401
    assert p.calls == []


@pytest.mark.parametrize("body", [
    {},
    {"names": []},
    {"names": "Synthol"},
    {"names": ["Synthol", 5]},
    {"names": ["Synthol", None]},
    {"names": [""]},
    {"names": ["   "]},
    {"names": ["x" * 121]},
    {"names": ["Synthol"] * 31},
    ["Synthol"],
])
def test_invalid_bodies_are_422(monkeypatch, body):
    p = FakeProvider(grounded([]))
    r = client(monkeypatch, p).post(URL, json=body, headers=AUTH)
    assert r.status_code == 422
    assert p.calls == []


def test_non_json_is_422(monkeypatch):
    p = FakeProvider(grounded([]))
    r = client(monkeypatch, p).post(URL, content=b"not json", headers={**AUTH, "content-type": "application/json"})
    assert r.status_code == 422


def test_limits_are_inclusive(monkeypatch):
    names = [f"Synth{i:02d}" + "x" * 113 for i in range(30)]
    assert all(len(n) == 120 for n in names)
    p = FakeProvider(lambda t: grounded([item(i, n, "not_found") for i, n in enumerate(sent_names(t))]))
    r = client(monkeypatch, p).post(URL, json={"names": names}, headers=AUTH)
    assert r.status_code == 200
    assert [x["input"] for x in r.json()["results"]] == names


# ---------------------------------------------------------------- prefixes


@pytest.mark.parametrize("raw,want", [
    ("cap. Synthomuc", "Synthomuc"),
    ("Cap Synthomuc", "Synthomuc"),
    ("T. Synthlar", "Synthlar"),
    ("T.Synthlar", "Synthlar"),
    ("tab. Synthlar 5", "Synthlar 5"),
    ("TAB Synthlar", "Synthlar"),
    ("syp. Synthcof", "Synthcof"),
    ("Inj. Synthcef 1g", "Synthcef 1g"),
    ("1. Tab. Synthlar", "Synthlar"),
    ("Tixsynth", "Tixsynth"),
    ("Capsynth D3", "Capsynth D3"),
    ("Synthol", "Synthol"),
    ("tab.", ""),
])
def test_strip_prefix(raw, want):
    assert medicine_names.strip_prefix(raw) == want


# ---------------------------------------------------------------- results


def test_order_preserved_prefix_stripped_and_one_call(monkeypatch):
    names = ["cap. Synthomuc", "T. Synthlar", "Synthkal D3", "Xyzzsynth"]
    reply = grounded(
        [
            item(3, "Xyzzsynth", "not_found"),  # out of order on purpose
            item(0, "Synthomuc", "found", "Synthomuc", "Synthoxol 75 mg", "capsule"),
            item(1, "Synthlar", "different_spelling", "Synthlor", "Synthoratadine 5 mg", "tablet"),
            item(2, "Synthkal D3", "unclear"),
        ],
        [[], [("pharma.example", "https://pharma.example/synthomuc")],
         [("shop.example", "https://shop.example/synthlor"), ("pharma.example", "https://pharma.example/synthlor")],
         [("x.example", "https://x.example/a")]],
    )
    p = FakeProvider(reply)
    r = client(monkeypatch, p).post(URL, json={"names": names}, headers=AUTH)
    assert r.status_code == 200
    res = r.json()["results"]
    assert [x["input"] for x in res] == names
    assert [x["status"] for x in res] == ["found", "different_spelling", "unclear", "not_found"]
    assert res[0] == {"input": "cap. Synthomuc", "status": "found", "matched_name": "Synthomuc",
                      "generic": "Synthoxol 75 mg", "form": "capsule",
                      "sources": [{"title": "pharma.example", "url": "https://pharma.example/synthomuc"}]}
    assert res[1]["matched_name"] == "Synthlor" and len(res[1]["sources"]) == 2
    # unclear carries nothing, not even sources
    assert res[2]["sources"] == [] and res[2]["matched_name"] is None
    assert res[3]["matched_name"] is None and res[3]["generic"] is None
    assert len(p.calls) == 1
    system, user_text = p.calls[0]
    assert system == medicine_names.SYSTEM_PROMPT
    assert sent_names(user_text) == ["Synthomuc", "Synthlar", "Synthkal D3", "Xyzzsynth"]
    assert "cap." not in user_text.lower() and "T. " not in user_text


def test_no_grounding_sources_downgrades_to_unclear(monkeypatch):
    reply = grounded([item(0, "Synthol", "found", "Synthol", "Synthamol 650 mg", "tablet"),
                      item(1, "Synthlar", "different_spelling", "Synthlor", None, "tablet")])
    r = client(monkeypatch, FakeProvider(reply)).post(URL, json={"names": ["Synthol", "Synthlar"]}, headers=AUTH)
    assert r.status_code == 200
    for x in r.json()["results"]:
        assert x["status"] == "unclear"
        assert x["matched_name"] is None and x["generic"] is None and x["form"] is None and x["sources"] == []


def test_sources_never_come_from_model_text(monkeypatch):
    it = item(0, "Synthol", "found", "Synthol")
    it["sources"] = [{"title": "made up", "url": "https://invented.example/x"}]
    it["url"] = "https://invented.example/y"
    reply = grounded([it])
    r = client(monkeypatch, FakeProvider(reply)).post(URL, json={"names": ["Synthol"]}, headers=AUTH)
    x = r.json()["results"][0]
    assert x["status"] == "unclear" and x["sources"] == []
    assert "invented" not in r.text


def test_ungrounded_element_is_unclear_while_grounded_one_is_found(monkeypatch):
    # Grounding chunks exist, but only for element 0: element 1 stays unverified.
    reply = grounded([item(0, "Synthol", "found", "Synthol"), item(1, "Synthlar", "found", "Synthlar")],
                     [[("a.example", "https://a.example/1")], []])
    r = client(monkeypatch, FakeProvider(reply)).post(URL, json={"names": ["Synthol", "Synthlar"]}, headers=AUTH)
    res = r.json()["results"]
    assert res[0]["status"] == "found" and res[0]["sources"][0]["url"] == "https://a.example/1"
    assert res[1]["status"] == "unclear"


def test_free_text_reply_with_fences_and_prose_segment(monkeypatch):
    payload = json.dumps({"results": [item(0, "Synthol", "found", "Synthol", None, "tablet"),
                                      item(1, "Xyzzsynth", "not_found")]})
    text = "Synthol is sold in India by several pharmacies.\n```json\n" + payload + "\n```"
    reply = GroundedReply(
        text=text,
        chunks=[{"title": "pharma.example", "uri": "https://pharma.example/synthol"}],
        supports=[{"start": None, "end": None, "text": "Synthol is sold in India by several pharmacies.",
                   "chunks": [0]}],
    )
    r = client(monkeypatch, FakeProvider(reply)).post(URL, json={"names": ["tab. Synthol", "Xyzzsynth"]},
                                                      headers=AUTH)
    res = r.json()["results"]
    assert res[0]["status"] == "found" and res[0]["sources"] == [
        {"title": "pharma.example", "url": "https://pharma.example/synthol"}]
    assert res[1]["status"] == "not_found"


def test_unparseable_reply_is_all_unclear(monkeypatch):
    reply = GroundedReply(text="sorry, no JSON here", chunks=[], supports=[])
    r = client(monkeypatch, FakeProvider(reply)).post(URL, json={"names": ["Synthol", "Synthlar"]}, headers=AUTH)
    assert r.status_code == 200
    assert [x["status"] for x in r.json()["results"]] == ["unclear", "unclear"]


def test_redirect_sources_are_resolved_and_non_https_dropped(monkeypatch):
    red = REDIRECT + "abc123"
    reply = grounded([item(0, "Synthol", "found", "Synthol")],
                     [[("pharma.example", red), ("bad", "http://plain.example/x"), ("dup", red)]])
    p = FakeProvider(reply, resolve={red: "https://pharma.example/synthol-650"})
    r = client(monkeypatch, p).post(URL, json={"names": ["Synthol"]}, headers=AUTH)
    assert r.json()["results"][0]["sources"] == [{"title": "pharma.example", "url": "https://pharma.example/synthol-650"}]


def test_unresolved_redirect_keeps_redirect_url(monkeypatch):
    red = REDIRECT + "abc123"
    p = FakeProvider(grounded([item(0, "Synthol", "found", "Synthol")], [[("pharma.example", red)]]))
    r = client(monkeypatch, p).post(URL, json={"names": ["Synthol"]}, headers=AUTH)
    assert r.json()["results"][0]["sources"][0]["url"] == red


# ---------------------------------------------------------------- failures -> unclear


@pytest.mark.parametrize("exc", [RateLimited("http 429"), ModelUnavailable("http 503"), RuntimeError("boom"),
                                 NotImplementedError()])
def test_provider_failures_answer_unclear_with_200(monkeypatch, exc):
    names = ["cap. Synthomuc", "Synthlar"]
    r = client(monkeypatch, FakeProvider(raises=exc)).post(URL, json={"names": names}, headers=AUTH)
    assert r.status_code == 200
    res = r.json()["results"]
    assert [x["input"] for x in res] == names
    assert all(x["status"] == "unclear" and x["sources"] == [] for x in res)


# ---------------------------------------------------------------- cache


def test_cache_by_normalized_name(monkeypatch):
    def reply(user_text):
        names = sent_names(user_text)
        return grounded([item(i, n, "found", n) for i, n in enumerate(names)],
                        [[("p.example", f"https://p.example/{i}")] for i in range(len(names))])

    p = FakeProvider(reply)
    c = client(monkeypatch, p)
    r1 = c.post(URL, json={"names": ["tab. Synthol", "Synthlar"]}, headers=AUTH)
    assert [x["status"] for x in r1.json()["results"]] == ["found", "found"]
    assert len(p.calls) == 1
    # Same names with other prefixes/case: served from the cache, inputs echoed exactly.
    r2 = c.post(URL, json={"names": ["SYNTHOL", "cap.  synthlar"]}, headers=AUTH)
    res = r2.json()["results"]
    assert [x["input"] for x in res] == ["SYNTHOL", "cap.  synthlar"]
    assert [x["status"] for x in res] == ["found", "found"]
    assert len(p.calls) == 1
    # A mix: only the new name goes to the model.
    c.post(URL, json={"names": ["Synthol", "Xyzzsynth"]}, headers=AUTH)
    assert len(p.calls) == 2 and sent_names(p.calls[1][1]) == ["Xyzzsynth"]


def test_unclear_is_not_cached_and_duplicates_asked_once(monkeypatch):
    p = FakeProvider(raises=ModelUnavailable("http 503"))
    c = client(monkeypatch, p)
    c.post(URL, json={"names": ["Synthol", "tab. synthol", "Synthol"]}, headers=AUTH)
    assert len(p.calls) == 1 and sent_names(p.calls[0][1]) == ["Synthol"]
    c.post(URL, json={"names": ["Synthol"]}, headers=AUTH)
    assert len(p.calls) == 2
    assert len(medicine_names.CACHE) == 0


def test_cache_is_lru_with_ttl():
    now = [0.0]
    cache = medicine_names.LruCache(max_size=2, ttl_s=10, clock=lambda: now[0])
    cache.put("a", {"v": 1})
    cache.put("b", {"v": 2})
    assert cache.get("a") == {"v": 1}  # a is now most recent
    cache.put("c", {"v": 3})
    assert cache.get("b") is None and cache.get("a") == {"v": 1}
    now[0] = 11
    assert cache.get("a") is None


def test_prefix_only_name_is_unclear_without_a_call(monkeypatch):
    p = FakeProvider(grounded([]))
    r = client(monkeypatch, p).post(URL, json={"names": ["tab."]}, headers=AUTH)
    assert r.json()["results"][0]["status"] == "unclear"
    assert p.calls == []


# ---------------------------------------------------------------- privacy


def test_logs_carry_no_names_or_sources(monkeypatch, caplog):
    secret = "ZZ_SYNTH_NAME_4417"
    reply = grounded([item(0, secret, "found", secret + "X", "ZZ_GENERIC", "tablet")],
                     [[("ZZ_TITLE", "https://zz-source.example/p")]])
    with caplog.at_level(logging.DEBUG):
        client(monkeypatch, FakeProvider(reply)).post(URL, json={"names": [secret]}, headers=AUTH)
    logs = "\n".join(r.getMessage() for r in caplog.records)
    assert "verify-medicine-names names=1" in logs
    for s in (secret, "ZZ_GENERIC", "ZZ_TITLE", "zz-source"):
        assert s not in logs


# ---------------------------------------------------------------- Gemini adapter


class FakeResp:
    def __init__(self, status, data=None, headers=None):
        self.status_code = status
        self._data = data
        self.headers = headers or {}

    def json(self):
        if self._data is None:
            raise ValueError("no json")
        return self._data


class FakeSession:
    def __init__(self, responses):
        self.responses = list(responses)
        self.posts = []
        self.heads = []

    def post(self, url, headers=None, json=None, timeout=None):
        self.posts.append({"url": url, "headers": headers, "json": json})
        return self.responses.pop(0)

    def head(self, url, allow_redirects=True, timeout=None):
        self.heads.append((url, allow_redirects))
        return FakeResp(302, headers={"location": "https://pharma.example/target"})


def gemini_ok(text, meta=None):
    cand = {"finishReason": "STOP", "content": {"parts": [{"text": text}]}}
    if meta is not None:
        cand["groundingMetadata"] = meta
    return FakeResp(200, {"candidates": [cand]})


def gemini(responses):
    s = FakeSession(responses)
    p = GeminiProvider(model="gemini-x", mode="aistudio", api_key="k-secret", session=s)
    p.retry_sleep_s = 0
    return p, s


META = {
    "groundingChunks": [{"web": {"uri": "https://a.example/1", "title": "a.example"}}, {"retrievedContext": {}}],
    "groundingSupports": [{"segment": {"startIndex": 3, "endIndex": 9, "text": "abcdef"},
                           "groundingChunkIndices": [0, 1]}],
}


def test_gemini_grounded_request_shape_and_metadata():
    p, s = gemini([gemini_ok('{"results": []}', META)])
    out = p.search_grounded("SYS", "USER")
    body = s.posts[0]["json"]
    assert body["tools"] == [{"google_search": {}}]
    assert body["generationConfig"]["responseMimeType"] == "application/json"
    assert body["contents"] == [{"role": "user", "parts": [{"text": "USER"}]}]
    assert "inline_data" not in json.dumps(body)
    assert s.posts[0]["headers"]["x-goog-api-key"] == "k-secret"
    assert out.text == '{"results": []}'
    assert out.chunks == [{"title": "a.example", "uri": "https://a.example/1"}, {"title": "", "uri": ""}]
    assert out.supports == [{"start": 3, "end": 9, "text": "abcdef", "chunks": [0, 1]}]


def test_gemini_grounded_400_retries_without_json_mode():
    p, s = gemini([FakeResp(400), gemini_ok("x")])
    p.search_grounded("SYS", "USER")
    assert len(s.posts) == 2 and "responseMimeType" not in s.posts[1]["json"]["generationConfig"]
    assert s.posts[1]["json"]["tools"] == [{"google_search": {}}]


@pytest.mark.parametrize("status,exc", [(503, ModelUnavailable), (429, RateLimited)])
def test_gemini_grounded_retries_once_then_raises(status, exc):
    p, s = gemini([FakeResp(status), FakeResp(status)])
    with pytest.raises(exc):
        p.search_grounded("SYS", "USER")
    assert len(s.posts) == 2


def test_gemini_grounded_503_then_ok():
    p, s = gemini([FakeResp(503), gemini_ok("x")])
    assert p.search_grounded("SYS", "USER").text == "x"


def test_gemini_resolve_redirect_does_not_follow():
    p, s = gemini([])
    assert p.resolve_redirect(REDIRECT + "x") == "https://pharma.example/target"
    assert s.heads == [(REDIRECT + "x", False)]


def test_endpoint_with_real_gemini_adapter_503_twice_is_unclear(monkeypatch):
    p, s = gemini([FakeResp(503), FakeResp(503)])
    r = client(monkeypatch, p).post(URL, json={"names": ["Synthol", "Synthlar"]}, headers=AUTH)
    assert r.status_code == 200
    assert [x["status"] for x in r.json()["results"]] == ["unclear", "unclear"]
    assert len(s.posts) == 2


def test_endpoint_with_real_gemini_adapter_byte_offsets(monkeypatch):
    # Non-ASCII before the element: offsets are bytes, not characters.
    payload = {"results": [item(0, "Synthöl", "found", "Synthöl", "Synthamol 650 mg", "tablet"),
                           item(1, "Synthlar", "not_found")]}
    text = json.dumps(payload, ensure_ascii=False)
    el = json.dumps(payload["results"][0], ensure_ascii=False)
    start = text.encode().index(el.encode())
    seg_text = '"generic": "Synthamol 650 mg"'
    seg_start = text.encode().index(seg_text.encode())
    meta = {"groundingChunks": [{"web": {"uri": "https://a.example/1", "title": "a.example"}}],
            "groundingSupports": [{"segment": {"startIndex": seg_start, "endIndex": seg_start + len(seg_text.encode()),
                                               "text": seg_text}, "groundingChunkIndices": [0]}]}
    assert start < seg_start
    p, s = gemini([gemini_ok(text, meta)])
    r = client(monkeypatch, p).post(URL, json={"names": ["T. Synthöl", "Synthlar"]}, headers=AUTH)
    res = r.json()["results"]
    assert res[0]["status"] == "found" and res[0]["sources"] == [{"title": "a.example", "url": "https://a.example/1"}]
    assert res[1]["status"] == "not_found" and res[1]["sources"] == []
