"""/v1/verify-medicine-names: check medicine NAMES read from Indian
prescriptions against live web search (Gemini + google_search grounding).

Only the name strings (dosage-form prefix stripped) go to the model: no
images, patient details or dates. The answer is a hint about whether the name
is a medicine sold in India; doses and advice are never asked for or returned.
Sources come only from the grounding metadata, never from model text: a
"found" / "different_spelling" without grounding sources becomes "unclear".
Nothing here logs names, model text or sources.
"""

from __future__ import annotations

import json
import re
import threading
import time
from collections import OrderedDict
from concurrent.futures import ThreadPoolExecutor
from typing import Any, Callable, Optional

MAX_NAMES = 30
MAX_NAME_CHARS = 120
MAX_SOURCES = 5
STATUSES = ("found", "different_spelling", "not_found", "unclear")
CONFIRMED = ("found", "different_spelling")  # these need grounding sources
REDIRECT_PREFIX = "https://vertexaisearch.cloud.google.com/grounding-api-redirect/"


class BadNamesRequest(Exception):
    pass


# --------------------------------------------------------------------------- request


def parse_request(body: Any) -> list[str]:
    """{"names": [1..30 strings, each <= 120 chars]} -> the names (exact)."""
    if not isinstance(body, dict):
        raise BadNamesRequest()
    names = body.get("names")
    if not isinstance(names, list) or not 1 <= len(names) <= MAX_NAMES:
        raise BadNamesRequest()
    for n in names:
        if not isinstance(n, str) or not n.strip() or len(n) > MAX_NAME_CHARS:
            raise BadNamesRequest()
    return names


_PREFIX = re.compile(
    r"^\s*(?:\d{1,2}\s*[.)]\s*)?"  # list numbering: "1." / "2)"
    r"(?:(?:cap|caps|capsule|t|tab|tabs|tablet|syp|syr|syrup|inj|injection|susp|oint)"
    r"(?:\s*\.\s*|\s+))+",
    re.IGNORECASE,
)


def strip_prefix(name: str) -> str:
    """'cap. mucolite' -> 'mucolite', 'T.Deslar' -> 'Deslar', 'Tixyl' unchanged."""
    out = _PREFIX.sub("", name, count=1)
    return re.sub(r"\s+", " ", out).strip(" \t.,;:-")


def normalize(name: str) -> str:
    """Cache key: prefix stripped, lower case, single spaces."""
    return strip_prefix(name).lower()


# --------------------------------------------------------------------------- cache


class LruCache:
    """Small thread-safe in-process LRU with a TTL. Keys are normalized names."""

    def __init__(self, max_size: int = 1024, ttl_s: float = 7 * 24 * 3600, clock: Callable[[], float] = time.monotonic):
        self.max_size = max_size
        self.ttl_s = ttl_s
        self._clock = clock
        self._data: "OrderedDict[str, tuple[float, dict]]" = OrderedDict()
        self._lock = threading.Lock()

    def get(self, key: str) -> Optional[dict]:
        with self._lock:
            hit = self._data.get(key)
            if hit is None:
                return None
            at, value = hit
            if self._clock() - at > self.ttl_s:
                del self._data[key]
                return None
            self._data.move_to_end(key)
            return json.loads(json.dumps(value))  # a copy

    def put(self, key: str, value: dict) -> None:
        with self._lock:
            self._data[key] = (self._clock(), json.loads(json.dumps(value)))
            self._data.move_to_end(key)
            while len(self._data) > self.max_size:
                self._data.popitem(last=False)

    def clear(self) -> None:
        with self._lock:
            self._data.clear()

    def __len__(self) -> int:
        with self._lock:
            return len(self._data)


CACHE = LruCache()


# --------------------------------------------------------------------------- prompt


