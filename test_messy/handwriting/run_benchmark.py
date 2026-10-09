"""Handwriting benchmark, step 1: send each SYNTHETIC prescription (pages/*.jpg)
to a vision model and cache the replies.

    # from the repo root; the key is read from the environment, never printed
    GEMINI_API_KEY=... python test_messy/handwriting/run_benchmark.py gemini
    python test_messy/handwriting/run_benchmark.py ollama

Step 2 (scoring, with and without on-device medicine-name matching, through
the app's own image pipeline) is a Dart test:

    flutter test test_messy/handwriting_score_test.dart

Engines
  gemini  the backend's own GeminiProvider (same prompt, schema and request as
          production /v1/extract with page images). Models tried in order:
          GEMINI_MODELS (comma separated) or gemini-3.5-flash, gemini-3.8-flash,
          gemini-flash-latest; a model that does not exist falls through to the
          next. Free tier: 503 "overloaded" is retried at most 2 times with
          backoff; a 429 (quota / rate limit) STOPS the engine at once and the
          results stay partial.
  ollama  a local vision model (OLLAMA_MODEL, default qwen2.5vl:7b) with the
          same system prompt, user message and JSON schema.

Cache: test_messy/.llm_cache/handwriting/<engine>__<model>/<doc>.json
(git-ignored; synthetic data only). Only successful replies are cached, so a
re-run continues where a quota stop left off. Logs carry ids, timings and
error codes only.
"""

from __future__ import annotations

import base64
import json
import os
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(ROOT / "backend"))

from app import prompt  # noqa: E402
from app.providers import GeminiProvider, ImageInput, ModelError, ModelUnavailable, RateLimited  # noqa: E402
from app.schema import REPLY_JSON_SCHEMA, sanitize_boxes  # noqa: E402

CACHE = ROOT / "test_messy" / ".llm_cache" / "handwriting"
KEY = json.loads((HERE / "answer_key.json").read_text(encoding="utf-8"))
DEFAULT_GEMINI = ["gemini-3.5-flash", "gemini-3.8-flash", "gemini-flash-latest"]


def log(msg: str) -> None:
    print(time.strftime("%H:%M:%S"), msg, flush=True)


def images_for(doc: dict) -> list[ImageInput]:
    out = []
    for name in doc["pages"]:
        data = (HERE / "pages" / name).read_bytes()
        out.append(ImageInput("image/jpeg", data, base64.b64encode(data).decode()))
    return out


def cache_file(engine: str, model: str, doc_id: str) -> Path:
    return CACHE / f"{engine}__{model.replace(':', '_').replace('/', '_')}" / f"{doc_id}.json"


def save(engine: str, model: str, doc_id: str, reply: dict, ms: int, attempts: int) -> None:
    f = cache_file(engine, model, doc_id)
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(json.dumps({"engine": engine, "model": model, "ms": ms, "attempts": attempts, "reply": reply}), encoding="utf-8")


def write_status(engine: str, status: dict) -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    (CACHE / f"status_{engine}.json").write_text(json.dumps(status, indent=1), encoding="utf-8")


