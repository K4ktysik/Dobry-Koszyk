"""Telegram Mini App sign-in, per-user data, deleting it, and the bot's replies."""

import json
from datetime import datetime, timedelta

import pytest

from app.bot import Ctx, daily_messages, handle_update, run_once, send_daily, stats_text
from app.core.config import get_settings
from app.core.db import SessionLocal
from app.models.catalog import Ingredient, Product, ProductOffer, Promotion
from app.models.telegram import TelegramAccount, TelegramFamily, TelegramPayment, TelegramReceipt
from app.services import ocr, premium, telegram
from app.services.telegram import BotError, InvalidInitData, sign_init_data, verify_init_data
from tests.conftest import FROZEN

TOKEN = "123456:TEST-token"


@pytest.fixture(autouse=True)
def bot_token(monkeypatch):
    monkeypatch.setattr(get_settings(), "telegram_bot_token", TOKEN)
    with SessionLocal() as db:
        db.query(TelegramReceipt).delete()
        db.query(TelegramPayment).delete()
        db.query(TelegramAccount).update({TelegramAccount.family_id: None})
        db.query(TelegramFamily).delete()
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


RECEIPT = "CARREFOUR MARKET\nPARAGON FISKALNY\nC_FASOLA HEINZ 415G 1szt*8,35= 8,35 C\nSUMA PLN 8,35"


class FakeApi:
    def __init__(self):
        self.calls = []

    def __call__(self, method, params):
        self.calls.append((method, params))
        if method == "createInvoiceLink":
            return f"https://t.me/$inv-{params['payload']}-{params['prices'][0]['amount']}"
        if method == "getMe":
            return {"username": "dk_test_bot"}
        return True


def ctx(url="https://x.example/app/", text=RECEIPT, api=None):
    return Ctx(
        webapp_url=url,
        base_url=url and url.removesuffix("/app/"),
        now=lambda: FROZEN,
        api=api or FakeApi(),
        download=lambda file_id: b"jpeg-bytes",
        recognize=lambda data: text,
    )


def msg(text=None, lang="ru", uid=777, **extra):
    m = {
        "message_id": 5,
        "chat": {"id": 4242, "type": "private"},
        "from": {"id": uid, "first_name": "Ola", "language_code": lang},
        **extra,
    }
    if text is not None:
        m["text"] = text
    return {"update_id": 1, "message": m}


def photo(uid=777):
    return msg(uid=uid, photo=[{"file_id": "small"}, {"file_id": "big"}])


def test_bot_start_opens_app_remembers_chat_and_ad_source():
    with SessionLocal() as db:
        [(method, p)] = handle_update(msg("/start fb_group1"), db, ctx())
        assert method == "sendMessage" and p["chat_id"] == 4242 and p["text"].startswith("Привет, Ola!")
        assert p["reply_markup"]["inline_keyboard"][0][0]["web_app"] == {"url": "https://x.example/app/"}
        acc = db.get(TelegramAccount, 777)
        assert (acc.chat_id, acc.source) == (4242, "fb_group1")
        handle_update(msg("/start other"), db, ctx())  # the first source is kept
        assert db.get(TelegramAccount, 777).source == "fb_group1"
        [(_, p)] = handle_update(msg("/start", lang="de"), db, ctx(url=None))  # tunnel not up yet
        assert "unavailable" in p["text"]
        [(_, p)] = handle_update(msg("/privacy", lang="pl"), db, ctx())
        assert p["text"].endswith("https://x.example/privacy")
        [(_, p)] = handle_update(msg("/terms", lang="en"), db, ctx())
        assert p["text"].endswith("https://x.example/terms")
        group = {"update_id": 2, "message": {**msg("/start")["message"], "chat": {"id": 1, "type": "group"}}}
        assert handle_update(group, db, ctx()) == []


