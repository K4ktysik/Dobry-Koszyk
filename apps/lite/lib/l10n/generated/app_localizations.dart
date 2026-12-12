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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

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
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('pl'), Locale('ru')];

  /// No description provided for @navPantry.
  ///
  /// In pl, this message translates to:
  /// **'Zapasy'**
  String get navPantry;

  /// No description provided for @navList.
  ///
  /// In pl, this message translates to:
  /// **'Zakupy'**
  String get navList;

  /// No description provided for @navReceipts.
  ///
  /// In pl, this message translates to:
  /// **'Paragony'**
  String get navReceipts;

  /// No description provided for @navSpending.
  ///
  /// In pl, this message translates to:
  /// **'Wydatki'**
  String get navSpending;

  /// No description provided for @navMore.
  ///
  /// In pl, this message translates to:
  /// **'Więcej'**
  String get navMore;

  /// No description provided for @add.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj'**
  String get add;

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

  /// No description provided for @ok.
  ///
  /// In pl, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @delete.
  ///
  /// In pl, this message translates to:
  /// **'Usuń'**
  String get delete;

  /// No description provided for @loading.
  ///
  /// In pl, this message translates to:
  /// **'Ładowanie…'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In pl, this message translates to:
  /// **'Spróbuj ponownie'**
  String get retry;

  /// No description provided for @errorGeneric.
  ///
  /// In pl, this message translates to:
  /// **'Coś poszło nie tak'**
  String get errorGeneric;

  /// No description provided for @copied.
  ///
  /// In pl, this message translates to:
  /// **'Skopiowano do schowka.'**
  String get copied;

  /// No description provided for @pcsShort.
  ///
  /// In pl, this message translates to:
  /// **'szt.'**
  String get pcsShort;

  /// No description provided for @quantity.
  ///
  /// In pl, this message translates to:
  /// **'Ilość'**
  String get quantity;

  /// No description provided for @store.
  ///
  /// In pl, this message translates to:
  /// **'Sklep'**
  String get store;

  /// No description provided for @storeOther.
  ///
  /// In pl, this message translates to:
  /// **'Inny sklep / lokal…'**
  String get storeOther;

  /// No description provided for @storeName.
  ///
  /// In pl, this message translates to:
  /// **'Nazwa sklepu lub lokalu'**
  String get storeName;

  /// No description provided for @noExpiry.
  ///
  /// In pl, this message translates to:
  /// **'Bez terminu ważności'**
  String get noExpiry;

  /// No description provided for @expiresOn.
  ///
  /// In pl, this message translates to:
  /// **'ważne do {date}'**
  String expiresOn(String date);

  /// No description provided for @expired.
  ///
  /// In pl, this message translates to:
  /// **'po terminie'**
  String get expired;

  /// No description provided for @expiresToday.
  ///
  /// In pl, this message translates to:
  /// **'termin dziś'**
  String get expiresToday;

  /// No description provided for @expiresInDays.
  ///
  /// In pl, this message translates to:
  /// **'zostało dni: {days}'**
  String expiresInDays(String days);

  /// No description provided for @filterAll.
  ///
  /// In pl, this message translates to:
  /// **'Wszystko'**
  String get filterAll;

  /// No description provided for @filterSoon.
  ///
  /// In pl, this message translates to:
  /// **'Kończy się termin'**
  String get filterSoon;

  /// No description provided for @locFridge.
  ///
  /// In pl, this message translates to:
  /// **'Lodówka'**
  String get locFridge;

  /// No description provided for @locFreezer.
  ///
  /// In pl, this message translates to:
  /// **'Zamrażarka'**
  String get locFreezer;

  /// No description provided for @locCupboard.
  ///
  /// In pl, this message translates to:
  /// **'Szafka'**
  String get locCupboard;

  /// No description provided for @pantryEmpty.
  ///
  /// In pl, this message translates to:
  /// **'Pusto'**
  String get pantryEmpty;

  /// No description provided for @pantryEmptyHelp.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj produkty ręcznie albo zeskanuj paragon — trafią tu z terminami ważności.'**
  String get pantryEmptyHelp;

  /// No description provided for @usedAll.
  ///
  /// In pl, this message translates to:
  /// **'Zużyte'**
  String get usedAll;

  /// No description provided for @usedPart.
  ///
  /// In pl, this message translates to:
  /// **'Zużyto część…'**
  String get usedPart;

  /// No description provided for @thrownAway.
  ///
  /// In pl, this message translates to:
  /// **'Wyrzucone…'**
  String get thrownAway;

  /// No description provided for @changeExpiry.
  ///
  /// In pl, this message translates to:
  /// **'Zmień termin ważności'**
  String get changeExpiry;

  /// No description provided for @changeQty.
  ///
  /// In pl, this message translates to:
  /// **'Zmień ilość'**
  String get changeQty;

  /// No description provided for @minStock.
  ///
  /// In pl, this message translates to:
  /// **'Pilnuj zapasu (minimum)'**
  String get minStock;

  /// No description provided for @minStockHelp.
  ///
  /// In pl, this message translates to:
  /// **'Minimum dla: {name} (0 — nie pilnuj)'**
  String minStockHelp(String name);

  /// No description provided for @minStockShort.
  ///
  /// In pl, this message translates to:
  /// **'min. {qty}'**
  String minStockShort(String qty);

  /// No description provided for @removeNoLog.
  ///
  /// In pl, this message translates to:
  /// **'Usuń z listy (pomyłka)'**
  String get removeNoLog;

  /// No description provided for @addPrice.
  ///
  /// In pl, this message translates to:
  /// **'Podaj cenę'**
  String get addPrice;

  /// No description provided for @pricePaid.
  ///
  /// In pl, this message translates to:
  /// **'Zapłacono'**
  String get pricePaid;

  /// No description provided for @listEmpty.
  ///
  /// In pl, this message translates to:
  /// **'Lista jest pusta'**
  String get listEmpty;

  /// No description provided for @listEmptyHelp.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj produkty. Gdy zapas spadnie poniżej minimum, produkt sam trafi na listę.'**
  String get listEmptyHelp;

  /// No description provided for @estimateTitle.
  ///
  /// In pl, this message translates to:
  /// **'Ile wydasz (według Twoich cen)'**
  String get estimateTitle;

  /// No description provided for @estimateNone.
  ///
  /// In pl, this message translates to:
  /// **'Brak Twoich cen dla tych produktów — zeskanuj paragon albo podaj cenę.'**
  String get estimateNone;

  /// No description provided for @estimateNote.
  ///
  /// In pl, this message translates to:
  /// **'Ostatnie ceny, które zapłaciłeś w danym sklepie; produkty bez ceny nie są liczone.'**
  String get estimateNote;

  /// No description provided for @pricedOf.
  ///
  /// In pl, this message translates to:
  /// **'({priced} z {total} z ceną)'**
  String pricedOf(String priced, String total);

  /// No description provided for @cheapestMix.
  ///
  /// In pl, this message translates to:
  /// **'Najtaniej w różnych sklepach: {total} ({count} prod.)'**
  String cheapestMix(String total, String count);

  /// No description provided for @lastPaid.
  ///
  /// In pl, this message translates to:
  /// **'ostatnio {price} ({store})'**
  String lastPaid(String price, String store);

  /// No description provided for @cheapestAt.
  ///
  /// In pl, this message translates to:
  /// **'najtaniej {store} {price}'**
  String cheapestAt(String store, String price);

  /// No description provided for @fromMinStock.
  ///
  /// In pl, this message translates to:
  /// **'z zapasu minimalnego'**
  String get fromMinStock;

  /// No description provided for @finishShopping.
  ///
  /// In pl, this message translates to:
  /// **'Zakończ zakupy ({count})'**
  String finishShopping(String count);

  /// No description provided for @finishTitle.
  ///
  /// In pl, this message translates to:
  /// **'Kupione'**
  String get finishTitle;

  /// No description provided for @finishHelp.
  ///
  /// In pl, this message translates to:
  /// **'Zaznaczone produkty trafią do zapasów. Ceny są opcjonalne — zapiszemy tylko te, które wpiszesz.'**
  String get finishHelp;

  /// No description provided for @priceOptional.
  ///
  /// In pl, this message translates to:
  /// **'cena'**
  String get priceOptional;

  /// No description provided for @finishSave.
  ///
  /// In pl, this message translates to:
  /// **'Zapisz zakupy'**
  String get finishSave;

  /// No description provided for @scanReceipt.
  ///
  /// In pl, this message translates to:
  /// **'Skanuj paragon'**
  String get scanReceipt;

  /// No description provided for @receiptsEmpty.
  ///
  /// In pl, this message translates to:
  /// **'Brak paragonów'**
  String get receiptsEmpty;

  /// No description provided for @receiptsEmptyHelp.
  ///
  /// In pl, this message translates to:
  /// **'Zeskanuj paragon: produkty trafią do zapasów, a ceny do Twojej bazy cen.'**
  String get receiptsEmptyHelp;

  /// No description provided for @itemsCount.
  ///
  /// In pl, this message translates to:
  /// **'pozycji: {count}'**
  String itemsCount(String count);

  /// No description provided for @deleteReceipt.
  ///
  /// In pl, this message translates to:
  /// **'Usuń paragon'**
  String get deleteReceipt;

  /// No description provided for @receiptPrivacy.
  ///
  /// In pl, this message translates to:
  /// **'Zdjęcie jest rozpoznawane tylko na telefonie i nigdzie nie jest wysyłane ani zapisywane.'**
  String get receiptPrivacy;

  /// No description provided for @takePhoto.
  ///
  /// In pl, this message translates to:
  /// **'Zrób zdjęcie'**
  String get takePhoto;

  /// No description provided for @fromGallery.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz z galerii'**
  String get fromGallery;

  /// No description provided for @pasteText.
  ///
  /// In pl, this message translates to:
  /// **'Wklej tekst paragonu'**
  String get pasteText;

  /// No description provided for @recognize.
  ///
  /// In pl, this message translates to:
  /// **'Rozpoznaj'**
  String get recognize;

  /// No description provided for @ocrUnavailable.
  ///
  /// In pl, this message translates to:
  /// **'Rozpoznawanie zdjęć działa w aplikacji na Androida i iOS. Tutaj możesz wkleić tekst.'**
  String get ocrUnavailable;

  /// No description provided for @ocrFailed.
  ///
  /// In pl, this message translates to:
  /// **'Nie udało się rozpoznać zdjęcia. Możesz wkleić tekst poniżej.'**
  String get ocrFailed;

  /// No description provided for @nothingFound.
  ///
  /// In pl, this message translates to:
  /// **'Nie znaleziono pozycji. Zrób wyraźniejsze zdjęcie (cały paragon, prosto, dobre światło).'**
  String get nothingFound;

  /// No description provided for @reviewHelp.
  ///
  /// In pl, this message translates to:
  /// **'Sprawdź produkty i ceny przed zapisaniem — rozpoznawanie może się mylić.'**
  String get reviewHelp;

  /// No description provided for @purchaseDate.
  ///
  /// In pl, this message translates to:
  /// **'Data zakupu: {date}'**
  String purchaseDate(String date);

  /// No description provided for @totalOk.
  ///
  /// In pl, this message translates to:
  /// **'Suma pozycji zgadza się z paragonem ({total})'**
  String totalOk(String total);

  /// No description provided for @totalMismatch.
  ///
  /// In pl, this message translates to:
  /// **'Suma pozycji ({lines}) różni się od paragonu ({total}) — sprawdź'**
  String totalMismatch(String lines, String total);

  /// No description provided for @discount.
  ///
  /// In pl, this message translates to:
  /// **'rabat {amount}'**
  String discount(String amount);

  /// No description provided for @chooseProduct.
  ///
  /// In pl, this message translates to:
  /// **'Wybierz produkt'**
  String get chooseProduct;

  /// No description provided for @toPantry.
  ///
  /// In pl, this message translates to:
  /// **'Do zapasów'**
  String get toPantry;

  /// No description provided for @saveReceipt.
  ///
  /// In pl, this message translates to:
  /// **'Zapisz ({count})'**
  String saveReceipt(String count);

  /// No description provided for @receiptSaved.
  ///
  /// In pl, this message translates to:
  /// **'Zapisano pozycji: {count}.'**
  String receiptSaved(String count);

  /// No description provided for @searchProduct.
  ///
  /// In pl, this message translates to:
  /// **'Szukaj produktu'**
  String get searchProduct;

  /// No description provided for @scanBarcode.
  ///
  /// In pl, this message translates to:
  /// **'Skanuj kod kreskowy'**
  String get scanBarcode;

  /// No description provided for @scanHint.
  ///
  /// In pl, this message translates to:
  /// **'Skieruj aparat na kod kreskowy'**
  String get scanHint;

  /// No description provided for @addBarcode.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj kod kreskowy'**
  String get addBarcode;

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

  /// No description provided for @productNew.
  ///
  /// In pl, this message translates to:
  /// **'Nowy produkt'**
  String get productNew;

  /// No description provided for @productEdit.
  ///
  /// In pl, this message translates to:
  /// **'Edytuj produkt'**
  String get productEdit;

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

  /// No description provided for @pcEatingOut.
  ///
  /// In pl, this message translates to:
  /// **'Jedzenie na mieście'**
  String get pcEatingOut;

  /// No description provided for @pcHousehold.
  ///
  /// In pl, this message translates to:
  /// **'Chemia i dom'**
  String get pcHousehold;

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

  /// No description provided for @receiptsCount.
  ///
  /// In pl, this message translates to:
  /// **'paragonów: {count}'**
  String receiptsCount(String count);

  /// No description provided for @budgetLeft.
  ///
  /// In pl, this message translates to:
  /// **'Zostało {left} z {budget}'**
  String budgetLeft(String left, String budget);

  /// No description provided for @budgetOver.
  ///
  /// In pl, this message translates to:
  /// **'Ponad limit o {amount}'**
  String budgetOver(String amount);

  /// No description provided for @wasted.
  ///
  /// In pl, this message translates to:
  /// **'Wyrzucone jedzenie: {amount}'**
  String wasted(String amount);

  /// No description provided for @byStore.
  ///
  /// In pl, this message translates to:
  /// **'Według sklepów'**
  String get byStore;

  /// No description provided for @byCategory.
  ///
  /// In pl, this message translates to:
  /// **'Według kategorii'**
  String get byCategory;

  /// No description provided for @priceHistory.
  ///
  /// In pl, this message translates to:
  /// **'Historia cen'**
  String get priceHistory;

  /// No description provided for @noPricesYet.
  ///
  /// In pl, this message translates to:
  /// **'Jeszcze nie kupowałeś tego produktu z ceną.'**
  String get noPricesYet;

  /// No description provided for @priceStats.
  ///
  /// In pl, this message translates to:
  /// **'min {min} · średnio {avg} · zakupów {count} · ostatnio {date}'**
  String priceStats(String min, String avg, String count, String date);

  /// No description provided for @cardsTitle.
  ///
  /// In pl, this message translates to:
  /// **'Karty lojalnościowe ({count})'**
  String cardsTitle(String count);

  /// No description provided for @cardsEmpty.
  ///
  /// In pl, this message translates to:
  /// **'Dodaj kartę: zeskanuj jej kod albo wpisz numer. Przy kasie pokażesz ją na ekranie.'**
  String get cardsEmpty;

  /// No description provided for @cardAdd.
  ///
  /// In pl, this message translates to:
  /// **'Nowa karta'**
  String get cardAdd;

  /// No description provided for @cardName.
  ///
  /// In pl, this message translates to:
  /// **'Nazwa (np. Lidl Plus)'**
  String get cardName;

  /// No description provided for @cardNumber.
  ///
  /// In pl, this message translates to:
  /// **'Numer karty'**
  String get cardNumber;

  /// No description provided for @myProductsTitle.
  ///
  /// In pl, this message translates to:
  /// **'Moje produkty ({count})'**
  String myProductsTitle(String count);

  /// No description provided for @myStoresTitle.
  ///
  /// In pl, this message translates to:
  /// **'Moje sklepy ({count})'**
  String myStoresTitle(String count);

  /// No description provided for @myStoresHelp.
  ///
  /// In pl, this message translates to:
  /// **'Sklepy i lokale spoza listy sieci — dodają się same, gdy wpiszesz je przy paragonie lub cenie.'**
  String get myStoresHelp;

  /// No description provided for @backupTitle.
  ///
  /// In pl, this message translates to:
  /// **'Kopia zapasowa i synchronizacja'**
  String get backupTitle;

  /// No description provided for @backupSave.
  ///
  /// In pl, this message translates to:
  /// **'Zapisz kopię do pliku'**
  String get backupSave;

  /// No description provided for @backupHelp.
  ///
  /// In pl, this message translates to:
  /// **'Np. na Dysk Google lub do Telegrama — przywrócisz ją po reinstalacji.'**
  String get backupHelp;

  /// No description provided for @backupCopy.
  ///
  /// In pl, this message translates to:
  /// **'Skopiuj kopię do schowka'**
  String get backupCopy;

  /// No description provided for @restoreFile.
  ///
  /// In pl, this message translates to:
  /// **'Przywróć z pliku'**
  String get restoreFile;

  /// No description provided for @restoreClipboard.
  ///
  /// In pl, this message translates to:
  /// **'Przywróć ze schowka'**
  String get restoreClipboard;

  /// No description provided for @restoreTitle.
  ///
  /// In pl, this message translates to:
  /// **'Przywrócić dane z kopii?'**
  String get restoreTitle;

  /// No description provided for @restoreBody.
  ///
  /// In pl, this message translates to:
  /// **'Dane z kopii zastąpią dane na tym telefonie.'**
  String get restoreBody;

  /// No description provided for @restore.
  ///
  /// In pl, this message translates to:
  /// **'Przywróć'**
  String get restore;

  /// No description provided for @restored.
  ///
  /// In pl, this message translates to:
  /// **'Przywrócono sekcji: {count}.'**
  String restored(String count);

  /// No description provided for @notABackup.
  ///
  /// In pl, this message translates to:
  /// **'To nie jest kopia tej aplikacji.'**
  String get notABackup;

  /// No description provided for @syncTitle.
  ///
  /// In pl, this message translates to:
  /// **'Synchronizacja (Dysk Google)'**
  String get syncTitle;

  /// No description provided for @syncHelp.
  ///
  /// In pl, this message translates to:
  /// **'Dane zapisują się w ukrytym folderze aplikacji na Twoim Dysku Google. Dostęp ma tylko ta aplikacja.'**
  String get syncHelp;

  /// No description provided for @syncUnavailable.
  ///
  /// In pl, this message translates to:
  /// **'Dostępne w aplikacji na Androida zbudowanej z konfiguracją Google.'**
  String get syncUnavailable;

  /// No description provided for @syncFound.
  ///
  /// In pl, this message translates to:
  /// **'Na Dysku jest kopia z {date}'**
  String syncFound(String date);

  /// No description provided for @syncFoundBody.
  ///
  /// In pl, this message translates to:
  /// **'Przywrócić ją (zastąpi dane tutaj) czy połączyć z danymi tego telefonu?'**
  String get syncFoundBody;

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

  /// No description provided for @syncUnlink.
  ///
  /// In pl, this message translates to:
  /// **'Odłącz konto Google'**
  String get syncUnlink;

  /// No description provided for @syncStatus.
  ///
  /// In pl, this message translates to:
  /// **'{email} · ostatnio: {date}'**
  String syncStatus(String email, String date);

  /// No description provided for @syncFailed.
  ///
  /// In pl, this message translates to:
  /// **'Synchronizacja nie powiodła się: {error}'**
  String syncFailed(String error);

  /// No description provided for @settingsTitle.
  ///
  /// In pl, this message translates to:
  /// **'Ustawienia'**
  String get settingsTitle;

  /// No description provided for @language.
  ///
  /// In pl, this message translates to:
  /// **'Język'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In pl, this message translates to:
  /// **'Systemowy'**
  String get languageSystem;

  /// No description provided for @monthlyBudget.
  ///
  /// In pl, this message translates to:
  /// **'Miesięczny limit wydatków'**
  String get monthlyBudget;

  /// No description provided for @notSet.
  ///
  /// In pl, this message translates to:
  /// **'nie ustawiono'**
  String get notSet;

  /// No description provided for @reminders.
  ///
  /// In pl, this message translates to:
  /// **'Przypomnienia o terminach'**
  String get reminders;

  /// No description provided for @remindersHelp.
  ///
  /// In pl, this message translates to:
  /// **'{days} dni przed końcem terminu, o 9:00'**
  String remindersHelp(String days);

  /// No description provided for @remindDaysBefore.
  ///
  /// In pl, this message translates to:
  /// **'Ile dni wcześniej'**
  String get remindDaysBefore;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'pl', 'ru'].contains(locale.languageCode);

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
