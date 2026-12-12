// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navPantry => 'Pantry';

  @override
  String get navList => 'Shopping';

  @override
  String get navReceipts => 'Receipts';

  @override
  String get navSpending => 'Spending';

  @override
  String get navMore => 'More';

  @override
  String get add => 'Add';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get delete => 'Delete';

  @override
  String get loading => 'Loading…';

  @override
  String get retry => 'Try again';

  @override
  String get errorGeneric => 'Something went wrong';

  @override
  String get copied => 'Copied to clipboard.';

  @override
  String get pcsShort => 'pcs';

  @override
  String get quantity => 'Quantity';

  @override
  String get store => 'Store';

  @override
  String get storeOther => 'Other shop / place…';

  @override
  String get storeName => 'Shop or place name';

  @override
  String get noExpiry => 'No expiry date';

  @override
  String expiresOn(String date) {
    return 'use by $date';
  }

  @override
  String get expired => 'expired';

  @override
  String get expiresToday => 'expires today';

  @override
  String expiresInDays(String days) {
    return '$days days left';
  }

  @override
  String get filterAll => 'All';

  @override
  String get filterSoon => 'Use soon';

  @override
  String get locFridge => 'Fridge';

  @override
  String get locFreezer => 'Freezer';

  @override
  String get locCupboard => 'Cupboard';

  @override
  String get pantryEmpty => 'Nothing here yet';

  @override
  String get pantryEmptyHelp => 'Add products by hand or scan a receipt — they land here with expiry dates.';

  @override
  String get usedAll => 'Used up';

  @override
  String get usedPart => 'Used some…';

  @override
  String get thrownAway => 'Thrown away…';

  @override
  String get changeExpiry => 'Change expiry date';

  @override
  String get changeQty => 'Change quantity';

  @override
  String get minStock => 'Keep in stock (minimum)';

  @override
  String minStockHelp(String name) {
    return 'Minimum for: $name (0 — don\'t track)';
  }

  @override
  String minStockShort(String qty) {
    return 'min. $qty';
  }

  @override
  String get removeNoLog => 'Remove (added by mistake)';

  @override
  String get addPrice => 'Add the price';

  @override
  String get pricePaid => 'Paid';

  @override
  String get listEmpty => 'The list is empty';

  @override
  String get listEmptyHelp => 'Add products. When stock falls below its minimum, the product is added automatically.';

  @override
  String get estimateTitle => 'What you\'ll spend (your prices)';

  @override
  String get estimateNone => 'No prices of yours for these products yet — scan a receipt or enter a price.';

  @override
  String get estimateNote => 'Last prices you paid in each store; products without a price are not counted.';

  @override
  String pricedOf(String priced, String total) {
    return '($priced of $total priced)';
  }

  @override
  String cheapestMix(String total, String count) {
    return 'Cheapest across stores: $total ($count items)';
  }

  @override
  String lastPaid(String price, String store) {
    return 'last $price ($store)';
  }

  @override
  String cheapestAt(String store, String price) {
    return 'cheapest $store $price';
  }

  @override
  String get fromMinStock => 'below minimum';

  @override
  String finishShopping(String count) {
    return 'Finish shopping ($count)';
  }

  @override
  String get finishTitle => 'Bought';

  @override
  String get finishHelp => 'Checked items go to the pantry. Prices are optional — only the ones you type are saved.';

  @override
  String get priceOptional => 'price';

  @override
  String get finishSave => 'Save the shopping';

  @override
  String get scanReceipt => 'Scan a receipt';

  @override
  String get receiptsEmpty => 'No receipts yet';

  @override
  String get receiptsEmptyHelp => 'Scan a receipt: products go to the pantry and prices to your price book.';

  @override
  String itemsCount(String count) {
    return '$count items';
  }

  @override
  String get deleteReceipt => 'Delete receipt';

  @override
  String get receiptPrivacy => 'The photo is recognised on the phone only; it is never uploaded or stored.';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get fromGallery => 'Choose from gallery';

  @override
  String get pasteText => 'Paste receipt text';

  @override
  String get recognize => 'Recognise';

  @override
  String get ocrUnavailable => 'Photo recognition works in the Android and iOS app. Here you can paste the text.';

  @override
  String get ocrFailed => 'Could not recognise the photo. You can paste the text below.';

  @override
  String get nothingFound => 'No items found. Take a clearer photo (whole receipt, straight, good light).';

  @override
  String get reviewHelp => 'Check products and prices before saving — recognition can make mistakes.';

  @override
  String purchaseDate(String date) {
    return 'Purchase date: $date';
  }

  @override
  String totalOk(String total) {
    return 'Items add up to the receipt total ($total)';
  }

  @override
  String totalMismatch(String lines, String total) {
    return 'Items add up to $lines, the receipt says $total — please check';
  }

  @override
  String discount(String amount) {
    return 'discount $amount';
  }

  @override
  String get chooseProduct => 'Choose product';

  @override
  String get toPantry => 'To pantry';

  @override
  String saveReceipt(String count) {
    return 'Save ($count)';
  }

  @override
  String receiptSaved(String count) {
    return 'Saved $count items.';
  }

  @override
  String get searchProduct => 'Search a product';

  @override
  String get scanBarcode => 'Scan a barcode';

  @override
  String get scanHint => 'Point the camera at the barcode';

  @override
  String get addBarcode => 'Add a barcode';

  @override
  String productCreate(String name) {
    return 'Create product “$name”';
  }

  @override
  String get productCreateEmpty => 'Create your own product';

  @override
  String get productNew => 'New product';

  @override
  String get productEdit => 'Edit product';

  @override
  String get productName => 'Name';

  @override
  String get productBrand => 'Brand / maker';

  @override
  String get productVariant => 'Variant (e.g. 3.2%, light, lactose-free)';

  @override
  String get productPackage => 'Package';

  @override
  String get productCategory => 'Category';

  @override
  String get pcDairy => 'Dairy & eggs';

  @override
  String get pcMeat => 'Meat & cold cuts';

  @override
  String get pcFish => 'Fish';

  @override
  String get pcBakery => 'Bakery';

  @override
  String get pcFrozen => 'Frozen';

  @override
  String get pcReadyMeals => 'Ready meals';

  @override
  String get pcDrinks => 'Drinks';

  @override
  String get pcAlcohol => 'Alcohol';

  @override
  String get pcSweets => 'Sweets';

  @override
  String get pcSnacks => 'Snacks';

  @override
  String get pcCereals => 'Grains, pasta, flour';

  @override
  String get pcCanned => 'Canned & jars';

  @override
  String get pcCondiments => 'Sauces, oils, condiments';

  @override
  String get pcSpices => 'Spices';

  @override
  String get pcFruit => 'Fruit';

  @override
  String get pcVegetables => 'Vegetables';

  @override
  String get pcEatingOut => 'Eating out';

  @override
  String get pcHousehold => 'Household';

  @override
  String get pcBaby => 'Baby';

  @override
  String get pcOther => 'Other';

  @override
  String receiptsCount(String count) {
    return '$count receipts';
  }

  @override
  String budgetLeft(String left, String budget) {
    return '$left left of $budget';
  }

  @override
  String budgetOver(String amount) {
    return 'Over the limit by $amount';
  }

  @override
  String wasted(String amount) {
    return 'Food thrown away: $amount';
  }

  @override
  String get byStore => 'By store';

  @override
  String get byCategory => 'By category';

  @override
  String get priceHistory => 'Price history';

  @override
  String get noPricesYet => 'You haven\'t bought this product with a price yet.';

  @override
  String priceStats(String min, String avg, String count, String date) {
    return 'min $min · avg $avg · $count purchases · last $date';
  }

  @override
  String cardsTitle(String count) {
    return 'Loyalty cards ($count)';
  }

  @override
  String get cardsEmpty => 'Add a card: scan its barcode or type the number. Show it on the screen at the checkout.';

  @override
  String get cardAdd => 'New card';

  @override
  String get cardName => 'Name (e.g. Lidl Plus)';

  @override
  String get cardNumber => 'Card number';

  @override
  String myProductsTitle(String count) {
    return 'My products ($count)';
  }

  @override
  String myStoresTitle(String count) {
    return 'My stores ($count)';
  }

  @override
  String get myStoresHelp =>
      'Shops and places outside the chain list — added automatically when you type them with a receipt or price.';

  @override
  String get backupTitle => 'Backup & sync';

  @override
  String get backupSave => 'Save a backup file';

  @override
  String get backupHelp => 'E.g. to Google Drive or a chat — restore it after reinstalling.';

  @override
  String get backupCopy => 'Copy backup to clipboard';

  @override
  String get restoreFile => 'Restore from a file';

  @override
  String get restoreClipboard => 'Restore from clipboard';

  @override
  String get restoreTitle => 'Restore data from the backup?';

  @override
  String get restoreBody => 'The backup replaces the data on this phone.';

  @override
  String get restore => 'Restore';

  @override
  String restored(String count) {
    return 'Restored $count sections.';
  }

  @override
  String get notABackup => 'This is not a backup of this app.';

  @override
  String get syncTitle => 'Sync (Google Drive)';

  @override
  String get syncHelp => 'Data is saved in a hidden app folder in your Google Drive. Only this app can access it.';

  @override
  String get syncUnavailable => 'Available in the Android app built with the Google configuration.';

  @override
  String syncFound(String date) {
    return 'Your Drive has a copy from $date';
  }

  @override
  String get syncFoundBody => 'Restore it (replaces the data here) or merge with this phone\'s data?';

  @override
  String get syncMerge => 'Merge';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncUnlink => 'Disconnect Google account';

  @override
  String syncStatus(String email, String date) {
    return '$email · last: $date';
  }

  @override
  String syncFailed(String error) {
    return 'Sync failed: $error';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get monthlyBudget => 'Monthly spending limit';

  @override
  String get notSet => 'not set';

  @override
  String get reminders => 'Expiry reminders';

  @override
  String remindersHelp(String days) {
    return '$days days before expiry, at 9:00';
  }

  @override
  String get remindDaysBefore => 'Days before';
}