def test_bot_delete_needs_confirmation():
    with SessionLocal() as db:
        handle_update(msg("/start"), db, ctx())
        [(_, p)] = handle_update(msg("/delete"), db, ctx())
        kb = p["reply_markup"]["inline_keyboard"][0]
        assert [b["callback_data"] for b in kb] == ["delete:yes", "delete:no"]
        cb = {"id": "c1", "data": "delete:no", "from": {"id": 777}, "message": {"message_id": 9, "chat": {"id": 4242}}}
        calls = handle_update({"update_id": 3, "callback_query": cb}, db, ctx())
        assert calls[-1][1]["text"] == "Nothing was deleted." and db.get(TelegramAccount, 777) is not None
        calls = handle_update({"update_id": 4, "callback_query": {**cb, "data": "delete:yes"}}, db, ctx())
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

    assert run_once(api, SessionLocal, 0, ctx()) == 12
    assert [m for m, _ in sent] == ["sendMessage"]  # the broken update was skipped, the next one answered


def test_receipt_photo_via_bot_then_review_in_the_app(client):
    api = FakeApi()
    with SessionLocal() as db:
        [(_, p)] = handle_update(photo(), db, ctx(api=api))
        assert api.calls[0][1]["text"].startswith("Распознаю чек")
        rec = db.query(TelegramReceipt).one()
        assert (rec.text, rec.via) == (RECEIPT, "bot")
        button = p["reply_markup"]["inline_keyboard"][0][0]
        assert button["web_app"]["url"] == f"https://x.example/app/?receipt={rec.id}"
        assert p["text"].startswith("Чек распознан")
    r = client.get(f"/api/v1/tg/receipts/{rec.id}", headers=auth())
    assert r.json()["text"] == RECEIPT
    assert client.get(f"/api/v1/tg/receipts/{rec.id}", headers=auth(user_id=888)).status_code == 404

    with SessionLocal() as db:  # a blurry photo is not counted
        [(_, p)] = handle_update(photo(), db, ctx(text="??"))
        assert "Не вижу текста" in p["text"]
        assert db.get(TelegramAccount, 777).receipts_used == 1


def test_receipts_are_free_with_a_daily_anti_abuse_limit():
    s = get_settings()
    with SessionLocal() as db:
        for _ in range(s.telegram_receipts_per_day):
            handle_update(photo(), db, ctx())
        [(_, p)] = handle_update(photo(), db, ctx())
        assert "ограничение защищает сервер" in p["text"]
        assert db.query(TelegramReceipt).count() == s.telegram_receipts_per_day
        acc = db.get(TelegramAccount, 777)
        assert premium.receipts_left_today(acc, FROZEN) == 0
        assert premium.receipts_left_today(acc, FROZEN + timedelta(days=1)) == s.telegram_receipts_per_day
        tomorrow = FROZEN + timedelta(days=1)
        [(_, p)] = handle_update(photo(), db, Ctx(**{**ctx().__dict__, "now": lambda: tomorrow}))
        assert p["text"].startswith("Чек распознан")