SYSTEM_PROMPT = """You check medicine NAMES that were read (possibly with spelling mistakes) from handwritten or printed Indian prescriptions.

For EVERY name, use Google Search (for example "<name> tablet India", "<name> 1mg", "<name> composition") to find out whether a medicine with this brand or generic name is sold in India. Search each name separately.

For each name decide:
- "found": search results show a medicine with exactly this name (ignoring case, spacing and punctuation) sold in India.
- "different_spelling": no medicine has exactly this name, but search results show a real medicine sold in India whose name this is very probably a misreading or misspelling of. Put that real name in matched_name.
- "not_found": you searched and found no medicine with this name or a close spelling.
- "unclear": search gave nothing useful, the name is too short or too ambiguous, or several different medicines match equally well.

Fields:
- matched_name: the brand/generic name as sold (as written on pharmacy sites), or null for not_found/unclear.
- generic: active ingredient(s), with strength only if the search results state it for that product, e.g. "Paracetamol 650 mg"; null if not known.
- form: tablet, capsule, syrup, suspension, injection, spray, drops, cream, gel, ointment, inhaler, sachet, ... or null.

Rules: base every answer only on the search results, never on memory alone. Do not give doses, usage, indications, side effects or any advice. Do not include URLs.

Reply with JSON only, no other text, exactly in this shape (one entry per name, same order, same index):
{"results": [{"index": 0, "name": "<the name as given>", "status": "found|different_spelling|not_found|unclear", "matched_name": "...or null", "generic": "...or null", "form": "...or null"}]}"""


def user_message(names: list[str]) -> str:
    lines = [f"{i}. {json.dumps(n, ensure_ascii=False)}" for i, n in enumerate(names)]
    return "Medicine names to check (index. name):\n" + "\n".join(lines)


# --------------------------------------------------------------------------- reply parsing


def _clean_str(v: Any, limit: int = 160) -> Optional[str]:
    if not isinstance(v, str):
        return None
    v = re.sub(r"\s+", " ", v).strip()
    if not v or v.lower() in ("null", "none", "n/a", "unknown"):
        return None
    return v[:limit]


def _locate_results(text: str) -> tuple[Optional[list], list[tuple[int, int]]]:
    """Find the {"results": [...]} object in the model text (JSON mode or
    free text with fences/prose). Returns (results list, char span of each
    element) - spans empty when they can't be located."""
    dec = json.JSONDecoder()
    pos = text.find("{")
    while pos != -1:
        try:
            obj, end = dec.raw_decode(text, pos)
        except ValueError:
            pos = text.find("{", pos + 1)
            continue
        if isinstance(obj, dict) and isinstance(obj.get("results"), list):
            spans: list[tuple[int, int]] = []
            m = re.compile(r'"results"\s*:\s*\[').search(text, pos, end)
            if m:
                i = m.end()
                try:
                    for _ in obj["results"]:
                        while text[i] in " \t\r\n,":
                            i += 1
                        _, j = dec.raw_decode(text, i)
                        spans.append((i, j))
                        i = j
                except (ValueError, IndexError):
                    spans = []
            if len(spans) != len(obj["results"]):
                spans = []
            return obj["results"], spans
        pos = text.find("{", end if end > pos else pos + 1)
    return None, []


def _support_pos(text: str, sup: dict, raw: bytes) -> Optional[int]:
    """Char position of a grounding support segment in the text. Gemini
    gives byte offsets; checked against the segment text, else searched."""
    seg = sup.get("text") or ""
    start, end = sup.get("start"), sup.get("end")
    if end is not None and 0 <= (start or 0) <= end <= len(raw):
        s = len(raw[: start or 0].decode("utf-8", "ignore"))
        piece = raw[start or 0: end].decode("utf-8", "ignore")
        if not seg or piece.strip() == seg.strip():
            return s
    if seg:
        k = text.find(seg)
        if k != -1:
            return k
    return None


def _sources_for(chunk_ids: list[int], chunks: list) -> list[dict]:
    out: list[dict] = []
    seen: set[str] = set()
    for ci in chunk_ids:
        if not 0 <= ci < len(chunks):
            continue
        uri = chunks[ci].get("uri") or ""
        if not uri.startswith("https://") or uri in seen:
            continue
        seen.add(uri)
        out.append({"title": (chunks[ci].get("title") or "")[:200], "url": uri})
        if len(out) >= MAX_SOURCES:
            break
    return out


def _labels(item: Any, queries: list[str], k: int, n_results: int) -> list[str]:
    """Lower-case names a support segment may use for one result element."""
    if not isinstance(item, dict):
        return []
    out = []
    idx = item.get("index")
    if type(idx) is not int or not 0 <= idx < len(queries):
        idx = k if n_results == len(queries) else None
    if idx is not None:
        out.append(queries[idx].lower())
    for f in ("matched_name", "name"):
        v = _clean_str(item.get(f), 120)
        if v:
            out.append(v.lower())
    return [l for l in out if len(l) >= 3]


