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
        "help": "📸 Wyślij zdjęcie paragonu — dodam produkty i ceny\n/start — otwórz aplikację\n"
        "/premium — Premium i pakiety paragonów\n/reminders — przypomnienia wł./wył.\n"
        "/privacy — prywatność\n/terms — regulamin\n/paysupport — płatności i zwroty\n/delete — usuń moje dane",
        "no_url": "Aplikacja jest chwilowo niedostępna (serwer się uruchamia). Spróbuj za minutę.",
        "ocr_busy": "Rozpoznaję paragon… (do 30 s)",
        "ocr_done": "Paragon rozpoznany ({lines} linii). Sprawdź produkty i ceny, zanim zapiszę: {left}",
        "ocr_review": "Sprawdź paragon",
        "ocr_empty": "Nie widzę tekstu na zdjęciu. Zrób zdjęcie z bliska, przy dobrym świetle, cały paragon prosto.",
        "ocr_bad": "To nie wygląda na zdjęcie. Wyślij paragon jako zdjęcie lub plik JPG/PNG.",
        "ocr_off": "Rozpoznawanie paragonów jest chwilowo niedostępne. Spróbuj później.",
        "left_unlimited": "Premium: bez limitu.",
        "left_n": "zostało rozpoznań w tym miesiącu: {n}.",
        "quota": "Wykorzystałeś(-aś) darmowe rozpoznania paragonów w tym miesiącu ({free}). Weź Premium (bez limitu) "
        "albo pakiet {pack} paragonów — /premium. Paragon możesz też przepisać ręcznie w aplikacji.",
        "premium_info": "⭐ Premium — {stars} Stars / 30 dni:\n• paragony bez limitu\n• powiadomienia o promocjach na "
        "produkty z Twojej listy zakupów\n\n🧾 Pakiet {n} paragonów — {pack} Stars (nie wygasa).\n\n"
        "Za darmo: {free} paragonów miesięcznie, przypomnienia o terminach, cała aplikacja.\n{status}",
        "premium_active": "Twoje Premium jest aktywne do {date}.",
        "premium_none": "Nie masz Premium.",
        "buy_premium": "⭐ Premium — {stars}",
        "buy_pack": "🧾 {n} paragonów — {pack}",
        "paid_premium": "Dziękuję! Premium aktywne do {date}. ⭐",
        "paid_pack": "Dziękuję! Dodano {n} rozpoznań paragonów. Masz teraz: {credits}.",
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
        "help": "📸 Пришлите фото чека — добавлю продукты и цены\n/start — открыть приложение\n"
        "/premium — Premium и пакеты чеков\n/reminders — напоминания вкл./выкл.\n"
        "/privacy — конфиденциальность\n/terms — условия\n/paysupport — оплата и возвраты\n"
        "/delete — удалить мои данные",
        "no_url": "Приложение временно недоступно (сервер запускается). Попробуйте через минуту.",
        "ocr_busy": "Распознаю чек… (до 30 с)",
        "ocr_done": "Чек распознан ({lines} строк). Проверьте продукты и цены перед сохранением: {left}",
        "ocr_review": "Проверить чек",
        "ocr_empty": "Не вижу текста на фото. Снимите чек ближе, при хорошем свете, целиком и ровно.",
        "ocr_bad": "Это не похоже на фото. Пришлите чек фотографией или файлом JPG/PNG.",
        "ocr_off": "Распознавание чеков временно недоступно. Попробуйте позже.",
        "left_unlimited": "Premium: без лимита.",
        "left_n": "в этом месяце осталось распознаваний: {n}.",
        "quota": "Бесплатные распознавания чеков в этом месяце закончились ({free}). Возьмите Premium (без лимита) "
        "или пакет из {pack} чеков — /premium. Чек можно и вписать вручную в приложении.",
        "premium_info": "⭐ Premium — {stars} Stars / 30 дней:\n• чеки без лимита\n• уведомления об акциях на "
        "продукты из вашего списка покупок\n\n🧾 Пакет {n} чеков — {pack} Stars (не сгорает).\n\n"
        "Бесплатно: {free} чеков в месяц, напоминания о сроках, всё приложение.\n{status}",
        "premium_active": "Ваш Premium активен до {date}.",
        "premium_none": "У вас нет Premium.",
        "buy_premium": "⭐ Premium — {stars}",
        "buy_pack": "🧾 {n} чеков — {pack}",
        "paid_premium": "Спасибо! Premium активен до {date}. ⭐",
        "paid_pack": "Спасибо! Добавлено распознаваний чеков: {n}. Теперь у вас: {credits}.",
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
        "help": "📸 Send a receipt photo — I'll add the products and prices\n/start — open the app\n"
        "/premium — Premium and receipt packs\n/reminders — reminders on/off\n/privacy — privacy\n/terms — terms\n"
        "/paysupport — payments and refunds\n/delete — delete my data",
        "no_url": "The app is temporarily unavailable (the server is starting). Try again in a minute.",
        "ocr_busy": "Reading the receipt… (up to 30 s)",
        "ocr_done": "Receipt read ({lines} lines). Check the products and prices before saving: {left}",
        "ocr_review": "Check the receipt",
        "ocr_empty": "I can't see any text. Take the photo closer, in good light, the whole receipt straight.",
        "ocr_bad": "That doesn't look like a photo. Send the receipt as a photo or a JPG/PNG file.",
        "ocr_off": "Receipt reading is temporarily unavailable. Try again later.",
        "left_unlimited": "Premium: unlimited.",
        "left_n": "scans left this month: {n}.",
        "quota": "You've used this month's free receipt scans ({free}). Get Premium (unlimited) or a pack of {pack} "
        "receipts — /premium. You can also type the receipt in the app.",
        "premium_info": "⭐ Premium — {stars} Stars / 30 days:\n• unlimited receipts\n• alerts about deals on products "
        "from your shopping list\n\n🧾 Pack of {n} receipts — {pack} Stars (never expires).\n\n"
        "Free: {free} receipts a month, expiry reminders, the whole app.\n{status}",
        "premium_active": "Your Premium is active until {date}.",
        "premium_none": "You don't have Premium.",
        "buy_premium": "⭐ Premium — {stars}",
        "buy_pack": "🧾 {n} receipts — {pack}",
        "paid_premium": "Thank you! Premium is active until {date}. ⭐",
        "paid_pack": "Thank you! {n} receipt scans added. You now have: {credits}.",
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
    },
}

COMMANDS = {
    "pl": [
        ("start", "Otwórz aplikację"),
        ("premium", "Premium i pakiety paragonów"),
        ("reminders", "Przypomnienia wł./wył."),
        ("paysupport", "Płatności i zwroty"),
        ("terms", "Regulamin"),
        ("privacy", "Polityka prywatności"),
        ("delete", "Usuń moje dane"),
    ],
    "ru": [
        ("start", "Открыть приложение"),
        ("premium", "Premium и пакеты чеков"),
        ("reminders", "Напоминания вкл./выкл."),
        ("paysupport", "Оплата и возвраты"),
        ("terms", "Условия использования"),
        ("privacy", "Политика конфиденциальности"),
        ("delete", "Удалить мои данные"),
    ],
    "en": [
        ("start", "Open the app"),
        ("premium", "Premium and receipt packs"),
        ("reminders", "Reminders on/off"),
        ("paysupport", "Payments and refunds"),
        ("terms", "Terms of use"),
        ("privacy", "Privacy policy"),
        ("delete", "Delete my data"),
    ],
}
