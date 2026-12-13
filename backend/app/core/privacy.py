"""Privacy policy page for the Telegram bot / Mini App (PL, RU, EN). A plain template: the owner must review it
(and set DK_PRIVACY_CONTROLLER) before public launch — see docs/TELEGRAM.md."""

from html import escape

from app.core.config import get_settings

_TEXT = {
    "pl": (
        "Polityka prywatności",
        [
            "Administrator danych: {controller}.",
            "Przechowujemy: identyfikator Telegram, imię, nazwę użytkownika, język oraz dane, które sam(a) wpisujesz "
            "w aplikacji (spiżarnia, listy zakupów, ceny, plany posiłków, preferencje żywieniowe i alergie).",
            "Cel: działanie aplikacji, kopia zapasowa i synchronizacja między urządzeniami, przypomnienia od bota. "
            "Podstawa: wykonanie usługi (art. 6 ust. 1 lit. b RODO), a dla alergii i diety — Twoja zgoda "
            "(art. 9 ust. 2 lit. a RODO).",
            "Nie sprzedajemy danych i nie przekazujemy ich reklamodawcom. "
            "Płatności w Telegram Stars obsługuje Telegram.",
            "Ceny, które dobrowolnie udostępniasz innym, są anonimowe i nie są powiązane z Twoim kontem.",
            "Możesz w każdej chwili pobrać lub usunąć swoje dane: Profil → „Usuń moje dane z serwera” albo "
            "komenda /delete w bocie. "
            "Usunięcie jest natychmiastowe; kopie zapasowe serwera nadpisują się w ciągu 14 dni.",
            "Masz prawo wnieść skargę do Prezesa UODO.",
        ],
    ),
    "ru": (
        "Политика конфиденциальности",
        [
            "Администратор данных: {controller}.",
            "Мы храним: ID в Telegram, имя, имя пользователя, язык и данные, которые вы сами вводите в приложении "
            "(запасы, списки покупок, цены, меню, предпочтения в еде и аллергии).",
            "Цель: работа приложения, резервная копия и синхронизация между устройствами, напоминания от бота. "
            "Основание: оказание услуги (ст. 6 п. 1 b RODO/GDPR), для аллергий и диеты — ваше согласие "
            "(ст. 9 п. 2 a).",
            "Мы не продаём данные и не передаём их рекламодателям. Платежи в Telegram Stars обрабатывает Telegram.",
            "Цены, которыми вы добровольно делитесь, анонимны и не связаны с вашим аккаунтом.",
            "Вы можете в любой момент скачать или удалить свои данные: Профиль → «Удалить мои данные с сервера» или "
            "команда /delete в боте. Удаление сразу; резервные копии сервера перезаписываются в течение 14 дней.",
            "Вы вправе подать жалобу в UODO (польский орган по защите данных).",
        ],
    ),
    "en": (
        "Privacy policy",
        [
            "Data controller: {controller}.",
            "We store: your Telegram id, first name, username, language and the data you enter in the app "
            "(pantry, shopping lists, prices, meal plans, food preferences and allergies).",
            "Purpose: running the app, backup and sync between devices, reminders from the bot. Legal basis: "
            "providing the service (GDPR Art. 6(1)(b)); for allergies and diet, your consent (Art. 9(2)(a)).",
            "We do not sell data or share it with advertisers. Telegram Stars payments are processed by Telegram.",
            "Prices you choose to share with others are anonymous and not linked to your account.",
            "You can download or delete your data at any time: Profile → “Delete my data from the server” or the "
            "/delete command in the bot. Deletion is immediate; server backups are overwritten within 14 days.",
            "You may lodge a complaint with the Polish supervisory authority (UODO).",
        ],
    ),
}


def privacy_html() -> str:
    controller = escape(get_settings().privacy_controller)
    parts = []
    for lang, (title, paras) in _TEXT.items():
        body = "".join(f"<p>{escape(p).replace('{controller}', controller)}</p>" for p in paras)
        parts.append(f'<section lang="{lang}"><h2>{escape(title)}</h2>{body}</section>')
    return (
        '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width">'
        "<title>Dobry Koszyk — privacy</title><style>body{font:16px/1.5 system-ui,sans-serif;max-width:720px;"
        "margin:auto;padding:16px}section{margin-bottom:32px}</style></head><body>" + "".join(parts) + "</body></html>"
    )
