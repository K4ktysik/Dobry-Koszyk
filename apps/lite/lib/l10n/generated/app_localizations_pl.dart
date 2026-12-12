// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get navPantry => 'Zapasy';

  @override
  String get navList => 'Zakupy';

  @override
  String get navReceipts => 'Paragony';

  @override
  String get navSpending => 'Wydatki';

  @override
  String get navMore => 'Więcej';

  @override
  String get add => 'Dodaj';

  @override
  String get save => 'Zapisz';

  @override
  String get cancel => 'Anuluj';

  @override
  String get ok => 'OK';

  @override
  String get delete => 'Usuń';

  @override
  String get loading => 'Ładowanie…';

  @override
  String get retry => 'Spróbuj ponownie';

  @override
  String get errorGeneric => 'Coś poszło nie tak';

  @override
  String get copied => 'Skopiowano do schowka.';

  @override
  String get pcsShort => 'szt.';

  @override
  String get quantity => 'Ilość';

  @override
  String get store => 'Sklep';

  @override
  String get storeOther => 'Inny sklep / lokal…';

  @override
  String get storeName => 'Nazwa sklepu lub lokalu';

  @override
  String get noExpiry => 'Bez terminu ważności';

  @override
  String expiresOn(String date) {
    return 'ważne do $date';
  }

  @override
  String get expired => 'po terminie';

  @override
  String get expiresToday => 'termin dziś';

  @override
  String expiresInDays(String days) {
    return 'zostało dni: $days';
  }

  @override
  String get filterAll => 'Wszystko';

  @override
  String get filterSoon => 'Kończy się termin';

  @override
  String get locFridge => 'Lodówka';

  @override
  String get locFreezer => 'Zamrażarka';

  @override
  String get locCupboard => 'Szafka';

  @override
  String get pantryEmpty => 'Pusto';

  @override
  String get pantryEmptyHelp => 'Dodaj produkty ręcznie albo zeskanuj paragon — trafią tu z terminami ważności.';

  @override
  String get usedAll => 'Zużyte';

  @override
  String get usedPart => 'Zużyto część…';

  @override
  String get thrownAway => 'Wyrzucone…';

  @override
  String get changeExpiry => 'Zmień termin ważności';

  @override
  String get changeQty => 'Zmień ilość';

  @override
  String get minStock => 'Pilnuj zapasu (minimum)';

  @override
  String minStockHelp(String name) {
    return 'Minimum dla: $name (0 — nie pilnuj)';
  }

  @override
  String minStockShort(String qty) {
    return 'min. $qty';
  }

  @override
  String get removeNoLog => 'Usuń z listy (pomyłka)';

  @override
  String get addPrice => 'Podaj cenę';

  @override
  String get pricePaid => 'Zapłacono';

  @override
  String get listEmpty => 'Lista jest pusta';

  @override
  String get listEmptyHelp => 'Dodaj produkty. Gdy zapas spadnie poniżej minimum, produkt sam trafi na listę.';

  @override
  String get estimateTitle => 'Ile wydasz (według Twoich cen)';

  @override
  String get estimateNone => 'Brak Twoich cen dla tych produktów — zeskanuj paragon albo podaj cenę.';

  @override
  String get estimateNote => 'Ostatnie ceny, które zapłaciłeś w danym sklepie; produkty bez ceny nie są liczone.';

  @override
  String pricedOf(String priced, String total) {
    return '($priced z $total z ceną)';
  }

  @override
  String cheapestMix(String total, String count) {
    return 'Najtaniej w różnych sklepach: $total ($count prod.)';
  }

  @override
  String lastPaid(String price, String store) {
    return 'ostatnio $price ($store)';
  }

  @override
  String cheapestAt(String store, String price) {
    return 'najtaniej $store $price';
  }

  @override
  String get fromMinStock => 'z zapasu minimalnego';

  @override
  String finishShopping(String count) {
    return 'Zakończ zakupy ($count)';
  }

  @override
  String get finishTitle => 'Kupione';

  @override
  String get finishHelp =>
      'Zaznaczone produkty trafią do zapasów. Ceny są opcjonalne — zapiszemy tylko te, które wpiszesz.';

  @override
  String get priceOptional => 'cena';

  @override
  String get finishSave => 'Zapisz zakupy';

  @override
  String get scanReceipt => 'Skanuj paragon';

  @override
  String get receiptsEmpty => 'Brak paragonów';

  @override
  String get receiptsEmptyHelp => 'Zeskanuj paragon: produkty trafią do zapasów, a ceny do Twojej bazy cen.';

  @override
  String itemsCount(String count) {
    return 'pozycji: $count';
  }

  @override
  String get deleteReceipt => 'Usuń paragon';

  @override
  String get receiptPrivacy =>
      'Zdjęcie jest rozpoznawane tylko na telefonie i nigdzie nie jest wysyłane ani zapisywane.';

  @override
  String get takePhoto => 'Zrób zdjęcie';

  @override
  String get fromGallery => 'Wybierz z galerii';

  @override
  String get pasteText => 'Wklej tekst paragonu';

  @override
  String get recognize => 'Rozpoznaj';

  @override
  String get ocrUnavailable => 'Rozpoznawanie zdjęć działa w aplikacji na Androida i iOS. Tutaj możesz wkleić tekst.';

  @override
  String get ocrFailed => 'Nie udało się rozpoznać zdjęcia. Możesz wkleić tekst poniżej.';

  @override
  String get nothingFound => 'Nie znaleziono pozycji. Zrób wyraźniejsze zdjęcie (cały paragon, prosto, dobre światło).';

  @override
  String get reviewHelp => 'Sprawdź produkty i ceny przed zapisaniem — rozpoznawanie może się mylić.';

  @override
  String purchaseDate(String date) {
    return 'Data zakupu: $date';
  }

  @override
  String totalOk(String total) {
    return 'Suma pozycji zgadza się z paragonem ($total)';
  }

  @override
  String totalMismatch(String lines, String total) {
    return 'Suma pozycji ($lines) różni się od paragonu ($total) — sprawdź';
  }

  @override
  String discount(String amount) {
    return 'rabat $amount';
  }

  @override
  String get chooseProduct => 'Wybierz produkt';

  @override
  String get toPantry => 'Do zapasów';

  @override
  String saveReceipt(String count) {
    return 'Zapisz ($count)';
  }

  @override
  String receiptSaved(String count) {
    return 'Zapisano pozycji: $count.';
  }

  @override
  String get searchProduct => 'Szukaj produktu';

  @override
  String get scanBarcode => 'Skanuj kod kreskowy';

  @override
  String get scanHint => 'Skieruj aparat na kod kreskowy';

  @override
  String get addBarcode => 'Dodaj kod kreskowy';

  @override
  String productCreate(String name) {
    return 'Utwórz produkt „$name”';
  }

  @override
  String get productCreateEmpty => 'Utwórz własny produkt';

  @override
  String get productNew => 'Nowy produkt';

  @override
  String get productEdit => 'Edytuj produkt';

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
  String get pcEatingOut => 'Jedzenie na mieście';

  @override
  String get pcHousehold => 'Chemia i dom';

  @override
  String get pcBaby => 'Dla dzieci';

  @override
  String get pcOther => 'Inne';

  @override
  String receiptsCount(String count) {
    return 'paragonów: $count';
  }

  @override
  String budgetLeft(String left, String budget) {
    return 'Zostało $left z $budget';
  }

  @override
  String budgetOver(String amount) {
    return 'Ponad limit o $amount';
  }

  @override
  String wasted(String amount) {
    return 'Wyrzucone jedzenie: $amount';
  }

  @override
  String get byStore => 'Według sklepów';

  @override
  String get byCategory => 'Według kategorii';

  @override
  String get priceHistory => 'Historia cen';

  @override
  String get noPricesYet => 'Jeszcze nie kupowałeś tego produktu z ceną.';

  @override
  String priceStats(String min, String avg, String count, String date) {
    return 'min $min · średnio $avg · zakupów $count · ostatnio $date';
  }

  @override
  String cardsTitle(String count) {
    return 'Karty lojalnościowe ($count)';
  }

  @override
  String get cardsEmpty => 'Dodaj kartę: zeskanuj jej kod albo wpisz numer. Przy kasie pokażesz ją na ekranie.';

  @override
  String get cardAdd => 'Nowa karta';

  @override
  String get cardName => 'Nazwa (np. Lidl Plus)';

  @override
  String get cardNumber => 'Numer karty';

  @override
  String myProductsTitle(String count) {
    return 'Moje produkty ($count)';
  }

  @override
  String myStoresTitle(String count) {
    return 'Moje sklepy ($count)';
  }

  @override
  String get myStoresHelp =>
      'Sklepy i lokale spoza listy sieci — dodają się same, gdy wpiszesz je przy paragonie lub cenie.';

  @override
  String get backupTitle => 'Kopia zapasowa i synchronizacja';

  @override
  String get backupSave => 'Zapisz kopię do pliku';

  @override
  String get backupHelp => 'Np. na Dysk Google lub do Telegrama — przywrócisz ją po reinstalacji.';

  @override
  String get backupCopy => 'Skopiuj kopię do schowka';

  @override
  String get restoreFile => 'Przywróć z pliku';

  @override
  String get restoreClipboard => 'Przywróć ze schowka';

  @override
  String get restoreTitle => 'Przywrócić dane z kopii?';

  @override
  String get restoreBody => 'Dane z kopii zastąpią dane na tym telefonie.';

  @override
  String get restore => 'Przywróć';

  @override
  String restored(String count) {
    return 'Przywrócono sekcji: $count.';
  }

  @override
  String get notABackup => 'To nie jest kopia tej aplikacji.';

  @override
  String get syncTitle => 'Synchronizacja (Dysk Google)';

  @override
  String get syncHelp =>
      'Dane zapisują się w ukrytym folderze aplikacji na Twoim Dysku Google. Dostęp ma tylko ta aplikacja.';

  @override
  String get syncUnavailable => 'Dostępne w aplikacji na Androida zbudowanej z konfiguracją Google.';

  @override
  String syncFound(String date) {
    return 'Na Dysku jest kopia z $date';
  }

  @override
  String get syncFoundBody => 'Przywrócić ją (zastąpi dane tutaj) czy połączyć z danymi tego telefonu?';

  @override
  String get syncMerge => 'Połącz';

  @override
  String get syncNow => 'Synchronizuj teraz';

  @override
  String get syncUnlink => 'Odłącz konto Google';

  @override
  String syncStatus(String email, String date) {
    return '$email · ostatnio: $date';
  }

  @override
  String syncFailed(String error) {
    return 'Synchronizacja nie powiodła się: $error';
  }

  @override
  String get settingsTitle => 'Ustawienia';

  @override
  String get language => 'Język';

  @override
  String get languageSystem => 'Systemowy';

  @override
  String get monthlyBudget => 'Miesięczny limit wydatków';

  @override
  String get notSet => 'nie ustawiono';

  @override
  String get reminders => 'Przypomnienia o terminach';

  @override
  String remindersHelp(String days) {
    return '$days dni przed końcem terminu, o 9:00';
  }

  @override
  String get remindDaysBefore => 'Ile dni wcześniej';
}
