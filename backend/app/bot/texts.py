"""Bot messages in Polish, Russian and English."""

T = {
    "pl": {
        "start": "Cześć, {name}! Dobry Koszyk planuje posiłki z tego, co tanie w Twoich sklepach, pilnuje spiżarni "
        "i listy zakupów.\n\n📸 Wyślij mi zdjęcie paragonu — rozpoznam produkty i ceny.\n"
        "⏰ Przypomnę, gdy coś w spiżarni się kończy.\n\nOtwórz aplikację przyciskiem poniżej.",
        "open": "Otwórz Dobry Koszyk",
        "privacy": "Polityka prywatności: {url}",
        "terms": "Regulamin: {url}",
        "delete_ask": "Usunąć wszystkie Twoje dane z serwera (spiżarnia, listy, ceny, ustawienia)? Tego nie da się "
        "cofnąć.",
        "delete_yes": "Tak, usuń",
        "delete_no": "Anuluj",
        "deleted": "Gotowe: Twoje dane zostały usunięte z serwera.",
        "kept": "Nic nie usunięto.",
        "no_url": "Aplikacja jest chwilowo niedostępna (serwer się uruchamia). Spróbuj za minutę.",
        "ocr_busy": "Rozpoznaję paragon… (do 30 s)",
        "ocr_review": "Sprawdź paragon",
        "ocr_empty": "Nie widzę tekstu na zdjęciu. Zrób zdjęcie z bliska, przy dobrym świetle, cały paragon prosto.",
        "ocr_bad": "To nie wygląda na zdjęcie. Wyślij paragon jako zdjęcie lub plik JPG/PNG.",
        "ocr_off": "Rozpoznawanie paragonów jest chwilowo niedostępne. Spróbuj później.",
        "premium_active": "Twoje Premium jest aktywne do {date}.",
        "premium_none": "Nie masz Premium.",
        "buy_premium": "⭐ Premium — {stars}",
        "paid_premium": "Dziękuję! Premium aktywne do {date}. ⭐",
        "paysupport": "Płatności i zwroty: napisz do {contact} — podaj datę płatności. Zwrot gwiazdek jest możliwy "
        "w ciągu 14 dni, jeśli usługa nie działała. Regulamin: {url}",
        "reminders_on": "Przypomnienia o terminach: włączone. Wyłączysz je komendą /reminders.",
        "reminders_off": "Przypomnienia o terminach: wyłączone. Włączysz je komendą /reminders.",
        "expiring": "⏰ Zaraz minie termin:\n{items}\n\nZaplanuj je w menu albo zamroź.",
        "expired_in": "dziś",
        "days_in": "za {n} dn.",
        "days_ago": "{n} dn. temu",
        "promos": "🏷 Promocje na produkty z Twojej listy:\n{items}",
        "promo_line": "• {item}: {product}, {store} — {price} zł (zamiast {regular} zł) do {to}",
        "promo_line_np": "• {item}: {product}, {store} — promocja do {to}",
        "demo": " [DEMO]",
        "help": "📸 Wyślij zdjęcie paragonu — dodam produkty i ceny (za darmo)\n/start — otwórz aplikację\n/premium — "
        "Premium dla rodziny\n/donate — wesprzyj projekt\n/reminders — przypomnienia wł./wył.\n/privacy — "
        "prywatność\n/terms — regulamin\n/paysupport — płatności i zwroty\n/delete — usuń moje dane",
        "ocr_done": "Paragon rozpoznany ({lines} linii). Sprawdź produkty i ceny, zanim zapiszę.",
        "receipt_limit": "Dziś rozpoznałem już {n} paragonów — to limit chroniący serwer przed nadużyciami. Wyślij "
        "kolejne jutro albo przepisz paragon ręcznie w aplikacji.",
        "premium_info": "⭐ Premium Rodzina — {stars} Stars / 30 dni, do {members} osób:\n• wspólna lista zakupów i "
        "spiżarnia — zaproś bliskich linkiem z aplikacji (Profil → Premium)\n• raport wydatków: miesiące, sklepy, "
        "produkty\n• powiadomienia o promocjach na produkty z listy\n\nZa darmo zawsze: paragony, menu, spiżarnia, "
        "lista zakupów, przypomnienia o terminach.\n{status}",
        "premium_family": "Masz Premium w rodzinie.",
        "paid_tip": "Dziękuję za wsparcie! ❤️",
        "tips": "Dobry Koszyk jest darmowy. Jeśli Ci pomaga, możesz wesprzeć projekt gwiazdkami — dowolną kwotą "
        "poniżej. Niczego to nie odblokowuje, po prostu pomaga utrzymać serwer. Dziękuję! ❤️",
        "family_joined": "Dołączyłeś(-aś) do rodziny: wspólna lista zakupów i spiżarnia są już w aplikacji. Otwórz ją "
        "przyciskiem poniżej.",
        "family_not_found": "To zaproszenie jest nieaktualne. Poproś o nowy link.",
        "family_inactive": "Ta rodzina nie ma teraz aktywnego Premium, więc nie można do niej dołączyć.",
        "family_full": "W tej rodzinie nie ma już miejsca.",
        "family_owner_elsewhere": "Masz własną rodzinę. Aby dołączyć do innej, najpierw zakończ swoją w aplikacji "
        "(Profil → Premium).",
    },
    "ru": {
        "start": "Привет, {name}! Dobry Koszyk составляет меню из того, что дёшево в ваших магазинах, следит за "
        "запасами и списком покупок.\n\n📸 Пришлите мне фото чека — распознаю продукты и цены.\n"
        "⏰ Напомню, когда у продуктов истекает срок.\n\nОткройте приложение кнопкой ниже.",
        "open": "Открыть Dobry Koszyk",
        "privacy": "Политика конфиденциальности: {url}",
        "terms": "Условия использования: {url}",
        "delete_ask": "Удалить все ваши данные с сервера (запасы, списки, цены, настройки)? Это нельзя отменить.",
        "delete_yes": "Да, удалить",
        "delete_no": "Отмена",
        "deleted": "Готово: ваши данные удалены с сервера.",
        "kept": "Ничего не удалено.",
        "no_url": "Приложение временно недоступно (сервер запускается). Попробуйте через минуту.",
        "ocr_busy": "Распознаю чек… (до 30 с)",
        "ocr_review": "Проверить чек",
        "ocr_empty": "Не вижу текста на фото. Снимите чек ближе, при хорошем свете, целиком и ровно.",
        "ocr_bad": "Это не похоже на фото. Пришлите чек фотографией или файлом JPG/PNG.",
        "ocr_off": "Распознавание чеков временно недоступно. Попробуйте позже.",
        "premium_active": "Ваш Premium активен до {date}.",
        "premium_none": "У вас нет Premium.",
        "buy_premium": "⭐ Premium — {stars}",
        "paid_premium": "Спасибо! Premium активен до {date}. ⭐",
        "paysupport": "Оплата и возвраты: напишите {contact} и укажите дату платежа. Вернуть звёзды можно в течение "
        "14 дней, если услуга не работала. Условия: {url}",
        "reminders_on": "Напоминания о сроках: включены. Выключить — /reminders.",
        "reminders_off": "Напоминания о сроках: выключены. Включить — /reminders.",
        "expiring": "⏰ Скоро истекает срок:\n{items}\n\nДобавьте их в меню или заморозьте.",
        "expired_in": "сегодня",
        "days_in": "через {n} дн.",
        "days_ago": "{n} дн. назад",
        "promos": "🏷 Акции на продукты из вашего списка:\n{items}",
        "promo_line": "• {item}: {product}, {store} — {price} zł (вместо {regular} zł) до {to}",
        "promo_line_np": "• {item}: {product}, {store} — акция до {to}",
        "demo": " [ДЕМО]",
        "help": "📸 Пришлите фото чека — добавлю продукты и цены (бесплатно)\n/start — открыть приложение\n/premium — "
        "Premium для семьи\n/donate — поддержать проект\n/reminders — напоминания вкл./выкл.\n/privacy — "
        "конфиденциальность\n/terms — условия\n/paysupport — оплата и возвраты\n/delete — удалить мои данные",
        "ocr_done": "Чек распознан ({lines} строк). Проверьте продукты и цены перед сохранением.",
        "receipt_limit": "Сегодня я уже распознал {n} чеков — это ограничение защищает сервер от злоупотреблений. "
        "Пришлите остальные завтра или впишите чек вручную в приложении.",
        "premium_info": "⭐ Premium Семья — {stars} Stars / 30 дней, до {members} человек:\n• общий список покупок и "
        "запасы — пригласите близких ссылкой из приложения (Профиль → Premium)\n• отчёт о тратах: месяцы, магазины, "
        "продукты\n• уведомления об акциях на продукты из списка\n\nВсегда бесплатно: чеки, меню, запасы, список "
        "покупок, напоминания о сроках.\n{status}",
        "premium_family": "У вас Premium через семью.",
        "paid_tip": "Спасибо за поддержку! ❤️",
        "tips": "Dobry Koszyk бесплатный. Если он вам помогает, можно поддержать проект звёздами — любой суммой ниже. "
        "Это ничего не открывает, просто помогает держать сервер. Спасибо! ❤️",
        "family_joined": "Вы в семье: общий список покупок и запасы уже в приложении. Откройте его кнопкой ниже.",
        "family_not_found": "Это приглашение устарело. Попросите новую ссылку.",
        "family_inactive": "У этой семьи сейчас нет активного Premium, присоединиться нельзя.",
        "family_full": "В этой семье больше нет мест.",
        "family_owner_elsewhere": "У вас своя семья. Чтобы войти в другую, сначала завершите свою в приложении "
        "(Профиль → Premium).",
    },
    "en": {
        "start": "Hi, {name}! Dobry Koszyk plans meals from what is cheap in your shops and keeps track of your "
        "pantry and shopping list.\n\n📸 Send me a photo of a receipt — I'll read the products and prices.\n"
        "⏰ I'll remind you when food is about to expire.\n\nOpen the app with the button below.",
        "open": "Open Dobry Koszyk",
        "privacy": "Privacy policy: {url}",
        "terms": "Terms of use: {url}",
        "delete_ask": "Delete all your data from the server (pantry, lists, prices, settings)? This cannot be undone.",
        "delete_yes": "Yes, delete",
        "delete_no": "Cancel",
        "deleted": "Done: your data was deleted from the server.",
        "kept": "Nothing was deleted.",
        "no_url": "The app is temporarily unavailable (the server is starting). Try again in a minute.",
        "ocr_busy": "Reading the receipt… (up to 30 s)",
        "ocr_review": "Check the receipt",
        "ocr_empty": "I can't see any text. Take the photo closer, in good light, the whole receipt straight.",
        "ocr_bad": "That doesn't look like a photo. Send the receipt as a photo or a JPG/PNG file.",
        "ocr_off": "Receipt reading is temporarily unavailable. Try again later.",
        "premium_active": "Your Premium is active until {date}.",
        "premium_none": "You don't have Premium.",
        "buy_premium": "⭐ Premium — {stars}",
        "paid_premium": "Thank you! Premium is active until {date}. ⭐",
        "paysupport": "Payments and refunds: write to {contact} with the payment date. Stars can be refunded within "
        "14 days if the service did not work. Terms: {url}",
        "reminders_on": "Expiry reminders: on. Turn off with /reminders.",
        "reminders_off": "Expiry reminders: off. Turn on with /reminders.",
        "expiring": "⏰ Expiring soon:\n{items}\n\nPut them on the menu or freeze them.",
        "expired_in": "today",
        "days_in": "in {n} d",
        "days_ago": "{n} d ago",
        "promos": "🏷 Deals on products from your list:\n{items}",
        "promo_line": "• {item}: {product}, {store} — {price} zł (instead of {regular} zł) until {to}",
        "promo_line_np": "• {item}: {product}, {store} — on offer until {to}",
        "demo": " [DEMO]",
        "help": "📸 Send a receipt photo — I'll add the products and prices (free)\n/start — open the app\n/premium — "
        "Premium for your family\n/donate — support the project\n/reminders — reminders on/off\n/privacy — "
        "privacy\n/terms — terms\n/paysupport — payments and refunds\n/delete — delete my data",
        "ocr_done": "Receipt read ({lines} lines). Check the products and prices before saving.",
        "receipt_limit": "I've already read {n} receipts today — this limit protects the server from abuse. Send the "
        "rest tomorrow or type the receipt in the app.",
        "premium_info": "⭐ Premium Family — {stars} Stars / 30 days, up to {members} people:\n• shared shopping list "
        "and pantry — invite your family with a link from the app (Profile → Premium)\n• spending report: months, "
        "shops, products\n• alerts about deals on products from your list\n\nAlways free: receipts, menu, pantry, "
        "shopping list, expiry reminders.\n{status}",
        "premium_family": "You have Premium through your family.",
        "paid_tip": "Thank you for your support! ❤️",
        "tips": "Dobry Koszyk is free. If it helps you, you can support the project with Stars — any amount below. It "
        "unlocks nothing, it just helps keep the server running. Thank you! ❤️",
        "family_joined": "You've joined the family: the shared shopping list and pantry are in the app. Open it below.",
        "family_not_found": "This invitation is out of date. Ask for a new link.",
        "family_inactive": "This family has no active Premium right now, so you can't join.",
        "family_full": "This family is full.",
        "family_owner_elsewhere": "You have your own family. To join another one, end yours in the app first (Profile "
        "→ Premium).",
    },
}

COMMANDS = {
    "pl": [
        ("start", "Otwórz aplikację"),
        ("premium", "Premium dla rodziny"),
        ("donate", "Wesprzyj projekt"),
        ("reminders", "Przypomnienia wł./wył."),
        ("paysupport", "Płatności i zwroty"),
        ("terms", "Regulamin"),
        ("privacy", "Polityka prywatności"),
        ("delete", "Usuń moje dane"),
    ],
    "ru": [
        ("start", "Открыть приложение"),
        ("premium", "Premium для семьи"),
        ("donate", "Поддержать проект"),
        ("reminders", "Напоминания вкл./выкл."),
        ("paysupport", "Оплата и возвраты"),
        ("terms", "Условия использования"),
        ("privacy", "Политика конфиденциальности"),
        ("delete", "Удалить мои данные"),
    ],
    "en": [
        ("start", "Open the app"),
        ("premium", "Premium for your family"),
        ("donate", "Support the project"),
        ("reminders", "Reminders on/off"),
        ("paysupport", "Payments and refunds"),
        ("terms", "Terms of use"),
        ("privacy", "Privacy policy"),
        ("delete", "Delete my data"),
    ],
}