def _mentions(seg: str, label: str) -> bool:
    return re.search(r"(?<![a-z0-9])" + re.escape(label) + r"(?![a-z0-9])", seg) is not None


def unclear(input_name: str) -> dict:
    return {"input": input_name, "status": "unclear", "matched_name": None, "generic": None, "form": None,
            "sources": []}


def build_results(queries: list[str], reply: Any) -> list[dict]:
    """Model reply (providers.GroundedReply) -> one checked entry per query
    (without "input"). Sources only from grounding metadata."""
    results, spans = _locate_results(reply.text or "")
    out = [dict(unclear(""), input=None) for _ in queries]
    if results is None:
        return out
    # Grounding chunks per result element, from the support segment positions.
    per_elem: list[list[int]] = [[] for _ in results]
    raw = (reply.text or "").encode("utf-8")
    labels = [_labels(item, queries, k, len(results)) for k, item in enumerate(results)]
    for sup in reply.supports:
        placed = False
        p = _support_pos(reply.text, sup, raw) if spans else None
        if p is not None:
            for k, (a, b) in enumerate(spans):
                if a <= p < b:
                    per_elem[k].extend(sup.get("chunks") or [])
                    placed = True
                    break
        if not placed:
            # Segment outside the JSON (prose) or offsets unusable: attribute
            # it only when its text names exactly one of the results.
            seg = (sup.get("text") or "").lower()
            hits = [k for k, ls in enumerate(labels) if any(_mentions(seg, l) for l in ls)]
            if len(hits) == 1:
                per_elem[hits[0]].extend(sup.get("chunks") or [])
    single = len(queries) == 1
    for k, item in enumerate(results):
        if not isinstance(item, dict):
            continue
        idx = item.get("index")
        if type(idx) is not int or not 0 <= idx < len(queries):
            idx = k if len(results) == len(queries) else None
        if idx is None:
            continue
        status = item.get("status")
        if status not in STATUSES:
            continue
        chunk_ids = per_elem[k]
        if not chunk_ids and single and status in CONFIRMED:
            # One name in the call: every grounding chunk is about it.
            chunk_ids = [i for s in reply.supports for i in (s.get("chunks") or [])] or list(range(len(reply.chunks)))
        sources = _sources_for(chunk_ids, reply.chunks)
        entry = {"input": None, "status": status, "matched_name": None, "generic": None, "form": None,
                 "sources": sources}
        if status in CONFIRMED:
            entry["matched_name"] = _clean_str(item.get("matched_name"), 120)
            entry["generic"] = _clean_str(item.get("generic"), 200)
            entry["form"] = _clean_str(item.get("form"), 40)
            if status == "found" and not entry["matched_name"]:
                entry["matched_name"] = queries[idx]
            if status == "different_spelling" and not entry["matched_name"]:
                entry = dict(unclear(""), input=None)
            elif not sources:
                entry = dict(unclear(""), input=None)  # unverified claim -> unclear
        else:
            entry["sources"] = sources if status == "not_found" else []
            if status == "unclear":
                entry["sources"] = []
        out[idx] = entry
    return out


def resolve_sources(entries: list[dict], resolver: Optional[Callable[[str], Optional[str]]]) -> None:
    """Replace Google grounding redirect URLs by their target (HEAD, no
    body), in parallel; unresolved ones keep the redirect URL."""
    if resolver is None:
        return
    todo = sorted({s["url"] for e in entries for s in e.get("sources") or [] if s["url"].startswith(REDIRECT_PREFIX)})
    if not todo:
        return
    with ThreadPoolExecutor(max_workers=min(8, len(todo))) as ex:
        resolved = dict(zip(todo, ex.map(lambda u: _safe(resolver, u), todo)))
    for e in entries:
        for s in e.get("sources") or []:
            target = resolved.get(s["url"])
            if target and target.startswith("https://") and len(target) <= 2048:
                s["url"] = target


def _safe(fn: Callable[[str], Optional[str]], u: str) -> Optional[str]:
    try:
        return fn(u)
    except Exception:  # noqa: BLE001 - a failed resolve keeps the redirect URL
        return None