def test_stars_payment_flow_and_refund():
    s = get_settings()
    api = FakeApi()
    with SessionLocal() as db:
        [(_, p)] = handle_update(msg("/premium", lang="pl"), db, ctx(api=api))
        links = [b["url"] for row in p["reply_markup"]["inline_keyboard"] for b in row]
        assert links == [f"https://t.me/$inv-premium:777-{s.telegram_premium_stars}"] + [
            f"https://t.me/$inv-tip{i}:777-{stars}" for i, stars in enumerate(s.telegram_tip_stars, 1)
        ]
        assert "Premium Rodzina" in p["text"] and "Za darmo zawsze: paragony" in p["text"]
        sub = [c for m, c in api.calls if m == "createInvoiceLink"][0]
        assert (sub["currency"], sub["subscription_period"]) == ("XTR", 30 * 24 * 3600)

        q = {"id": "q1", "currency": "XTR", "total_amount": s.telegram_premium_stars, "invoice_payload": "premium:777"}
        [(m, p)] = handle_update({"update_id": 5, "pre_checkout_query": q}, db, ctx())
        assert (m, p["ok"]) == ("answerPreCheckoutQuery", True)
        [(_, p)] = handle_update({"update_id": 6, "pre_checkout_query": {**q, "total_amount": 1}}, db, ctx())
        assert p["ok"] is False  # old price

        paid = {
            "currency": "XTR",
            "total_amount": s.telegram_premium_stars,
            "invoice_payload": "premium:777",
            "telegram_payment_charge_id": "charge-1",
            "subscription_expiration_date": int((FROZEN + timedelta(days=30)).timestamp()),
            "is_recurring": True,
        }
        [(_, p)] = handle_update(msg(lang="pl", successful_payment=paid), db, ctx())
        assert p["text"].startswith("Dziękuję! Premium aktywne do 06.01.2027")
        handle_update(msg(lang="pl", successful_payment=paid), db, ctx())  # duplicate delivery
        assert db.query(TelegramPayment).count() == 1
        assert premium.is_premium(db.get(TelegramAccount, 777), FROZEN)

        tip = {**paid, "invoice_payload": "tip2:777", "total_amount": s.telegram_tip_stars[1]}
        tip.pop("subscription_expiration_date")
        [(_, p)] = handle_update(
            msg(lang="pl", successful_payment={**tip, "telegram_payment_charge_id": "t"}), db, ctx()
        )
        assert p["text"].startswith("Dziękuję za wsparcie")
        [(_, p)] = handle_update(msg("/donate", lang="pl"), db, ctx(api=api))
        assert len(p["reply_markup"]["inline_keyboard"][0]) == len(s.telegram_tip_stars)

        monkey = []
        s.telegram_admin_id = 1
        try:
            [(_, p)] = handle_update(
                msg("/refund charge-1", uid=1), db, ctx(api=lambda m, prm: monkey.append((m, prm)))
            )
            assert monkey == [("refundStarPayment", {"user_id": 777, "telegram_payment_charge_id": "charge-1"})]
            assert "Refunded" in p["text"]
            assert not premium.is_premium(db.get(TelegramAccount, 777), FROZEN)
            [(_, p)] = handle_update(msg("/refund charge-1", uid=777), db, ctx())  # not the owner
            assert "Refunded" not in p["text"]
        finally:
            s.telegram_admin_id = None


def test_owner_stats_by_ad_source():
    with SessionLocal() as db:
        handle_update(msg("/start ad1", uid=1), db, ctx())
        handle_update(msg("/start ad1", uid=2), db, ctx())
        handle_update(msg("/start", uid=3), db, ctx())
        premium.apply_payment(db, 2, "premium:2", 99, "c2", FROZEN)
        db.commit()
        text = stats_text(db, FROZEN)
        assert "ad1: 2 / 1 / 99" in text and "-: 1 / 0 / 0" in text and "Premium now: 1" in text
        assert "premium 99⭐ c2" in text  # charge id for /refund


def snapshot(pantry=(), shopping=()):
    return {
        "format": 1,
        "keys": {
            "pantry": {"mtime": "x", "data": {"items": list(pantry)}},
            "shopping": {"mtime": "x", "data": {"items": list(shopping)}},
        },
    }


