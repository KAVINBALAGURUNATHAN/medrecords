"""Standard JSON Schema for the extraction reply.

Equivalent to SCHEMA_DESCRIPTION in prompt.py and to `responseSchema` in
test_messy/gemini_medical_extractor.dart (which uses Gemini's OpenAPI subset).
Keep the field lists in sync with those.

Used (a) to constrain model output where the provider supports it
(Gemini `responseJsonSchema`, Claude `output_config.format`) and
(b) to sanity-check the parsed reply (see `validate_reply`).
"""

from __future__ import annotations

from typing import Any

F_FIELDS = [
    "doctor",
    "doctor_label",
    "patient",
    "patient_age",
    "patient_sex",
    "hospital",
    "facility_location",
    "department",
    "document_date",
    "report_date",
    "follow_up_date",
    "follow_up_interval",
    "diagnosis",
    "advice",
]

# Added after schema_version 1 shipped. Optional so older clients and models
# that omit them still validate; schema_version stays 1.
OPTIONAL_F_FIELDS = [
    "follow_up_time",
    "follow_up_kind",
    "date_label",
    # No longer asked for: hospital identifiers are never kept. Still
    # accepted (optional) so replies from older prompts validate; the app
    # ignores them.
    "patient_id_number",
    "visit_id",
]

DOCUMENT_TYPES = [
    "prescription",
    "lab_report",
    "doctor_visit",
    "imaging",
    "discharge_summary",
    "appointment",
    "bill",
    "vaccination",
    "referral",
    "other",
]

_STR = {"type": "string"}
_NSTR = {"type": ["string", "null"]}
_STATUS = {"type": "string", "enum": ["FOUND", "MISSING", "UNCERTAIN"]}
_ITEM_STATUS = {"type": "string", "enum": ["FOUND", "UNCERTAIN"]}


def _obj(props: dict[str, Any], optional: tuple[str, ...] = ()) -> dict[str, Any]:
    return {
        "type": "object",
        "properties": props,
        "required": [k for k in props if k not in optional],
        "additionalProperties": False,
    }


# Where on the page image a value was read (image input only). Optional and
# nullable: added after schema_version 1 shipped, so old replies stay valid.
# "page" is 1-based (the order of the images sent); "box" is [x0, y0, x1, y1]
# = left, top, right, bottom as integers 0-1000 relative to the page image.
_BOX_COORD = {"type": "integer", "minimum": 0, "maximum": 1000}
EVIDENCE_BOX_SCHEMA: dict[str, Any] = {
    "anyOf": [
        {"type": "null"},
        _obj(
            {
                "page": {"type": "integer", "minimum": 1},
                "box": {"type": "array", "items": _BOX_COORD, "minItems": 4, "maxItems": 4},
            }
        ),
    ]
}
_OPT_BOX = {"evidence_box": EVIDENCE_BOX_SCHEMA}

_FIELD = _obj({"status": _STATUS, "value": _NSTR, "evidence": _NSTR, **_OPT_BOX}, optional=("evidence_box",))

DISCOVERED_CATEGORIES = ["labelled", "unlabelled", "heading"]

DISCHARGE_F_FIELDS = [
    "admission_date", "discharge_date", "ward", "consultant", "brief_history", "presenting_complaints",
    "past_history", "examination", "hospital_course", "condition_at_discharge", "advice",
]
DISCHARGE_ITEM_KINDS = ["diagnosis", "procedure", "ecg", "echo", "investigation", "follow_up_instruction"]

DISCHARGE_SCHEMA: dict[str, Any] = {
    "anyOf": [
        {"type": "null"},
        _obj(
            {
                **{f: _FIELD for f in DISCHARGE_F_FIELDS},
                "items": {
                    "type": "array",
                    "items": _obj(
                        {
                            "kind": {"type": "string", "enum": DISCHARGE_ITEM_KINDS},
                            "text": _STR,
                            "detail": _NSTR,
                            "date": _NSTR,
                            "evidence": _STR,
                            "status": _ITEM_STATUS,
                            **_OPT_BOX,
                        },
                        optional=("evidence_box",),
                    ),
                },
            }
        ),
    ]
}

