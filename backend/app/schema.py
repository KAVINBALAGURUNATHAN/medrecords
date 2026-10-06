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
    "patient_id_number",
    "visit_id",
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


_FIELD = _obj({"status": _STATUS, "value": _NSTR, "evidence": _NSTR})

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
                }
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
                    "evidence": _STR,
                    "status": _ITEM_STATUS,
                }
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
    },
    optional=tuple(OPTIONAL_F_FIELDS),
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