def test_daily_expiry_reminders_once_a_day_and_blocked_users():
    today = FROZEN.date()
    pantry = [
        {"name": "Mleko", "expires_on": (today + timedelta(days=1)).isoformat(), "quantity": 1, "quantity_known": True},
        {"name": "Jogurt", "expires_on": today.isoformat(), "quantity": None, "quantity_known": False},
        {"name": "Ser (zjedzony)", "expires_on": today.isoformat(), "quantity": 0, "quantity_known": True},
        {"name": "Ryż", "expires_on": (today + timedelta(days=90)).isoformat()},
    ]
    with SessionLocal() as db:
        handle_update(msg("/start", lang="pl"), db, ctx())
        db.get(TelegramAccount, 777).snapshot = snapshot(pantry)
        db.commit()
        assert daily_messages(db, FROZEN.replace(hour=7)) == []  # before the reminder hour
        [(uid, (_, p))] = daily_messages(db, FROZEN)
        assert uid == 777 and p["chat_id"] == 4242
        assert p["text"].splitlines()[1:3] == ["• Jogurt — dziś", "• Mleko — za 1 dn."]
        assert daily_messages(db, FROZEN + timedelta(hours=2)) == []  # once a day

        handle_update(msg("/reminders", lang="pl"), db, ctx())  # off
        assert daily_messages(db, FROZEN + timedelta(days=1)) == []

        acc = db.get(TelegramAccount, 777)
        acc.reminders, acc.last_reminder_on = True, None
        db.commit()

        def blocked(method, params):
            raise BotError(method, 403, "Forbidden: bot was blocked by the user")

        assert send_daily(db, blocked, FROZEN) == 0
        assert db.get(TelegramAccount, 777).blocked is True


def test_premium_deal_alerts_for_the_shopping_list(monkeypatch):
    s = get_settings()
    monkeypatch.setattr(s, "telegram_alerts_include_demo", True)
    today = FROZEN.date()
    with SessionLocal() as db:
        promo = (
            db.query(Promotion, ProductOffer, Product)
            .join(ProductOffer, Promotion.offer_id == ProductOffer.id)
            .join(Product, ProductOffer.product_id == Product.id)
            .filter(Promotion.valid_from <= today, Promotion.valid_to >= today, Product.ingredient_id.is_not(None))
            .first()
        )
        assert promo is not None, "seed data has an active promotion"
        ing = db.get(Ingredient, promo[2].ingredient_id)
        handle_update(msg("/start"), db, ctx())
        acc = db.get(TelegramAccount, 777)
        acc.snapshot = snapshot(shopping=[{"ingredient_id": ing.id, "name": "Наш продукт", "is_checked": False}])
        db.commit()
        assert all("Акции" not in c[1][1]["text"] for c in daily_messages(db, FROZEN))  # not Premium
        acc.last_alert_on = acc.last_reminder_on = None
        premium.apply_payment(db, 777, "premium:777", s.telegram_premium_stars, "c-alert", FROZEN)
        db.commit()
        [(_, (_, p))] = [c for c in daily_messages(db, FROZEN) if "Акции" in c[1][1]["text"]]
        assert "• Наш продукт:" in p["text"] and "[ДЕМО]" in p["text"]
        acc.last_alert_on = None
        db.commit()
        tomorrow = datetime.combine(today + timedelta(days=1), FROZEN.timetz())
        assert not [c for c in daily_messages(db, tomorrow) if "Акции" in c[1][1]["text"]]  # announced once
        monkeypatch.setattr(s, "telegram_alerts_include_demo", False)
        acc.alerted, acc.last_alert_on = None, None
        db.commit()
        assert not [c for c in daily_messages(db, tomorrow + timedelta(days=1)) if "Акции" in c[1][1]["text"]]


