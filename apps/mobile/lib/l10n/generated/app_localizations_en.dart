// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get continueLabel => 'Continue';

  @override
  String get back => 'Back';

  @override
  String get skip => 'Skip';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get retry => 'Try again';

  @override
  String get done => 'Done';

  @override
  String get add => 'Add';

  @override
  String get delete => 'Delete';

  @override
  String get close => 'Close';

  @override
  String get search => 'Search';

  @override
  String get loading => 'Loading…';

  @override
  String get errorGeneric => 'Something went wrong.';

  @override
  String get errorNetwork => 'Cannot reach the server.';

  @override
  String get offlineBanner => 'Offline — changes will sync later';

  @override
  String get demoBadge => 'DEMO';

  @override
  String get demoPricesBanner =>
      'Demo prices — these are not current store prices.';

  @override
  String get priceUnknown => 'price unknown';

  @override
  String get recipeUnverified =>
      'New recipe — not yet reviewed by our culinary editors. Amounts and times may need adjusting.';

  @override
  String get checkPackaging => 'Always check the product packaging.';

  @override
  String get approxNote => 'Approximate values';

  @override
  String get navMenu => 'Menu';

  @override
  String get navShopping => 'Shopping';

  @override
  String get navPantry => 'Pantry';

  @override
  String get navPromotions => 'Deals';

  @override
  String get navProfile => 'Profile';

  @override
  String obStepOf(String step, String total) {
    return 'Step $step of $total';
  }

  @override
  String get obWelcomeTitle => 'Plan your week in 2 minutes';

  @override
  String get obLangTitle => 'Language and location';

  @override
  String get obLangDesc =>
      'Location helps match regional deals. GPS is not required.';

  @override
  String get cityLabel => 'City';

  @override
  String get postalLabel => 'Postal code (e.g. 00-001)';

  @override
  String get obStoresTitle => 'Where do you shop?';

  @override
  String get obStoresDesc => 'Pick one or more stores.';

  @override
  String get storeStatusDemo => 'demo prices';

  @override
  String get storeStatusNone => 'no price data yet';

  @override
  String get storeStatusManual => 'imported prices';

  @override
  String get storeStatusObserved => 'observed prices (Open Prices)';

  @override
  String get storeStatusLive => 'live prices';

  @override
  String get obWhoTitle => 'Who will be eating?';

  @override
  String get obWhoDesc => 'You can adjust the portion for each person.';

  @override
  String get adults => 'Adults';

  @override
  String get teens => 'Teens';

  @override
  String get children => 'Children';

  @override
  String get portionSize => 'Portion';

  @override
  String get portionHint =>
      '100% = a standard recipe serving. Adjust to appetite — this is not a medical norm.';

  @override
  String get memberName => 'Name';

  @override
  String get ageAdult => 'Adult';

  @override
  String get ageTeen => 'Teen';

  @override
  String get ageChild => 'Child';

  @override
  String get obMealsTitle => 'Which meals should we plan?';

  @override
  String get obMealsDesc => 'Select any number.';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealSecondBreakfast => 'Second breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealAfternoonSnack => 'Afternoon snack';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnack => 'Snack';

  @override
  String get obDaysTitle => 'Which days?';

  @override
  String get obDaysDesc =>
      'You can cook ahead — e.g. on Sunday for several days.';

  @override
  String get eatDaysLabel => 'Days with meals';

  @override
  String get cookDaysLabel => 'Cooking days';

  @override
  String get dayMon => 'Mon';

  @override
  String get dayTue => 'Tue';

  @override
  String get dayWed => 'Wed';

  @override
  String get dayThu => 'Thu';

  @override
  String get dayFri => 'Fri';

  @override
  String get daySat => 'Sat';

  @override
  String get daySun => 'Sun';

  @override
  String get obKitchenTitle => 'Your kitchen';

  @override
  String get obKitchenDesc =>
      'We\'ll only suggest recipes you can actually make.';

  @override
  String get obDietTitle => 'Diet';

  @override
  String get obDietDesc =>
      'A strict diet is a hard constraint. Preferences only influence choices.';

  @override
  String get strictLabel => 'strict';

  @override
  String get dietNone => 'No restrictions';

  @override
  String get dietVegetarian => 'Vegetarian';

  @override
  String get dietVegan => 'Vegan';

  @override
  String get dietPescetarian => 'Pescetarian';

  @override
  String get dietKeto => 'Keto';

  @override
  String get dietLowCarb => 'Low-carb';

  @override
  String get dietHighProtein => 'High-protein';

  @override
  String get dietMediterranean => 'Mediterranean';

  @override
  String get dietFasting => 'Lenten / fasting';

  @override
  String get dietHome => 'Home cooking';

  @override
  String get dietLactoseFree => 'Lactose-free';

  @override
  String get dietGlutenFree => 'Gluten-free';

  @override
  String get dietCustom => 'Custom';

  @override
  String get obStyleTitle => 'Cooking style';

  @override
  String get obStyleDesc => 'Time limits exclude longer recipes.';

  @override
  String get styleQuick => 'Quick and easy';

  @override
  String get styleUnder15 => 'Up to 15 min';

  @override
  String get styleUnder30 => 'Up to 30 min';

  @override
  String get styleUnder60 => 'Up to 60 min';

  @override
  String get styleOnePan => 'One pan';

  @override
  String get styleMinimalDishes => 'Minimal dishes';

  @override
  String get styleBatchCooking => 'Batch cooking';

  @override
  String get styleFamily => 'Family meals';

  @override
  String get styleClassic => 'Home classics';

  @override
  String get styleMoreVeg => 'More vegetables';

  @override
  String get styleMoreFiber => 'More fibre';

  @override
  String get styleRestaurant => 'Restaurant-style';

  @override
  String get styleTakeaway => 'Takeaway-style';

  @override
  String get styleBudget => 'Budget';

  @override
  String get obCaloriesTitle => 'Calories and macros';

  @override
  String get obCaloriesDesc =>
      'Calculations are approximate and not a substitute for a dietitian.';

  @override
  String get calNone => 'Don\'t count calories';

  @override
  String get calManual => 'I\'ll set my targets';

  @override
  String get calEstimate => 'Estimate for me';

  @override
  String get kcal => 'kcal';

  @override
  String get protein => 'Protein';

  @override
  String get fat => 'Fat';

  @override
  String get carbs => 'Carbs';

  @override
  String get fiber => 'Fibre';

  @override
  String get goalMaintain => 'Maintain weight';

  @override
  String get goalGain => 'Gain weight';

  @override
  String get goalLose => 'Lose weight';

  @override
  String get estimateDisclaimer =>
      'Mifflin–St Jeor × activity. Adults only; weight-loss goals are never applied to children.';

  @override
  String get sexMale => 'Male';

  @override
  String get sexFemale => 'Female';

  @override
  String get ageLabel => 'Age';

  @override
  String get weightKg => 'Weight (kg)';

  @override
  String get heightCm => 'Height (cm)';

  @override
  String get activityLabel => 'Activity';

  @override
  String get activitySedentary => 'Sedentary';

  @override
  String get activityLight => 'Light';

  @override
  String get activityModerate => 'Moderate';

  @override
  String get activityActive => 'Active';

  @override
  String get calculate => 'Calculate';

  @override
  String get obAllergyTitle => 'Allergies';

  @override
  String get obAllergyDesc => 'Allergens are strictly excluded from the menu.';

  @override
  String get avoidTraces => 'Also exclude “may contain”';

  @override
  String get customAllergen => 'Other allergen (type)';

  @override
  String get consentHealthTitle => 'Consent to process allergy data';

  @override
  String get consentHealthBody =>
      'Allergy data is sensitive. We use it only to build your menu and never share it with third parties. You can withdraw consent in your profile — the data will then be deleted.';

  @override
  String get consentAgree => 'I agree';

  @override
  String get obDislikeTitle => 'What don\'t you like?';

  @override
  String get obDislikeDesc => 'These products won\'t appear in your menu.';

  @override
  String get noSpicy => 'Spicy food';

  @override
  String get obPantryTitle => 'What do you already have?';

  @override
  String get obPantryDesc =>
      'We\'ll use your stock, especially items expiring soon.';

  @override
  String get quantityUnknown => 'Amount unknown';

  @override
  String get expiresOn => 'Best before';

  @override
  String get obLoyaltyTitle => 'Loyalty cards';

  @override
  String get obLoyaltyDesc =>
      'We never ask for passwords. Just tick the programmes you use.';

  @override
  String get activatesCoupons => 'I activate coupons in the app';

  @override
  String get obBudgetTitle => 'Your budget';

  @override
  String get obBudgetDesc => 'We won\'t exceed it without your consent.';

  @override
  String get budgetAmount => 'Amount (PLN)';

  @override
  String get periodDay => 'Day';

  @override
  String get periodWeek => 'Week';

  @override
  String get periodTwoWeeks => '2 weeks';

  @override
  String get periodMonth => 'Month';

  @override
  String get allowOverBudget => 'Allow exceeding the budget';

  @override
  String get obGenerateTitle => 'All set!';

  @override
  String get obGenerateDesc =>
      'We\'ll build your menu and shopping list from your settings.';

  @override
  String get generatePlan => 'Build my menu';

  @override
  String get generatingTitle => 'Building your plan';

  @override
  String get generatingInProgress => 'Calculating — usually a few seconds.';

  @override
  String get generationDone => 'Done. Here is what we did:';

  @override
  String get stage_fetch_offers => 'Fetching current offers';

  @override
  String get stage_check_pantry => 'Checking your pantry';

  @override
  String get stage_filter_recipes => 'Filtering recipes';

  @override
  String get stage_optimize_menu_and_basket =>
      'Composing the menu and optimising the basket';

  @override
  String get stage_calculate_packages => 'Calculating package costs';

  @override
  String get stage_verify_constraints => 'Verifying constraints';

  @override
  String get stage_build_shopping_list => 'Building the shopping list';

  @override
  String get stage_load_offers => 'Loading saved prices';

  @override
  String get seePlan => 'See menu';

  @override
  String weekOf(String date) {
    return 'Week of $date';
  }

  @override
  String get budgetLabel => 'Budget';

  @override
  String get basketCost => 'Basket';

  @override
  String get budgetLeft => 'Left';

  @override
  String get overBudget => 'Over budget';

  @override
  String get promoSavings => 'Savings on deals';

  @override
  String pricesAsOf(String date) {
    return 'Prices as of $date';
  }

  @override
  String priceCoverage(String pct) {
    return '$pct% of prices confirmed';
  }

  @override
  String itemsToBuy(String count) {
    return '$count items to buy';
  }

  @override
  String get goToShopping => 'Shopping list';

  @override
  String get usedCost => 'Ingredients used';

  @override
  String get leftoverValue => 'Stays in your pantry';

  @override
  String perPortion(String price) {
    return '$price / portion';
  }

  @override
  String portionsCount(String count) {
    return '$count portions';
  }

  @override
  String minutesShort(String min) {
    return '$min min';
  }

  @override
  String get replace => 'Replace';

  @override
  String get markCooked => 'Cooked';

  @override
  String get noPlanTitle => 'No menu yet';

  @override
  String get noPlanDesc => 'Build this week\'s plan with one tap.';

  @override
  String get regenerate => 'Rebuild plan';

  @override
  String get alternativesTitle => 'Choose another dish';

  @override
  String get autoPick => 'Pick for me';

  @override
  String preparedAhead(String days) {
    return 'Prepared $days days ahead';
  }

  @override
  String get freezeNote => 'Freeze a portion';

  @override
  String usingAlternative(String name) {
    return 'Version for: $name';
  }

  @override
  String get changePortions => 'Portions';

  @override
  String errBudgetTooLow(String min) {
    return 'The budget is too low. Minimum cost is about $min.';
  }

  @override
  String get errNoRecipes => 'No recipe meets your constraints for some meals.';

  @override
  String get errNoPriceData => 'The selected stores have no price data yet.';

  @override
  String get errStoreLimit =>
      'Not all items are available within your store limit.';

  @override
  String get allergenNeverRelaxed => 'Allergen restrictions are never relaxed.';

  @override
  String get modeLabel => 'Planning mode';

  @override
  String get modeCheapest => 'Maximum savings';

  @override
  String get modeBalanced => 'Balanced nutrition';

  @override
  String get modeVariety => 'Maximum variety';

  @override
  String get modeMinTime => 'Least cooking time';

  @override
  String get modePantry => 'Use up the pantry';

  @override
  String get modeSingleStore => 'Everything in one store';

  @override
  String get modeMultiStore => 'Best multi-store basket';

  @override
  String get ingredients => 'Ingredients';

  @override
  String get steps => 'Method';

  @override
  String get servings => 'Servings';

  @override
  String get prepTime => 'Prep';

  @override
  String get cookTime => 'Cooking';

  @override
  String get difficulty => 'Difficulty';

  @override
  String get nutritionPerServing => 'Per serving';

  @override
  String get costIngredients => 'Cost of ingredients used';

  @override
  String get costPackages => 'Cost of packages';

  @override
  String get costPerServing => 'Cost per serving';

  @override
  String get equipment => 'Equipment';

  @override
  String get allergens => 'Allergens';

  @override
  String get mayContain => 'may contain';

  @override
  String get storage => 'Storage';

  @override
  String get substitutions => 'Substitutes';

  @override
  String get favorite => 'Favourite';

  @override
  String get share => 'Share';

  @override
  String get rate => 'Rate';

  @override
  String get startCooking => 'Cooking mode';

  @override
  String stepOf(String step, String total) {
    return 'Step $step / $total';
  }

  @override
  String startTimer(String min) {
    return 'Timer $min min';
  }

  @override
  String get timerDone => 'Time\'s up!';

  @override
  String get keepScreenOn => 'Screen stays on';

  @override
  String get forThisStep => 'For this step';

  @override
  String get optional => 'optional';

  @override
  String get droppedForYou => 'skipped (your restrictions)';

  @override
  String get notEligible => 'Doesn\'t match your restrictions';

  @override
  String get next => 'Next';

  @override
  String get previous => 'Previous';

  @override
  String get finish => 'Finish';

  @override
  String get recipesTitle => 'Recipes';

  @override
  String get shoppingTitle => 'Shopping list';

  @override
  String get byStore => 'Stores';

  @override
  String get byCategory => 'Categories';

  @override
  String get remaining => 'Remaining';

  @override
  String get total => 'Total';

  @override
  String get savings => 'You save';

  @override
  String get addItem => 'Add item';

  @override
  String get itemName => 'Item name';

  @override
  String get toPantry => 'Add bought items to pantry';

  @override
  String addedToPantry(String count) {
    return 'Added $count items to the pantry';
  }

  @override
  String get exportList => 'Export / share';

  @override
  String get copiedToClipboard => 'Copied to clipboard';

  @override
  String promoUntil(String date) {
    return 'until $date';
  }

  @override
  String get pantryUnknownNote =>
      'You have this at home (amount unknown) — check first';

  @override
  String get emptyShopping => 'The list is empty. Build a menu to create it.';

  @override
  String syncPending(String count) {
    return '$count changes waiting to sync';
  }

  @override
  String get compareStores => 'Compare stores';

  @override
  String get cheapestComplete => 'Cheapest complete basket';

  @override
  String get incompleteBasket => 'Incomplete basket';

  @override
  String missingItems(String count) {
    return '$count missing';
  }

  @override
  String get splitTwoStores => 'Best split across 2 stores';

  @override
  String packagesShort(String count, String size) {
    return '$count × $size';
  }

  @override
  String needed(String qty) {
    return 'need $qty';
  }

  @override
  String get pantryTitle => 'Virtual fridge';

  @override
  String get storageFridge => 'Fridge';

  @override
  String get storageFreezer => 'Freezer';

  @override
  String get storageCupboard => 'Cupboard';

  @override
  String get addProduct => 'Add product';

  @override
  String get consume => 'Use';

  @override
  String get discard => 'Discard';

  @override
  String get setQuantity => 'Set amount';

  @override
  String get undo => 'Undo';

  @override
  String expiresIn(String days) {
    return '$days days';
  }

  @override
  String get expired => 'Expired';

  @override
  String get expiringSoon => 'Expiring soon';

  @override
  String get emptyPantry => 'Nothing here yet. Add what you have at home.';

  @override
  String get quantity => 'Amount';

  @override
  String get unit => 'Unit';

  @override
  String get productSearch => 'Search product (e.g. chicken, potatoes)';

  @override
  String get history => 'History';

  @override
  String get promotionsTitle => 'Deals in your stores';

  @override
  String requiresCard(String name) {
    return 'Requires $name';
  }

  @override
  String get requiresCoupon => 'Requires coupon activation';

  @override
  String get reason_loyalty_required => 'You don\'t have this card';

  @override
  String get reason_coupon_not_activated => 'Coupon not activated';

  @override
  String get reason_wrong_day => 'Valid on other days';

  @override
  String get reason_region => 'Regional deal';

  @override
  String get reason_basket_threshold => 'Requires a minimum basket value';

  @override
  String validUntil(String date) {
    return 'Valid until $date';
  }

  @override
  String get emptyPromotions => 'No current deals in your stores.';

  @override
  String regularPrice(String price) {
    return 'Regular price $price';
  }

  @override
  String get profileTitle => 'Profile';

  @override
  String get language => 'Language';

  @override
  String get householdMembers => 'Household and portions';

  @override
  String get dislikes => 'Disliked products';

  @override
  String get stores => 'Stores';

  @override
  String get loyalty => 'Loyalty cards';

  @override
  String get nutritionGoals => 'Nutrition goals';

  @override
  String get notifications => 'Notifications';

  @override
  String get favorites => 'Favourite recipes';

  @override
  String get planHistory => 'Menu history';

  @override
  String get exportData => 'Export my data';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteConfirm =>
      'Are you sure? Your account and all household data will be permanently deleted. This cannot be undone.';

  @override
  String get guestMode => 'Guest mode';

  @override
  String get upgradeAccount => 'Create an account (keeps your data)';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Password (min. 8 characters)';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get editSettings => 'Edit planning settings';

  @override
  String get maxStores => 'Max. number of stores';

  @override
  String get family => 'Family';

  @override
  String inviteCode(String code) {
    return 'Invite code: $code';
  }

  @override
  String get joinHousehold => 'Join a family';

  @override
  String get withdrawConsent => 'Withdraw allergy-data consent';

  @override
  String get privacyNote =>
      'Your data is processed under GDPR. We never send health data to external AI services.';

  @override
  String quietHours(String from, String to) {
    return 'Quiet hours $from–$to';
  }

  @override
  String get notifExpiry => 'Products about to expire';

  @override
  String get notifDeals => 'New deals on favourite products';

  @override
  String get notifPlan => 'Reminder to plan the next week';

  @override
  String get notifShopping => 'Shopping reminder';

  @override
  String get dataSources => 'Price data sources';

  @override
  String observedOn(String date) {
    return 'price seen on $date';
  }

  @override
  String get openDataAttribution =>
      'Observed prices and product data: © Open Food Facts contributors (Open Prices), ODbL licence. Approximate prices — may be out of date.';

  @override
  String get enterPaidPrice => 'How much did you pay?';

  @override
  String paidForPackages(String count) {
    return 'Total for $count pack(s) (PLN)';
  }

  @override
  String get paidOnPromo => 'It was a promotional price';

  @override
  String get paidPromoHelp => 'A promotional price is used for 7 days only.';

  @override
  String get storeLabel => 'Store';

  @override
  String get myPriceSaved =>
      'Your price was saved — it will be used in your next plans.';

  @override
  String paidLabel(String price) {
    return 'paid $price';
  }

  @override
  String myPriceTag(String date) {
    return 'Your price from $date';
  }

  @override
  String freshPrices(String pct) {
    return '$pct% of the basket confirmed in the last 14 days';
  }

  @override
  String get receiptScan => 'Scan a receipt';

  @override
  String get receiptTitle => 'Receipt';

  @override
  String get receiptHelp =>
      'Prices from the receipt are saved as your prices — the most reliable source for planning. The photo is recognised on the phone only; it is never uploaded or stored.';

  @override
  String get receiptHelpServer =>
      'Prices from the receipt are saved as your prices. The photo is sent to the Dobry Koszyk server only to read the text and is not stored; you check every line before saving.';

  @override
  String get receiptTakePhoto => 'Take a photo';

  @override
  String get receiptFromGallery => 'Choose from gallery';

  @override
  String get receiptPasteText => 'Paste receipt text';

  @override
  String get receiptPasteHint => 'E.g. an e-receipt from the store app';

  @override
  String get receiptRecognize => 'Recognise';

  @override
  String get receiptNoOcr =>
      'Photo recognition works in the Android and iOS app. Here you can paste the receipt text.';

  @override
  String get receiptOcrFailed =>
      'Could not recognise the photo on this phone. You can paste the receipt text below.';

  @override
  String get receiptNothingFound =>
      'No items found. Take a clearer photo (whole receipt, straight, good light) or paste the text.';

  @override
  String get receiptReviewHelp =>
      'Recognition can make mistakes. Check products, packages and prices before saving.';

  @override
  String get receiptDate => 'Purchase date';

  @override
  String receiptTotalOk(String total) {
    return 'Items add up to the receipt total ($total)';
  }

  @override
  String receiptTotalMismatch(String lines, String total) {
    return 'Items add up to $lines, the receipt says $total — check for missing or misread lines';
  }

  @override
  String get receiptChooseProduct => 'Choose product';

  @override
  String get receiptNotAProduct => 'Not recognised — skipped';

  @override
  String get receiptSuggested => 'suggestion — please check';

  @override
  String get receiptSizeGuessed =>
      'Package size (or per-piece price from weight) estimated — please check';

  @override
  String get receiptPackageSize => 'Package size';

  @override
  String receiptPerPackage(String count, String size, String price) {
    return '$count × $size at $price';
  }

  @override
  String receiptDiscount(String amount) {
    return 'discount $amount';
  }

  @override
  String receiptSave(String count) {
    return 'Save prices ($count)';
  }

  @override
  String receiptSaved(String count) {
    return 'Saved $count prices from the receipt. They will be used in your next plans.';
  }

  @override
  String get receiptStoreUnknown => 'Choose the store';

  @override
  String get addPriceToggle => 'Add the price';

  @override
  String get priceForQuantity => 'Price for this quantity (PLN)';

  @override
  String get priceNeedsQuantity =>
      'Enter the quantity — the price refers to it.';

  @override
  String get storeOther => 'Other store…';

  @override
  String get storeOtherName => 'Store name';

  @override
  String get storesNearby => 'Stores nearby';

  @override
  String get storesNearbyHelp =>
      'Your location is rounded to ~1 km, sent only to your server and never stored. Store data: © OpenStreetMap (ODbL).';

  @override
  String get storesNearbyFailed =>
      'Could not load nearby stores (internet and server needed).';

  @override
  String get storesNearbyNone => 'No stores within 1.5 km.';

  @override
  String get locationDenied =>
      'No access to location. Choose the store from the list.';

  @override
  String get priceDiscounted => 'Discounted price';

  @override
  String get regularPriceOptional => 'Regular price, if you know it (PLN)';

  @override
  String get withLoyaltyCard => 'With a loyalty card';

  @override
  String get shareTitle => 'Share prices (anonymously)';

  @override
  String get shareHelp =>
      'Only the product, store, price and date are sent — no account, name or location, so the prices cannot be linked to you. Prices confirmed by several people reach all users. Turning this off stops further sending.';

  @override
  String get shareAskTitle => 'Help others with prices?';

  @override
  String get shareAskBody =>
      'We can anonymously send your prices to the server to make prices more accurate for everyone. Only the product, store, price and date are sent. You can change this in your profile.';

  @override
  String get shareYes => 'Share';

  @override
  String get shareNo => 'Not now';

  @override
  String sharePending(String count) {
    return 'Waiting to be sent: $count';
  }

  @override
  String get priceSavedShort => 'Saved with the price.';

  @override
  String get syncTitle => 'Backup & sync (Google Drive)';

  @override
  String get syncHelp =>
      'Your data (profile — incl. allergies and diet — plans, lists, pantry, prices) is saved in a hidden app folder in your Google Drive. Only this app can access it; our server is not involved.';

  @override
  String get syncUnsupported =>
      'Backup is automatic: Android saves the app data to the phone\'s Google account and restores it on a new phone. Sync between phones will come in a next app version.';

  @override
  String get syncSignIn => 'Sign in with Google';

  @override
  String get syncConsentTitle => 'Save your data to your Google Drive?';

  @override
  String syncFoundTitle(String date) {
    return 'Your Drive has a copy from $date';
  }

  @override
  String get syncFoundBody =>
      'Restore it on this phone (replaces the data here) or merge it with this phone\'s data?';

  @override
  String get syncRestore => 'Restore';

  @override
  String get syncMerge => 'Merge';

  @override
  String get syncNow => 'Sync now';

  @override
  String syncStatus(String email, String date) {
    return 'Account: $email · last sync: $date';
  }

  @override
  String get syncNever => 'not yet';

  @override
  String get syncDone => 'Synced.';

  @override
  String get syncUnlink => 'Disconnect Google account';

  @override
  String get tgSyncTitle => 'Your data in Telegram';

  @override
  String get tgSyncHelp =>
      'Saved on the Dobry Koszyk server and tied to your Telegram account, so you can open them on any device.';

  @override
  String get tgDelete => 'Delete my data from the server';

  @override
  String get tgDeleteConfirm =>
      'Delete all your data from the server (pantry, lists, prices, settings)? The data on this device stays.';

  @override
  String get tgDeleted => 'Data deleted from the server';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get premiumTitle => 'Premium Family';

  @override
  String premiumActive(String date) {
    return 'Premium active until $date';
  }

  @override
  String get premiumNone => 'No Premium';

  @override
  String get premiumBenefits =>
      'Receipt scanning, menu, pantry and shopping list are always free. Premium Family adds: a shared shopping list and pantry for your whole family, a spending report and alerts about deals on your list. Renews every 30 days; cancel in Telegram settings.';

  @override
  String premiumBuy(String stars) {
    return 'Premium Family — $stars ⭐ / 30 days';
  }

  @override
  String get remindersSwitch => 'Expiry reminders from the bot';

  @override
  String get priceAlertsSwitch => 'Deals on my shopping list (Premium)';

  @override
  String get botStartHint =>
      'To get messages, open the chat with the bot and press /start.';

  @override
  String get paymentDone => 'Thank you! Payment received.';

  @override
  String get paymentNotDone => 'The payment was not completed.';

  @override
  String get receiptQuotaTitle => 'Daily receipt limit';

  @override
  String get receiptQuotaBody =>
      'A lot of receipts were read today — this limit protects the server from abuse. Try tomorrow or paste the text by hand.';

  @override
  String get spendingPremium =>
      'The spending report is part of Premium Family. Receipts are recorded anyway — the report will include earlier ones too.';

  @override
  String get spendingDeleteConfirm =>
      'Remove this receipt from spending? Saved prices stay.';

  @override
  String get spendingReceipts => 'Receipts';

  @override
  String get spendingProducts => 'Most spent on';

  @override
  String get spendingStores => 'Shops';

  @override
  String spendingSummary(String total, String n) {
    return '$total · receipts: $n';
  }

  @override
  String get spendingEmpty =>
      'Spending from saved receipts appears here: months, shops and products.';

  @override
  String get spendingTitle => 'Spending';

  @override
  String get familyJoinHint =>
      'Got an invitation? Open the link you received — the bot will add you to the family.';

  @override
  String familyMemberOf(String name) {
    return 'You\'re in $name\'s family';
  }

  @override
  String get familyInactive =>
      'The family owner has no Premium right now — sharing is paused, everyone sees their own copy.';

  @override
  String get familyEndConfirm =>
      'All members will be disconnected from the shared list and pantry (everyone keeps their copy). Continue?';

  @override
  String get familyEnd => 'End the family';

  @override
  String get familyLeave => 'Leave the family';

  @override
  String get familyRemove => 'Remove from the family';

  @override
  String get familyOwner => 'owner';

  @override
  String get familyLinkCopied => 'Link copied';

  @override
  String get familyInviteText =>
      'Join my family in Dobry Koszyk — a shared shopping list and pantry:';

  @override
  String get familyInvite => 'Invite to the family';

  @override
  String get familyCreate => 'Create a family and invite people';

  @override
  String familyHelp(String n) {
    return 'Shared shopping list and pantry: everyone sees changes within half a minute. Up to $n people.';
  }

  @override
  String get familyTitle => 'Family';

  @override
  String get tipsHelp =>
      'Voluntary, any amount. It unlocks nothing — it helps keep the server running. Thank you! ❤️';

  @override
  String get tipsTitle => 'Support the project';

  @override
  String get receiptsAreFree => 'Receipt scanning is free.';

  @override
  String get premiumViaFamily => 'You have Premium through your family';

  @override
  String get receiptFromBot => 'Receipt sent to the bot';

  @override
  String syncFailed(String error) {
    return 'Sync failed: $error';
  }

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
  String get pcHousehold => 'Household';

  @override
  String get pcEatingOut => 'Eating out';

  @override
  String get pcBaby => 'Baby';

  @override
  String get pcOther => 'Other';

  @override
  String get productPick => 'Choose a product';

  @override
  String productCreate(String name) {
    return 'Create product “$name”';
  }

  @override
  String get productCreateEmpty => 'Create your own product';

  @override
  String get productMine => 'My product';

  @override
  String get productGeneric => 'Product catalog';

  @override
  String get productIngredient => 'Recipe ingredient';

  @override
  String get productEditorTitle => 'New product';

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
  String get productLink => 'Use in recipes as…';

  @override
  String get productLinkNone => 'not used in recipes';

  @override
  String get productLinkHelp =>
      'If it is a kind of an ingredient (e.g. milk 3.2% → milk), its prices help plan the menu.';

  @override
  String get productSaved => 'Product saved.';

  @override
  String get onlineSearch => 'Search brands online';

  @override
  String get onlineSearchHelp =>
      'Open Food Facts: brands, sizes, fat. Needs internet and the server.';

  @override
  String get onlineNone => 'Nothing found online.';

  @override
  String get onlineFailed => 'Online search unavailable (internet or server).';

  @override
  String get receiptStoreOther => 'Other shop / place…';

  @override
  String get receiptStoreName => 'Shop or place name';

  @override
  String get excludeIngredient => 'Exclude from menus';

  @override
  String excludeConfirmTitle(String name) {
    return 'Exclude “$name”?';
  }

  @override
  String get excludeConfirmBody =>
      'It will not be used in any meal (for the whole household). Meals with it in the current menu are replaced right away.';

  @override
  String excludeDone(String name, String count) {
    return 'Excluded “$name”. Meals replaced: $count.';
  }

  @override
  String get excludeUndo => 'Allow again';

  @override
  String excludedTitle(String count) {
    return 'Excluded products ($count)';
  }

  @override
  String get excludedHelp =>
      'These products never get into menus. After excluding, meals with them are replaced right away.';

  @override
  String get excludedNone => 'Nothing is excluded.';

  @override
  String get excludedAddHint => 'Exclude a product…';

  @override
  String get menuRebuild => 'Rebuild the menu with the new options';

  @override
  String get menuUpdated => 'Menu updated.';

  @override
  String planHasExcluded(String count) {
    return 'Meals with excluded products in the menu: $count';
  }

  @override
  String get planReplaceExcluded => 'Replace them';

  @override
  String get backupTitle => 'Backup';

  @override
  String get backupHelp =>
      'Save a data file (e.g. to Google Drive or a chat) before uninstalling and restore it after reinstalling.';

  @override
  String get backupSave => 'Save a backup file';

  @override
  String get backupCopy => 'Copy backup to clipboard';

  @override
  String get backupRestoreFile => 'Restore from a file';

  @override
  String get backupRestoreClipboard => 'Restore from clipboard';

  @override
  String get backupRestoreTitle => 'Restore data from the backup?';

  @override
  String get backupRestoreBody =>
      'The backup replaces the data on this phone (profile, menu, list, pantry, prices, products).';

  @override
  String backupRestored(String count) {
    return 'Restored $count sections.';
  }

  @override
  String get backupInvalid => 'This is not a Dobry Koszyk backup.';

  @override
  String myPricesTitle(String count) {
    return 'My prices ($count)';
  }

  @override
  String get myPricesHelp =>
      'Prices you entered while shopping. They take priority over other sources: regular for 120 days, promotional for 7 days.';

  @override
  String get clearMyPrices => 'Delete my prices';

  @override
  String get onlineSection => 'Online (optional)';

  @override
  String get updatePrices => 'Update prices';

  @override
  String get updatePricesHelp =>
      'Downloads current approximate prices from the server. Offline, the app uses the last saved prices.';

  @override
  String pricesUpdated(String date) {
    return 'Prices updated ($date)';
  }

  @override
  String pricesSnapshot(String date) {
    return 'Saved prices from $date';
  }

  @override
  String get exactOnline => 'More precise plan online';

  @override
  String get exactOnlineHelp =>
      'When online, the server computes the plan with an exact solver; the phone double-checks it and keeps the cheaper one. Your planning settings (incl. allergies) are sent; the server stores nothing.';

  @override
  String get computedOffline => 'Computed on the phone';

  @override
  String get computedExact =>
      'Plan from the exact online solver, verified on the phone';

  @override
  String get localDataNote =>
      'All your data is stored only on this phone. No account needed.';

  @override
  String get deleteLocalData => 'Delete all data from this phone';

  @override
  String get serverAddress => 'Server address';

  @override
  String get serverAddressHint => 'e.g. http://192.168.1.10:8000';

  @override
  String get serverAddressHelp =>
      'Address of the computer running the server on the same Wi-Fi. Changing the server starts a new session.';
}