def run_gemini() -> None:
    key = os.environ.get("GEMINI_API_KEY", "")
    if not key and os.environ.get("GEMINI_API_KEY_FILE"):
        # The key file is read into memory only; never printed or logged.
        key = Path(os.environ["GEMINI_API_KEY_FILE"]).read_text(encoding="utf-8").strip()
    if not key:
        sys.exit("GEMINI_API_KEY not set")
    models = [m.strip() for m in os.environ.get("GEMINI_MODELS", ",".join(DEFAULT_GEMINI)).split(",") if m.strip()]
    status: dict = {"engine": "gemini", "models_tried": [], "errors": {}, "stopped": None, "done": []}
    model_idx = 0
    for doc in KEY["documents"]:
        doc_id = doc["id"]
        if any(cache_file("gemini", m, doc_id).exists() for m in models):
            status["done"].append(doc_id)
            continue
        images = images_for(doc)
        system, user = prompt.IMAGE_SYSTEM_PROMPT, prompt.image_user_message(len(images))
        while model_idx < len(models):
            model = models[model_idx]
            if model not in status["models_tried"]:
                status["models_tried"].append(model)
            provider = GeminiProvider(model=model, mode="aistudio", api_key=key, timeout=180.0)
            attempt = 0
            outcome = None
            while True:
                attempt += 1
                t0 = time.perf_counter()
                try:
                    reply = provider.extract(system, user, images)
                    ms = int((time.perf_counter() - t0) * 1000)
                    reply = sanitize_boxes(reply, len(images))
                    save("gemini", model, doc_id, reply, ms, attempt)
                    log(f"gemini {model} {doc_id} ok {ms} ms (attempt {attempt})")
                    status["done"].append(doc_id)
                    outcome = "ok"
                except RateLimited:
                    log(f"gemini {model} {doc_id} 429 rate_limited/quota -> STOP")
                    status["stopped"] = f"429 at {doc_id} ({model})"
                    write_status("gemini", status)
                    return
                except ModelUnavailable as e:
                    # GeminiProvider already retried a 5xx once; retry the call at most 2 more times.
                    if attempt <= 2:
                        wait = 20 * attempt
                        log(f"gemini {model} {doc_id} unavailable ({e}); retry in {wait}s")
                        time.sleep(wait)
                        continue
                    status["errors"][doc_id] = f"unavailable after {attempt} attempts: {e}"
                    log(f"gemini {model} {doc_id} gave up: {e}")
                    outcome = "error"
                except ModelError as e:
                    if "http 404" in str(e):
                        log(f"gemini {model} not available ({e}); next model")
                        outcome = "next_model"
                    else:
                        status["errors"][doc_id] = f"model_error: {e}"
                        log(f"gemini {model} {doc_id} model_error {e}")
                        outcome = "error"
                break
            if outcome == "next_model":
                model_idx += 1
                continue
            break
        if model_idx >= len(models):
            status["stopped"] = "no Gemini model available"
            break
        time.sleep(4)  # stay well under free-tier per-minute limits
    write_status("gemini", status)


def run_ollama() -> None:
    import requests

    model = os.environ.get("OLLAMA_MODEL", "qwen2.5vl:7b")
    url = os.environ.get("OLLAMA_URL", "http://localhost:11434") + "/api/chat"
    status: dict = {"engine": "ollama", "models_tried": [model], "errors": {}, "stopped": None, "done": []}
    for doc in KEY["documents"]:
        doc_id = doc["id"]
        if cache_file("ollama", model, doc_id).exists():
            status["done"].append(doc_id)
            continue
        images = images_for(doc)
        body = {
            "model": model,
            "stream": False,
            "format": REPLY_JSON_SCHEMA,
            "options": {"temperature": 0, "num_ctx": 16384},
            "messages": [
                {"role": "system", "content": prompt.IMAGE_SYSTEM_PROMPT},
                {"role": "user", "content": prompt.image_user_message(len(images)), "images": [i.b64 for i in images]},
            ],
        }
        t0 = time.perf_counter()
        try:
            r = requests.post(url, json=body, timeout=900)
            ms = int((time.perf_counter() - t0) * 1000)
            if r.status_code != 200:
                raise RuntimeError(f"http {r.status_code}")
            reply = json.loads(r.json()["message"]["content"])
            if not isinstance(reply, dict):
                raise RuntimeError("not an object")
            save("ollama", model, doc_id, sanitize_boxes(reply, len(images)), ms, 1)
            status["done"].append(doc_id)
            log(f"ollama {model} {doc_id} ok {ms} ms")
        except Exception as e:  # noqa: BLE001 - benchmark: record and continue
            status["errors"][doc_id] = type(e).__name__ + ": " + str(e)[:80]
            log(f"ollama {model} {doc_id} error {type(e).__name__}")
        write_status("ollama", status)
    write_status("ollama", status)


if __name__ == "__main__":
    engines = sys.argv[1:] or ["gemini", "ollama"]
    for e in engines:
        {"gemini": run_gemini, "ollama": run_ollama}[e]()
    log("finished")
