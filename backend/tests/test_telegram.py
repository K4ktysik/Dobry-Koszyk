"""Telegram Mini App sign-in, per-user data, deleting it, and the bot's replies."""

import json

import pytest

from app.bot import handle_update, run_once
from app.core.config import get_settings
from app.core.db import SessionLocal
from app.models.telegram import TelegramAccount
from app.services.telegram import InvalidInitData, sign_init_data, verify_init_data
from tests.conftest import FROZEN

TOKEN = "123456:TEST-token"


@pytest.fixture(autouse=True)
def bot_token(monkeypatch):
    monkeypatch.setattr(get_settings(), "telegram_bot_token", TOKEN)
    with SessionLocal() as db:
        db.query(TelegramAccount).delete()
        db.commit()


def init_data(user_id=777, auth_date=None, token=TOKEN, **user):
    u = {"id": user_id, "first_name": "Ola", "language_code": "pl", **user}
    return sign_init_data(
        {"auth_date": str(int(auth_date or FROZEN.timestamp())), "query_id": "q1", "user": json.dumps(u)}, token
    )


def auth(**kw):
    return {"Authorization": f"tma {init_data(**kw)}"}


def test_verify_init_data():
    user = verify_init_data(init_data(), TOKEN, FROZEN, 3600)
    assert (user["id"], user["first_name"]) == (777, "Ola")
    with pytest.raises(InvalidInitData):  # signed with another bot's token
        verify_init_data(init_data(token="999:other"), TOKEN, FROZEN, 3600)
    with pytest.raises(InvalidInitData):  # tampered user id
        verify_init_data(init_data().replace("777", "778"), TOKEN, FROZEN, 3600)
    with pytest.raises(InvalidInitData):  # too old
        verify_init_data(init_data(auth_date=FROZEN.timestamp() - 7200), TOKEN, FROZEN, 3600)
    with pytest.raises(InvalidInitData):
        verify_init_data("garbage", TOKEN, FROZEN, 3600)


def test_snapshot_roundtrip_is_per_user_and_deletable(client):
    assert client.get("/api/v1/tg/me").status_code == 401
    assert client.get("/api/v1/tg/me", headers={"Authorization": "tma " + init_data(token="1:x")}).status_code == 401
    me = client.get("/api/v1/tg/me", headers=auth()).json()
    assert (me["id"], me["has_snapshot"]) == (777, False)
    assert client.get("/api/v1/tg/snapshot", headers=auth()).status_code == 204

    doc = {
        "format": 1,
        "updated_at": "2026-12-07T09:00:00Z",
        "keys": {"pantry": {"mtime": "x", "value": {"items": []}}},
    }
    r = client.put("/api/v1/tg/snapshot", headers=auth(), content=json.dumps(doc))
    assert r.status_code == 200 and r.json()["has_snapshot"] is True
    assert client.get("/api/v1/tg/snapshot", headers=auth()).json() == doc
    assert client.get("/api/v1/tg/snapshot", headers=auth(user_id=888)).status_code == 204  # others see nothing

    assert client.put("/api/v1/tg/snapshot", headers=auth(), content="[1,2]").status_code == 422
    big = json.dumps({"keys": {}, "pad": "x" * (get_settings().telegram_snapshot_max_bytes + 1)})
    assert client.put("/api/v1/tg/snapshot", headers=auth(), content=big).status_code == 413

    assert client.delete("/api/v1/tg/me", headers=auth()).json() == {"deleted": True}
    with SessionLocal() as db:
        assert db.get(TelegramAccount, 777) is None


def test_disabled_without_token(client, monkeypatch):
    monkeypatch.setattr(get_settings(), "telegram_bot_token", None)
    assert client.get("/api/v1/tg/me", headers=auth()).status_code == 503


def test_privacy_page(client):
    r = client.get("/privacy")
    assert r.status_code == 200 and "Polityka prywatności" in r.text and "UODO" in r.text


def msg(text, lang="ru", uid=777):
    return {
        "update_id": 1,
        "message": {
            "message_id": 5,
            "text": text,
            "chat": {"id": 4242, "type": "private"},
            "from": {"id": uid, "first_name": "Ola", "language_code": lang},
        },
    }


def test_bot_start_opens_app_and_remembers_chat():
    with SessionLocal() as db:
        [(method, p)] = handle_update(msg("/start"), db, "https://x.example/app/", "https://x.example")
        assert method == "sendMessage" and p["chat_id"] == 4242 and p["text"].startswith("Привет, Ola!")
        assert p["reply_markup"]["inline_keyboard"][0][0]["web_app"] == {"url": "https://x.example/app/"}
        assert db.get(TelegramAccount, 777).chat_id == 4242
        [(_, p)] = handle_update(msg("/start", lang="de"), db, None, None)  # tunnel not up yet
        assert "unavailable" in p["text"]
        [(_, p)] = handle_update(msg("/privacy", lang="pl"), db, None, "https://x.example")
        assert p["text"].endswith("https://x.example/privacy")
        assert (
            handle_update(
                {"update_id": 2, "message": {**msg("/start")["message"], "chat": {"id": 1, "type": "group"}}},
                db,
                None,
                None,
            )
            == []
        )


def test_bot_delete_needs_confirmation():
    with SessionLocal() as db:
        handle_update(msg("/start"), db, "https://x/app/", None)
        [(_, p)] = handle_update(msg("/delete"), db, None, None)
        kb = p["reply_markup"]["inline_keyboard"][0]
        assert [b["callback_data"] for b in kb] == ["delete:yes", "delete:no"]
        cb = {"id": "c1", "data": "delete:no", "from": {"id": 777}, "message": {"message_id": 9, "chat": {"id": 4242}}}
        calls = handle_update({"update_id": 3, "callback_query": cb}, db, None, None)
        assert calls[-1][1]["text"] == "Nothing was deleted." and db.get(TelegramAccount, 777) is not None
        calls = handle_update({"update_id": 4, "callback_query": {**cb, "data": "delete:yes"}}, db, None, None)
        assert [c[0] for c in calls] == ["answerCallbackQuery", "editMessageText"]
        db.expire_all()
        assert db.get(TelegramAccount, 777) is None


def test_bot_polling_survives_a_bad_update():
    sent = []

    def api(method, params):
        if method == "getUpdates":
            return [
                {"update_id": 10, "message": None, "callback_query": {"data": "x"}},
                {**msg("/help"), "update_id": 11},
            ]
        sent.append((method, params))

    assert run_once(api, SessionLocal, 0, None, None) == 12
    assert [m for m, _ in sent] == ["sendMessage"]  # the broken update was skipped, the next one answered
