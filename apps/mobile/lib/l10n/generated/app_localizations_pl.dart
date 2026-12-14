// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get continueLabel => 'Dalej';

  @override
  String get back => 'Wstecz';

  @override
  String get skip => 'Pomiń';

  @override
  String get save => 'Zapisz';

  @override
  String get cancel => 'Anuluj';

  @override
  String get retry => 'Spróbuj ponownie';

  @override
  String get done => 'Gotowe';

  @override
  String get add => 'Dodaj';

  @override
  String get delete => 'Usuń';

  @override
  String get close => 'Zamknij';

  @override
  String get search => 'Szukaj';

  @override
  String get loading => 'Ładowanie…';

  @override
  String get errorGeneric => 'Coś poszło nie tak.';

  @override
  String get errorNetwork => 'Brak połączenia z serwerem.';

  @override
  String get offlineBanner => 'Tryb offline — zmiany zsynchronizujemy później';

  @override
  String get demoBadge => 'DEMO';

  @override
  String get demoPricesBanner =>
      'Ceny demonstracyjne — to nie są aktualne ceny sklepów.';

  @override
  String get priceUnknown => 'cena nieznana';

  @override
  String get recipeUnverified =>
      'Nowy przepis — jeszcze nie sprawdzony przez redakcję kulinarną. Proporcje i czasy mogą wymagać korekty.';

  @override
  String get checkPackaging => 'Zawsze sprawdzaj skład na opakowaniu produktu.';

  @override
  String get approxNote => 'Wartości przybliżone';

  @override
  String get navMenu => 'Menu';

  @override
  String get navShopping => 'Zakupy';

  @override
  String get navPantry => 'Zapasy';

  @override
  String get navPromotions => 'Promocje';

  @override
  String get navProfile => 'Profil';

  @override
  String obStepOf(String step, String total) {
    return 'Krok $step z $total';
  }

  @override
  String get obWelcomeTitle => 'Zaplanuj tydzień w 2 minuty';

  @override
  String get obLangTitle => 'Język i lokalizacja';

  @override
  String get obLangDesc =>
      'Lokalizacja pomaga dobrać regionalne promocje. GPS nie jest wymagany.';

  @override
  String get cityLabel => 'Miasto';

  @override
  String get postalLabel => 'Kod pocztowy (np. 00-001)';

  @override
  String get obStoresTitle => 'Gdzie robisz zakupy?';

  @override
  String get obStoresDesc => 'Wybierz jeden lub kilka sklepów.';

  @override
  String get storeStatusDemo => 'ceny demo';

  @override
  String get storeStatusNone => 'brak danych o cenach';

  @override
  String get storeStatusManual => 'ceny importowane';

  @override
  String get storeStatusObserved => 'ceny z obserwacji (Open Prices)';

  @override
  String get storeStatusLive => 'aktualne ceny';

  @override
  String get obWhoTitle => 'Kto będzie jeść?';

  @override
  String get obWhoDesc => 'Porcje możesz dopasować dla każdej osoby.';

  @override
  String get adults => 'Dorośli';

  @override
  String get teens => 'Nastolatki';

  @override
  String get children => 'Dzieci';

  @override
  String get portionSize => 'Porcja';

  @override
  String get portionHint =>
      '100% = standardowa porcja z przepisu. Dostosuj według apetytu — to nie jest norma medyczna.';

  @override
  String get memberName => 'Imię';

  @override
  String get ageAdult => 'Dorosły';

  @override
  String get ageTeen => 'Nastolatek';

  @override
  String get ageChild => 'Dziecko';

  @override
  String get obMealsTitle => 'Które posiłki planujemy?';

  @override
  String get obMealsDesc => 'Zaznacz dowolną liczbę.';

  @override
  String get mealBreakfast => 'Śniadanie';

  @override
  String get mealSecondBreakfast => 'Drugie śniadanie';

  @override
  String get mealLunch => 'Obiad';

  @override
  String get mealAfternoonSnack => 'Podwieczorek';

  @override
  String get mealDinner => 'Kolacja';

  @override
  String get mealSnack => 'Przekąska';

  @override
  String get obDaysTitle => 'W które dni?';

  @override
  String get obDaysDesc =>
      'Możesz gotować na zapas — np. w niedzielę na kilka dni.';

  @override
  String get eatDaysLabel => 'Dni z menu';

  @override
  String get cookDaysLabel => 'Dni gotowania';

  @override
  String get dayMon => 'Pn';

  @override
  String get dayTue => 'Wt';

  @override
  String get dayWed => 'Śr';

  @override
  String get dayThu => 'Cz';

  @override
  String get dayFri => 'Pt';

  @override
  String get daySat => 'So';

  @override
  String get daySun => 'Nd';

  @override
  String get obKitchenTitle => 'Twoja kuchnia';

  @override
  String get obKitchenDesc =>
      'Pokażemy tylko przepisy, które da się przygotować.';

  @override
  String get obDietTitle => 'Sposób odżywiania';

  @override
  String get obDietDesc =>
      'Dieta ścisła to twarde ograniczenie. Preferencje wpływają tylko na wybór.';

  @override
  String get strictLabel => 'ścisła';

  @override
  String get dietNone => 'Bez ograniczeń';

  @override
  String get dietVegetarian => 'Wegetariańska';

  @override
  String get dietVegan => 'Wegańska';

  @override
  String get dietPescetarian => 'Peskatariańska';

  @override
  String get dietKeto => 'Keto';

  @override
  String get dietLowCarb => 'Niskowęglowodanowa';

  @override
  String get dietHighProtein => 'Wysokobiałkowa';

  @override
  String get dietMediterranean => 'Śródziemnomorska';

  @override
  String get dietFasting => 'Postna';

  @override
  String get dietHome => 'Kuchnia domowa';

  @override
  String get dietLactoseFree => 'Bez laktozy';

  @override
  String get dietGlutenFree => 'Bez glutenu';

  @override
  String get dietCustom => 'Indywidualna';

  @override
  String get obStyleTitle => 'Styl gotowania';

  @override
  String get obStyleDesc => 'Limity czasu wykluczają dłuższe przepisy.';

  @override
  String get styleQuick => 'Szybko i prosto';

  @override
  String get styleUnder15 => 'Do 15 minut';

  @override
  String get styleUnder30 => 'Do 30 minut';

  @override
  String get styleUnder60 => 'Do 60 minut';

  @override
  String get styleOnePan => 'Jedna patelnia';

  @override
  String get styleMinimalDishes => 'Mało zmywania';

  @override
  String get styleBatchCooking => 'Gotowanie na zapas';

  @override
  String get styleFamily => 'Dania rodzinne';

  @override
  String get styleClassic => 'Domowa klasyka';

  @override
  String get styleMoreVeg => 'Więcej warzyw';

  @override
  String get styleMoreFiber => 'Więcej błonnika';

  @override
  String get styleRestaurant => 'Jak w restauracji';

  @override
  String get styleTakeaway => 'Jak z dostawy';

  @override
  String get styleBudget => 'Maksymalnie tanio';

  @override
  String get obCaloriesTitle => 'Kalorie i makroskładniki';

  @override
  String get obCaloriesDesc =>
      'Obliczenia są przybliżone i nie zastępują porady dietetyka.';

  @override
  String get calNone => 'Bez liczenia kalorii';

  @override
  String get calManual => 'Podam własne cele';

  @override
  String get calEstimate => 'Oblicz orientacyjnie';

  @override
  String get kcal => 'kcal';

  @override
  String get protein => 'Białko';

  @override
  String get fat => 'Tłuszcz';

  @override
  String get carbs => 'Węglowodany';

  @override
  String get fiber => 'Błonnik';

  @override
  String get goalMaintain => 'Utrzymanie wagi';

  @override
  String get goalGain => 'Przyrost masy';

  @override
  String get goalLose => 'Redukcja';

  @override
  String get estimateDisclaimer =>
      'Wzór Mifflina–St Jeora × aktywność. Tylko dla dorosłych; nie stosujemy celów redukcji wobec dzieci.';

  @override
  String get sexMale => 'Mężczyzna';

  @override
  String get sexFemale => 'Kobieta';

  @override
  String get ageLabel => 'Wiek';

  @override
  String get weightKg => 'Waga (kg)';

  @override
  String get heightCm => 'Wzrost (cm)';

  @override
  String get activityLabel => 'Aktywność';

  @override
  String get activitySedentary => 'Siedząca';

  @override
  String get activityLight => 'Lekka';

  @override
  String get activityModerate => 'Umiarkowana';

  @override
  String get activityActive => 'Wysoka';

  @override
  String get calculate => 'Oblicz';

  @override
  String get obAllergyTitle => 'Alergie';

  @override
  String get obAllergyDesc => 'Alergeny są bezwzględnie wykluczane z menu.';

  @override
  String get avoidTraces => 'Wykluczaj też „może zawierać”';

  @override
  String get customAllergen => 'Inny alergen (wpisz)';

  @override
  String get consentHealthTitle => 'Zgoda na przetwarzanie danych o alergiach';

  @override
  String get consentHealthBody =>
      'Dane o alergiach to dane wrażliwe. Używamy ich wyłącznie do układania menu i nie przekazujemy ich podmiotom trzecim. Zgodę możesz wycofać w profilu — dane zostaną wtedy usunięte.';

  @override
  String get consentAgree => 'Wyrażam zgodę';

  @override
  String get obDislikeTitle => 'Czego nie lubisz?';

  @override
  String get obDislikeDesc => 'Te produkty nie pojawią się w menu.';

  @override
  String get noSpicy => 'Ostre potrawy';

  @override
  String get obPantryTitle => 'Co masz już w domu?';

  @override
  String get obPantryDesc =>
      'Wykorzystamy zapasy, zwłaszcza te z krótkim terminem.';

  @override
  String get quantityUnknown => 'Ilość nieznana';

  @override
  String get expiresOn => 'Termin ważności';

  @override
  String get obLoyaltyTitle => 'Karty lojalnościowe';

  @override
  String get obLoyaltyDesc =>
      'Nie pytamy o hasła. Zaznacz tylko, z których programów korzystasz.';

  @override
  String get activatesCoupons => 'Aktywuję kupony w aplikacji';

  @override
  String get obBudgetTitle => 'Twój budżet';

  @override
  String get obBudgetDesc => 'Nie przekroczymy go bez Twojej zgody.';

  @override
  String get budgetAmount => 'Kwota (zł)';

  @override
  String get periodDay => 'Dzień';

  @override
  String get periodWeek => 'Tydzień';

  @override
  String get periodTwoWeeks => '2 tygodnie';

  @override
  String get periodMonth => 'Miesiąc';

  @override
  String get allowOverBudget => 'Pozwól przekroczyć budżet';

  @override
  String get obGenerateTitle => 'Wszystko gotowe!';

  @override
  String get obGenerateDesc =>
      'Ułożymy menu i listę zakupów na podstawie Twoich ustawień.';

  @override
  String get generatePlan => 'Ułóż menu';

  @override
  String get generatingTitle => 'Układamy Twój plan';

  @override
  String get generatingInProgress =>
      'Trwa obliczanie — to zwykle kilka sekund.';

  @override
  String get generationDone => 'Gotowe. Tak przebiegło układanie planu:';

  @override
  String get stage_fetch_offers => 'Pobranie aktualnych ofert';

  @override
  String get stage_check_pantry => 'Sprawdzenie zapasów';

  @override
  String get stage_filter_recipes => 'Filtrowanie przepisów';

  @override
  String get stage_optimize_menu_and_basket =>
      'Układanie menu i optymalizacja koszyka';

  @override
  String get stage_calculate_packages => 'Wyliczenie kosztu opakowań';

  @override
  String get stage_verify_constraints => 'Sprawdzenie ograniczeń';

  @override
  String get stage_build_shopping_list => 'Utworzenie listy zakupów';

  @override
  String get stage_load_offers => 'Wczytanie zapisanych cen';

  @override
  String get seePlan => 'Zobacz menu';

  @override
  String weekOf(String date) {
    return 'Tydzień od $date';
  }

  @override
  String get budgetLabel => 'Budżet';

  @override
  String get basketCost => 'Koszyk';

  @override
  String get budgetLeft => 'Zostaje';

  @override
  String get overBudget => 'Ponad budżet';

  @override
  String get promoSavings => 'Oszczędność na promocjach';

  @override
  String pricesAsOf(String date) {
    return 'Ceny z $date';
  }

  @override
  String priceCoverage(String pct) {
    return '$pct% cen potwierdzonych';
  }

  @override
  String itemsToBuy(String count) {
    return '$count produktów do kupienia';
  }

  @override
  String get goToShopping => 'Lista zakupów';

  @override
  String get usedCost => 'Zużyte składniki';

  @override
  String get leftoverValue => 'Zostanie w zapasach';

  @override
  String perPortion(String price) {
    return '$price / porcja';
  }

  @override
  String portionsCount(String count) {
    return '$count porcji';
  }

  @override
  String minutesShort(String min) {
    return '$min min';
  }

  @override
  String get replace => 'Zamień';

  @override
  String get markCooked => 'Ugotowane';

  @override
  String get noPlanTitle => 'Nie masz jeszcze menu';

  @override
  String get noPlanDesc => 'Ułóż plan na ten tydzień jednym przyciskiem.';

  @override
  String get regenerate => 'Ułóż od nowa';

  @override
  String get alternativesTitle => 'Wybierz inne danie';

  @override
  String get autoPick => 'Wybierz za mnie';

  @override
  String preparedAhead(String days) {
    return 'Przygotowane $days dni wcześniej';
  }

  @override
  String get freezeNote => 'Zamroź porcję';

  @override
  String usingAlternative(String name) {
    return 'Wersja na: $name';
  }

  @override
  String get changePortions => 'Liczba porcji';

  @override
  String errBudgetTooLow(String min) {
    return 'Budżet jest za niski. Minimalny koszt to ok. $min.';
  }

  @override
  String get errNoRecipes =>
      'Żaden przepis nie spełnia Twoich ograniczeń dla niektórych posiłków.';

  @override
  String get errNoPriceData =>
      'Wybrane sklepy nie mają jeszcze danych o cenach.';

  @override
  String get errStoreLimit =>
      'Nie wszystkie produkty są dostępne w wybranej liczbie sklepów.';

  @override
  String get allergenNeverRelaxed =>
      'Ograniczeń alergenowych nigdy nie łagodzimy.';

  @override
  String get modeLabel => 'Tryb planowania';

  @override
  String get modeCheapest => 'Maksymalna oszczędność';

  @override
  String get modeBalanced => 'Zbilansowane odżywianie';

  @override
  String get modeVariety => 'Maksymalna różnorodność';

  @override
  String get modeMinTime => 'Najmniej czasu';

  @override
  String get modePantry => 'Wykorzystaj zapasy';

  @override
  String get modeSingleStore => 'Wszystko w jednym sklepie';

  @override
  String get modeMultiStore => 'Najlepszy koszyk z kilku sklepów';

  @override
  String get ingredients => 'Składniki';

  @override
  String get steps => 'Przygotowanie';

  @override
  String get servings => 'Porcje';

  @override
  String get prepTime => 'Przygotowanie';

  @override
  String get cookTime => 'Gotowanie';

  @override
  String get difficulty => 'Trudność';

  @override
  String get nutritionPerServing => 'Na porcję';

  @override
  String get costIngredients => 'Koszt zużytych składników';

  @override
  String get costPackages => 'Koszt opakowań';

  @override
  String get costPerServing => 'Koszt porcji';

  @override
  String get equipment => 'Sprzęt';

  @override
  String get allergens => 'Alergeny';

  @override
  String get mayContain => 'może zawierać';

  @override
  String get storage => 'Przechowywanie';

  @override
  String get substitutions => 'Zamienniki';

  @override
  String get favorite => 'Ulubione';

  @override
  String get share => 'Udostępnij';

  @override
  String get rate => 'Oceń';

  @override
  String get startCooking => 'Tryb gotowania';

  @override
  String stepOf(String step, String total) {
    return 'Krok $step / $total';
  }

  @override
  String startTimer(String min) {
    return 'Minutnik $min min';
  }

  @override
  String get timerDone => 'Czas minął!';

  @override
  String get keepScreenOn => 'Ekran nie wygaśnie';

  @override
  String get forThisStep => 'W tym kroku';

  @override
  String get optional => 'opcjonalnie';

  @override
  String get droppedForYou => 'pominięte (Twoje ograniczenia)';

  @override
  String get notEligible => 'Nie pasuje do Twoich ograniczeń';

  @override
  String get next => 'Dalej';

  @override
  String get previous => 'Wstecz';

  @override
  String get finish => 'Zakończ';

  @override
  String get recipesTitle => 'Przepisy';

  @override
  String get shoppingTitle => 'Lista zakupów';

  @override
  String get byStore => 'Sklepy';

  @override
  String get byCategory => 'Kategorie';

  @override
  String get remaining => 'Pozostało';

  @override
  String get total => 'Razem';

  @override
  String get savings => 'Oszczędzasz';

  @override
  String get addItem => 'Dodaj produkt';

  @override
  String get itemName => 'Nazwa produktu';

  @override
  String get toPantry => 'Dodaj kupione do zapasów';

  @override
  String addedToPantry(String count) {
    return 'Dodano $count produktów do zapasów';
  }

  @override
  String get exportList => 'Eksportuj / udostępnij';

  @override
  String get copiedToClipboard => 'Skopiowano do schowka';

  @override
  String promoUntil(String date) {
    return 'do $date';
  }

  @override
  String get pantryUnknownNote =>
      'Masz to w domu (ilość nieznana) — sprawdź przed zakupem';

  @override
  String get emptyShopping => 'Lista jest pusta. Ułóż menu, aby ją utworzyć.';

  @override
  String syncPending(String count) {
    return '$count zmian czeka na synchronizację';
  }

  @override
  String get compareStores => 'Porównaj sklepy';

  @override
  String get cheapestComplete => 'Najtańszy pełny koszyk';

  @override
  String get incompleteBasket => 'Niepełny koszyk';

  @override
  String missingItems(String count) {
    return 'Brakuje $count';
  }

  @override
  String get splitTwoStores => 'Najlepszy podział na 2 sklepy';

  @override
  String packagesShort(String count, String size) {
    return '$count × $size';
  }

  @override
  String needed(String qty) {
    return 'potrzeba $qty';
  }

  @override
  String get pantryTitle => 'Wirtualna lodówka';

  @override
  String get storageFridge => 'Lodówka';

  @override
  String get storageFreezer => 'Zamrażarka';

  @override
  String get storageCupboard => 'Szafka';

  @override
  String get addProduct => 'Dodaj produkt';

  @override
  String get consume => 'Zużyj';

  @override
  String get discard => 'Wyrzuć';

  @override
  String get setQuantity => 'Ustaw ilość';

  @override
  String get undo => 'Cofnij';

  @override
  String expiresIn(String days) {
    return '$days dni';
  }

  @override
  String get expired => 'Po terminie';

  @override
  String get expiringSoon => 'Kończy się termin';

  @override
  String get emptyPantry => 'Brak produktów. Dodaj to, co masz w domu.';

  @override
  String get quantity => 'Ilość';

  @override
  String get unit => 'Jednostka';

  @override
  String get productSearch => 'Szukaj produktu (np. kurczak, ziemniaki)';

  @override
  String get history => 'Historia';

  @override
  String get promotionsTitle => 'Promocje w Twoich sklepach';

  @override
  String requiresCard(String name) {
    return 'Wymaga karty $name';
  }

  @override
  String get requiresCoupon => 'Wymaga aktywacji kuponu';

  @override
  String get reason_loyalty_required => 'Nie masz tej karty';

  @override
  String get reason_coupon_not_activated => 'Kupon nieaktywowany';

  @override
  String get reason_wrong_day => 'Obowiązuje w inne dni';

  @override
  String get reason_region => 'Promocja regionalna';

  @override
  String get reason_basket_threshold => 'Wymaga minimalnej wartości koszyka';

  @override
  String validUntil(String date) {
    return 'Ważna do $date';
  }

  @override
  String get emptyPromotions =>
      'Brak aktualnych promocji w wybranych sklepach.';

  @override
  String regularPrice(String price) {
    return 'Cena regularna $price';
  }

  @override
  String get profileTitle => 'Profil';

  @override
  String get language => 'Język';

  @override
  String get householdMembers => 'Domownicy i porcje';

  @override
  String get dislikes => 'Nielubiane produkty';

  @override
  String get stores => 'Sklepy';

  @override
  String get loyalty => 'Karty lojalnościowe';

  @override
  String get nutritionGoals => 'Cele żywieniowe';

  @override
  String get notifications => 'Powiadomienia';

  @override
  String get favorites => 'Ulubione przepisy';

  @override
  String get planHistory => 'Historia menu';

  @override
  String get exportData => 'Eksportuj moje dane';

  @override
  String get deleteAccount => 'Usuń konto';

  @override
  String get deleteConfirm =>
      'Na pewno? Usuniemy trwale konto i wszystkie dane gospodarstwa. Tej operacji nie można cofnąć.';

  @override
  String get guestMode => 'Tryb gościa';

  @override
  String get upgradeAccount => 'Załóż konto (zachowasz dane)';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Hasło (min. 8 znaków)';

  @override
  String get theme => 'Motyw';

  @override
  String get themeSystem => 'Systemowy';

  @override
  String get themeLight => 'Jasny';

  @override
  String get themeDark => 'Ciemny';

  @override
  String get editSettings => 'Zmień ustawienia planowania';

  @override
  String get maxStores => 'Maks. liczba sklepów';

  @override
  String get family => 'Rodzina';

  @override
  String inviteCode(String code) {
    return 'Kod zaproszenia: $code';
  }

  @override
  String get joinHousehold => 'Dołącz do rodziny';

  @override
  String get withdrawConsent => 'Wycofaj zgodę na dane o alergiach';

  @override
  String get privacyNote =>
      'Twoje dane są przetwarzane zgodnie z RODO. Nie przekazujemy danych o zdrowiu do zewnętrznych usług AI.';

  @override
  String quietHours(String from, String to) {
    return 'Cisza nocna $from–$to';
  }

  @override
  String get notifExpiry => 'Kończący się termin produktów';

  @override
  String get notifDeals => 'Nowe promocje na ulubione produkty';

  @override
  String get notifPlan => 'Przypomnienie o menu na nowy tydzień';

  @override
  String get notifShopping => 'Przypomnienie o zakupach';

  @override
  String get dataSources => 'Źródła danych o cenach';

  @override
  String observedOn(String date) {
    return 'cena zaobserwowana $date';
  }

  @override
  String get openDataAttribution =>
      'Ceny obserwowane i dane o produktach: © współtwórcy Open Food Facts (Open Prices), licencja ODbL. Ceny orientacyjne — mogą być nieaktualne.';

  @override
  String get enterPaidPrice => 'Ile zapłaciłeś?';

  @override
  String paidForPackages(String count) {
    return 'Razem za $count opak. (zł)';
  }

  @override
  String get paidOnPromo => 'To była cena promocyjna';

  @override
  String get paidPromoHelp => 'Cenę promocyjną uwzględnimy tylko przez 7 dni.';

  @override
  String get storeLabel => 'Sklep';

  @override
  String get myPriceSaved =>
      'Zapisano Twoją cenę — uwzględnimy ją w kolejnych planach.';

  @override
  String paidLabel(String price) {
    return 'zapłacono $price';
  }

  @override
  String myPriceTag(String date) {
    return 'Twoja cena z $date';
  }

  @override
  String freshPrices(String pct) {
    return '$pct% koszyka potwierdzone w ciągu 14 dni';
  }

  @override
  String get receiptScan => 'Skanuj paragon';

  @override
  String get receiptTitle => 'Paragon';

  @override
  String get receiptHelp =>
      'Ceny z paragonu zapiszemy jako Twoje ceny — najpewniejsze źródło przy planowaniu. Zdjęcie jest rozpoznawane tylko na telefonie i nie jest nigdzie wysyłane ani zapisywane.';

  @override
  String get receiptHelpServer =>
      'Ceny z paragonu zapiszemy jako Twoje ceny. Zdjęcie jest wysyłane na serwer Dobry Koszyk tylko do rozpoznania tekstu i nie jest zapisywane; przed zapisaniem sprawdzisz każdą linię.';

  @override
  String get receiptTakePhoto => 'Zrób zdjęcie';

  @override
  String get receiptFromGallery => 'Wybierz z galerii';

  @override
  String get receiptPasteText => 'Wklej tekst paragonu';

  @override
  String get receiptPasteHint => 'Np. e-paragon z aplikacji sklepu';

  @override
  String get receiptRecognize => 'Rozpoznaj';

  @override
  String get receiptNoOcr =>
      'Rozpoznawanie zdjęć działa w aplikacji na Androida i iOS. Tutaj możesz wkleić tekst paragonu.';

  @override
  String get receiptOcrFailed =>
      'Nie udało się rozpoznać zdjęcia na tym telefonie. Możesz wkleić tekst paragonu poniżej.';

  @override
  String get receiptNothingFound =>
      'Nie znaleziono pozycji. Zrób wyraźniejsze zdjęcie (cały paragon, prosto, dobre światło) albo wklej tekst.';

  @override
  String get receiptReviewHelp =>
      'Rozpoznawanie może się mylić. Sprawdź produkty, opakowania i ceny przed zapisaniem.';

  @override
  String get receiptDate => 'Data zakupu';

  @override
  String receiptTotalOk(String total) {
    return 'Suma pozycji zgadza się z paragonem ($total)';
  }

  @override
  String receiptTotalMismatch(String lines, String total) {
    return 'Suma pozycji ($lines) różni się od sumy na paragonie ($total) — sprawdź, czy czegoś nie brakuje';
  }

  @override
  String get receiptChooseProduct => 'Wybierz produkt';

  @override
  String get receiptNotAProduct => 'Nie rozpoznano — pominięte';

  @override
  String get receiptSuggested => 'propozycja — sprawdź';

  @override
  String get receiptSizeGuessed =>
      'Wielkość opakowania (lub cena za sztukę z wagi) oszacowana — sprawdź';

  @override
  String get receiptPackageSize => 'Wielkość opakowania';

  @override
  String receiptPerPackage(String count, String size, String price) {
    return '$count × $size po $price';
  }

  @override
  String receiptDiscount(String amount) {
    return 'rabat $amount';
  }

  @override
  String receiptSave(String count) {
    return 'Zapisz ceny ($count)';
  }

  @override
  String receiptSaved(String count) {
    return 'Zapisano ceny z paragonu: $count. Uwzględnimy je w kolejnych planach.';
  }

  @override
  String get receiptStoreUnknown => 'Wybierz sklep';

  @override
  String get addPriceToggle => 'Podaj cenę';

  @override
  String get priceForQuantity => 'Cena za tę ilość (zł)';

  @override
  String get priceNeedsQuantity => 'Podaj ilość — cena dotyczy tej ilości.';

  @override
  String get storeOther => 'Inny sklep…';

  @override
  String get storeOtherName => 'Nazwa sklepu';

  @override
  String get storesNearby => 'Sklepy w pobliżu';

  @override
  String get storesNearbyHelp =>
      'Lokalizacja jest zaokrąglana do ok. 1 km, wysyłana tylko do Twojego serwera i nie jest zapisywana. Dane sklepów: © OpenStreetMap (ODbL).';

  @override
  String get storesNearbyFailed =>
      'Nie udało się pobrać sklepów w pobliżu (potrzebny internet i serwer).';

  @override
  String get storesNearbyNone => 'Brak sklepów w promieniu 1,5 km.';

  @override
  String get locationDenied =>
      'Brak dostępu do lokalizacji. Wybierz sklep z listy.';

  @override
  String get priceDiscounted => 'Cena promocyjna';

  @override
  String get regularPriceOptional => 'Cena regularna, jeśli znasz (zł)';

  @override
  String get withLoyaltyCard => 'Z kartą lojalnościową';

  @override
  String get shareTitle => 'Udostępniaj ceny (anonimowo)';

  @override
  String get shareHelp =>
      'Na serwer trafia tylko produkt, sklep, cena i data — bez konta, imienia i lokalizacji, więc cen nie da się powiązać z Tobą. Ceny potwierdzone przez kilka osób trafią do wszystkich użytkowników. Wyłączenie zatrzymuje dalsze wysyłanie.';

  @override
  String get shareAskTitle => 'Pomóc innym z cenami?';

  @override
  String get shareAskBody =>
      'Możemy anonimowo wysyłać Twoje ceny na serwer, żeby uściślić ceny dla wszystkich. Wysyłamy tylko produkt, sklep, cenę i datę. Zmienisz to w profilu.';

  @override
  String get shareYes => 'Udostępniaj';

  @override
  String get shareNo => 'Nie teraz';

  @override
  String sharePending(String count) {
    return 'Czeka na wysłanie: $count';
  }

  @override
  String get priceSavedShort => 'Zapisano z ceną.';

  @override
  String get syncTitle => 'Kopia i synchronizacja (Google Drive)';

  @override
  String get syncHelp =>
      'Twoje dane (profil — w tym alergie i dieta — plany, listy, zapasy, ceny) są zapisywane w ukrytym folderze aplikacji na Twoim Dysku Google. Ma do nich dostęp tylko ta aplikacja; nasz serwer w tym nie uczestniczy.';

  @override
  String get syncUnsupported =>
      'Kopia zapasowa działa automatycznie: Android zapisuje dane aplikacji na koncie Google telefonu i przywraca je na nowym telefonie. Synchronizacja między telefonami pojawi się w kolejnej wersji aplikacji.';

  @override
  String get syncSignIn => 'Zaloguj przez Google';

  @override
  String get syncConsentTitle => 'Zapisywać dane na Twoim Dysku Google?';

  @override
  String syncFoundTitle(String date) {
    return 'Na Dysku jest kopia z $date';
  }

  @override
  String get syncFoundBody =>
      'Przywrócić ją na tym telefonie (zastąpi dane tutaj) czy połączyć z danymi tego telefonu?';

  @override
  String get syncRestore => 'Przywróć';

  @override
  String get syncMerge => 'Połącz';

  @override
  String get syncNow => 'Synchronizuj teraz';

  @override
  String syncStatus(String email, String date) {
    return 'Konto: $email · ostatnio: $date';
  }

  @override
  String get syncNever => 'jeszcze nie';

  @override
  String get syncDone => 'Zsynchronizowano.';

  @override
  String get syncUnlink => 'Odłącz konto Google';

  @override
  String get tgSyncTitle => 'Twoje dane w Telegramie';

  @override
  String get tgSyncHelp =>
      'Zapisywane na serwerze Dobry Koszyk i powiązane z Twoim kontem Telegram — otworzysz je na każdym urządzeniu.';

  @override
  String get tgDelete => 'Usuń moje dane z serwera';

  @override
  String get tgDeleteConfirm =>
      'Usunąć z serwera wszystkie Twoje dane (spiżarnia, listy, ceny, ustawienia)? Dane na tym urządzeniu zostaną.';

  @override
  String get tgDeleted => 'Dane usunięte z serwera';

  @override
  String get privacyPolicy => 'Polityka prywatności';

  @override
  String get premiumTitle => 'Premium Rodzina';

  @override
  String premiumActive(String date) {
    return 'Premium aktywne do $date';
  }

  @override
  String get premiumNone => 'Nie masz Premium';

  @override
  String get premiumBenefits =>
      'Rozpoznawanie paragonów, menu, spiżarnia i lista zakupów są zawsze za darmo. Premium Rodzina dodaje: wspólną listę zakupów i spiżarnię dla całej rodziny, raport wydatków i powiadomienia o promocjach z Twojej listy. Odnawia się co 30 dni; anulujesz w ustawieniach Telegrama.';

  @override
  String premiumBuy(String stars) {
    return 'Premium Rodzina — $stars ⭐ / 30 dni';
  }

  @override
  String get remindersSwitch => 'Przypomnienia o terminach od bota';

  @override
  String get priceAlertsSwitch => 'Promocje z mojej listy zakupów (Premium)';

  @override
  String get botStartHint =>
      'Aby bot mógł pisać, otwórz czat z botem i naciśnij /start.';

  @override
  String get paymentDone => 'Dziękuję! Płatność przyjęta.';

  @override
  String get paymentNotDone => 'Płatność nie została zakończona.';

  @override
  String get receiptQuotaTitle => 'Dzienny limit paragonów';

  @override
  String get receiptQuotaBody =>
      'Dziś rozpoznano już bardzo dużo paragonów — ten limit chroni serwer przed nadużyciami. Spróbuj jutro albo wklej tekst ręcznie.';

  @override
  String get spendingPremium =>
      'Raport wydatków jest w Premium Rodzina. Paragony zapisują się i tak — raport pokaże też wcześniejsze.';

  @override
  String get spendingDeleteConfirm =>
      'Usunąć ten paragon z wydatków? Zapisane ceny zostaną.';

  @override
  String get spendingReceipts => 'Paragony';

  @override
  String get spendingProducts => 'Najwięcej wydane na';

  @override
  String get spendingStores => 'Sklepy';

  @override
  String spendingSummary(String total, String n) {
    return '$total · paragonów: $n';
  }

  @override
  String get spendingEmpty =>
      'Tu pojawią się wydatki z zapisanych paragonów: miesiące, sklepy i produkty.';

  @override
  String get spendingTitle => 'Wydatki';

  @override
  String get familyJoinHint =>
      'Masz zaproszenie? Otwórz link od bliskiej osoby — bot doda Cię do rodziny.';

  @override
  String familyMemberOf(String name) {
    return 'Jesteś w rodzinie: $name';
  }

  @override
  String get familyInactive =>
      'Właściciel rodziny nie ma teraz Premium — wspólna lista jest wstrzymana, każdy widzi swoją kopię.';

  @override
  String get familyEndConfirm =>
      'Wszyscy członkowie odłączą się od wspólnej listy i spiżarni (każdy zachowa swoją kopię). Kontynuować?';

  @override
  String get familyEnd => 'Zakończ rodzinę';

  @override
  String get familyLeave => 'Opuść rodzinę';

  @override
  String get familyRemove => 'Usuń z rodziny';

  @override
  String get familyOwner => 'właściciel';

  @override
  String get familyLinkCopied => 'Link skopiowany';

  @override
  String get familyInviteText =>
      'Dołącz do mojej rodziny w Dobrym Koszyku — wspólna lista zakupów i spiżarnia:';

  @override
  String get familyInvite => 'Zaproś do rodziny';

  @override
  String get familyCreate => 'Utwórz rodzinę i zaproś bliskich';

  @override
  String familyHelp(String n) {
    return 'Wspólna lista zakupów i spiżarnia: zmiany widzą wszyscy w ciągu pół minuty. Do $n osób.';
  }

  @override
  String get familyTitle => 'Rodzina';

  @override
  String get tipsHelp =>
      'Dobrowolnie, dowolną kwotą. Niczego nie odblokowuje — pomaga utrzymać serwer. Dziękujemy! ❤️';

  @override
  String get tipsTitle => 'Wesprzyj projekt';

  @override
  String get receiptsAreFree => 'Rozpoznawanie paragonów jest bezpłatne.';

  @override
  String get premiumViaFamily => 'Masz Premium w rodzinie';

  @override
  String get receiptFromBot => 'Paragon wysłany do bota';

  @override
  String syncFailed(String error) {
    return 'Synchronizacja nie powiodła się: $error';
  }

  @override
  String get pcDairy => 'Nabiał i jaja';

  @override
  String get pcMeat => 'Mięso i wędliny';

  @override
  String get pcFish => 'Ryby';

  @override
  String get pcBakery => 'Pieczywo';

  @override
  String get pcFrozen => 'Mrożonki';

  @override
  String get pcReadyMeals => 'Dania gotowe';

  @override
  String get pcDrinks => 'Napoje';

  @override
  String get pcAlcohol => 'Alkohol';

  @override
  String get pcSweets => 'Słodycze';

  @override
  String get pcSnacks => 'Przekąski';

  @override
  String get pcCereals => 'Zboża, makarony, mąka';

  @override
  String get pcCanned => 'Konserwy i słoiki';

  @override
  String get pcCondiments => 'Sosy, oleje, dodatki';

  @override
  String get pcSpices => 'Przyprawy';

  @override
  String get pcFruit => 'Owoce';

  @override
  String get pcVegetables => 'Warzywa';

  @override
  String get pcHousehold => 'Chemia i dom';

  @override
  String get pcEatingOut => 'Jedzenie na mieście';

  @override
  String get pcBaby => 'Dla dzieci';

  @override
  String get pcOther => 'Inne';

  @override
  String get productPick => 'Wybierz produkt';

  @override
  String productCreate(String name) {
    return 'Utwórz produkt „$name”';
  }

  @override
  String get productCreateEmpty => 'Utwórz własny produkt';

  @override
  String get productMine => 'Mój produkt';

  @override
  String get productGeneric => 'Katalog produktów';

  @override
  String get productIngredient => 'Składnik przepisów';

  @override
  String get productEditorTitle => 'Nowy produkt';

  @override
  String get productName => 'Nazwa';

  @override
  String get productBrand => 'Marka / producent';

  @override
  String get productVariant => 'Wariant (np. 3,2%, light, bez laktozy)';

  @override
  String get productPackage => 'Opakowanie';

  @override
  String get productCategory => 'Kategoria';

  @override
  String get productLink => 'Używaj w przepisach jako…';

  @override
  String get productLinkNone => 'nie dotyczy przepisów';

  @override
  String get productLinkHelp =>
      'Jeśli to odmiana składnika (np. mleko 3,2% → mleko), jego ceny pomogą planować menu.';

  @override
  String get productSaved => 'Zapisano produkt.';

  @override
  String get onlineSearch => 'Szukaj marek online';

  @override
  String get onlineSearchHelp =>
      'Open Food Facts: marki, gramatura, tłuszcz. Wymaga internetu i serwera.';

  @override
  String get onlineNone => 'Nic nie znaleziono online.';

  @override
  String get onlineFailed =>
      'Wyszukiwanie online niedostępne (internet lub serwer).';

  @override
  String get receiptStoreOther => 'Inny sklep / lokal…';

  @override
  String get receiptStoreName => 'Nazwa sklepu lub lokalu';

  @override
  String get excludeIngredient => 'Wyklucz z menu';

  @override
  String excludeConfirmTitle(String name) {
    return 'Wykluczyć „$name”?';
  }

  @override
  String get excludeConfirmBody =>
      'Nie będzie używany w żadnym daniu (dla całego domu). Dania z nim w obecnym menu od razu zastąpimy innymi.';

  @override
  String excludeDone(String name, String count) {
    return 'Wykluczono „$name”. Zastąpiono dań: $count.';
  }

  @override
  String get excludeUndo => 'Przywróć produkt';

  @override
  String excludedTitle(String count) {
    return 'Wykluczone produkty ($count)';
  }

  @override
  String get excludedHelp =>
      'Te produkty nie trafią do menu. Po wykluczeniu dania z nimi są od razu zastępowane.';

  @override
  String get excludedNone => 'Nic nie jest wykluczone.';

  @override
  String get excludedAddHint => 'Wyklucz produkt…';

  @override
  String get menuRebuild => 'Ułóż menu od nowa z nowymi możliwościami';

  @override
  String get menuUpdated => 'Menu zaktualizowane.';

  @override
  String planHasExcluded(String count) {
    return 'W menu są dania z wykluczonymi produktami: $count';
  }

  @override
  String get planReplaceExcluded => 'Zastąp je';

  @override
  String get backupTitle => 'Kopia zapasowa';

  @override
  String get backupHelp =>
      'Zapisz plik z danymi (np. na Dysku Google lub w Telegramie) przed odinstalowaniem aplikacji i przywróć go po instalacji.';

  @override
  String get backupSave => 'Zapisz kopię do pliku';

  @override
  String get backupCopy => 'Skopiuj kopię do schowka';

  @override
  String get backupRestoreFile => 'Przywróć z pliku';

  @override
  String get backupRestoreClipboard => 'Przywróć ze schowka';

  @override
  String get backupRestoreTitle => 'Przywrócić dane z kopii?';

  @override
  String get backupRestoreBody =>
      'Dane w kopii zastąpią dane na tym telefonie (profil, menu, lista, zapasy, ceny, produkty).';

  @override
  String backupRestored(String count) {
    return 'Przywrócono dane: $count sekcji.';
  }

  @override
  String get backupInvalid => 'To nie jest kopia Dobry Koszyk.';

  @override
  String myPricesTitle(String count) {
    return 'Moje ceny ($count)';
  }

  @override
  String get myPricesHelp =>
      'Ceny, które wpisałeś przy zakupach. Mają pierwszeństwo przed innymi źródłami: zwykłe przez 120 dni, promocyjne przez 7 dni.';

  @override
  String get clearMyPrices => 'Usuń moje ceny';

  @override
  String get onlineSection => 'Online (opcjonalnie)';

  @override
  String get updatePrices => 'Aktualizuj ceny';

  @override
  String get updatePricesHelp =>
      'Pobiera aktualne ceny orientacyjne z serwera. Bez internetu aplikacja używa ostatnio zapisanych cen.';

  @override
  String pricesUpdated(String date) {
    return 'Ceny zaktualizowane ($date)';
  }

  @override
  String pricesSnapshot(String date) {
    return 'Zapisane ceny z $date';
  }

  @override
  String get exactOnline => 'Dokładniejszy plan online';

  @override
  String get exactOnlineHelp =>
      'Gdy jest internet, serwer liczy plan dokładnym solverem; telefon sprawdza wynik i wybiera tańszy. Wysyłane są ustawienia planowania (w tym alergie); serwer niczego nie zapisuje.';

  @override
  String get computedOffline => 'Obliczono na telefonie';

  @override
  String get computedExact =>
      'Plan z dokładnego solvera online, sprawdzony na telefonie';

  @override
  String get localDataNote =>
      'Wszystkie Twoje dane są zapisane tylko na tym telefonie. Konto nie jest potrzebne.';

  @override
  String get deleteLocalData => 'Usuń wszystkie dane z telefonu';

  @override
  String get serverAddress => 'Adres serwera';

  @override
  String get serverAddressHint => 'np. http://192.168.1.10:8000';

  @override
  String get serverAddressHelp =>
      'Adres komputera z uruchomionym serwerem w tej samej sieci Wi-Fi. Zmiana serwera rozpoczyna nową sesję.';
}