def test_app_receipt_ocr_limit_and_invoice(client, monkeypatch):
    s = get_settings()
    monkeypatch.setattr(ocr, "recognize", lambda data: RECEIPT)
    r = client.post("/api/v1/tg/receipts/ocr", headers=auth(), content=b"jpeg")
    assert r.status_code == 200 and r.json()["text"] == RECEIPT
    assert r.json()["receipts_left_today"] == s.telegram_receipts_per_day - 1
    me = client.get("/api/v1/tg/me", headers=auth()).json()
    assert (me["premium"], me["in_family"], me["offers"]["premium"]["stars"]) == (
        False,
        False,
        s.telegram_premium_stars,
    )
    assert [me["offers"][f"tip{i}"]["stars"] for i in (1, 2, 3)] == s.telegram_tip_stars
    with SessionLocal() as db:
        db.get(TelegramAccount, 777).receipts_used = 99
        db.commit()
    r = client.post("/api/v1/tg/receipts/ocr", headers=auth(), content=b"jpeg")
    assert (r.status_code, r.json()["error"]["code"]) == (429, "receipt_limit")

    api = FakeApi()
    monkeypatch.setattr(telegram, "bot_api", lambda: api)
    monkeypatch.setattr("app.api.v1.telegram.bot_api", lambda: api)
    r = client.post("/api/v1/tg/invoice", headers=auth(), json={"product": "tip1"})
    assert r.json()["link"].startswith("https://t.me/$inv-tip1:777")
    assert client.post("/api/v1/tg/invoice", headers=auth(), json={"product": "receipts"}).status_code == 422
    assert client.post("/api/v1/tg/invoice", headers=auth(), json={"product": "gold"}).status_code == 422

    r = client.patch("/api/v1/tg/settings", headers=auth(), json={"reminders": False})
    assert r.json()["reminders"] is False and r.json()["price_alerts"] is True
    assert "Regulamin" in client.get("/terms").text


@pytest.mark.skipif(not ocr.available(), reason="tesseract not installed")
def test_real_ocr_reads_a_rendered_receipt():
    from io import BytesIO

    from PIL import Image, ImageDraw, ImageFont

    lines = ["CARREFOUR MARKET", "PARAGON FISKALNY", "FASOLA HEINZ 1szt*8,35= 8,35 C", "SUMA PLN 8,35"]
    try:
        font = ImageFont.truetype("DejaVuSansMono.ttf", 34)
    except OSError:
        font = ImageFont.load_default(size=34)
    im = Image.new("RGB", (900, 60 * len(lines) + 40), "white")
    d = ImageDraw.Draw(im)
    for i, ln in enumerate(lines):
        d.text((30, 20 + 60 * i), ln, fill="black", font=font)
    buf = BytesIO()
    im.save(buf, format="JPEG")
    text = ocr.recognize(buf.getvalue())
    assert "PARAGON" in text and "8,35" in text and "SUMA" in text
    with pytest.raises(ValueError):
        ocr.recognize(b"not an image")


def doc(shopping_mtime, items, pantry=None):
    keys = {
        "shopping": {"mtime": shopping_mtime, "data": {"items": items}},
        "plan": {"mtime": shopping_mtime, "data": {}},
    }
    if pantry is not None:
        keys["pantry"] = {"mtime": shopping_mtime, "data": {"items": pantry}}
    return json.dumps({"format": 1, "keys": keys})


