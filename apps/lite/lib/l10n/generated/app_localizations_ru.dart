// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get navPantry => 'Запасы';

  @override
  String get navList => 'Покупки';

  @override
  String get navReceipts => 'Чеки';

  @override
  String get navSpending => 'Траты';

  @override
  String get navMore => 'Ещё';

  @override
  String get add => 'Добавить';

  @override
  String get save => 'Сохранить';

  @override
  String get cancel => 'Отмена';

  @override
  String get ok => 'OK';

  @override
  String get delete => 'Удалить';

  @override
  String get loading => 'Загрузка…';

  @override
  String get retry => 'Повторить';

  @override
  String get errorGeneric => 'Что-то пошло не так';

  @override
  String get copied => 'Скопировано в буфер.';

  @override
  String get pcsShort => 'шт.';

  @override
  String get quantity => 'Количество';

  @override
  String get store => 'Магазин';

  @override
  String get storeOther => 'Другой магазин / заведение…';

  @override
  String get storeName => 'Название магазина или заведения';

  @override
  String get noExpiry => 'Без срока годности';

  @override
  String expiresOn(String date) {
    return 'годен до $date';
  }

  @override
  String get expired => 'просрочено';

  @override
  String get expiresToday => 'срок сегодня';

  @override
  String expiresInDays(String days) {
    return 'осталось дней: $days';
  }

  @override
  String get filterAll => 'Всё';

  @override
  String get filterSoon => 'Скоро истекает';

  @override
  String get locFridge => 'Холодильник';

  @override
  String get locFreezer => 'Морозилка';

  @override
  String get locCupboard => 'Шкаф';

  @override
  String get pantryEmpty => 'Пока пусто';

  @override
  String get pantryEmptyHelp =>
      'Добавьте продукты вручную или отсканируйте чек — они появятся здесь со сроками годности.';

  @override
  String get usedAll => 'Израсходовано';

  @override
  String get usedPart => 'Израсходовано частично…';

  @override
  String get thrownAway => 'Выброшено…';

  @override
  String get changeExpiry => 'Изменить срок годности';

  @override
  String get changeQty => 'Изменить количество';

  @override
  String get minStock => 'Следить за запасом (минимум)';

  @override
  String minStockHelp(String name) {
    return 'Минимум для: $name (0 — не следить)';
  }

  @override
  String minStockShort(String qty) {
    return 'мин. $qty';
  }

  @override
  String get removeNoLog => 'Удалить (добавлено по ошибке)';

  @override
  String get addPrice => 'Указать цену';

  @override
  String get pricePaid => 'Заплачено';

  @override
  String get listEmpty => 'Список пуст';

  @override
  String get listEmptyHelp => 'Добавьте продукты. Когда запас опустится ниже минимума, продукт сам попадёт в список.';

  @override
  String get estimateTitle => 'Сколько потратите (по вашим ценам)';

  @override
  String get estimateNone => 'Ваших цен на эти продукты пока нет — отсканируйте чек или укажите цену.';

  @override
  String get estimateNote => 'Последние цены, которые вы платили в каждом магазине; товары без цены не учитываются.';

  @override
  String pricedOf(String priced, String total) {
    return '($priced из $total с ценой)';
  }

  @override
  String cheapestMix(String total, String count) {
    return 'Дешевле всего по разным магазинам: $total ($count тов.)';
  }

  @override
  String lastPaid(String price, String store) {
    return 'последняя $price ($store)';
  }

  @override
  String cheapestAt(String store, String price) {
    return 'дешевле $store $price';
  }

  @override
  String get fromMinStock => 'ниже минимума';

  @override
  String finishShopping(String count) {
    return 'Закончить покупки ($count)';
  }

  @override
  String get finishTitle => 'Куплено';

  @override
  String get finishHelp =>
      'Отмеченные товары попадут в запасы. Цены необязательны — сохраним только те, что вы введёте.';

  @override
  String get priceOptional => 'цена';

  @override
  String get finishSave => 'Сохранить покупки';

  @override
  String get scanReceipt => 'Сканировать чек';

  @override
  String get receiptsEmpty => 'Чеков пока нет';

  @override
  String get receiptsEmptyHelp => 'Отсканируйте чек: товары попадут в запасы, а цены — в вашу базу цен.';

  @override
  String itemsCount(String count) {
    return 'позиций: $count';
  }

  @override
  String get deleteReceipt => 'Удалить чек';

  @override
  String get receiptPrivacy => 'Фото распознаётся только на телефоне, никуда не отправляется и не сохраняется.';

  @override
  String get takePhoto => 'Сфотографировать';

  @override
  String get fromGallery => 'Выбрать из галереи';

  @override
  String get pasteText => 'Вставить текст чека';

  @override
  String get recognize => 'Распознать';

  @override
  String get ocrUnavailable =>
      'Распознавание фото работает в приложении для Android и iOS. Здесь можно вставить текст.';

  @override
  String get ocrFailed => 'Не удалось распознать фото. Можно вставить текст ниже.';

  @override
  String get nothingFound => 'Позиции не найдены. Сделайте более чёткое фото (весь чек, ровно, хороший свет).';

  @override
  String get reviewHelp => 'Проверьте товары и цены перед сохранением — распознавание может ошибаться.';

  @override
  String purchaseDate(String date) {
    return 'Дата покупки: $date';
  }

  @override
  String totalOk(String total) {
    return 'Сумма позиций совпадает с итогом чека ($total)';
  }

  @override
  String totalMismatch(String lines, String total) {
    return 'Сумма позиций ($lines) не совпадает с чеком ($total) — проверьте';
  }

  @override
  String discount(String amount) {
    return 'скидка $amount';
  }

  @override
  String get chooseProduct => 'Выбрать продукт';

  @override
  String get toPantry => 'В запасы';

  @override
  String saveReceipt(String count) {
    return 'Сохранить ($count)';
  }

  @override
  String receiptSaved(String count) {
    return 'Сохранено позиций: $count.';
  }

  @override
  String get searchProduct => 'Найти продукт';

  @override
  String get scanBarcode => 'Сканировать штрихкод';

  @override
  String get scanHint => 'Наведите камеру на штрихкод';

  @override
  String get addBarcode => 'Добавить штрихкод';

  @override
  String productCreate(String name) {
    return 'Создать продукт «$name»';
  }

  @override
  String get productCreateEmpty => 'Создать свой продукт';

  @override
  String get productNew => 'Новый продукт';

  @override
  String get productEdit => 'Изменить продукт';

  @override
  String get productName => 'Название';

  @override
  String get productBrand => 'Марка / производитель';

  @override
  String get productVariant => 'Вариант (напр. 3,2%, лайт, без лактозы)';

  @override
  String get productPackage => 'Упаковка';

  @override
  String get productCategory => 'Категория';

  @override
  String get pcDairy => 'Молочное и яйца';

  @override
  String get pcMeat => 'Мясо и колбасы';

  @override
  String get pcFish => 'Рыба';

  @override
  String get pcBakery => 'Хлеб и выпечка';

  @override
  String get pcFrozen => 'Замороженное';

  @override
  String get pcReadyMeals => 'Готовая еда';

  @override
  String get pcDrinks => 'Напитки';

  @override
  String get pcAlcohol => 'Алкоголь';

  @override
  String get pcSweets => 'Сладости';

  @override
  String get pcSnacks => 'Снеки';

  @override
  String get pcCereals => 'Крупы, макароны, мука';

  @override
  String get pcCanned => 'Консервы';

  @override
  String get pcCondiments => 'Соусы, масла, приправы';

  @override
  String get pcSpices => 'Специи';

  @override
  String get pcFruit => 'Фрукты';

  @override
  String get pcVegetables => 'Овощи';

  @override
  String get pcEatingOut => 'Еда вне дома';

  @override
  String get pcHousehold => 'Бытовая химия и дом';

  @override
  String get pcBaby => 'Детское';

  @override
  String get pcOther => 'Другое';

  @override
  String receiptsCount(String count) {
    return 'чеков: $count';
  }

  @override
  String budgetLeft(String left, String budget) {
    return 'Осталось $left из $budget';
  }

  @override
  String budgetOver(String amount) {
    return 'Сверх лимита на $amount';
  }

  @override
  String wasted(String amount) {
    return 'Выброшено еды на $amount';
  }

  @override
  String get byStore => 'По магазинам';

  @override
  String get byCategory => 'По категориям';

  @override
  String get priceHistory => 'История цен';

  @override
  String get noPricesYet => 'Вы ещё не покупали этот товар с ценой.';

  @override
  String priceStats(String min, String avg, String count, String date) {
    return 'мин $min · средняя $avg · покупок $count · последняя $date';
  }

  @override
  String cardsTitle(String count) {
    return 'Карты лояльности ($count)';
  }

  @override
  String get cardsEmpty => 'Добавьте карту: отсканируйте штрихкод или введите номер. На кассе покажете её на экране.';

  @override
  String get cardAdd => 'Новая карта';

  @override
  String get cardName => 'Название (напр. Lidl Plus)';

  @override
  String get cardNumber => 'Номер карты';

  @override
  String myProductsTitle(String count) {
    return 'Мои продукты ($count)';
  }

  @override
  String myStoresTitle(String count) {
    return 'Мои магазины ($count)';
  }

  @override
  String get myStoresHelp =>
      'Магазины и заведения вне списка сетей — добавляются сами, когда вы вводите их при чеке или цене.';

  @override
  String get backupTitle => 'Резервная копия и синхронизация';

  @override
  String get backupSave => 'Сохранить копию в файл';

  @override
  String get backupHelp => 'Например, на Google Диск или в Telegram — восстановите после переустановки.';

  @override
  String get backupCopy => 'Скопировать копию в буфер';

  @override
  String get restoreFile => 'Восстановить из файла';

  @override
  String get restoreClipboard => 'Восстановить из буфера';

  @override
  String get restoreTitle => 'Восстановить данные из копии?';

  @override
  String get restoreBody => 'Данные из копии заменят данные на этом телефоне.';

  @override
  String get restore => 'Восстановить';

  @override
  String restored(String count) {
    return 'Восстановлено разделов: $count.';
  }

  @override
  String get notABackup => 'Это не копия этого приложения.';

  @override
  String get syncTitle => 'Синхронизация (Google Диск)';

  @override
  String get syncHelp =>
      'Данные сохраняются в скрытой папке приложения на вашем Google Диске. Доступ есть только у этого приложения.';

  @override
  String get syncUnavailable => 'Доступно в приложении для Android, собранном с настройкой Google.';

  @override
  String syncFound(String date) {
    return 'На Диске есть копия от $date';
  }

  @override
  String get syncFoundBody => 'Восстановить её (заменит данные здесь) или объединить с данными этого телефона?';

  @override
  String get syncMerge => 'Объединить';

  @override
  String get syncNow => 'Синхронизировать';

  @override
  String get syncUnlink => 'Отключить аккаунт Google';

  @override
  String syncStatus(String email, String date) {
    return '$email · последняя: $date';
  }

  @override
  String syncFailed(String error) {
    return 'Синхронизация не удалась: $error';
  }

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get language => 'Язык';

  @override
  String get languageSystem => 'Системный';

  @override
  String get monthlyBudget => 'Месячный лимит трат';

  @override
  String get notSet => 'не задан';

  @override
  String get reminders => 'Напоминания о сроках';

  @override
  String remindersHelp(String days) {
    return 'За $days дн. до конца срока, в 9:00';
  }

  @override
  String get remindDaysBefore => 'За сколько дней';
}
