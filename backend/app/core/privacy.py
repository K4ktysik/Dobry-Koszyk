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
            "Zdjęcia paragonów rozpoznajemy na naszym serwerze i nie zapisujemy ich; zapisujemy tylko rozpoznany "
            "tekst, który usuwamy razem z kontem. Zapis płatności (identyfikator, produkt, liczba gwiazdek, data) "
            "przechowujemy także po usunięciu konta — jest potrzebny do zwrotów i rozliczeń "
            "(art. 6 ust. 1 lit. c i f RODO).",
            "Ceny, które dobrowolnie udostępniasz innym, są anonimowe i nie są powiązane z Twoim kontem.",
            "Rodzina (Premium): lista zakupów i spiżarnia są widoczne dla członków rodziny, do której dołączysz; "
            "widzą też Twoje imię z Telegrama. Możesz w każdej chwili opuścić rodzinę.",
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
            "Фото чеков распознаются на нашем сервере и не сохраняются; хранится только распознанный текст, он "
            "удаляется вместе с аккаунтом. Запись о платеже (id, товар, количество звёзд, дата) хранится и после "
            "удаления аккаунта — она нужна для возвратов и учёта (ст. 6 п. 1 c и f).",
            "Цены, которыми вы добровольно делитесь, анонимны и не связаны с вашим аккаунтом.",
            "Семья (Premium): список покупок и запасы видны участникам семьи, в которую вы вступили; они видят и ваше "
            "имя из Telegram. Выйти из семьи можно в любой момент.",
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
            "Receipt photos are recognised on our server and not stored; only the recognised text is kept, and it is "
            "deleted with your account. Payment records (id, product, number of Stars, date) are kept after account "
            "deletion for refunds and bookkeeping (Art. 6(1)(c) and (f)).",
            "Prices you choose to share with others are anonymous and not linked to your account.",
            "Family (Premium): the shopping list and pantry are visible to members of a family you join; they also see "
            "your Telegram first name. You can leave the family at any time.",
            "You can download or delete your data at any time: Profile → “Delete my data from the server” or the "
            "/delete command in the bot. Deletion is immediate; server backups are overwritten within 14 days.",
            "You may lodge a complaint with the Polish supervisory authority (UODO).",
        ],
    ),
}


_TERMS = {
    "pl": (
        "Regulamin",
        [
            "Usługodawca: {controller}. Usługa: aplikacja Dobry Koszyk w Telegramie (planowanie posiłków, spiżarnia, "
            "lista zakupów, rozpoznawanie paragonów).",
            "Aplikacja jest bezpłatna, także rozpoznawanie paragonów (z dziennym limitem chroniącym przed "
            "nadużyciami). "
            "Płatne (Telegram Stars): Premium Rodzina na 30 dni (wspólna lista zakupów i spiżarnia dla rodziny, raport "
            "wydatków, powiadomienia o promocjach z Twojej listy; członkowie rodziny korzystają z Premium właściciela) "
            "— odnawia się co 30 dni, możesz je anulować w ustawieniach Telegrama. Dobrowolne wsparcie projektu "
            "gwiazdkami niczego nie odblokowuje.",
            "Ceny i promocje pochodzą od użytkowników, ze sklepów i z danych przykładowych (oznaczonych DEMO). "
            "Mogą się różnić od cen w sklepie — sprawdzaj przy kasie.",
            "Rozpoznawanie paragonów może się mylić — przed zapisaniem sprawdzasz każdą linię.",
            "Alergie i dieta: aplikacja pomaga, ale zawsze czytaj etykiety produktów.",
            "Zwroty: napisz /paysupport w bocie w ciągu 14 dni, jeśli płatna funkcja nie działała.",
            "Usługa może być czasowo niedostępna (prace, awarie). Możemy zmienić ceny — nie dotyczy to już "
            "opłaconych okresów.",
        ],
    ),
    "ru": (
        "Условия использования",
        [
            "Исполнитель: {controller}. Услуга: приложение Dobry Koszyk в Telegram (меню, запасы, список покупок, "
            "распознавание чеков).",
            "Приложение бесплатно, включая распознавание чеков (с дневным лимитом от злоупотреблений). Платно "
            "(Telegram Stars): Premium Семья на 30 дней (общий список покупок и запасы для семьи, отчёт о тратах, "
            "уведомления об акциях из вашего списка; члены семьи пользуются Premium владельца) — продлевается каждые "
            "30 дней, отменить можно в настройках Telegram. Добровольная поддержка проекта звёздами ничего не "
            "открывает.",
            "Цены и акции — от пользователей, магазинов и примерные данные (помечены ДЕМО). Они могут отличаться от "
            "цен в магазине — проверяйте на кассе.",
            "Распознавание чеков может ошибаться — перед сохранением вы проверяете каждую строку.",
            "Аллергии и диета: приложение помогает, но всегда читайте состав на упаковке.",
            "Возврат: напишите /paysupport в боте в течение 14 дней, если платная функция не работала.",
            "Сервис может быть временно недоступен (работы, сбои). Цены могут меняться — это не касается уже "
            "оплаченных периодов.",
        ],
    ),
    "en": (
        "Terms of use",
        [
            "Provider: {controller}. Service: the Dobry Koszyk app in Telegram (meal plans, pantry, shopping list, "
            "receipt reading).",
            "The app is free, including receipt reading (with a daily anti-abuse limit). Paid (Telegram Stars): "
            "Premium Family for 30 days (shared shopping list and pantry for your family, spending report, deal alerts "
            "for your list; family members use the owner's Premium) — renews every 30 days, cancel any time in "
            "Telegram settings. Voluntary tips in Stars unlock nothing.",
            "Prices and deals come from users, shops and sample data (marked DEMO). They may differ from the shelf "
            "price — check at the till.",
            "Receipt reading can make mistakes — you review every line before saving.",
            "Allergies and diet: the app helps, but always read the product label.",
            "Refunds: send /paysupport to the bot within 14 days if a paid feature did not work.",
            "The service may be temporarily unavailable (maintenance, failures). Prices may change; paid periods are "
            "not affected.",
        ],
    ),
}


def terms_html() -> str:
    return _page(_TERMS, "terms")


def privacy_html() -> str:
    return _page(_TEXT, "privacy")


def _page(texts: dict, kind: str) -> str:
    controller = escape(get_settings().privacy_controller)
    parts = []
    for lang, (title, paras) in texts.items():
        body = "".join(f"<p>{escape(p).replace('{controller}', controller)}</p>" for p in paras)
        parts.append(f'<section lang="{lang}"><h2>{escape(title)}</h2>{body}</section>')
    return (
        '<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width">'
        f"<title>Dobry Koszyk — {kind}</title>"
        "<style>body{font:16px/1.5 system-ui,sans-serif;max-width:720px;"
        "margin:auto;padding:16px}section{margin-bottom:32px}</style></head><body>" + "".join(parts) + "</body></html>"
    )