def test_premium_family_shares_shopping_list_and_pantry(client, monkeypatch):
    s = get_settings()
    api = FakeApi()
    monkeypatch.setattr("app.api.v1.telegram.bot_api", lambda: api)
    owner, member, other = auth(user_id=1, first_name="Anna"), auth(user_id=2, first_name="Piotr"), auth(user_id=3)
    client.put("/api/v1/tg/snapshot", headers=owner, content=doc("2026-12-07T08:00:00+00:00", ["mleko"], ["ser"]))
    client.put("/api/v1/tg/snapshot", headers=member, content=doc("2026-12-07T09:00:00+00:00", ["piwo"]))

    r = client.post("/api/v1/tg/family", headers=owner)  # needs Premium
    assert (r.status_code, r.json()["error"]["code"]) == (402, "premium_required")
    with SessionLocal() as db:
        premium.apply_payment(db, 1, "premium:1", s.telegram_premium_stars, "fam-1", FROZEN)
        db.commit()
    fam = client.post("/api/v1/tg/family", headers=owner).json()["family"]
    assert (
        fam["owner"]
        and fam["active"]
        and fam["invite_link"] == f"https://t.me/dk_test_bot?start=fam_{fam['invite_code']}"
    )

    with SessionLocal() as db:  # the member joins through the bot link
        [(_, p)] = handle_update(msg(f"/start fam_{fam['invite_code']}", uid=2, lang="pl"), db, ctx())
        assert p["text"].startswith("Dołączyłeś") and db.get(TelegramAccount, 2).source == "family"
        [(_, p)] = handle_update(msg("/start fam_nope", uid=3), db, ctx())
        assert "устарело" in p["text"]

    # member now sees the family list (it replaces their own), and their other documents stay theirs
    got = client.get("/api/v1/tg/snapshot", headers=member).json()["keys"]
    assert got["shopping"]["data"]["items"] == ["mleko"] and got["pantry"]["data"]["items"] == ["ser"]
    assert "plan" in got
    me = client.get("/api/v1/tg/me", headers=member).json()
    assert (me["premium"], me["premium_own"], me["in_family"], me["family_owner"]) == (True, False, True, False)

    # member ticks something: newer -> the family's; owner sees it; an older save does not overwrite it
    client.put("/api/v1/tg/snapshot", headers=member, content=doc("2026-12-14T10:00:00+00:00", ["mleko", "chleb"]))
    assert client.get("/api/v1/tg/snapshot", headers=owner).json()["keys"]["shopping"]["data"]["items"] == [
        "mleko",
        "chleb",
    ]
    client.put("/api/v1/tg/snapshot", headers=owner, content=doc("2026-12-01T00:00:00+00:00", ["stare"]))
    assert client.get("/api/v1/tg/snapshot", headers=member).json()["keys"]["shopping"]["data"]["items"] == [
        "mleko",
        "chleb",
    ]
    assert client.get("/api/v1/tg/snapshot", headers=other).status_code == 204  # outsiders see nothing

    info = client.get("/api/v1/tg/family", headers=member).json()["family"]
    assert [m["name"] for m in info["members"]] == ["Anna", "Piotr"] and info["invite_code"] is None
    assert client.delete("/api/v1/tg/family/members/1", headers=member).status_code == 403  # only the owner removes

    # Premium ends: everyone falls back to their own copy (the member keeps the last family list)
    with SessionLocal() as db:
        db.get(TelegramAccount, 1).premium_until = FROZEN
        db.commit()
    assert client.get("/api/v1/tg/me", headers=member).json()["premium"] is False
    assert client.get("/api/v1/tg/snapshot", headers=member).json()["keys"]["shopping"]["data"]["items"] == [
        "mleko",
        "chleb",
    ]
    r = client.post("/api/v1/tg/family/join", headers=other, json={"code": fam["invite_code"]})
    assert (r.status_code, r.json()["error"]["code"]) == (409, "inactive")

    with SessionLocal() as db:
        db.get(TelegramAccount, 1).premium_until = FROZEN + timedelta(days=5)
        db.commit()
    r = client.post("/api/v1/tg/family/join", headers=other, json={"code": "fam_" + fam["invite_code"]})
    assert len(r.json()["family"]["members"]) == 3
    r = client.delete("/api/v1/tg/family/members/3", headers=owner)  # the owner removes the other one
    assert len(r.json()["family"]["members"]) == 2
    assert client.delete("/api/v1/tg/family/members/2", headers=member).json()["family"] is None  # the member leaves

    # the owner deleting their data ends the family
    client.post("/api/v1/tg/family/join", headers=member, json={"code": fam["invite_code"]})
    client.delete("/api/v1/tg/me", headers=owner)
    with SessionLocal() as db:
        assert db.query(TelegramFamily).count() == 0 and db.get(TelegramAccount, 2).family_id is None


def test_unreachable_telegram_is_a_bot_error_and_invites_still_work():
    import httpx

    def down(request):
        raise httpx.ConnectError("refused", request=request)

    api = telegram.BotApi("9:down", client=httpx.Client(transport=httpx.MockTransport(down)))
    with pytest.raises(BotError):
        api("getMe", {})
    assert telegram.bot_username(api) is None  # family screen shows the code instead of a link
