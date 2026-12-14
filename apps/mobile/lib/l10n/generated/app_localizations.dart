import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pl.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pl'),
    Locale('ru'),
  ];

  /// No description provided for @continueLabel.
  ///
  /// In pl, this message translates to:
  /// **'Dalej'**
  String get continueLabel;

  /// No description provided for @back.
  ///
  /// In pl, this message translates to:
  /// **'Wstecz'**
  String get back;

  /// No description provided for @skip.
  ///
  /// In pl, this message translates to:
  /// **'Pomiń'**
  String get skip;

  /// No description provided for @save.
  ///
  /// In pl, this message translates to:
  /// **'Zapisz'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In pl, this message translates to:
  /// **'Anuluj'**
  String get cancel;

  /// No description provided for @retry.
  ///
  /// In pl, this message translates to:
  /// **'Spróbuj ponownie'**
  String get retry;

  /// No description provided for @done.
  ///
  /// In pl, this message translates to:
  /// **'Gotowe'**
  String get done;

  /// No description provided for @add.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj'**
  String get add;

  /// No description provided for @delete.
  ///
  /// In pl, this message translates to:
  /// **'Usuń'**
  String get delete;

  /// No description provided for @close.
  ///
  /// In pl, this message translates to:
  /// **'Zamknij'**
  String get close;

  /// No description provided for @search.
  ///
  /// In pl, this message translates to:
  /// **'Szukaj'**
  String get search;

  /// No description provided for @loading.
  ///
  /// In pl, this message translates to:
  /// **'Ładowanie…'**
  String get loading;

  /// No description provided for @errorGeneric.
  ///
  /// In pl, this message translates to:
  /// **'Coś poszło nie tak.'**
  String get errorGeneric;

  /// No description provided for @errorNetwork.
  ///
  /// In pl, this message translates to:
  /// **'Brak połączenia z serwerem.'**
  String get errorNetwork;

  /// No description provided for @offlineBanner.
  ///
  /// In pl, this message translates to:
  /// **'Tryb offline — zmiany zsynchronizujemy później'**
  String get offlineBanner;

  /// No description provided for @demoBadge.
  ///
  /// In pl, this message translates to:
  /// **'DEMO'**
  String get demoBadge;

  /// No description provided for @demoPricesBanner.
  ///
  /// In pl, this message translates to:
  /// **'Ceny demonstracyjne — to nie są aktualne ceny sklepów.'**
  String get demoPricesBanner;

  /// No description provided for @priceUnknown.
  ///
  /// In pl, this message translates to:
  /// **'cena nieznana'**
  String get priceUnknown;

  /// No description provided for @recipeUnverified.
  ///
  /// In pl, this message translates to:
  /// **'Nowy przepis — jeszcze nie sprawdzony przez redakcję kulinarną. Proporcje i czasy mogą wymagać korekty.'**
  String get recipeUnverified;

  /// No description provided for @checkPackaging.
  ///
  /// In pl, this message translates to:
  /// **'Zawsze sprawdzaj skład na opakowaniu produktu.'**
  String get checkPackaging;

  /// No description provided for @approxNote.
  ///
  /// In pl, this message translates to:
  /// **'Wartości przybliżone'**
  String get approxNote;

  /// No description provided for @navMenu.
  ///
  /// In pl, this message translates to:
  /// **'Menu'**
  String get navMenu;

  /// No description provided for @navShopping.
  ///
  /// In pl, this message translates to:
  /// **'Zakupy'**
  String get navShopping;

  /// No description provided for @navPantry.
  ///
  /// In pl, this message translates to:
  /// **'Zapasy'**
  String get navPantry;

  /// No description provided for @navPromotions.
  ///
  /// In pl, this message translates to:
  /// **'Promocje'**
  String get navPromotions;

  /// No description provided for @navProfile.
  ///
  /// In pl, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @obStepOf.
  ///
  /// In pl, this message translates to:
  /// **'Krok {step} z {total}'**
  String obStepOf(String step, String total);

  /// No description provided for @obWelcomeTitle.
  ///
  /// In pl, this message translates to:
  /// **'Zaplanuj tydzień w 2 minuty'**
  String get obWelcomeTitle;

  /// No description provided for @obLangTitle.
  ///
  /// In pl, this message translates to:
  /// **'Język i lokalizacja'**
  String get obLangTitle;

  /// No description provided for @obLangDesc.
  ///
  /// In pl, this message translates to:
  /// **'Lokalizacja pomaga dobrać regionalne promocje. GPS nie jest wymagany.'**
  String get obLangDesc;

  /// No description provided for @cityLabel.
  ///
  /// In pl, this message translates to:
  /// **'Miasto'**
  String get cityLabel;

  /// No description provided for @postalLabel.
  ///
  /// In pl, this message translates to:
  /// **'Kod pocztowy (np. 00-001)'**
  String get postalLabel;

  /// No description provided for @obStoresTitle.
  ///
  /// In pl, this message translates to:
  /// **'Gdzie robisz zakupy?'**
  String get obStoresTitle;

  /// No description provided for @obStoresDesc.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz jeden lub kilka sklepów.'**
  String get obStoresDesc;

  /// No description provided for @storeStatusDemo.
  ///
  /// In pl, this message translates to:
  /// **'ceny demo'**
  String get storeStatusDemo;

  /// No description provided for @storeStatusNone.
  ///
  /// In pl, this message translates to:
  /// **'brak danych o cenach'**
  String get storeStatusNone;

  /// No description provided for @storeStatusManual.
  ///
  /// In pl, this message translates to:
  /// **'ceny importowane'**
  String get storeStatusManual;

  /// No description provided for @storeStatusObserved.
  ///
  /// In pl, this message translates to:
  /// **'ceny z obserwacji (Open Prices)'**
  String get storeStatusObserved;

  /// No description provided for @storeStatusLive.
  ///
  /// In pl, this message translates to:
  /// **'aktualne ceny'**
  String get storeStatusLive;

  /// No description provided for @obWhoTitle.
  ///
  /// In pl, this message translates to:
  /// **'Kto będzie jeść?'**
  String get obWhoTitle;

  /// No description provided for @obWhoDesc.
  ///
  /// In pl, this message translates to:
  /// **'Porcje możesz dopasować dla każdej osoby.'**
  String get obWhoDesc;

  /// No description provided for @adults.
  ///
  /// In pl, this message translates to:
  /// **'Dorośli'**
  String get adults;

  /// No description provided for @teens.
  ///
  /// In pl, this message translates to:
  /// **'Nastolatki'**
  String get teens;

  /// No description provided for @children.
  ///
  /// In pl, this message translates to:
  /// **'Dzieci'**
  String get children;

  /// No description provided for @portionSize.
  ///
  /// In pl, this message translates to:
  /// **'Porcja'**
  String get portionSize;

  /// No description provided for @portionHint.
  ///
  /// In pl, this message translates to:
  /// **'100% = standardowa porcja z przepisu. Dostosuj według apetytu — to nie jest norma medyczna.'**
  String get portionHint;

  /// No description provided for @memberName.
  ///
  /// In pl, this message translates to:
  /// **'Imię'**
  String get memberName;

  /// No description provided for @ageAdult.
  ///
  /// In pl, this message translates to:
  /// **'Dorosły'**
  String get ageAdult;

  /// No description provided for @ageTeen.
  ///
  /// In pl, this message translates to:
  /// **'Nastolatek'**
  String get ageTeen;

  /// No description provided for @ageChild.
  ///
  /// In pl, this message translates to:
  /// **'Dziecko'**
  String get ageChild;

  /// No description provided for @obMealsTitle.
  ///
  /// In pl, this message translates to:
  /// **'Które posiłki planujemy?'**
  String get obMealsTitle;

  /// No description provided for @obMealsDesc.
  ///
  /// In pl, this message translates to:
  /// **'Zaznacz dowolną liczbę.'**
  String get obMealsDesc;

  /// No description provided for @mealBreakfast.
  ///
  /// In pl, this message translates to:
  /// **'Śniadanie'**
  String get mealBreakfast;

  /// No description provided for @mealSecondBreakfast.
  ///
  /// In pl, this message translates to:
  /// **'Drugie śniadanie'**
  String get mealSecondBreakfast;

  /// No description provided for @mealLunch.
  ///
  /// In pl, this message translates to:
  /// **'Obiad'**
  String get mealLunch;

  /// No description provided for @mealAfternoonSnack.
  ///
  /// In pl, this message translates to:
  /// **'Podwieczorek'**
  String get mealAfternoonSnack;

  /// No description provided for @mealDinner.
  ///
  /// In pl, this message translates to:
  /// **'Kolacja'**
  String get mealDinner;

  /// No description provided for @mealSnack.
  ///
  /// In pl, this message translates to:
  /// **'Przekąska'**
  String get mealSnack;

  /// No description provided for @obDaysTitle.
  ///
  /// In pl, this message translates to:
  /// **'W które dni?'**
  String get obDaysTitle;

  /// No description provided for @obDaysDesc.
  ///
  /// In pl, this message translates to:
  /// **'Możesz gotować na zapas — np. w niedzielę na kilka dni.'**
  String get obDaysDesc;

  /// No description provided for @eatDaysLabel.
  ///
  /// In pl, this message translates to:
  /// **'Dni z menu'**
  String get eatDaysLabel;

  /// No description provided for @cookDaysLabel.
  ///
  /// In pl, this message translates to:
  /// **'Dni gotowania'**
  String get cookDaysLabel;

  /// No description provided for @dayMon.
  ///
  /// In pl, this message translates to:
  /// **'Pn'**
  String get dayMon;

  /// No description provided for @dayTue.
  ///
  /// In pl, this message translates to:
  /// **'Wt'**
  String get dayTue;

  /// No description provided for @dayWed.
  ///
  /// In pl, this message translates to:
  /// **'Śr'**
  String get dayWed;

  /// No description provided for @dayThu.
  ///
  /// In pl, this message translates to:
  /// **'Cz'**
  String get dayThu;

  /// No description provided for @dayFri.
  ///
  /// In pl, this message translates to:
  /// **'Pt'**
  String get dayFri;

  /// No description provided for @daySat.
  ///
  /// In pl, this message translates to:
  /// **'So'**
  String get daySat;

  /// No description provided for @daySun.
  ///
  /// In pl, this message translates to:
  /// **'Nd'**
  String get daySun;

  /// No description provided for @obKitchenTitle.
  ///
  /// In pl, this message translates to:
  /// **'Twoja kuchnia'**
  String get obKitchenTitle;

  /// No description provided for @obKitchenDesc.
  ///
  /// In pl, this message translates to:
  /// **'Pokażemy tylko przepisy, które da się przygotować.'**
  String get obKitchenDesc;

  /// No description provided for @obDietTitle.
  ///
  /// In pl, this message translates to:
  /// **'Sposób odżywiania'**
  String get obDietTitle;

  /// No description provided for @obDietDesc.
  ///
  /// In pl, this message translates to:
  /// **'Dieta ścisła to twarde ograniczenie. Preferencje wpływają tylko na wybór.'**
  String get obDietDesc;

  /// No description provided for @strictLabel.
  ///
  /// In pl, this message translates to:
  /// **'ścisła'**
  String get strictLabel;

  /// No description provided for @dietNone.
  ///
  /// In pl, this message translates to:
  /// **'Bez ograniczeń'**
  String get dietNone;

  /// No description provided for @dietVegetarian.
  ///
  /// In pl, this message translates to:
  /// **'Wegetariańska'**
  String get dietVegetarian;

  /// No description provided for @dietVegan.
  ///
  /// In pl, this message translates to:
  /// **'Wegańska'**
  String get dietVegan;

  /// No description provided for @dietPescetarian.
  ///
  /// In pl, this message translates to:
  /// **'Peskatariańska'**
  String get dietPescetarian;

  /// No description provided for @dietKeto.
  ///
  /// In pl, this message translates to:
  /// **'Keto'**
  String get dietKeto;

  /// No description provided for @dietLowCarb.
  ///
  /// In pl, this message translates to:
  /// **'Niskowęglowodanowa'**
  String get dietLowCarb;

  /// No description provided for @dietHighProtein.
  ///
  /// In pl, this message translates to:
  /// **'Wysokobiałkowa'**
  String get dietHighProtein;

  /// No description provided for @dietMediterranean.
  ///
  /// In pl, this message translates to:
  /// **'Śródziemnomorska'**
  String get dietMediterranean;

  /// No description provided for @dietFasting.
  ///
  /// In pl, this message translates to:
  /// **'Postna'**
  String get dietFasting;

  /// No description provided for @dietHome.
  ///
  /// In pl, this message translates to:
  /// **'Kuchnia domowa'**
  String get dietHome;

  /// No description provided for @dietLactoseFree.
  ///
  /// In pl, this message translates to:
  /// **'Bez laktozy'**
  String get dietLactoseFree;

  /// No description provided for @dietGlutenFree.
  ///
  /// In pl, this message translates to:
  /// **'Bez glutenu'**
  String get dietGlutenFree;

  /// No description provided for @dietCustom.
  ///
  /// In pl, this message translates to:
  /// **'Indywidualna'**
  String get dietCustom;

  /// No description provided for @obStyleTitle.
  ///
  /// In pl, this message translates to:
  /// **'Styl gotowania'**
  String get obStyleTitle;

  /// No description provided for @obStyleDesc.
  ///
  /// In pl, this message translates to:
  /// **'Limity czasu wykluczają dłuższe przepisy.'**
  String get obStyleDesc;

  /// No description provided for @styleQuick.
  ///
  /// In pl, this message translates to:
  /// **'Szybko i prosto'**
  String get styleQuick;

  /// No description provided for @styleUnder15.
  ///
  /// In pl, this message translates to:
  /// **'Do 15 minut'**
  String get styleUnder15;

  /// No description provided for @styleUnder30.
  ///
  /// In pl, this message translates to:
  /// **'Do 30 minut'**
  String get styleUnder30;

  /// No description provided for @styleUnder60.
  ///
  /// In pl, this message translates to:
  /// **'Do 60 minut'**
  String get styleUnder60;

  /// No description provided for @styleOnePan.
  ///
  /// In pl, this message translates to:
  /// **'Jedna patelnia'**
  String get styleOnePan;

  /// No description provided for @styleMinimalDishes.
  ///
  /// In pl, this message translates to:
  /// **'Mało zmywania'**
  String get styleMinimalDishes;

  /// No description provided for @styleBatchCooking.
  ///
  /// In pl, this message translates to:
  /// **'Gotowanie na zapas'**
  String get styleBatchCooking;

  /// No description provided for @styleFamily.
  ///
  /// In pl, this message translates to:
  /// **'Dania rodzinne'**
  String get styleFamily;

  /// No description provided for @styleClassic.
  ///
  /// In pl, this message translates to:
  /// **'Domowa klasyka'**
  String get styleClassic;

  /// No description provided for @styleMoreVeg.
  ///
  /// In pl, this message translates to:
  /// **'Więcej warzyw'**
  String get styleMoreVeg;

  /// No description provided for @styleMoreFiber.
  ///
  /// In pl, this message translates to:
  /// **'Więcej błonnika'**
  String get styleMoreFiber;

  /// No description provided for @styleRestaurant.
  ///
  /// In pl, this message translates to:
  /// **'Jak w restauracji'**
  String get styleRestaurant;

  /// No description provided for @styleTakeaway.
  ///
  /// In pl, this message translates to:
  /// **'Jak z dostawy'**
  String get styleTakeaway;

  /// No description provided for @styleBudget.
  ///
  /// In pl, this message translates to:
  /// **'Maksymalnie tanio'**
  String get styleBudget;

  /// No description provided for @obCaloriesTitle.
  ///
  /// In pl, this message translates to:
  /// **'Kalorie i makroskładniki'**
  String get obCaloriesTitle;

  /// No description provided for @obCaloriesDesc.
  ///
  /// In pl, this message translates to:
  /// **'Obliczenia są przybliżone i nie zastępują porady dietetyka.'**
  String get obCaloriesDesc;

  /// No description provided for @calNone.
  ///
  /// In pl, this message translates to:
  /// **'Bez liczenia kalorii'**
  String get calNone;

  /// No description provided for @calManual.
  ///
  /// In pl, this message translates to:
  /// **'Podam własne cele'**
  String get calManual;

  /// No description provided for @calEstimate.
  ///
  /// In pl, this message translates to:
  /// **'Oblicz orientacyjnie'**
  String get calEstimate;

  /// No description provided for @kcal.
  ///
  /// In pl, this message translates to:
  /// **'kcal'**
  String get kcal;

  /// No description provided for @protein.
  ///
  /// In pl, this message translates to:
  /// **'Białko'**
  String get protein;

  /// No description provided for @fat.
  ///
  /// In pl, this message translates to:
  /// **'Tłuszcz'**
  String get fat;

  /// No description provided for @carbs.
  ///
  /// In pl, this message translates to:
  /// **'Węglowodany'**
  String get carbs;

  /// No description provided for @fiber.
  ///
  /// In pl, this message translates to:
  /// **'Błonnik'**
  String get fiber;

  /// No description provided for @goalMaintain.
  ///
  /// In pl, this message translates to:
  /// **'Utrzymanie wagi'**
  String get goalMaintain;

  /// No description provided for @goalGain.
  ///
  /// In pl, this message translates to:
  /// **'Przyrost masy'**
  String get goalGain;

  /// No description provided for @goalLose.
  ///
  /// In pl, this message translates to:
  /// **'Redukcja'**
  String get goalLose;

  /// No description provided for @estimateDisclaimer.
  ///
  /// In pl, this message translates to:
  /// **'Wzór Mifflina–St Jeora × aktywność. Tylko dla dorosłych; nie stosujemy celów redukcji wobec dzieci.'**
  String get estimateDisclaimer;

  /// No description provided for @sexMale.
  ///
  /// In pl, this message translates to:
  /// **'Mężczyzna'**
  String get sexMale;

  /// No description provided for @sexFemale.
  ///
  /// In pl, this message translates to:
  /// **'Kobieta'**
  String get sexFemale;

  /// No description provided for @ageLabel.
  ///
  /// In pl, this message translates to:
  /// **'Wiek'**
  String get ageLabel;

  /// No description provided for @weightKg.
  ///
  /// In pl, this message translates to:
  /// **'Waga (kg)'**
  String get weightKg;

  /// No description provided for @heightCm.
  ///
  /// In pl, this message translates to:
  /// **'Wzrost (cm)'**
  String get heightCm;

  /// No description provided for @activityLabel.
  ///
  /// In pl, this message translates to:
  /// **'Aktywność'**
  String get activityLabel;

  /// No description provided for @activitySedentary.
  ///
  /// In pl, this message translates to:
  /// **'Siedząca'**
  String get activitySedentary;

  /// No description provided for @activityLight.
  ///
  /// In pl, this message translates to:
  /// **'Lekka'**
  String get activityLight;

  /// No description provided for @activityModerate.
  ///
  /// In pl, this message translates to:
  /// **'Umiarkowana'**
  String get activityModerate;

  /// No description provided for @activityActive.
  ///
  /// In pl, this message translates to:
  /// **'Wysoka'**
  String get activityActive;

  /// No description provided for @calculate.
  ///
  /// In pl, this message translates to:
  /// **'Oblicz'**
  String get calculate;

  /// No description provided for @obAllergyTitle.
  ///
  /// In pl, this message translates to:
  /// **'Alergie'**
  String get obAllergyTitle;

  /// No description provided for @obAllergyDesc.
  ///
  /// In pl, this message translates to:
  /// **'Alergeny są bezwzględnie wykluczane z menu.'**
  String get obAllergyDesc;

  /// No description provided for @avoidTraces.
  ///
  /// In pl, this message translates to:
  /// **'Wykluczaj też „może zawierać”'**
  String get avoidTraces;

  /// No description provided for @customAllergen.
  ///
  /// In pl, this message translates to:
  /// **'Inny alergen (wpisz)'**
  String get customAllergen;

  /// No description provided for @consentHealthTitle.
  ///
  /// In pl, this message translates to:
  /// **'Zgoda na przetwarzanie danych o alergiach'**
  String get consentHealthTitle;

  /// No description provided for @consentHealthBody.
  ///
  /// In pl, this message translates to:
  /// **'Dane o alergiach to dane wrażliwe. Używamy ich wyłącznie do układania menu i nie przekazujemy ich podmiotom trzecim. Zgodę możesz wycofać w profilu — dane zostaną wtedy usunięte.'**
  String get consentHealthBody;

  /// No description provided for @consentAgree.
  ///
  /// In pl, this message translates to:
  /// **'Wyrażam zgodę'**
  String get consentAgree;

  /// No description provided for @obDislikeTitle.
  ///
  /// In pl, this message translates to:
  /// **'Czego nie lubisz?'**
  String get obDislikeTitle;

  /// No description provided for @obDislikeDesc.
  ///
  /// In pl, this message translates to:
  /// **'Te produkty nie pojawią się w menu.'**
  String get obDislikeDesc;

  /// No description provided for @noSpicy.
  ///
  /// In pl, this message translates to:
  /// **'Ostre potrawy'**
  String get noSpicy;

  /// No description provided for @obPantryTitle.
  ///
  /// In pl, this message translates to:
  /// **'Co masz już w domu?'**
  String get obPantryTitle;

  /// No description provided for @obPantryDesc.
  ///
  /// In pl, this message translates to:
  /// **'Wykorzystamy zapasy, zwłaszcza te z krótkim terminem.'**
  String get obPantryDesc;

  /// No description provided for @quantityUnknown.
  ///
  /// In pl, this message translates to:
  /// **'Ilość nieznana'**
  String get quantityUnknown;

  /// No description provided for @expiresOn.
  ///
  /// In pl, this message translates to:
  /// **'Termin ważności'**
  String get expiresOn;

  /// No description provided for @obLoyaltyTitle.
  ///
  /// In pl, this message translates to:
  /// **'Karty lojalnościowe'**
  String get obLoyaltyTitle;

  /// No description provided for @obLoyaltyDesc.
  ///
  /// In pl, this message translates to:
  /// **'Nie pytamy o hasła. Zaznacz tylko, z których programów korzystasz.'**
  String get obLoyaltyDesc;

  /// No description provided for @activatesCoupons.
  ///
  /// In pl, this message translates to:
  /// **'Aktywuję kupony w aplikacji'**
  String get activatesCoupons;

  /// No description provided for @obBudgetTitle.
  ///
  /// In pl, this message translates to:
  /// **'Twój budżet'**
  String get obBudgetTitle;

  /// No description provided for @obBudgetDesc.
  ///
  /// In pl, this message translates to:
  /// **'Nie przekroczymy go bez Twojej zgody.'**
  String get obBudgetDesc;

  /// No description provided for @budgetAmount.
  ///
  /// In pl, this message translates to:
  /// **'Kwota (zł)'**
  String get budgetAmount;

  /// No description provided for @periodDay.
  ///
  /// In pl, this message translates to:
  /// **'Dzień'**
  String get periodDay;

  /// No description provided for @periodWeek.
  ///
  /// In pl, this message translates to:
  /// **'Tydzień'**
  String get periodWeek;

  /// No description provided for @periodTwoWeeks.
  ///
  /// In pl, this message translates to:
  /// **'2 tygodnie'**
  String get periodTwoWeeks;

  /// No description provided for @periodMonth.
  ///
  /// In pl, this message translates to:
  /// **'Miesiąc'**
  String get periodMonth;

  /// No description provided for @allowOverBudget.
  ///
  /// In pl, this message translates to:
  /// **'Pozwól przekroczyć budżet'**
  String get allowOverBudget;

  /// No description provided for @obGenerateTitle.
  ///
  /// In pl, this message translates to:
  /// **'Wszystko gotowe!'**
  String get obGenerateTitle;

  /// No description provided for @obGenerateDesc.
  ///
  /// In pl, this message translates to:
  /// **'Ułożymy menu i listę zakupów na podstawie Twoich ustawień.'**
  String get obGenerateDesc;

  /// No description provided for @generatePlan.
  ///
  /// In pl, this message translates to:
  /// **'Ułóż menu'**
  String get generatePlan;

  /// No description provided for @generatingTitle.
  ///
  /// In pl, this message translates to:
  /// **'Układamy Twój plan'**
  String get generatingTitle;

  /// No description provided for @generatingInProgress.
  ///
  /// In pl, this message translates to:
  /// **'Trwa obliczanie — to zwykle kilka sekund.'**
  String get generatingInProgress;

  /// No description provided for @generationDone.
  ///
  /// In pl, this message translates to:
  /// **'Gotowe. Tak przebiegło układanie planu:'**
  String get generationDone;

  /// No description provided for @stage_fetch_offers.
  ///
  /// In pl, this message translates to:
  /// **'Pobranie aktualnych ofert'**
  String get stage_fetch_offers;

  /// No description provided for @stage_check_pantry.
  ///
  /// In pl, this message translates to:
  /// **'Sprawdzenie zapasów'**
  String get stage_check_pantry;

  /// No description provided for @stage_filter_recipes.
  ///
  /// In pl, this message translates to:
  /// **'Filtrowanie przepisów'**
  String get stage_filter_recipes;

  /// No description provided for @stage_optimize_menu_and_basket.
  ///
  /// In pl, this message translates to:
  /// **'Układanie menu i optymalizacja koszyka'**
  String get stage_optimize_menu_and_basket;

  /// No description provided for @stage_calculate_packages.
  ///
  /// In pl, this message translates to:
  /// **'Wyliczenie kosztu opakowań'**
  String get stage_calculate_packages;

  /// No description provided for @stage_verify_constraints.
  ///
  /// In pl, this message translates to:
  /// **'Sprawdzenie ograniczeń'**
  String get stage_verify_constraints;

  /// No description provided for @stage_build_shopping_list.
  ///
  /// In pl, this message translates to:
  /// **'Utworzenie listy zakupów'**
  String get stage_build_shopping_list;

  /// No description provided for @stage_load_offers.
  ///
  /// In pl, this message translates to:
  /// **'Wczytanie zapisanych cen'**
  String get stage_load_offers;

  /// No description provided for @seePlan.
  ///
  /// In pl, this message translates to:
  /// **'Zobacz menu'**
  String get seePlan;

  /// No description provided for @weekOf.
  ///
  /// In pl, this message translates to:
  /// **'Tydzień od {date}'**
  String weekOf(String date);

  /// No description provided for @budgetLabel.
  ///
  /// In pl, this message translates to:
  /// **'Budżet'**
  String get budgetLabel;

  /// No description provided for @basketCost.
  ///
  /// In pl, this message translates to:
  /// **'Koszyk'**
  String get basketCost;

  /// No description provided for @budgetLeft.
  ///
  /// In pl, this message translates to:
  /// **'Zostaje'**
  String get budgetLeft;

  /// No description provided for @overBudget.
  ///
  /// In pl, this message translates to:
  /// **'Ponad budżet'**
  String get overBudget;

  /// No description provided for @promoSavings.
  ///
  /// In pl, this message translates to:
  /// **'Oszczędność na promocjach'**
  String get promoSavings;

  /// No description provided for @pricesAsOf.
  ///
  /// In pl, this message translates to:
  /// **'Ceny z {date}'**
  String pricesAsOf(String date);

  /// No description provided for @priceCoverage.
  ///
  /// In pl, this message translates to:
  /// **'{pct}% cen potwierdzonych'**
  String priceCoverage(String pct);

  /// No description provided for @itemsToBuy.
  ///
  /// In pl, this message translates to:
  /// **'{count} produktów do kupienia'**
  String itemsToBuy(String count);

  /// No description provided for @goToShopping.
  ///
  /// In pl, this message translates to:
  /// **'Lista zakupów'**
  String get goToShopping;

  /// No description provided for @usedCost.
  ///
  /// In pl, this message translates to:
  /// **'Zużyte składniki'**
  String get usedCost;

  /// No description provided for @leftoverValue.
  ///
  /// In pl, this message translates to:
  /// **'Zostanie w zapasach'**
  String get leftoverValue;

  /// No description provided for @perPortion.
  ///
  /// In pl, this message translates to:
  /// **'{price} / porcja'**
  String perPortion(String price);

  /// No description provided for @portionsCount.
  ///
  /// In pl, this message translates to:
  /// **'{count} porcji'**
  String portionsCount(String count);

  /// No description provided for @minutesShort.
  ///
  /// In pl, this message translates to:
  /// **'{min} min'**
  String minutesShort(String min);

  /// No description provided for @replace.
  ///
  /// In pl, this message translates to:
  /// **'Zamień'**
  String get replace;

  /// No description provided for @markCooked.
  ///
  /// In pl, this message translates to:
  /// **'Ugotowane'**
  String get markCooked;

  /// No description provided for @noPlanTitle.
  ///
  /// In pl, this message translates to:
  /// **'Nie masz jeszcze menu'**
  String get noPlanTitle;

  /// No description provided for @noPlanDesc.
  ///
  /// In pl, this message translates to:
  /// **'Ułóż plan na ten tydzień jednym przyciskiem.'**
  String get noPlanDesc;

  /// No description provided for @regenerate.
  ///
  /// In pl, this message translates to:
  /// **'Ułóż od nowa'**
  String get regenerate;

  /// No description provided for @alternativesTitle.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz inne danie'**
  String get alternativesTitle;

  /// No description provided for @autoPick.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz za mnie'**
  String get autoPick;

  /// No description provided for @preparedAhead.
  ///
  /// In pl, this message translates to:
  /// **'Przygotowane {days} dni wcześniej'**
  String preparedAhead(String days);

  /// No description provided for @freezeNote.
  ///
  /// In pl, this message translates to:
  /// **'Zamroź porcję'**
  String get freezeNote;

  /// No description provided for @usingAlternative.
  ///
  /// In pl, this message translates to:
  /// **'Wersja na: {name}'**
  String usingAlternative(String name);

  /// No description provided for @changePortions.
  ///
  /// In pl, this message translates to:
  /// **'Liczba porcji'**
  String get changePortions;

  /// No description provided for @errBudgetTooLow.
  ///
  /// In pl, this message translates to:
  /// **'Budżet jest za niski. Minimalny koszt to ok. {min}.'**
  String errBudgetTooLow(String min);

  /// No description provided for @errNoRecipes.
  ///
  /// In pl, this message translates to:
  /// **'Żaden przepis nie spełnia Twoich ograniczeń dla niektórych posiłków.'**
  String get errNoRecipes;

  /// No description provided for @errNoPriceData.
  ///
  /// In pl, this message translates to:
  /// **'Wybrane sklepy nie mają jeszcze danych o cenach.'**
  String get errNoPriceData;

  /// No description provided for @errStoreLimit.
  ///
  /// In pl, this message translates to:
  /// **'Nie wszystkie produkty są dostępne w wybranej liczbie sklepów.'**
  String get errStoreLimit;

  /// No description provided for @allergenNeverRelaxed.
  ///
  /// In pl, this message translates to:
  /// **'Ograniczeń alergenowych nigdy nie łagodzimy.'**
  String get allergenNeverRelaxed;

  /// No description provided for @modeLabel.
  ///
  /// In pl, this message translates to:
  /// **'Tryb planowania'**
  String get modeLabel;

  /// No description provided for @modeCheapest.
  ///
  /// In pl, this message translates to:
  /// **'Maksymalna oszczędność'**
  String get modeCheapest;

  /// No description provided for @modeBalanced.
  ///
  /// In pl, this message translates to:
  /// **'Zbilansowane odżywianie'**
  String get modeBalanced;

  /// No description provided for @modeVariety.
  ///
  /// In pl, this message translates to:
  /// **'Maksymalna różnorodność'**
  String get modeVariety;

  /// No description provided for @modeMinTime.
  ///
  /// In pl, this message translates to:
  /// **'Najmniej czasu'**
  String get modeMinTime;

  /// No description provided for @modePantry.
  ///
  /// In pl, this message translates to:
  /// **'Wykorzystaj zapasy'**
  String get modePantry;

  /// No description provided for @modeSingleStore.
  ///
  /// In pl, this message translates to:
  /// **'Wszystko w jednym sklepie'**
  String get modeSingleStore;

  /// No description provided for @modeMultiStore.
  ///
  /// In pl, this message translates to:
  /// **'Najlepszy koszyk z kilku sklepów'**
  String get modeMultiStore;

  /// No description provided for @ingredients.
  ///
  /// In pl, this message translates to:
  /// **'Składniki'**
  String get ingredients;

  /// No description provided for @steps.
  ///
  /// In pl, this message translates to:
  /// **'Przygotowanie'**
  String get steps;

  /// No description provided for @servings.
  ///
  /// In pl, this message translates to:
  /// **'Porcje'**
  String get servings;

  /// No description provided for @prepTime.
  ///
  /// In pl, this message translates to:
  /// **'Przygotowanie'**
  String get prepTime;

  /// No description provided for @cookTime.
  ///
  /// In pl, this message translates to:
  /// **'Gotowanie'**
  String get cookTime;

  /// No description provided for @difficulty.
  ///
  /// In pl, this message translates to:
  /// **'Trudność'**
  String get difficulty;

  /// No description provided for @nutritionPerServing.
  ///
  /// In pl, this message translates to:
  /// **'Na porcję'**
  String get nutritionPerServing;

  /// No description provided for @costIngredients.
  ///
  /// In pl, this message translates to:
  /// **'Koszt zużytych składników'**
  String get costIngredients;

  /// No description provided for @costPackages.
  ///
  /// In pl, this message translates to:
  /// **'Koszt opakowań'**
  String get costPackages;

  /// No description provided for @costPerServing.
  ///
  /// In pl, this message translates to:
  /// **'Koszt porcji'**
  String get costPerServing;

  /// No description provided for @equipment.
  ///
  /// In pl, this message translates to:
  /// **'Sprzęt'**
  String get equipment;

  /// No description provided for @allergens.
  ///
  /// In pl, this message translates to:
  /// **'Alergeny'**
  String get allergens;

  /// No description provided for @mayContain.
  ///
  /// In pl, this message translates to:
  /// **'może zawierać'**
  String get mayContain;

  /// No description provided for @storage.
  ///
  /// In pl, this message translates to:
  /// **'Przechowywanie'**
  String get storage;

  /// No description provided for @substitutions.
  ///
  /// In pl, this message translates to:
  /// **'Zamienniki'**
  String get substitutions;

  /// No description provided for @favorite.
  ///
  /// In pl, this message translates to:
  /// **'Ulubione'**
  String get favorite;

  /// No description provided for @share.
  ///
  /// In pl, this message translates to:
  /// **'Udostępnij'**
  String get share;

  /// No description provided for @rate.
  ///
  /// In pl, this message translates to:
  /// **'Oceń'**
  String get rate;

  /// No description provided for @startCooking.
  ///
  /// In pl, this message translates to:
  /// **'Tryb gotowania'**
  String get startCooking;

  /// No description provided for @stepOf.
  ///
  /// In pl, this message translates to:
  /// **'Krok {step} / {total}'**
  String stepOf(String step, String total);

  /// No description provided for @startTimer.
  ///
  /// In pl, this message translates to:
  /// **'Minutnik {min} min'**
  String startTimer(String min);

  /// No description provided for @timerDone.
  ///
  /// In pl, this message translates to:
  /// **'Czas minął!'**
  String get timerDone;

  /// No description provided for @keepScreenOn.
  ///
  /// In pl, this message translates to:
  /// **'Ekran nie wygaśnie'**
  String get keepScreenOn;

  /// No description provided for @forThisStep.
  ///
  /// In pl, this message translates to:
  /// **'W tym kroku'**
  String get forThisStep;

  /// No description provided for @optional.
  ///
  /// In pl, this message translates to:
  /// **'opcjonalnie'**
  String get optional;

  /// No description provided for @droppedForYou.
  ///
  /// In pl, this message translates to:
  /// **'pominięte (Twoje ograniczenia)'**
  String get droppedForYou;

  /// No description provided for @notEligible.
  ///
  /// In pl, this message translates to:
  /// **'Nie pasuje do Twoich ograniczeń'**
  String get notEligible;

  /// No description provided for @next.
  ///
  /// In pl, this message translates to:
  /// **'Dalej'**
  String get next;

  /// No description provided for @previous.
  ///
  /// In pl, this message translates to:
  /// **'Wstecz'**
  String get previous;

  /// No description provided for @finish.
  ///
  /// In pl, this message translates to:
  /// **'Zakończ'**
  String get finish;

  /// No description provided for @recipesTitle.
  ///
  /// In pl, this message translates to:
  /// **'Przepisy'**
  String get recipesTitle;

  /// No description provided for @shoppingTitle.
  ///
  /// In pl, this message translates to:
  /// **'Lista zakupów'**
  String get shoppingTitle;

  /// No description provided for @byStore.
  ///
  /// In pl, this message translates to:
  /// **'Sklepy'**
  String get byStore;

  /// No description provided for @byCategory.
  ///
  /// In pl, this message translates to:
  /// **'Kategorie'**
  String get byCategory;

  /// No description provided for @remaining.
  ///
  /// In pl, this message translates to:
  /// **'Pozostało'**
  String get remaining;

  /// No description provided for @total.
  ///
  /// In pl, this message translates to:
  /// **'Razem'**
  String get total;

  /// No description provided for @savings.
  ///
  /// In pl, this message translates to:
  /// **'Oszczędzasz'**
  String get savings;

  /// No description provided for @addItem.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj produkt'**
  String get addItem;

  /// No description provided for @itemName.
  ///
  /// In pl, this message translates to:
  /// **'Nazwa produktu'**
  String get itemName;

  /// No description provided for @toPantry.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj kupione do zapasów'**
  String get toPantry;

  /// No description provided for @addedToPantry.
  ///
  /// In pl, this message translates to:
  /// **'Dodano {count} produktów do zapasów'**
  String addedToPantry(String count);

  /// No description provided for @exportList.
  ///
  /// In pl, this message translates to:
  /// **'Eksportuj / udostępnij'**
  String get exportList;

  /// No description provided for @copiedToClipboard.
  ///
  /// In pl, this message translates to:
  /// **'Skopiowano do schowka'**
  String get copiedToClipboard;

  /// No description provided for @promoUntil.
  ///
  /// In pl, this message translates to:
  /// **'do {date}'**
  String promoUntil(String date);

  /// No description provided for @pantryUnknownNote.
  ///
  /// In pl, this message translates to:
  /// **'Masz to w domu (ilość nieznana) — sprawdź przed zakupem'**
  String get pantryUnknownNote;

  /// No description provided for @emptyShopping.
  ///
  /// In pl, this message translates to:
  /// **'Lista jest pusta. Ułóż menu, aby ją utworzyć.'**
  String get emptyShopping;

  /// No description provided for @syncPending.
  ///
  /// In pl, this message translates to:
  /// **'{count} zmian czeka na synchronizację'**
  String syncPending(String count);

  /// No description provided for @compareStores.
  ///
  /// In pl, this message translates to:
  /// **'Porównaj sklepy'**
  String get compareStores;

  /// No description provided for @cheapestComplete.
  ///
  /// In pl, this message translates to:
  /// **'Najtańszy pełny koszyk'**
  String get cheapestComplete;

  /// No description provided for @incompleteBasket.
  ///
  /// In pl, this message translates to:
  /// **'Niepełny koszyk'**
  String get incompleteBasket;

  /// No description provided for @missingItems.
  ///
  /// In pl, this message translates to:
  /// **'Brakuje {count}'**
  String missingItems(String count);

  /// No description provided for @splitTwoStores.
  ///
  /// In pl, this message translates to:
  /// **'Najlepszy podział na 2 sklepy'**
  String get splitTwoStores;

  /// No description provided for @packagesShort.
  ///
  /// In pl, this message translates to:
  /// **'{count} × {size}'**
  String packagesShort(String count, String size);

  /// No description provided for @needed.
  ///
  /// In pl, this message translates to:
  /// **'potrzeba {qty}'**
  String needed(String qty);

  /// No description provided for @pantryTitle.
  ///
  /// In pl, this message translates to:
  /// **'Wirtualna lodówka'**
  String get pantryTitle;

  /// No description provided for @storageFridge.
  ///
  /// In pl, this message translates to:
  /// **'Lodówka'**
  String get storageFridge;

  /// No description provided for @storageFreezer.
  ///
  /// In pl, this message translates to:
  /// **'Zamrażarka'**
  String get storageFreezer;

  /// No description provided for @storageCupboard.
  ///
  /// In pl, this message translates to:
  /// **'Szafka'**
  String get storageCupboard;

  /// No description provided for @addProduct.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj produkt'**
  String get addProduct;

  /// No description provided for @consume.
  ///
  /// In pl, this message translates to:
  /// **'Zużyj'**
  String get consume;

  /// No description provided for @discard.
  ///
  /// In pl, this message translates to:
  /// **'Wyrzuć'**
  String get discard;

  /// No description provided for @setQuantity.
  ///
  /// In pl, this message translates to:
  /// **'Ustaw ilość'**
  String get setQuantity;

  /// No description provided for @undo.
  ///
  /// In pl, this message translates to:
  /// **'Cofnij'**
  String get undo;

  /// No description provided for @expiresIn.
  ///
  /// In pl, this message translates to:
  /// **'{days} dni'**
  String expiresIn(String days);

  /// No description provided for @expired.
  ///
  /// In pl, this message translates to:
  /// **'Po terminie'**
  String get expired;

  /// No description provided for @expiringSoon.
  ///
  /// In pl, this message translates to:
  /// **'Kończy się termin'**
  String get expiringSoon;

  /// No description provided for @emptyPantry.
  ///
  /// In pl, this message translates to:
  /// **'Brak produktów. Dodaj to, co masz w domu.'**
  String get emptyPantry;

  /// No description provided for @quantity.
  ///
  /// In pl, this message translates to:
  /// **'Ilość'**
  String get quantity;

  /// No description provided for @unit.
  ///
  /// In pl, this message translates to:
  /// **'Jednostka'**
  String get unit;

  /// No description provided for @productSearch.
  ///
  /// In pl, this message translates to:
  /// **'Szukaj produktu (np. kurczak, ziemniaki)'**
  String get productSearch;

  /// No description provided for @history.
  ///
  /// In pl, this message translates to:
  /// **'Historia'**
  String get history;

  /// No description provided for @promotionsTitle.
  ///
  /// In pl, this message translates to:
  /// **'Promocje w Twoich sklepach'**
  String get promotionsTitle;

  /// No description provided for @requiresCard.
  ///
  /// In pl, this message translates to:
  /// **'Wymaga karty {name}'**
  String requiresCard(String name);

  /// No description provided for @requiresCoupon.
  ///
  /// In pl, this message translates to:
  /// **'Wymaga aktywacji kuponu'**
  String get requiresCoupon;

  /// No description provided for @reason_loyalty_required.
  ///
  /// In pl, this message translates to:
  /// **'Nie masz tej karty'**
  String get reason_loyalty_required;

  /// No description provided for @reason_coupon_not_activated.
  ///
  /// In pl, this message translates to:
  /// **'Kupon nieaktywowany'**
  String get reason_coupon_not_activated;

  /// No description provided for @reason_wrong_day.
  ///
  /// In pl, this message translates to:
  /// **'Obowiązuje w inne dni'**
  String get reason_wrong_day;

  /// No description provided for @reason_region.
  ///
  /// In pl, this message translates to:
  /// **'Promocja regionalna'**
  String get reason_region;

  /// No description provided for @reason_basket_threshold.
  ///
  /// In pl, this message translates to:
  /// **'Wymaga minimalnej wartości koszyka'**
  String get reason_basket_threshold;

  /// No description provided for @validUntil.
  ///
  /// In pl, this message translates to:
  /// **'Ważna do {date}'**
  String validUntil(String date);

  /// No description provided for @emptyPromotions.
  ///
  /// In pl, this message translates to:
  /// **'Brak aktualnych promocji w wybranych sklepach.'**
  String get emptyPromotions;

  /// No description provided for @regularPrice.
  ///
  /// In pl, this message translates to:
  /// **'Cena regularna {price}'**
  String regularPrice(String price);

  /// No description provided for @profileTitle.
  ///
  /// In pl, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// No description provided for @language.
  ///
  /// In pl, this message translates to:
  /// **'Język'**
  String get language;

  /// No description provided for @householdMembers.
  ///
  /// In pl, this message translates to:
  /// **'Domownicy i porcje'**
  String get householdMembers;

  /// No description provided for @dislikes.
  ///
  /// In pl, this message translates to:
  /// **'Nielubiane produkty'**
  String get dislikes;

  /// No description provided for @stores.
  ///
  /// In pl, this message translates to:
  /// **'Sklepy'**
  String get stores;

  /// No description provided for @loyalty.
  ///
  /// In pl, this message translates to:
  /// **'Karty lojalnościowe'**
  String get loyalty;

  /// No description provided for @nutritionGoals.
  ///
  /// In pl, this message translates to:
  /// **'Cele żywieniowe'**
  String get nutritionGoals;

  /// No description provided for @notifications.
  ///
  /// In pl, this message translates to:
  /// **'Powiadomienia'**
  String get notifications;

  /// No description provided for @favorites.
  ///
  /// In pl, this message translates to:
  /// **'Ulubione przepisy'**
  String get favorites;

  /// No description provided for @planHistory.
  ///
  /// In pl, this message translates to:
  /// **'Historia menu'**
  String get planHistory;

  /// No description provided for @exportData.
  ///
  /// In pl, this message translates to:
  /// **'Eksportuj moje dane'**
  String get exportData;

  /// No description provided for @deleteAccount.
  ///
  /// In pl, this message translates to:
  /// **'Usuń konto'**
  String get deleteAccount;

  /// No description provided for @deleteConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Na pewno? Usuniemy trwale konto i wszystkie dane gospodarstwa. Tej operacji nie można cofnąć.'**
  String get deleteConfirm;

  /// No description provided for @guestMode.
  ///
  /// In pl, this message translates to:
  /// **'Tryb gościa'**
  String get guestMode;

  /// No description provided for @upgradeAccount.
  ///
  /// In pl, this message translates to:
  /// **'Załóż konto (zachowasz dane)'**
  String get upgradeAccount;

  /// No description provided for @email.
  ///
  /// In pl, this message translates to:
  /// **'E-mail'**
  String get email;

  /// No description provided for @password.
  ///
  /// In pl, this message translates to:
  /// **'Hasło (min. 8 znaków)'**
  String get password;

  /// No description provided for @theme.
  ///
  /// In pl, this message translates to:
  /// **'Motyw'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In pl, this message translates to:
  /// **'Systemowy'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In pl, this message translates to:
  /// **'Jasny'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In pl, this message translates to:
  /// **'Ciemny'**
  String get themeDark;

  /// No description provided for @editSettings.
  ///
  /// In pl, this message translates to:
  /// **'Zmień ustawienia planowania'**
  String get editSettings;

  /// No description provided for @maxStores.
  ///
  /// In pl, this message translates to:
  /// **'Maks. liczba sklepów'**
  String get maxStores;

  /// No description provided for @family.
  ///
  /// In pl, this message translates to:
  /// **'Rodzina'**
  String get family;

  /// No description provided for @inviteCode.
  ///
  /// In pl, this message translates to:
  /// **'Kod zaproszenia: {code}'**
  String inviteCode(String code);

  /// No description provided for @joinHousehold.
  ///
  /// In pl, this message translates to:
  /// **'Dołącz do rodziny'**
  String get joinHousehold;

  /// No description provided for @withdrawConsent.
  ///
  /// In pl, this message translates to:
  /// **'Wycofaj zgodę na dane o alergiach'**
  String get withdrawConsent;

  /// No description provided for @privacyNote.
  ///
  /// In pl, this message translates to:
  /// **'Twoje dane są przetwarzane zgodnie z RODO. Nie przekazujemy danych o zdrowiu do zewnętrznych usług AI.'**
  String get privacyNote;

  /// No description provided for @quietHours.
  ///
  /// In pl, this message translates to:
  /// **'Cisza nocna {from}–{to}'**
  String quietHours(String from, String to);

  /// No description provided for @notifExpiry.
  ///
  /// In pl, this message translates to:
  /// **'Kończący się termin produktów'**
  String get notifExpiry;

  /// No description provided for @notifDeals.
  ///
  /// In pl, this message translates to:
  /// **'Nowe promocje na ulubione produkty'**
  String get notifDeals;

  /// No description provided for @notifPlan.
  ///
  /// In pl, this message translates to:
  /// **'Przypomnienie o menu na nowy tydzień'**
  String get notifPlan;

  /// No description provided for @notifShopping.
  ///
  /// In pl, this message translates to:
  /// **'Przypomnienie o zakupach'**
  String get notifShopping;

  /// No description provided for @dataSources.
  ///
  /// In pl, this message translates to:
  /// **'Źródła danych o cenach'**
  String get dataSources;

  /// No description provided for @observedOn.
  ///
  /// In pl, this message translates to:
  /// **'cena zaobserwowana {date}'**
  String observedOn(String date);

  /// No description provided for @openDataAttribution.
  ///
  /// In pl, this message translates to:
  /// **'Ceny obserwowane i dane o produktach: © współtwórcy Open Food Facts (Open Prices), licencja ODbL. Ceny orientacyjne — mogą być nieaktualne.'**
  String get openDataAttribution;

  /// No description provided for @enterPaidPrice.
  ///
  /// In pl, this message translates to:
  /// **'Ile zapłaciłeś?'**
  String get enterPaidPrice;

  /// No description provided for @paidForPackages.
  ///
  /// In pl, this message translates to:
  /// **'Razem za {count} opak. (zł)'**
  String paidForPackages(String count);

  /// No description provided for @paidOnPromo.
  ///
  /// In pl, this message translates to:
  /// **'To była cena promocyjna'**
  String get paidOnPromo;

  /// No description provided for @paidPromoHelp.
  ///
  /// In pl, this message translates to:
  /// **'Cenę promocyjną uwzględnimy tylko przez 7 dni.'**
  String get paidPromoHelp;

  /// No description provided for @storeLabel.
  ///
  /// In pl, this message translates to:
  /// **'Sklep'**
  String get storeLabel;

  /// No description provided for @myPriceSaved.
  ///
  /// In pl, this message translates to:
  /// **'Zapisano Twoją cenę — uwzględnimy ją w kolejnych planach.'**
  String get myPriceSaved;

  /// No description provided for @paidLabel.
  ///
  /// In pl, this message translates to:
  /// **'zapłacono {price}'**
  String paidLabel(String price);

  /// No description provided for @myPriceTag.
  ///
  /// In pl, this message translates to:
  /// **'Twoja cena z {date}'**
  String myPriceTag(String date);

  /// No description provided for @freshPrices.
  ///
  /// In pl, this message translates to:
  /// **'{pct}% koszyka potwierdzone w ciągu 14 dni'**
  String freshPrices(String pct);

  /// No description provided for @receiptScan.
  ///
  /// In pl, this message translates to:
  /// **'Skanuj paragon'**
  String get receiptScan;

  /// No description provided for @receiptTitle.
  ///
  /// In pl, this message translates to:
  /// **'Paragon'**
  String get receiptTitle;

  /// No description provided for @receiptHelp.
  ///
  /// In pl, this message translates to:
  /// **'Ceny z paragonu zapiszemy jako Twoje ceny — najpewniejsze źródło przy planowaniu. Zdjęcie jest rozpoznawane tylko na telefonie i nie jest nigdzie wysyłane ani zapisywane.'**
  String get receiptHelp;

  /// No description provided for @receiptHelpServer.
  ///
  /// In pl, this message translates to:
  /// **'Ceny z paragonu zapiszemy jako Twoje ceny. Zdjęcie jest wysyłane na serwer Dobry Koszyk tylko do rozpoznania tekstu i nie jest zapisywane; przed zapisaniem sprawdzisz każdą linię.'**
  String get receiptHelpServer;

  /// No description provided for @receiptTakePhoto.
  ///
  /// In pl, this message translates to:
  /// **'Zrób zdjęcie'**
  String get receiptTakePhoto;

  /// No description provided for @receiptFromGallery.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz z galerii'**
  String get receiptFromGallery;

  /// No description provided for @receiptPasteText.
  ///
  /// In pl, this message translates to:
  /// **'Wklej tekst paragonu'**
  String get receiptPasteText;

  /// No description provided for @receiptPasteHint.
  ///
  /// In pl, this message translates to:
  /// **'Np. e-paragon z aplikacji sklepu'**
  String get receiptPasteHint;

  /// No description provided for @receiptRecognize.
  ///
  /// In pl, this message translates to:
  /// **'Rozpoznaj'**
  String get receiptRecognize;

  /// No description provided for @receiptNoOcr.
  ///
  /// In pl, this message translates to:
  /// **'Rozpoznawanie zdjęć działa w aplikacji na Androida i iOS. Tutaj możesz wkleić tekst paragonu.'**
  String get receiptNoOcr;

  /// No description provided for @receiptOcrFailed.
  ///
  /// In pl, this message translates to:
  /// **'Nie udało się rozpoznać zdjęcia na tym telefonie. Możesz wkleić tekst paragonu poniżej.'**
  String get receiptOcrFailed;

  /// No description provided for @receiptNothingFound.
  ///
  /// In pl, this message translates to:
  /// **'Nie znaleziono pozycji. Zrób wyraźniejsze zdjęcie (cały paragon, prosto, dobre światło) albo wklej tekst.'**
  String get receiptNothingFound;

  /// No description provided for @receiptReviewHelp.
  ///
  /// In pl, this message translates to:
  /// **'Rozpoznawanie może się mylić. Sprawdź produkty, opakowania i ceny przed zapisaniem.'**
  String get receiptReviewHelp;

  /// No description provided for @receiptDate.
  ///
  /// In pl, this message translates to:
  /// **'Data zakupu'**
  String get receiptDate;

  /// No description provided for @receiptTotalOk.
  ///
  /// In pl, this message translates to:
  /// **'Suma pozycji zgadza się z paragonem ({total})'**
  String receiptTotalOk(String total);

  /// No description provided for @receiptTotalMismatch.
  ///
  /// In pl, this message translates to:
  /// **'Suma pozycji ({lines}) różni się od sumy na paragonie ({total}) — sprawdź, czy czegoś nie brakuje'**
  String receiptTotalMismatch(String lines, String total);

  /// No description provided for @receiptChooseProduct.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz produkt'**
  String get receiptChooseProduct;

  /// No description provided for @receiptNotAProduct.
  ///
  /// In pl, this message translates to:
  /// **'Nie rozpoznano — pominięte'**
  String get receiptNotAProduct;

  /// No description provided for @receiptSuggested.
  ///
  /// In pl, this message translates to:
  /// **'propozycja — sprawdź'**
  String get receiptSuggested;

  /// No description provided for @receiptSizeGuessed.
  ///
  /// In pl, this message translates to:
  /// **'Wielkość opakowania (lub cena za sztukę z wagi) oszacowana — sprawdź'**
  String get receiptSizeGuessed;

  /// No description provided for @receiptPackageSize.
  ///
  /// In pl, this message translates to:
  /// **'Wielkość opakowania'**
  String get receiptPackageSize;

  /// No description provided for @receiptPerPackage.
  ///
  /// In pl, this message translates to:
  /// **'{count} × {size} po {price}'**
  String receiptPerPackage(String count, String size, String price);

  /// No description provided for @receiptDiscount.
  ///
  /// In pl, this message translates to:
  /// **'rabat {amount}'**
  String receiptDiscount(String amount);

  /// No description provided for @receiptSave.
  ///
  /// In pl, this message translates to:
  /// **'Zapisz ceny ({count})'**
  String receiptSave(String count);

  /// No description provided for @receiptSaved.
  ///
  /// In pl, this message translates to:
  /// **'Zapisano ceny z paragonu: {count}. Uwzględnimy je w kolejnych planach.'**
  String receiptSaved(String count);

  /// No description provided for @receiptStoreUnknown.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz sklep'**
  String get receiptStoreUnknown;

  /// No description provided for @addPriceToggle.
  ///
  /// In pl, this message translates to:
  /// **'Podaj cenę'**
  String get addPriceToggle;

  /// No description provided for @priceForQuantity.
  ///
  /// In pl, this message translates to:
  /// **'Cena za tę ilość (zł)'**
  String get priceForQuantity;

  /// No description provided for @priceNeedsQuantity.
  ///
  /// In pl, this message translates to:
  /// **'Podaj ilość — cena dotyczy tej ilości.'**
  String get priceNeedsQuantity;

  /// No description provided for @storeOther.
  ///
  /// In pl, this message translates to:
  /// **'Inny sklep…'**
  String get storeOther;

  /// No description provided for @storeOtherName.
  ///
  /// In pl, this message translates to:
  /// **'Nazwa sklepu'**
  String get storeOtherName;

  /// No description provided for @storesNearby.
  ///
  /// In pl, this message translates to:
  /// **'Sklepy w pobliżu'**
  String get storesNearby;

  /// No description provided for @storesNearbyHelp.
  ///
  /// In pl, this message translates to:
  /// **'Lokalizacja jest zaokrąglana do ok. 1 km, wysyłana tylko do Twojego serwera i nie jest zapisywana. Dane sklepów: © OpenStreetMap (ODbL).'**
  String get storesNearbyHelp;

  /// No description provided for @storesNearbyFailed.
  ///
  /// In pl, this message translates to:
  /// **'Nie udało się pobrać sklepów w pobliżu (potrzebny internet i serwer).'**
  String get storesNearbyFailed;

  /// No description provided for @storesNearbyNone.
  ///
  /// In pl, this message translates to:
  /// **'Brak sklepów w promieniu 1,5 km.'**
  String get storesNearbyNone;

  /// No description provided for @locationDenied.
  ///
  /// In pl, this message translates to:
  /// **'Brak dostępu do lokalizacji. Wybierz sklep z listy.'**
  String get locationDenied;

  /// No description provided for @priceDiscounted.
  ///
  /// In pl, this message translates to:
  /// **'Cena promocyjna'**
  String get priceDiscounted;

  /// No description provided for @regularPriceOptional.
  ///
  /// In pl, this message translates to:
  /// **'Cena regularna, jeśli znasz (zł)'**
  String get regularPriceOptional;

  /// No description provided for @withLoyaltyCard.
  ///
  /// In pl, this message translates to:
  /// **'Z kartą lojalnościową'**
  String get withLoyaltyCard;

  /// No description provided for @shareTitle.
  ///
  /// In pl, this message translates to:
  /// **'Udostępniaj ceny (anonimowo)'**
  String get shareTitle;

  /// No description provided for @shareHelp.
  ///
  /// In pl, this message translates to:
  /// **'Na serwer trafia tylko produkt, sklep, cena i data — bez konta, imienia i lokalizacji, więc cen nie da się powiązać z Tobą. Ceny potwierdzone przez kilka osób trafią do wszystkich użytkowników. Wyłączenie zatrzymuje dalsze wysyłanie.'**
  String get shareHelp;

  /// No description provided for @shareAskTitle.
  ///
  /// In pl, this message translates to:
  /// **'Pomóc innym z cenami?'**
  String get shareAskTitle;

  /// No description provided for @shareAskBody.
  ///
  /// In pl, this message translates to:
  /// **'Możemy anonimowo wysyłać Twoje ceny na serwer, żeby uściślić ceny dla wszystkich. Wysyłamy tylko produkt, sklep, cenę i datę. Zmienisz to w profilu.'**
  String get shareAskBody;

  /// No description provided for @shareYes.
  ///
  /// In pl, this message translates to:
  /// **'Udostępniaj'**
  String get shareYes;

  /// No description provided for @shareNo.
  ///
  /// In pl, this message translates to:
  /// **'Nie teraz'**
  String get shareNo;

  /// No description provided for @sharePending.
  ///
  /// In pl, this message translates to:
  /// **'Czeka na wysłanie: {count}'**
  String sharePending(String count);

  /// No description provided for @priceSavedShort.
  ///
  /// In pl, this message translates to:
  /// **'Zapisano z ceną.'**
  String get priceSavedShort;

  /// No description provided for @syncTitle.
  ///
  /// In pl, this message translates to:
  /// **'Kopia i synchronizacja (Google Drive)'**
  String get syncTitle;

  /// No description provided for @syncHelp.
  ///
  /// In pl, this message translates to:
  /// **'Twoje dane (profil — w tym alergie i dieta — plany, listy, zapasy, ceny) są zapisywane w ukrytym folderze aplikacji na Twoim Dysku Google. Ma do nich dostęp tylko ta aplikacja; nasz serwer w tym nie uczestniczy.'**
  String get syncHelp;

  /// No description provided for @syncUnsupported.
  ///
  /// In pl, this message translates to:
  /// **'Kopia zapasowa działa automatycznie: Android zapisuje dane aplikacji na koncie Google telefonu i przywraca je na nowym telefonie. Synchronizacja między telefonami pojawi się w kolejnej wersji aplikacji.'**
  String get syncUnsupported;

  /// No description provided for @syncSignIn.
  ///
  /// In pl, this message translates to:
  /// **'Zaloguj przez Google'**
  String get syncSignIn;

  /// No description provided for @syncConsentTitle.
  ///
  /// In pl, this message translates to:
  /// **'Zapisywać dane na Twoim Dysku Google?'**
  String get syncConsentTitle;

  /// No description provided for @syncFoundTitle.
  ///
  /// In pl, this message translates to:
  /// **'Na Dysku jest kopia z {date}'**
  String syncFoundTitle(String date);

  /// No description provided for @syncFoundBody.
  ///
  /// In pl, this message translates to:
  /// **'Przywrócić ją na tym telefonie (zastąpi dane tutaj) czy połączyć z danymi tego telefonu?'**
  String get syncFoundBody;

  /// No description provided for @syncRestore.
  ///
  /// In pl, this message translates to:
  /// **'Przywróć'**
  String get syncRestore;

  /// No description provided for @syncMerge.
  ///
  /// In pl, this message translates to:
  /// **'Połącz'**
  String get syncMerge;

  /// No description provided for @syncNow.
  ///
  /// In pl, this message translates to:
  /// **'Synchronizuj teraz'**
  String get syncNow;

  /// No description provided for @syncStatus.
  ///
  /// In pl, this message translates to:
  /// **'Konto: {email} · ostatnio: {date}'**
  String syncStatus(String email, String date);

  /// No description provided for @syncNever.
  ///
  /// In pl, this message translates to:
  /// **'jeszcze nie'**
  String get syncNever;

  /// No description provided for @syncDone.
  ///
  /// In pl, this message translates to:
  /// **'Zsynchronizowano.'**
  String get syncDone;

  /// No description provided for @syncUnlink.
  ///
  /// In pl, this message translates to:
  /// **'Odłącz konto Google'**
  String get syncUnlink;

  /// No description provided for @tgSyncTitle.
  ///
  /// In pl, this message translates to:
  /// **'Twoje dane w Telegramie'**
  String get tgSyncTitle;

  /// No description provided for @tgSyncHelp.
  ///
  /// In pl, this message translates to:
  /// **'Zapisywane na serwerze Dobry Koszyk i powiązane z Twoim kontem Telegram — otworzysz je na każdym urządzeniu.'**
  String get tgSyncHelp;

  /// No description provided for @tgDelete.
  ///
  /// In pl, this message translates to:
  /// **'Usuń moje dane z serwera'**
  String get tgDelete;

  /// No description provided for @tgDeleteConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Usunąć z serwera wszystkie Twoje dane (spiżarnia, listy, ceny, ustawienia)? Dane na tym urządzeniu zostaną.'**
  String get tgDeleteConfirm;

  /// No description provided for @tgDeleted.
  ///
  /// In pl, this message translates to:
  /// **'Dane usunięte z serwera'**
  String get tgDeleted;

  /// No description provided for @privacyPolicy.
  ///
  /// In pl, this message translates to:
  /// **'Polityka prywatności'**
  String get privacyPolicy;

  /// No description provided for @premiumTitle.
  ///
  /// In pl, this message translates to:
  /// **'Premium Rodzina'**
  String get premiumTitle;

  /// No description provided for @premiumActive.
  ///
  /// In pl, this message translates to:
  /// **'Premium aktywne do {date}'**
  String premiumActive(String date);

  /// No description provided for @premiumNone.
  ///
  /// In pl, this message translates to:
  /// **'Nie masz Premium'**
  String get premiumNone;

  /// No description provided for @premiumBenefits.
  ///
  /// In pl, this message translates to:
  /// **'Rozpoznawanie paragonów, menu, spiżarnia i lista zakupów są zawsze za darmo. Premium Rodzina dodaje: wspólną listę zakupów i spiżarnię dla całej rodziny, raport wydatków i powiadomienia o promocjach z Twojej listy. Odnawia się co 30 dni; anulujesz w ustawieniach Telegrama.'**
  String get premiumBenefits;

  /// No description provided for @premiumBuy.
  ///
  /// In pl, this message translates to:
  /// **'Premium Rodzina — {stars} ⭐ / 30 dni'**
  String premiumBuy(String stars);

  /// No description provided for @remindersSwitch.
  ///
  /// In pl, this message translates to:
  /// **'Przypomnienia o terminach od bota'**
  String get remindersSwitch;

  /// No description provided for @priceAlertsSwitch.
  ///
  /// In pl, this message translates to:
  /// **'Promocje z mojej listy zakupów (Premium)'**
  String get priceAlertsSwitch;

  /// No description provided for @botStartHint.
  ///
  /// In pl, this message translates to:
  /// **'Aby bot mógł pisać, otwórz czat z botem i naciśnij /start.'**
  String get botStartHint;

  /// No description provided for @paymentDone.
  ///
  /// In pl, this message translates to:
  /// **'Dziękuję! Płatność przyjęta.'**
  String get paymentDone;

  /// No description provided for @paymentNotDone.
  ///
  /// In pl, this message translates to:
  /// **'Płatność nie została zakończona.'**
  String get paymentNotDone;

  /// No description provided for @receiptQuotaTitle.
  ///
  /// In pl, this message translates to:
  /// **'Dzienny limit paragonów'**
  String get receiptQuotaTitle;

  /// No description provided for @receiptQuotaBody.
  ///
  /// In pl, this message translates to:
  /// **'Dziś rozpoznano już bardzo dużo paragonów — ten limit chroni serwer przed nadużyciami. Spróbuj jutro albo wklej tekst ręcznie.'**
  String get receiptQuotaBody;

  /// No description provided for @spendingPremium.
  ///
  /// In pl, this message translates to:
  /// **'Raport wydatków jest w Premium Rodzina. Paragony zapisują się i tak — raport pokaże też wcześniejsze.'**
  String get spendingPremium;

  /// No description provided for @spendingDeleteConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Usunąć ten paragon z wydatków? Zapisane ceny zostaną.'**
  String get spendingDeleteConfirm;

  /// No description provided for @spendingReceipts.
  ///
  /// In pl, this message translates to:
  /// **'Paragony'**
  String get spendingReceipts;

  /// No description provided for @spendingProducts.
  ///
  /// In pl, this message translates to:
  /// **'Najwięcej wydane na'**
  String get spendingProducts;

  /// No description provided for @spendingStores.
  ///
  /// In pl, this message translates to:
  /// **'Sklepy'**
  String get spendingStores;

  /// No description provided for @spendingSummary.
  ///
  /// In pl, this message translates to:
  /// **'{total} · paragonów: {n}'**
  String spendingSummary(String total, String n);

  /// No description provided for @spendingEmpty.
  ///
  /// In pl, this message translates to:
  /// **'Tu pojawią się wydatki z zapisanych paragonów: miesiące, sklepy i produkty.'**
  String get spendingEmpty;

  /// No description provided for @spendingTitle.
  ///
  /// In pl, this message translates to:
  /// **'Wydatki'**
  String get spendingTitle;

  /// No description provided for @familyJoinHint.
  ///
  /// In pl, this message translates to:
  /// **'Masz zaproszenie? Otwórz link od bliskiej osoby — bot doda Cię do rodziny.'**
  String get familyJoinHint;

  /// No description provided for @familyMemberOf.
  ///
  /// In pl, this message translates to:
  /// **'Jesteś w rodzinie: {name}'**
  String familyMemberOf(String name);

  /// No description provided for @familyInactive.
  ///
  /// In pl, this message translates to:
  /// **'Właściciel rodziny nie ma teraz Premium — wspólna lista jest wstrzymana, każdy widzi swoją kopię.'**
  String get familyInactive;

  /// No description provided for @familyEndConfirm.
  ///
  /// In pl, this message translates to:
  /// **'Wszyscy członkowie odłączą się od wspólnej listy i spiżarni (każdy zachowa swoją kopię). Kontynuować?'**
  String get familyEndConfirm;

  /// No description provided for @familyEnd.
  ///
  /// In pl, this message translates to:
  /// **'Zakończ rodzinę'**
  String get familyEnd;

  /// No description provided for @familyLeave.
  ///
  /// In pl, this message translates to:
  /// **'Opuść rodzinę'**
  String get familyLeave;

  /// No description provided for @familyRemove.
  ///
  /// In pl, this message translates to:
  /// **'Usuń z rodziny'**
  String get familyRemove;

  /// No description provided for @familyOwner.
  ///
  /// In pl, this message translates to:
  /// **'właściciel'**
  String get familyOwner;

  /// No description provided for @familyLinkCopied.
  ///
  /// In pl, this message translates to:
  /// **'Link skopiowany'**
  String get familyLinkCopied;

  /// No description provided for @familyInviteText.
  ///
  /// In pl, this message translates to:
  /// **'Dołącz do mojej rodziny w Dobrym Koszyku — wspólna lista zakupów i spiżarnia:'**
  String get familyInviteText;

  /// No description provided for @familyInvite.
  ///
  /// In pl, this message translates to:
  /// **'Zaproś do rodziny'**
  String get familyInvite;

  /// No description provided for @familyCreate.
  ///
  /// In pl, this message translates to:
  /// **'Utwórz rodzinę i zaproś bliskich'**
  String get familyCreate;

  /// No description provided for @familyHelp.
  ///
  /// In pl, this message translates to:
  /// **'Wspólna lista zakupów i spiżarnia: zmiany widzą wszyscy w ciągu pół minuty. Do {n} osób.'**
  String familyHelp(String n);

  /// No description provided for @familyTitle.
  ///
  /// In pl, this message translates to:
  /// **'Rodzina'**
  String get familyTitle;

  /// No description provided for @tipsHelp.
  ///
  /// In pl, this message translates to:
  /// **'Dobrowolnie, dowolną kwotą. Niczego nie odblokowuje — pomaga utrzymać serwer. Dziękujemy! ❤️'**
  String get tipsHelp;

  /// No description provided for @tipsTitle.
  ///
  /// In pl, this message translates to:
  /// **'Wesprzyj projekt'**
  String get tipsTitle;

  /// No description provided for @receiptsAreFree.
  ///
  /// In pl, this message translates to:
  /// **'Rozpoznawanie paragonów jest bezpłatne.'**
  String get receiptsAreFree;

  /// No description provided for @premiumViaFamily.
  ///
  /// In pl, this message translates to:
  /// **'Masz Premium w rodzinie'**
  String get premiumViaFamily;

  /// No description provided for @receiptFromBot.
  ///
  /// In pl, this message translates to:
  /// **'Paragon wysłany do bota'**
  String get receiptFromBot;

  /// No description provided for @syncFailed.
  ///
  /// In pl, this message translates to:
  /// **'Synchronizacja nie powiodła się: {error}'**
  String syncFailed(String error);

  /// No description provided for @pcDairy.
  ///
  /// In pl, this message translates to:
  /// **'Nabiał i jaja'**
  String get pcDairy;

  /// No description provided for @pcMeat.
  ///
  /// In pl, this message translates to:
  /// **'Mięso i wędliny'**
  String get pcMeat;

  /// No description provided for @pcFish.
  ///
  /// In pl, this message translates to:
  /// **'Ryby'**
  String get pcFish;

  /// No description provided for @pcBakery.
  ///
  /// In pl, this message translates to:
  /// **'Pieczywo'**
  String get pcBakery;

  /// No description provided for @pcFrozen.
  ///
  /// In pl, this message translates to:
  /// **'Mrożonki'**
  String get pcFrozen;

  /// No description provided for @pcReadyMeals.
  ///
  /// In pl, this message translates to:
  /// **'Dania gotowe'**
  String get pcReadyMeals;

  /// No description provided for @pcDrinks.
  ///
  /// In pl, this message translates to:
  /// **'Napoje'**
  String get pcDrinks;

  /// No description provided for @pcAlcohol.
  ///
  /// In pl, this message translates to:
  /// **'Alkohol'**
  String get pcAlcohol;

  /// No description provided for @pcSweets.
  ///
  /// In pl, this message translates to:
  /// **'Słodycze'**
  String get pcSweets;

  /// No description provided for @pcSnacks.
  ///
  /// In pl, this message translates to:
  /// **'Przekąski'**
  String get pcSnacks;

  /// No description provided for @pcCereals.
  ///
  /// In pl, this message translates to:
  /// **'Zboża, makarony, mąka'**
  String get pcCereals;

  /// No description provided for @pcCanned.
  ///
  /// In pl, this message translates to:
  /// **'Konserwy i słoiki'**
  String get pcCanned;

  /// No description provided for @pcCondiments.
  ///
  /// In pl, this message translates to:
  /// **'Sosy, oleje, dodatki'**
  String get pcCondiments;

  /// No description provided for @pcSpices.
  ///
  /// In pl, this message translates to:
  /// **'Przyprawy'**
  String get pcSpices;

  /// No description provided for @pcFruit.
  ///
  /// In pl, this message translates to:
  /// **'Owoce'**
  String get pcFruit;

  /// No description provided for @pcVegetables.
  ///
  /// In pl, this message translates to:
  /// **'Warzywa'**
  String get pcVegetables;

  /// No description provided for @pcHousehold.
  ///
  /// In pl, this message translates to:
  /// **'Chemia i dom'**
  String get pcHousehold;

  /// No description provided for @pcEatingOut.
  ///
  /// In pl, this message translates to:
  /// **'Jedzenie na mieście'**
  String get pcEatingOut;

  /// No description provided for @pcBaby.
  ///
  /// In pl, this message translates to:
  /// **'Dla dzieci'**
  String get pcBaby;

  /// No description provided for @pcOther.
  ///
  /// In pl, this message translates to:
  /// **'Inne'**
  String get pcOther;

  /// No description provided for @productPick.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz produkt'**
  String get productPick;

  /// No description provided for @productCreate.
  ///
  /// In pl, this message translates to:
  /// **'Utwórz produkt „{name}”'**
  String productCreate(String name);

  /// No description provided for @productCreateEmpty.
  ///
  /// In pl, this message translates to:
  /// **'Utwórz własny produkt'**
  String get productCreateEmpty;

  /// No description provided for @productMine.
  ///
  /// In pl, this message translates to:
  /// **'Mój produkt'**
  String get productMine;

  /// No description provided for @productGeneric.
  ///
  /// In pl, this message translates to:
  /// **'Katalog produktów'**
  String get productGeneric;

  /// No description provided for @productIngredient.
  ///
  /// In pl, this message translates to:
  /// **'Składnik przepisów'**
  String get productIngredient;

  /// No description provided for @productEditorTitle.
  ///
  /// In pl, this message translates to:
  /// **'Nowy produkt'**
  String get productEditorTitle;

  /// No description provided for @productName.
  ///
  /// In pl, this message translates to:
  /// **'Nazwa'**
  String get productName;

  /// No description provided for @productBrand.
  ///
  /// In pl, this message translates to:
  /// **'Marka / producent'**
  String get productBrand;

  /// No description provided for @productVariant.
  ///
  /// In pl, this message translates to:
  /// **'Wariant (np. 3,2%, light, bez laktozy)'**
  String get productVariant;

  /// No description provided for @productPackage.
  ///
  /// In pl, this message translates to:
  /// **'Opakowanie'**
  String get productPackage;

  /// No description provided for @productCategory.
  ///
  /// In pl, this message translates to:
  /// **'Kategoria'**
  String get productCategory;

  /// No description provided for @productLink.
  ///
  /// In pl, this message translates to:
  /// **'Używaj w przepisach jako…'**
  String get productLink;

  /// No description provided for @productLinkNone.
  ///
  /// In pl, this message translates to:
  /// **'nie dotyczy przepisów'**
  String get productLinkNone;

  /// No description provided for @productLinkHelp.
  ///
  /// In pl, this message translates to:
  /// **'Jeśli to odmiana składnika (np. mleko 3,2% → mleko), jego ceny pomogą planować menu.'**
  String get productLinkHelp;

  /// No description provided for @productSaved.
  ///
  /// In pl, this message translates to:
  /// **'Zapisano produkt.'**
  String get productSaved;

  /// No description provided for @onlineSearch.
  ///
  /// In pl, this message translates to:
  /// **'Szukaj marek online'**
  String get onlineSearch;

  /// No description provided for @onlineSearchHelp.
  ///
  /// In pl, this message translates to:
  /// **'Open Food Facts: marki, gramatura, tłuszcz. Wymaga internetu i serwera.'**
  String get onlineSearchHelp;

  /// No description provided for @onlineNone.
  ///
  /// In pl, this message translates to:
  /// **'Nic nie znaleziono online.'**
  String get onlineNone;

  /// No description provided for @onlineFailed.
  ///
  /// In pl, this message translates to:
  /// **'Wyszukiwanie online niedostępne (internet lub serwer).'**
  String get onlineFailed;

  /// No description provided for @receiptStoreOther.
  ///
  /// In pl, this message translates to:
  /// **'Inny sklep / lokal…'**
  String get receiptStoreOther;

  /// No description provided for @receiptStoreName.
  ///
  /// In pl, this message translates to:
  /// **'Nazwa sklepu lub lokalu'**
  String get receiptStoreName;

  /// No description provided for @excludeIngredient.
  ///
  /// In pl, this message translates to:
  /// **'Wyklucz z menu'**
  String get excludeIngredient;

  /// No description provided for @excludeConfirmTitle.
  ///
  /// In pl, this message translates to:
  /// **'Wykluczyć „{name}”?'**
  String excludeConfirmTitle(String name);

  /// No description provided for @excludeConfirmBody.
  ///
  /// In pl, this message translates to:
  /// **'Nie będzie używany w żadnym daniu (dla całego domu). Dania z nim w obecnym menu od razu zastąpimy innymi.'**
  String get excludeConfirmBody;

  /// No description provided for @excludeDone.
  ///
  /// In pl, this message translates to:
  /// **'Wykluczono „{name}”. Zastąpiono dań: {count}.'**
  String excludeDone(String name, String count);

  /// No description provided for @excludeUndo.
  ///
  /// In pl, this message translates to:
  /// **'Przywróć produkt'**
  String get excludeUndo;

  /// No description provided for @excludedTitle.
  ///
  /// In pl, this message translates to:
  /// **'Wykluczone produkty ({count})'**
  String excludedTitle(String count);

  /// No description provided for @excludedHelp.
  ///
  /// In pl, this message translates to:
  /// **'Te produkty nie trafią do menu. Po wykluczeniu dania z nimi są od razu zastępowane.'**
  String get excludedHelp;

  /// No description provided for @excludedNone.
  ///
  /// In pl, this message translates to:
  /// **'Nic nie jest wykluczone.'**
  String get excludedNone;

  /// No description provided for @excludedAddHint.
  ///
  /// In pl, this message translates to:
  /// **'Wyklucz produkt…'**
  String get excludedAddHint;

  /// No description provided for @menuRebuild.
  ///
  /// In pl, this message translates to:
  /// **'Ułóż menu od nowa z nowymi możliwościami'**
  String get menuRebuild;

  /// No description provided for @menuUpdated.
  ///
  /// In pl, this message translates to:
  /// **'Menu zaktualizowane.'**
  String get menuUpdated;

  /// No description provided for @planHasExcluded.
  ///
  /// In pl, this message translates to:
  /// **'W menu są dania z wykluczonymi produktami: {count}'**
  String planHasExcluded(String count);

  /// No description provided for @planReplaceExcluded.
  ///
  /// In pl, this message translates to:
  /// **'Zastąp je'**
  String get planReplaceExcluded;

  /// No description provided for @backupTitle.
  ///
  /// In pl, this message translates to:
  /// **'Kopia zapasowa'**
  String get backupTitle;

  /// No description provided for @backupHelp.
  ///
  /// In pl, this message translates to:
  /// **'Zapisz plik z danymi (np. na Dysku Google lub w Telegramie) przed odinstalowaniem aplikacji i przywróć go po instalacji.'**
  String get backupHelp;

  /// No description provided for @backupSave.
  ///
  /// In pl, this message translates to:
  /// **'Zapisz kopię do pliku'**
  String get backupSave;

  /// No description provided for @backupCopy.
  ///
  /// In pl, this message translates to:
  /// **'Skopiuj kopię do schowka'**
  String get backupCopy;

  /// No description provided for @backupRestoreFile.
  ///
  /// In pl, this message translates to:
  /// **'Przywróć z pliku'**
  String get backupRestoreFile;

  /// No description provided for @backupRestoreClipboard.
  ///
  /// In pl, this message translates to:
  /// **'Przywróć ze schowka'**
  String get backupRestoreClipboard;

  /// No description provided for @backupRestoreTitle.
  ///
  /// In pl, this message translates to:
  /// **'Przywrócić dane z kopii?'**
  String get backupRestoreTitle;

  /// No description provided for @backupRestoreBody.
  ///
  /// In pl, this message translates to:
  /// **'Dane w kopii zastąpią dane na tym telefonie (profil, menu, lista, zapasy, ceny, produkty).'**
  String get backupRestoreBody;

  /// No description provided for @backupRestored.
  ///
  /// In pl, this message translates to:
  /// **'Przywrócono dane: {count} sekcji.'**
  String backupRestored(String count);

  /// No description provided for @backupInvalid.
  ///
  /// In pl, this message translates to:
  /// **'To nie jest kopia Dobry Koszyk.'**
  String get backupInvalid;

  /// No description provided for @myPricesTitle.
  ///
  /// In pl, this message translates to:
  /// **'Moje ceny ({count})'**
  String myPricesTitle(String count);

  /// No description provided for @myPricesHelp.
  ///
  /// In pl, this message translates to:
  /// **'Ceny, które wpisałeś przy zakupach. Mają pierwszeństwo przed innymi źródłami: zwykłe przez 120 dni, promocyjne przez 7 dni.'**
  String get myPricesHelp;

  /// No description provided for @clearMyPrices.
  ///
  /// In pl, this message translates to:
  /// **'Usuń moje ceny'**
  String get clearMyPrices;

  /// No description provided for @onlineSection.
  ///
  /// In pl, this message translates to:
  /// **'Online (opcjonalnie)'**
  String get onlineSection;

  /// No description provided for @updatePrices.
  ///
  /// In pl, this message translates to:
  /// **'Aktualizuj ceny'**
  String get updatePrices;

  /// No description provided for @updatePricesHelp.
  ///
  /// In pl, this message translates to:
  /// **'Pobiera aktualne ceny orientacyjne z serwera. Bez internetu aplikacja używa ostatnio zapisanych cen.'**
  String get updatePricesHelp;

  /// No description provided for @pricesUpdated.
  ///
  /// In pl, this message translates to:
  /// **'Ceny zaktualizowane ({date})'**
  String pricesUpdated(String date);

  /// No description provided for @pricesSnapshot.
  ///
  /// In pl, this message translates to:
  /// **'Zapisane ceny z {date}'**
  String pricesSnapshot(String date);

  /// No description provided for @exactOnline.
  ///
  /// In pl, this message translates to:
  /// **'Dokładniejszy plan online'**
  String get exactOnline;

  /// No description provided for @exactOnlineHelp.
  ///
  /// In pl, this message translates to:
  /// **'Gdy jest internet, serwer liczy plan dokładnym solverem; telefon sprawdza wynik i wybiera tańszy. Wysyłane są ustawienia planowania (w tym alergie); serwer niczego nie zapisuje.'**
  String get exactOnlineHelp;

  /// No description provided for @computedOffline.
  ///
  /// In pl, this message translates to:
  /// **'Obliczono na telefonie'**
  String get computedOffline;

  /// No description provided for @computedExact.
  ///
  /// In pl, this message translates to:
  /// **'Plan z dokładnego solvera online, sprawdzony na telefonie'**
  String get computedExact;

  /// No description provided for @localDataNote.
  ///
  /// In pl, this message translates to:
  /// **'Wszystkie Twoje dane są zapisane tylko na tym telefonie. Konto nie jest potrzebne.'**
  String get localDataNote;

  /// No description provided for @deleteLocalData.
  ///
  /// In pl, this message translates to:
  /// **'Usuń wszystkie dane z telefonu'**
  String get deleteLocalData;

  /// No description provided for @serverAddress.
  ///
  /// In pl, this message translates to:
  /// **'Adres serwera'**
  String get serverAddress;

  /// No description provided for @serverAddressHint.
  ///
  /// In pl, this message translates to:
  /// **'np. http://192.168.1.10:8000'**
  String get serverAddressHint;

  /// No description provided for @serverAddressHelp.
  ///
  /// In pl, this message translates to:
  /// **'Adres komputera z uruchomionym serwerem w tej samej sieci Wi-Fi. Zmiana serwera rozpoczyna nową sesję.'**
  String get serverAddressHelp;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pl', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pl':
      return AppLocalizationsPl();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
