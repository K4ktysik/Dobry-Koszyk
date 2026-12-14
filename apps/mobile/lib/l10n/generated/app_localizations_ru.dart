// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get continueLabel => 'Далее';

  @override
  String get back => 'Назад';

  @override
  String get skip => 'Пропустить';

  @override
  String get save => 'Сохранить';

  @override
  String get cancel => 'Отмена';

  @override
  String get retry => 'Повторить';

  @override
  String get done => 'Готово';

  @override
  String get add => 'Добавить';

  @override
  String get delete => 'Удалить';

  @override
  String get close => 'Закрыть';

  @override
  String get search => 'Поиск';

  @override
  String get loading => 'Загрузка…';

  @override
  String get errorGeneric => 'Что-то пошло не так.';

  @override
  String get errorNetwork => 'Нет связи с сервером.';

  @override
  String get offlineBanner => 'Офлайн — изменения синхронизируются позже';

  @override
  String get demoBadge => 'ДЕМО';

  @override
  String get demoPricesBanner =>
      'Демонстрационные цены — это не актуальные цены магазинов.';

  @override
  String get priceUnknown => 'цена неизвестна';

  @override
  String get recipeUnverified =>
      'Новый рецепт — ещё не проверен кулинарной редакцией. Пропорции и время могут потребовать корректировки.';

  @override
  String get checkPackaging => 'Всегда проверяйте состав на упаковке.';

  @override
  String get approxNote => 'Приблизительные значения';

  @override
  String get navMenu => 'Меню';

  @override
  String get navShopping => 'Покупки';

  @override
  String get navPantry => 'Запасы';

  @override
  String get navPromotions => 'Акции';

  @override
  String get navProfile => 'Профиль';

  @override
  String obStepOf(String step, String total) {
    return 'Шаг $step из $total';
  }

  @override
  String get obWelcomeTitle => 'Спланируйте неделю за 2 минуты';

  @override
  String get obLangTitle => 'Язык и местоположение';

  @override
  String get obLangDesc =>
      'Местоположение помогает подобрать региональные акции. GPS не обязателен.';

  @override
  String get cityLabel => 'Город';

  @override
  String get postalLabel => 'Почтовый индекс (напр. 00-001)';

  @override
  String get obStoresTitle => 'Где вы покупаете продукты?';

  @override
  String get obStoresDesc => 'Выберите один или несколько магазинов.';

  @override
  String get storeStatusDemo => 'демо-цены';

  @override
  String get storeStatusNone => 'нет данных о ценах';

  @override
  String get storeStatusManual => 'импортированные цены';

  @override
  String get storeStatusObserved => 'наблюдаемые цены (Open Prices)';

  @override
  String get storeStatusLive => 'актуальные цены';

  @override
  String get obWhoTitle => 'Кто будет есть?';

  @override
  String get obWhoDesc => 'Размер порции можно настроить для каждого.';

  @override
  String get adults => 'Взрослые';

  @override
  String get teens => 'Подростки';

  @override
  String get children => 'Дети';

  @override
  String get portionSize => 'Порция';

  @override
  String get portionHint =>
      '100% = стандартная порция рецепта. Настройте по аппетиту — это не медицинская норма.';

  @override
  String get memberName => 'Имя';

  @override
  String get ageAdult => 'Взрослый';

  @override
  String get ageTeen => 'Подросток';

  @override
  String get ageChild => 'Ребёнок';

  @override
  String get obMealsTitle => 'Какие приёмы пищи планируем?';

  @override
  String get obMealsDesc => 'Выберите любое количество.';

  @override
  String get mealBreakfast => 'Завтрак';

  @override
  String get mealSecondBreakfast => 'Второй завтрак';

  @override
  String get mealLunch => 'Обед';

  @override
  String get mealAfternoonSnack => 'Полдник';

  @override
  String get mealDinner => 'Ужин';

  @override
  String get mealSnack => 'Перекус';

  @override
  String get obDaysTitle => 'На какие дни?';

  @override
  String get obDaysDesc =>
      'Можно готовить впрок — например, в воскресенье на несколько дней.';

  @override
  String get eatDaysLabel => 'Дни с меню';

  @override
  String get cookDaysLabel => 'Дни готовки';

  @override
  String get dayMon => 'Пн';

  @override
  String get dayTue => 'Вт';

  @override
  String get dayWed => 'Ср';

  @override
  String get dayThu => 'Чт';

  @override
  String get dayFri => 'Пт';

  @override
  String get daySat => 'Сб';

  @override
  String get daySun => 'Вс';

  @override
  String get obKitchenTitle => 'Ваша кухня';

  @override
  String get obKitchenDesc =>
      'Покажем только рецепты, которые можно приготовить.';

  @override
  String get obDietTitle => 'Тип питания';

  @override
  String get obDietDesc =>
      'Строгая диета — жёсткое ограничение. Предпочтения только влияют на выбор.';

  @override
  String get strictLabel => 'строгая';

  @override
  String get dietNone => 'Без ограничений';

  @override
  String get dietVegetarian => 'Вегетарианская';

  @override
  String get dietVegan => 'Веганская';

  @override
  String get dietPescetarian => 'Пескетарианская';

  @override
  String get dietKeto => 'Кето';

  @override
  String get dietLowCarb => 'Низкоуглеводная';

  @override
  String get dietHighProtein => 'Высокобелковая';

  @override
  String get dietMediterranean => 'Средиземноморская';

  @override
  String get dietFasting => 'Постная';

  @override
  String get dietHome => 'Домашняя кухня';

  @override
  String get dietLactoseFree => 'Без лактозы';

  @override
  String get dietGlutenFree => 'Без глютена';

  @override
  String get dietCustom => 'Индивидуальная';

  @override
  String get obStyleTitle => 'Стиль приготовления';

  @override
  String get obStyleDesc =>
      'Ограничения по времени исключают более долгие рецепты.';

  @override
  String get styleQuick => 'Быстро и просто';

  @override
  String get styleUnder15 => 'До 15 минут';

  @override
  String get styleUnder30 => 'До 30 минут';

  @override
  String get styleUnder60 => 'До 60 минут';

  @override
  String get styleOnePan => 'Одна сковорода';

  @override
  String get styleMinimalDishes => 'Минимум посуды';

  @override
  String get styleBatchCooking => 'Готовка впрок';

  @override
  String get styleFamily => 'Семейные блюда';

  @override
  String get styleClassic => 'Домашняя классика';

  @override
  String get styleMoreVeg => 'Больше овощей';

  @override
  String get styleMoreFiber => 'Больше клетчатки';

  @override
  String get styleRestaurant => 'Ресторанные блюда дома';

  @override
  String get styleTakeaway => 'Как из доставки';

  @override
  String get styleBudget => 'Максимально бюджетно';

  @override
  String get obCaloriesTitle => 'Калории и БЖУ';

  @override
  String get obCaloriesDesc =>
      'Расчёты приблизительны и не заменяют консультацию диетолога.';

  @override
  String get calNone => 'Без подсчёта калорий';

  @override
  String get calManual => 'Укажу свои цели';

  @override
  String get calEstimate => 'Рассчитать ориентировочно';

  @override
  String get kcal => 'ккал';

  @override
  String get protein => 'Белки';

  @override
  String get fat => 'Жиры';

  @override
  String get carbs => 'Углеводы';

  @override
  String get fiber => 'Клетчатка';

  @override
  String get goalMaintain => 'Поддержание веса';

  @override
  String get goalGain => 'Набор массы';

  @override
  String get goalLose => 'Снижение веса';

  @override
  String get estimateDisclaimer =>
      'Формула Миффлина–Сан Жеора × активность. Только для взрослых; цели похудения не применяются к детям.';

  @override
  String get sexMale => 'Мужчина';

  @override
  String get sexFemale => 'Женщина';

  @override
  String get ageLabel => 'Возраст';

  @override
  String get weightKg => 'Вес (кг)';

  @override
  String get heightCm => 'Рост (см)';

  @override
  String get activityLabel => 'Активность';

  @override
  String get activitySedentary => 'Сидячая';

  @override
  String get activityLight => 'Лёгкая';

  @override
  String get activityModerate => 'Умеренная';

  @override
  String get activityActive => 'Высокая';

  @override
  String get calculate => 'Рассчитать';

  @override
  String get obAllergyTitle => 'Аллергии';

  @override
  String get obAllergyDesc => 'Аллергены строго исключаются из меню.';

  @override
  String get avoidTraces => 'Исключать и «может содержать»';

  @override
  String get customAllergen => 'Другой аллерген (введите)';

  @override
  String get consentHealthTitle => 'Согласие на обработку данных об аллергиях';

  @override
  String get consentHealthBody =>
      'Данные об аллергиях — чувствительные данные. Мы используем их только для составления меню и не передаём третьим лицам. Согласие можно отозвать в профиле — данные будут удалены.';

  @override
  String get consentAgree => 'Я согласен(на)';

  @override
  String get obDislikeTitle => 'Что вы не любите?';

  @override
  String get obDislikeDesc => 'Эти продукты не попадут в меню.';

  @override
  String get noSpicy => 'Острые блюда';

  @override
  String get obPantryTitle => 'Что уже есть дома?';

  @override
  String get obPantryDesc => 'Используем запасы, особенно с истекающим сроком.';

  @override
  String get quantityUnknown => 'Количество неизвестно';

  @override
  String get expiresOn => 'Срок годности';

  @override
  String get obLoyaltyTitle => 'Карты лояльности';

  @override
  String get obLoyaltyDesc =>
      'Мы не запрашиваем пароли. Просто отметьте программы, которыми пользуетесь.';

  @override
  String get activatesCoupons => 'Активирую купоны в приложении';

  @override
  String get obBudgetTitle => 'Ваш бюджет';

  @override
  String get obBudgetDesc => 'Мы не превысим его без вашего согласия.';

  @override
  String get budgetAmount => 'Сумма (зл)';

  @override
  String get periodDay => 'День';

  @override
  String get periodWeek => 'Неделя';

  @override
  String get periodTwoWeeks => '2 недели';

  @override
  String get periodMonth => 'Месяц';

  @override
  String get allowOverBudget => 'Разрешить превышение бюджета';

  @override
  String get obGenerateTitle => 'Всё готово!';

  @override
  String get obGenerateDesc =>
      'Составим меню и список покупок по вашим настройкам.';

  @override
  String get generatePlan => 'Составить меню';

  @override
  String get generatingTitle => 'Составляем ваш план';

  @override
  String get generatingInProgress => 'Идёт расчёт — обычно несколько секунд.';

  @override
  String get generationDone => 'Готово. Вот что было сделано:';

  @override
  String get stage_fetch_offers => 'Получение актуальных предложений';

  @override
  String get stage_check_pantry => 'Проверка запасов';

  @override
  String get stage_filter_recipes => 'Фильтрация рецептов';

  @override
  String get stage_optimize_menu_and_basket =>
      'Составление меню и оптимизация корзины';

  @override
  String get stage_calculate_packages => 'Расчёт стоимости упаковок';

  @override
  String get stage_verify_constraints => 'Проверка ограничений';

  @override
  String get stage_build_shopping_list => 'Формирование списка покупок';

  @override
  String get stage_load_offers => 'Загрузка сохранённых цен';

  @override
  String get seePlan => 'Открыть меню';

  @override
  String weekOf(String date) {
    return 'Неделя с $date';
  }

  @override
  String get budgetLabel => 'Бюджет';

  @override
  String get basketCost => 'Корзина';

  @override
  String get budgetLeft => 'Остаток';

  @override
  String get overBudget => 'Сверх бюджета';

  @override
  String get promoSavings => 'Экономия на акциях';

  @override
  String pricesAsOf(String date) {
    return 'Цены на $date';
  }

  @override
  String priceCoverage(String pct) {
    return '$pct% цен подтверждено';
  }

  @override
  String itemsToBuy(String count) {
    return '$count товаров к покупке';
  }

  @override
  String get goToShopping => 'Список покупок';

  @override
  String get usedCost => 'Использованные продукты';

  @override
  String get leftoverValue => 'Останется в запасах';

  @override
  String perPortion(String price) {
    return '$price / порция';
  }

  @override
  String portionsCount(String count) {
    return '$count порц.';
  }

  @override
  String minutesShort(String min) {
    return '$min мин';
  }

  @override
  String get replace => 'Заменить';

  @override
  String get markCooked => 'Приготовлено';

  @override
  String get noPlanTitle => 'Меню ещё нет';

  @override
  String get noPlanDesc => 'Составьте план на неделю одним нажатием.';

  @override
  String get regenerate => 'Пересоставить';

  @override
  String get alternativesTitle => 'Выберите другое блюдо';

  @override
  String get autoPick => 'Выбрать за меня';

  @override
  String preparedAhead(String days) {
    return 'Приготовлено за $days дн.';
  }

  @override
  String get freezeNote => 'Заморозьте порцию';

  @override
  String usingAlternative(String name) {
    return 'Вариант для: $name';
  }

  @override
  String get changePortions => 'Количество порций';

  @override
  String errBudgetTooLow(String min) {
    return 'Бюджет слишком мал. Минимальная стоимость — около $min.';
  }

  @override
  String get errNoRecipes =>
      'Ни один рецепт не подходит под ваши ограничения для некоторых приёмов пищи.';

  @override
  String get errNoPriceData => 'У выбранных магазинов пока нет данных о ценах.';

  @override
  String get errStoreLimit =>
      'Не все продукты доступны в пределах выбранного числа магазинов.';

  @override
  String get allergenNeverRelaxed =>
      'Ограничения по аллергенам никогда не ослабляются.';

  @override
  String get modeLabel => 'Режим планирования';

  @override
  String get modeCheapest => 'Максимальная экономия';

  @override
  String get modeBalanced => 'Сбалансированное питание';

  @override
  String get modeVariety => 'Максимальное разнообразие';

  @override
  String get modeMinTime => 'Минимум времени';

  @override
  String get modePantry => 'Использовать запасы';

  @override
  String get modeSingleStore => 'Всё в одном магазине';

  @override
  String get modeMultiStore => 'Оптимальная корзина из нескольких магазинов';

  @override
  String get ingredients => 'Ингредиенты';

  @override
  String get steps => 'Приготовление';

  @override
  String get servings => 'Порции';

  @override
  String get prepTime => 'Подготовка';

  @override
  String get cookTime => 'Готовка';

  @override
  String get difficulty => 'Сложность';

  @override
  String get nutritionPerServing => 'На порцию';

  @override
  String get costIngredients => 'Стоимость использованных ингредиентов';

  @override
  String get costPackages => 'Стоимость упаковок';

  @override
  String get costPerServing => 'Стоимость порции';

  @override
  String get equipment => 'Техника';

  @override
  String get allergens => 'Аллергены';

  @override
  String get mayContain => 'может содержать';

  @override
  String get storage => 'Хранение';

  @override
  String get substitutions => 'Замены';

  @override
  String get favorite => 'Избранное';

  @override
  String get share => 'Поделиться';

  @override
  String get rate => 'Оценить';

  @override
  String get startCooking => 'Режим готовки';

  @override
  String stepOf(String step, String total) {
    return 'Шаг $step / $total';
  }

  @override
  String startTimer(String min) {
    return 'Таймер $min мин';
  }

  @override
  String get timerDone => 'Время вышло!';

  @override
  String get keepScreenOn => 'Экран не погаснет';

  @override
  String get forThisStep => 'Для этого шага';

  @override
  String get optional => 'по желанию';

  @override
  String get droppedForYou => 'исключено (ваши ограничения)';

  @override
  String get notEligible => 'Не подходит под ваши ограничения';

  @override
  String get next => 'Далее';

  @override
  String get previous => 'Назад';

  @override
  String get finish => 'Завершить';

  @override
  String get recipesTitle => 'Рецепты';

  @override
  String get shoppingTitle => 'Список покупок';

  @override
  String get byStore => 'Магазины';

  @override
  String get byCategory => 'Категории';

  @override
  String get remaining => 'Осталось';

  @override
  String get total => 'Итого';

  @override
  String get savings => 'Экономия';

  @override
  String get addItem => 'Добавить товар';

  @override
  String get itemName => 'Название товара';

  @override
  String get toPantry => 'Добавить купленное в запасы';

  @override
  String addedToPantry(String count) {
    return 'Добавлено $count товаров в запасы';
  }

  @override
  String get exportList => 'Экспорт / поделиться';

  @override
  String get copiedToClipboard => 'Скопировано в буфер обмена';

  @override
  String promoUntil(String date) {
    return 'до $date';
  }

  @override
  String get pantryUnknownNote =>
      'Это есть дома (количество неизвестно) — проверьте';

  @override
  String get emptyShopping => 'Список пуст. Составьте меню, чтобы его создать.';

  @override
  String syncPending(String count) {
    return '$count изменений ждут синхронизации';
  }

  @override
  String get compareStores => 'Сравнить магазины';

  @override
  String get cheapestComplete => 'Самая дешёвая полная корзина';

  @override
  String get incompleteBasket => 'Неполная корзина';

  @override
  String missingItems(String count) {
    return 'Нет $count';
  }

  @override
  String get splitTwoStores => 'Лучшее распределение по 2 магазинам';

  @override
  String packagesShort(String count, String size) {
    return '$count × $size';
  }

  @override
  String needed(String qty) {
    return 'нужно $qty';
  }

  @override
  String get pantryTitle => 'Виртуальный холодильник';

  @override
  String get storageFridge => 'Холодильник';

  @override
  String get storageFreezer => 'Морозилка';

  @override
  String get storageCupboard => 'Шкаф';

  @override
  String get addProduct => 'Добавить продукт';

  @override
  String get consume => 'Использовать';

  @override
  String get discard => 'Списать';

  @override
  String get setQuantity => 'Указать количество';

  @override
  String get undo => 'Отменить';

  @override
  String expiresIn(String days) {
    return '$days дн.';
  }

  @override
  String get expired => 'Просрочено';

  @override
  String get expiringSoon => 'Скоро истекает';

  @override
  String get emptyPantry => 'Пока пусто. Добавьте то, что есть дома.';

  @override
  String get quantity => 'Количество';

  @override
  String get unit => 'Единица';

  @override
  String get productSearch => 'Поиск продукта (напр. курица, картофель)';

  @override
  String get history => 'История';

  @override
  String get promotionsTitle => 'Акции в ваших магазинах';

  @override
  String requiresCard(String name) {
    return 'Нужна карта $name';
  }

  @override
  String get requiresCoupon => 'Нужно активировать купон';

  @override
  String get reason_loyalty_required => 'У вас нет этой карты';

  @override
  String get reason_coupon_not_activated => 'Купон не активирован';

  @override
  String get reason_wrong_day => 'Действует в другие дни';

  @override
  String get reason_region => 'Региональная акция';

  @override
  String get reason_basket_threshold => 'Нужна минимальная сумма покупки';

  @override
  String validUntil(String date) {
    return 'Действует до $date';
  }

  @override
  String get emptyPromotions => 'В выбранных магазинах нет актуальных акций.';

  @override
  String regularPrice(String price) {
    return 'Обычная цена $price';
  }

  @override
  String get profileTitle => 'Профиль';

  @override
  String get language => 'Язык';

  @override
  String get householdMembers => 'Члены семьи и порции';

  @override
  String get dislikes => 'Нелюбимые продукты';

  @override
  String get stores => 'Магазины';

  @override
  String get loyalty => 'Карты лояльности';

  @override
  String get nutritionGoals => 'Цели питания';

  @override
  String get notifications => 'Уведомления';

  @override
  String get favorites => 'Избранные рецепты';

  @override
  String get planHistory => 'История меню';

  @override
  String get exportData => 'Экспорт моих данных';

  @override
  String get deleteAccount => 'Удалить аккаунт';

  @override
  String get deleteConfirm =>
      'Вы уверены? Аккаунт и все данные будут удалены навсегда. Это действие нельзя отменить.';

  @override
  String get guestMode => 'Гостевой режим';

  @override
  String get upgradeAccount => 'Создать аккаунт (данные сохранятся)';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Пароль (мин. 8 символов)';

  @override
  String get theme => 'Тема';

  @override
  String get themeSystem => 'Системная';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get editSettings => 'Изменить настройки планирования';

  @override
  String get maxStores => 'Макс. число магазинов';

  @override
  String get family => 'Семья';

  @override
  String inviteCode(String code) {
    return 'Код приглашения: $code';
  }

  @override
  String get joinHousehold => 'Присоединиться к семье';

  @override
  String get withdrawConsent => 'Отозвать согласие на данные об аллергиях';

  @override
  String get privacyNote =>
      'Ваши данные обрабатываются по GDPR. Мы не передаём данные о здоровье внешним ИИ-сервисам.';

  @override
  String quietHours(String from, String to) {
    return 'Тихие часы $from–$to';
  }

  @override
  String get notifExpiry => 'Истекающий срок продуктов';

  @override
  String get notifDeals => 'Новые акции на любимые товары';

  @override
  String get notifPlan => 'Напоминание о меню на новую неделю';

  @override
  String get notifShopping => 'Напоминание о покупках';

  @override
  String get dataSources => 'Источники данных о ценах';

  @override
  String observedOn(String date) {
    return 'цена замечена $date';
  }

  @override
  String get openDataAttribution =>
      'Наблюдаемые цены и данные о продуктах: © участники Open Food Facts (Open Prices), лицензия ODbL. Цены примерные — могут быть неактуальны.';

  @override
  String get enterPaidPrice => 'Сколько вы заплатили?';

  @override
  String paidForPackages(String count) {
    return 'Итого за $count уп. (зл)';
  }

  @override
  String get paidOnPromo => 'Это была акционная цена';

  @override
  String get paidPromoHelp => 'Акционная цена учитывается только 7 дней.';

  @override
  String get storeLabel => 'Магазин';

  @override
  String get myPriceSaved =>
      'Ваша цена сохранена — она будет учтена в следующих планах.';

  @override
  String paidLabel(String price) {
    return 'оплачено $price';
  }

  @override
  String myPriceTag(String date) {
    return 'Ваша цена от $date';
  }

  @override
  String freshPrices(String pct) {
    return '$pct% корзины подтверждено за 14 дней';
  }

  @override
  String get receiptScan => 'Сканировать чек';

  @override
  String get receiptTitle => 'Чек';

  @override
  String get receiptHelp =>
      'Цены из чека сохраняются как ваши цены — самый надёжный источник для планирования. Фото распознаётся только на телефоне, никуда не отправляется и не сохраняется.';

  @override
  String get receiptHelpServer =>
      'Цены из чека сохраняются как ваши цены. Фото отправляется на сервер Dobry Koszyk только для распознавания текста и не сохраняется; перед сохранением вы проверите каждую строку.';

  @override
  String get receiptTakePhoto => 'Сфотографировать';

  @override
  String get receiptFromGallery => 'Выбрать из галереи';

  @override
  String get receiptPasteText => 'Вставить текст чека';

  @override
  String get receiptPasteHint =>
      'Например, электронный чек из приложения магазина';

  @override
  String get receiptRecognize => 'Распознать';

  @override
  String get receiptNoOcr =>
      'Распознавание фото работает в приложении для Android и iOS. Здесь можно вставить текст чека.';

  @override
  String get receiptOcrFailed =>
      'Не удалось распознать фото на этом телефоне. Можно вставить текст чека ниже.';

  @override
  String get receiptNothingFound =>
      'Позиции не найдены. Сделайте более чёткое фото (весь чек, ровно, хороший свет) или вставьте текст.';

  @override
  String get receiptReviewHelp =>
      'Распознавание может ошибаться. Проверьте продукты, упаковки и цены перед сохранением.';

  @override
  String get receiptDate => 'Дата покупки';

  @override
  String receiptTotalOk(String total) {
    return 'Сумма позиций совпадает с итогом чека ($total)';
  }

  @override
  String receiptTotalMismatch(String lines, String total) {
    return 'Сумма позиций ($lines) не совпадает с итогом чека ($total) — проверьте, не пропущено ли что-то';
  }

  @override
  String get receiptChooseProduct => 'Выбрать продукт';

  @override
  String get receiptNotAProduct => 'Не распознано — пропущено';

  @override
  String get receiptSuggested => 'предложение — проверьте';

  @override
  String get receiptSizeGuessed =>
      'Размер упаковки (или цена за штуку по весу) оценены — проверьте';

  @override
  String get receiptPackageSize => 'Размер упаковки';

  @override
  String receiptPerPackage(String count, String size, String price) {
    return '$count × $size по $price';
  }

  @override
  String receiptDiscount(String amount) {
    return 'скидка $amount';
  }

  @override
  String receiptSave(String count) {
    return 'Сохранить цены ($count)';
  }

  @override
  String receiptSaved(String count) {
    return 'Сохранено цен из чека: $count. Они будут учтены в следующих планах.';
  }

  @override
  String get receiptStoreUnknown => 'Выберите магазин';

  @override
  String get addPriceToggle => 'Указать цену';

  @override
  String get priceForQuantity => 'Цена за это количество (зл)';

  @override
  String get priceNeedsQuantity =>
      'Укажите количество — цена относится к нему.';

  @override
  String get storeOther => 'Другой магазин…';

  @override
  String get storeOtherName => 'Название магазина';

  @override
  String get storesNearby => 'Магазины рядом';

  @override
  String get storesNearbyHelp =>
      'Местоположение округляется до ~1 км, отправляется только на ваш сервер и не сохраняется. Данные магазинов: © OpenStreetMap (ODbL).';

  @override
  String get storesNearbyFailed =>
      'Не удалось загрузить магазины рядом (нужны интернет и сервер).';

  @override
  String get storesNearbyNone => 'Нет магазинов в радиусе 1,5 км.';

  @override
  String get locationDenied =>
      'Нет доступа к местоположению. Выберите магазин из списка.';

  @override
  String get priceDiscounted => 'Цена со скидкой';

  @override
  String get regularPriceOptional => 'Обычная цена, если знаете (зл)';

  @override
  String get withLoyaltyCard => 'По карте лояльности';

  @override
  String get shareTitle => 'Делиться ценами (анонимно)';

  @override
  String get shareHelp =>
      'На сервер отправляются только продукт, магазин, цена и дата — без аккаунта, имени и местоположения, поэтому цены нельзя связать с вами. Цены, подтверждённые несколькими людьми, получат все пользователи. Выключение останавливает дальнейшую отправку.';

  @override
  String get shareAskTitle => 'Помочь другим с ценами?';

  @override
  String get shareAskBody =>
      'Мы можем анонимно отправлять ваши цены на сервер, чтобы уточнять цены для всех. Отправляются только продукт, магазин, цена и дата. Это можно изменить в профиле.';

  @override
  String get shareYes => 'Делиться';

  @override
  String get shareNo => 'Не сейчас';

  @override
  String sharePending(String count) {
    return 'Ожидают отправки: $count';
  }

  @override
  String get priceSavedShort => 'Сохранено с ценой.';

  @override
  String get syncTitle => 'Копия и синхронизация (Google Диск)';

  @override
  String get syncHelp =>
      'Ваши данные (профиль — включая аллергии и диету — планы, списки, запасы, цены) сохраняются в скрытой папке приложения на вашем Google Диске. Доступ к ней есть только у этого приложения; наш сервер в этом не участвует.';

  @override
  String get syncUnsupported =>
      'Резервная копия работает автоматически: Android сохраняет данные приложения в Google-аккаунт телефона и восстанавливает их на новом телефоне. Синхронизация между телефонами появится в следующей версии приложения.';

  @override
  String get syncSignIn => 'Войти через Google';

  @override
  String get syncConsentTitle => 'Сохранять данные на вашем Google Диске?';

  @override
  String syncFoundTitle(String date) {
    return 'На Диске есть копия от $date';
  }

  @override
  String get syncFoundBody =>
      'Восстановить её на этом телефоне (заменит данные здесь) или объединить с данными этого телефона?';

  @override
  String get syncRestore => 'Восстановить';

  @override
  String get syncMerge => 'Объединить';

  @override
  String get syncNow => 'Синхронизировать сейчас';

  @override
  String syncStatus(String email, String date) {
    return 'Аккаунт: $email · последняя синхронизация: $date';
  }

  @override
  String get syncNever => 'ещё не было';

  @override
  String get syncDone => 'Синхронизировано.';

  @override
  String get syncUnlink => 'Отключить аккаунт Google';

  @override
  String get tgSyncTitle => 'Ваши данные в Telegram';

  @override
  String get tgSyncHelp =>
      'Хранятся на сервере Dobry Koszyk и привязаны к вашему аккаунту Telegram — откроются на любом устройстве.';

  @override
  String get tgDelete => 'Удалить мои данные с сервера';

  @override
  String get tgDeleteConfirm =>
      'Удалить с сервера все ваши данные (запасы, списки, цены, настройки)? Данные на этом устройстве останутся.';

  @override
  String get tgDeleted => 'Данные удалены с сервера';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get premiumTitle => 'Premium Семья';

  @override
  String premiumActive(String date) {
    return 'Premium активен до $date';
  }

  @override
  String get premiumNone => 'Premium не подключён';

  @override
  String get premiumBenefits =>
      'Распознавание чеков, меню, запасы и список покупок всегда бесплатны. Premium Семья добавляет: общий список покупок и запасы на всю семью, отчёт о тратах и уведомления об акциях из вашего списка. Продлевается каждые 30 дней; отменить можно в настройках Telegram.';

  @override
  String premiumBuy(String stars) {
    return 'Premium Семья — $stars ⭐ / 30 дней';
  }

  @override
  String get remindersSwitch => 'Напоминания о сроках от бота';

  @override
  String get priceAlertsSwitch => 'Акции из моего списка покупок (Premium)';

  @override
  String get botStartHint =>
      'Чтобы бот мог писать вам, откройте чат с ботом и нажмите /start.';

  @override
  String get paymentDone => 'Спасибо! Оплата прошла.';

  @override
  String get paymentNotDone => 'Оплата не завершена.';

  @override
  String get receiptQuotaTitle => 'Дневной лимит чеков';

  @override
  String get receiptQuotaBody =>
      'Сегодня распознано уже очень много чеков — этот лимит защищает сервер от злоупотреблений. Попробуйте завтра или вставьте текст вручную.';

  @override
  String get spendingPremium =>
      'Отчёт о тратах входит в Premium Семья. Чеки записываются в любом случае — отчёт покажет и прежние.';

  @override
  String get spendingDeleteConfirm =>
      'Убрать этот чек из трат? Сохранённые цены останутся.';

  @override
  String get spendingReceipts => 'Чеки';

  @override
  String get spendingProducts => 'Больше всего потрачено на';

  @override
  String get spendingStores => 'Магазины';

  @override
  String spendingSummary(String total, String n) {
    return '$total · чеков: $n';
  }

  @override
  String get spendingEmpty =>
      'Здесь появятся траты из сохранённых чеков: месяцы, магазины и продукты.';

  @override
  String get spendingTitle => 'Траты';

  @override
  String get familyJoinHint =>
      'Есть приглашение? Откройте ссылку от близкого человека — бот добавит вас в семью.';

  @override
  String familyMemberOf(String name) {
    return 'Вы в семье: $name';
  }

  @override
  String get familyInactive =>
      'У владельца семьи сейчас нет Premium — общий доступ приостановлен, каждый видит свою копию.';

  @override
  String get familyEndConfirm =>
      'Все участники отключатся от общего списка и запасов (у каждого останется своя копия). Продолжить?';

  @override
  String get familyEnd => 'Завершить семью';

  @override
  String get familyLeave => 'Выйти из семьи';

  @override
  String get familyRemove => 'Убрать из семьи';

  @override
  String get familyOwner => 'владелец';

  @override
  String get familyLinkCopied => 'Ссылка скопирована';

  @override
  String get familyInviteText =>
      'Присоединяйтесь к моей семье в Dobry Koszyk — общий список покупок и запасы:';

  @override
  String get familyInvite => 'Пригласить в семью';

  @override
  String get familyCreate => 'Создать семью и пригласить близких';

  @override
  String familyHelp(String n) {
    return 'Общий список покупок и запасы: изменения видны всем в течение полуминуты. До $n человек.';
  }

  @override
  String get familyTitle => 'Семья';

  @override
  String get tipsHelp =>
      'Добровольно, любой суммой. Ничего не открывает — помогает держать сервер. Спасибо! ❤️';

  @override
  String get tipsTitle => 'Поддержать проект';

  @override
  String get receiptsAreFree => 'Распознавание чеков бесплатное.';

  @override
  String get premiumViaFamily => 'У вас Premium через семью';

  @override
  String get receiptFromBot => 'Чек, отправленный боту';

  @override
  String syncFailed(String error) {
    return 'Синхронизация не удалась: $error';
  }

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
  String get pcHousehold => 'Бытовая химия и дом';

  @override
  String get pcEatingOut => 'Еда вне дома';

  @override
  String get pcBaby => 'Детское';

  @override
  String get pcOther => 'Другое';

  @override
  String get productPick => 'Выберите продукт';

  @override
  String productCreate(String name) {
    return 'Создать продукт «$name»';
  }

  @override
  String get productCreateEmpty => 'Создать свой продукт';

  @override
  String get productMine => 'Мой продукт';

  @override
  String get productGeneric => 'Каталог продуктов';

  @override
  String get productIngredient => 'Ингредиент рецептов';

  @override
  String get productEditorTitle => 'Новый продукт';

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
  String get productLink => 'Использовать в рецептах как…';

  @override
  String get productLinkNone => 'не для рецептов';

  @override
  String get productLinkHelp =>
      'Если это разновидность ингредиента (напр. молоко 3,2% → молоко), его цены помогут планировать меню.';

  @override
  String get productSaved => 'Продукт сохранён.';

  @override
  String get onlineSearch => 'Искать марки онлайн';

  @override
  String get onlineSearchHelp =>
      'Open Food Facts: марки, вес, жирность. Нужны интернет и сервер.';

  @override
  String get onlineNone => 'Онлайн ничего не найдено.';

  @override
  String get onlineFailed => 'Онлайн-поиск недоступен (интернет или сервер).';

  @override
  String get receiptStoreOther => 'Другой магазин / заведение…';

  @override
  String get receiptStoreName => 'Название магазина или заведения';

  @override
  String get excludeIngredient => 'Исключить из меню';

  @override
  String excludeConfirmTitle(String name) {
    return 'Исключить «$name»?';
  }

  @override
  String get excludeConfirmBody =>
      'Он не будет использоваться ни в одном блюде (для всей семьи). Блюда с ним в текущем меню сразу заменим другими.';

  @override
  String excludeDone(String name, String count) {
    return 'Исключено «$name». Заменено блюд: $count.';
  }

  @override
  String get excludeUndo => 'Вернуть продукт';

  @override
  String excludedTitle(String count) {
    return 'Исключённые продукты ($count)';
  }

  @override
  String get excludedHelp =>
      'Эти продукты не попадут в меню. После исключения блюда с ними сразу заменяются.';

  @override
  String get excludedNone => 'Ничего не исключено.';

  @override
  String get excludedAddHint => 'Исключить продукт…';

  @override
  String get menuRebuild => 'Пересобрать меню с новыми возможностями';

  @override
  String get menuUpdated => 'Меню обновлено.';

  @override
  String planHasExcluded(String count) {
    return 'В меню есть блюда с исключёнными продуктами: $count';
  }

  @override
  String get planReplaceExcluded => 'Заменить их';

  @override
  String get backupTitle => 'Резервная копия';

  @override
  String get backupHelp =>
      'Сохраните файл с данными (например, на Google Диск или в Telegram) перед удалением приложения и восстановите его после установки.';

  @override
  String get backupSave => 'Сохранить копию в файл';

  @override
  String get backupCopy => 'Скопировать копию в буфер';

  @override
  String get backupRestoreFile => 'Восстановить из файла';

  @override
  String get backupRestoreClipboard => 'Восстановить из буфера';

  @override
  String get backupRestoreTitle => 'Восстановить данные из копии?';

  @override
  String get backupRestoreBody =>
      'Данные из копии заменят данные на этом телефоне (профиль, меню, список, запасы, цены, продукты).';

  @override
  String backupRestored(String count) {
    return 'Восстановлено разделов: $count.';
  }

  @override
  String get backupInvalid => 'Это не копия Dobry Koszyk.';

  @override
  String myPricesTitle(String count) {
    return 'Мои цены ($count)';
  }

  @override
  String get myPricesHelp =>
      'Цены, которые вы ввели при покупках. Имеют приоритет над другими источниками: обычные 120 дней, акционные 7 дней.';

  @override
  String get clearMyPrices => 'Удалить мои цены';

  @override
  String get onlineSection => 'Онлайн (по желанию)';

  @override
  String get updatePrices => 'Обновить цены';

  @override
  String get updatePricesHelp =>
      'Загружает актуальные примерные цены с сервера. Без интернета используются последние сохранённые цены.';

  @override
  String pricesUpdated(String date) {
    return 'Цены обновлены ($date)';
  }

  @override
  String pricesSnapshot(String date) {
    return 'Сохранённые цены от $date';
  }

  @override
  String get exactOnline => 'Точный расчёт онлайн';

  @override
  String get exactOnlineHelp =>
      'При наличии интернета сервер считает план точным солвером; телефон проверяет результат и выбирает более дешёвый. Отправляются настройки планирования (включая аллергии); сервер ничего не сохраняет.';

  @override
  String get computedOffline => 'Рассчитано на телефоне';

  @override
  String get computedExact =>
      'План от точного онлайн-солвера, проверен на телефоне';

  @override
  String get localDataNote =>
      'Все ваши данные хранятся только на этом телефоне. Аккаунт не нужен.';

  @override
  String get deleteLocalData => 'Удалить все данные с телефона';

  @override
  String get serverAddress => 'Адрес сервера';

  @override
  String get serverAddressHint => 'напр. http://192.168.1.10:8000';

  @override
  String get serverAddressHelp =>
      'Адрес компьютера с сервером в той же сети Wi-Fi. Смена сервера начинает новую сессию.';
}
