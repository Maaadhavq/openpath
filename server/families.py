"""Server-side family accounts.

The family phone number is never stored. A sign-in normalizes the number and compares its keyed HMAC with the
account's HMAC; the server keeps only the opaque family id, display name and HMAC. A signed token identifies the
family on protected progress uploads, so Reset demo can keep that family's rows.
"""
from __future__ import annotations

import hashlib
import hmac
import time
from dataclasses import dataclass

# Stable id for the seeded Ranjan family. It is opaque and not derived from the phone number.
RANJAN_FAMILY_ID = "fam_5f1c9a7d3b2e4c6a8d0f1e2b"
RANJAN_FAMILY_NAME = "Ranjan"
RANJAN_PHONE = "1234567890"
TOKEN_TTL_SECONDS = 365 * 24 * 60 * 60


def normalize_phone(value: str) -> str | None:
    digits = "".join(ch for ch in str(value) if ch.isdigit())
    if len(digits) == 12 and digits.startswith("91"):
        digits = digits[2:]
    if len(digits) == 11 and digits.startswith("0"):
        digits = digits[1:]
    return digits if len(digits) == 10 else None


@dataclass(frozen=True)
class Family:
    id: str
    name: str
    phone_hmac: str


class FamilyStore:
    def __init__(self, secret: str) -> None:
        if not secret:
            raise ValueError("family secret must not be empty")
        self._secret = secret.encode("utf-8")
        self.families: dict[str, Family] = {
            RANJAN_FAMILY_ID: Family(
                RANJAN_FAMILY_ID,
                RANJAN_FAMILY_NAME,
                self._phone_hmac(RANJAN_PHONE),
            )
        }

    def _phone_hmac(self, phone: str) -> str:
        return hmac.new(self._secret, phone.encode("utf-8"), hashlib.sha256).hexdigest()

    def login(self, phone: str) -> Family | None:
        normalized = normalize_phone(phone)
        if normalized is None:
            return None
        digest = self._phone_hmac(normalized)
        for family in self.families.values():
            if hmac.compare_digest(family.phone_hmac, digest):
                return family
        return None

    def get(self, family_id: str) -> Family | None:
        return self.families.get(family_id)

    def issue_token(self, family_id: str) -> str:
        expires = int(time.time()) + TOKEN_TTL_SECONDS
        payload = f"{family_id}:{expires}"
        signature = hmac.new(self._secret, payload.encode("utf-8"), hashlib.sha256).hexdigest()
        return f"{payload}:{signature}"

    def verify_token(self, token: str | None) -> str | None:
        if not token:
            return None
        try:
            family_id, expires_text, signature = token.split(":")
            expires = int(expires_text)
        except (TypeError, ValueError):
            return None
        if expires < int(time.time()):
            return None
        payload = f"{family_id}:{expires_text}"
        expected = hmac.new(self._secret, payload.encode("utf-8"), hashlib.sha256).hexdigest()
        if not hmac.compare_digest(signature, expected):
            return None
        return family_id if family_id in self.families else None
