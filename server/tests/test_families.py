"""/api/family/login and family-linked sync: server-side family sign-in and reset protection."""
from __future__ import annotations

import uuid

from server.tests.conftest import PASSCODE


def event(**kw) -> dict:
    ev = {
        "event_id": str(uuid.uuid4()),
        "student": "10B-26",
        "ts": "2026-11-20T11:12:00Z",
        "step": "plan",
        "path": "labtech",
        "plan_done": "1/7",
        "blocker": "bank_account_aadhaar",
    }
    ev.update(kw)
    return ev


def row(client, roll: str = "10B-26") -> dict:
    return next(s for s in client.get("/api/class").json()["students"] if s["roll"] == roll)


def login(client) -> dict:
    response = client.post("/api/family/login", json={"phone": "1234567890"})
    assert response.status_code == 200
    return response.json()


def test_family_login_returns_an_opaque_account(client):
    account = login(client)
    assert account["name"] == "Ranjan"
    assert account["id"].startswith("fam_") and len(account["id"]) == 28
    assert account["token"]

    family = client.app.state.families.get(account["id"])
    assert family is not None and family.phone_hmac != "1234567890"

    assert client.post("/api/family/login", json={"phone": "9999999999"}).status_code == 404
    assert client.post("/api/family/login", json={"phone": "123"}).status_code == 422


def test_family_sync_requires_its_token(client):
    account = login(client)
    ev = event(family=account["id"])

    assert client.post("/api/sync", json={"events": [ev]}).status_code == 401
    assert client.post("/api/sync", json={"events": [ev]}, headers={"X-Family-Token": "nope"}).status_code == 401

    response = client.post("/api/sync", json={"events": [ev]}, headers={"X-Family-Token": account["token"]})
    assert response.status_code == 200
    assert response.json()["accepted"] == [ev["event_id"]]


def test_reset_keeps_only_family_linked_rows_and_history(client):
    account = login(client)
    ev = event(family=account["id"], name="Ranjan One")
    response = client.post("/api/sync", json={"events": [ev]}, headers={"X-Family-Token": account["token"]})
    assert response.status_code == 200
    client.post("/api/sync", json={"events": [event(student="10B-27")]})       # ordinary demo row

    reset = client.post("/api/reset", headers={"X-Teacher-Code": PASSCODE})
    assert reset.status_code == 200
    assert reset.json()["protected"] == 1

    kept = row(client)
    assert kept["name"] == "Ranjan One"
    assert kept["path"] == "labtech" and kept["plan_done"] == "1/7"
    assert "family" not in kept and "_persist" not in kept and "_family" not in kept
    assert all(s["roll"] != "10B-27" for s in client.get("/api/class").json()["students"])
    assert any(item["roll"] == "10B-26" for item in client.get("/api/class").json()["feed"])

    # A later event without the family field does not unprotect the row.
    client.post("/api/sync", json={"events": [event(family=account["id"], name="Ranjan One", ts="2026-11-20T11:20:00Z")]},
                headers={"X-Family-Token": account["token"]})
    client.post("/api/reset", headers={"X-Teacher-Code": PASSCODE})
    assert row(client)["name"] == "Ranjan One"

    # Reusing an old event id after reset still works for ordinary demo rows.
    client.post("/api/sync", json={"events": [event(student="10B-28")]})
    assert row(client, "10B-28")["roll"] == "10B-28"