REPLY_JSON_SCHEMA: dict[str, Any] = _obj(
    {
        "document_type": _obj(
            {
                "status": _ITEM_STATUS,
                "value": {"type": "string", "enum": DOCUMENT_TYPES},
            }
        ),
        **{f: _FIELD for f in F_FIELDS},
        **{f: _FIELD for f in OPTIONAL_F_FIELDS},
        "medicines": {
            "type": "array",
            "items": _obj(
                {
                    "name": _STR,
                    "strength": _NSTR,
                    "dosage": _NSTR,
                    "frequency": _NSTR,
                    "duration": _NSTR,
                    "instructions": _NSTR,
                    "evidence": _STR,
                    "status": _ITEM_STATUS,
                    **_OPT_BOX,
                },
                optional=("evidence_box",),
            ),
        },
        "lab_results": {
            "type": "array",
            "items": _obj(
                {
                    "test_name": _STR,
                    "value": _NSTR,
                    "unit": _NSTR,
                    "reference_range": _NSTR,
                    "method": _NSTR,
                    # The date printed for this row or column, when a table has several.
                    "result_date": _NSTR,
                    "evidence": _STR,
                    "status": _ITEM_STATUS,
                    **_OPT_BOX,
                },
                optional=("evidence_box", "result_date"),
            ),
        },
        "imaging": {
            "anyOf": [
                {"type": "null"},
                _obj(
                    {
                        "scan_type": _NSTR,
                        "body_part": _NSTR,
                        "findings": _NSTR,
                        "impression": _NSTR,
                        "status": _ITEM_STATUS,
                    }
                ),
            ]
        },
        # Optional (added after schema_version 1 shipped): the document's own
        # heading and the discharge-summary sections.
        "title": _FIELD,
        "discharge": DISCHARGE_SCHEMA,
        # Optional and open: anything else printed, under its own printed label.
        # New kinds of information need no new field here or in the database.
        "discovered_fields": {
            "type": "array",
            "items": _obj(
                {
                    "label": _NSTR,
                    "value": _STR,
                    "section": _NSTR,
                    "category": {"type": "string", "enum": DISCOVERED_CATEGORIES},
                    "date": _NSTR,
                    "page": {"type": ["integer", "null"]},
                    "evidence": _STR,
                    "status": _ITEM_STATUS,
                    **_OPT_BOX,
                },
                optional=("evidence_box",),
            ),
        },
    },
    optional=tuple(OPTIONAL_F_FIELDS) + ("title", "discharge", "discovered_fields"),
)


# Developer-only completeness audit (POST /v1/transcribe).
TRANSCRIPT_JSON_SCHEMA: dict[str, Any] = _obj(
    {
        "pages": {
            "type": "array",
            "items": _obj({"page": {"type": "integer"}, "lines": {"type": "array", "items": _STR}}),
        }
    }
)


class InvalidReply(ValueError):
    """The model output is not a usable reply. Carries no content."""


def validate_reply(reply: Any) -> dict[str, Any]:
    """Minimal structural check of a parsed reply.

    Only enforces what the contract guarantees to the app: one JSON object.
    Field-level grounding/normalisation stays on-device (the app already
    validates and grounds every value against the document), so a reply with a
    missing optional field is passed through rather than rejected.
    """
    if not isinstance(reply, dict):
        raise InvalidReply("reply is not a JSON object")
    return reply


# --------------------------------------------------------------------------- evidence boxes

MAX_BOX_AREA = 0.6  # share of the page; a box over most of the page shows nothing useful
MIN_BOX_SIDE = 4  # of 1000 (0.4% of the page width/height)


def valid_box(raw: Any, page_count: int) -> bool:
    """True when `raw` is {"page": 1..page_count, "box": [x0, y0, x1, y1]} with
    numbers in 0..1000, x0 < x1, y0 < y1, each side at least MIN_BOX_SIDE and
    the area at most MAX_BOX_AREA of the page."""
    if not isinstance(raw, dict):
        return False
    page = raw.get("page")
    if type(page) is not int or not 1 <= page <= page_count:
        return False
    box = raw.get("box")
    if not isinstance(box, list) or len(box) != 4:
        return False
    if any(type(v) not in (int, float) or not 0 <= v <= 1000 for v in box):
        return False
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    if w < MIN_BOX_SIDE or h < MIN_BOX_SIDE:
        return False
    return w * h <= MAX_BOX_AREA * 1_000_000


def sanitize_boxes(reply: dict[str, Any], page_count: int) -> dict[str, Any]:
    """Removes every evidence_box that is not valid for `page_count` images.

    Text input has no page images (page_count 0), so all boxes are removed.
    Values are never changed; only the optional box is dropped. The app
    validates boxes again on its side.
    """

    def clean(obj: Any) -> None:
        if isinstance(obj, dict) and "evidence_box" in obj and not valid_box(obj["evidence_box"], page_count):
            del obj["evidence_box"]

    for value in reply.values():
        if isinstance(value, list):
            for item in value:
                clean(item)
        else:
            clean(value)
    return reply
