import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';

/// Maps backend codes to localized labels (backend sends codes, never UI text for these).
class Labels {
  Labels(this.t);
  final AppLocalizations t;

  static Labels of(BuildContext context) => Labels(AppLocalizations.of(context));

  String meal(String code) => switch (code) {
    'breakfast' => t.mealBreakfast,
    'second_breakfast' => t.mealSecondBreakfast,
    'lunch' => t.mealLunch,
    'afternoon_snack' => t.mealAfternoonSnack,
    'dinner' => t.mealDinner,
    'snack' => t.mealSnack,
    _ => code,
  };

  String diet(String code) => switch (code) {
    'none' => t.dietNone,
    'vegetarian' => t.dietVegetarian,
    'vegan' => t.dietVegan,
    'pescetarian' => t.dietPescetarian,
    'keto' => t.dietKeto,
    'low_carb' => t.dietLowCarb,
    'high_protein' => t.dietHighProtein,
    'mediterranean' => t.dietMediterranean,
    'fasting' => t.dietFasting,
    'home' => t.dietHome,
    'lactose_free' => t.dietLactoseFree,
    'gluten_free' => t.dietGlutenFree,
    'custom' => t.dietCustom,
    _ => code,
  };

  String style(String code) => switch (code) {
    'quick' => t.styleQuick,
    'under_15' => t.styleUnder15,
    'under_30' => t.styleUnder30,
    'under_60' => t.styleUnder60,
    'one_pan' => t.styleOnePan,
    'minimal_dishes' => t.styleMinimalDishes,
    'batch_cooking' => t.styleBatchCooking,
    'family' => t.styleFamily,
    'classic' => t.styleClassic,
    'more_veg' => t.styleMoreVeg,
    'more_fiber' => t.styleMoreFiber,
    'restaurant' => t.styleRestaurant,
    'takeaway' => t.styleTakeaway,
    'budget' => t.styleBudget,
    _ => code,
  };

  String mode(String code) => switch (code) {
    'cheapest' => t.modeCheapest,
    'balanced' => t.modeBalanced,
    'variety' => t.modeVariety,
    'min_time' => t.modeMinTime,
    'pantry' => t.modePantry,
    'single_store' => t.modeSingleStore,
    'multi_store' => t.modeMultiStore,
    _ => code,
  };

  String period(String code) => switch (code) {
    'day' => t.periodDay,
    'week' => t.periodWeek,
    'two_weeks' => t.periodTwoWeeks,
    'month' => t.periodMonth,
    _ => code,
  };

  String storage(String code) => switch (code) {
    'fridge' => t.storageFridge,
    'freezer' => t.storageFreezer,
    _ => t.storageCupboard,
  };

  static const productCategories = [
    'dairy', 'meat', 'fish', 'bakery', 'frozen', 'ready_meals', 'drinks', 'alcohol', 'sweets', 'snacks', 'cereals',
    'canned', 'condiments', 'spices', 'fruit', 'vegetables', 'eating_out', 'household', 'baby', 'other', //
  ];

  /// Product / ingredient category (ingredient categories map onto the same labels).
  String productCategory(String? code) => switch (code) {
    'dairy' => t.pcDairy,
    'meat' => t.pcMeat,
    'fish' || 'seafood' => t.pcFish,
    'bakery' || 'bread' => t.pcBakery,
    'frozen' => t.pcFrozen,
    'ready_meals' => t.pcReadyMeals,
    'drinks' => t.pcDrinks,
    'alcohol' => t.pcAlcohol,
    'sweets' => t.pcSweets,
    'snacks' || 'nuts' => t.pcSnacks,
    'cereals' || 'grains' || 'pasta' => t.pcCereals,
    'canned' || 'legumes' => t.pcCanned,
    'condiments' || 'oils' || 'sauces' => t.pcCondiments,
    'spices' || 'herbs' => t.pcSpices,
    'fruit' => t.pcFruit,
    'vegetables' => t.pcVegetables,
    'eating_out' => t.pcEatingOut,
    'household' => t.pcHousehold,
    'baby' => t.pcBaby,
    _ => t.pcOther,
  };

  String storeStatus(String code) => switch (code) {
    'demo' => t.storeStatusDemo,
    'manual' => t.storeStatusManual,
    'observed' => t.storeStatusObserved,
    'live' => t.storeStatusLive,
    _ => t.storeStatusNone,
  };

  String stage(String code) => switch (code) {
    'fetch_offers' => t.stage_fetch_offers,
    'load_offers' => t.stage_load_offers,
    'check_pantry' => t.stage_check_pantry,
    'filter_recipes' => t.stage_filter_recipes,
    'optimize_menu_and_basket' => t.stage_optimize_menu_and_basket,
    'calculate_packages' => t.stage_calculate_packages,
    'verify_constraints' => t.stage_verify_constraints,
    'build_shopping_list' => t.stage_build_shopping_list,
    _ => code,
  };

  String promoReason(String? code) => switch (code) {
    'loyalty_required' => t.reason_loyalty_required,
    'coupon_not_activated' => t.reason_coupon_not_activated,
    'wrong_day' => t.reason_wrong_day,
    'region' => t.reason_region,
    'basket_threshold' => t.reason_basket_threshold,
    _ => code ?? '',
  };

  List<String> days() => [t.dayMon, t.dayTue, t.dayWed, t.dayThu, t.dayFri, t.daySat, t.daySun];

  static IconData equipmentIcon(String code) => switch (code) {
    'gas_stove' => Icons.local_fire_department_outlined,
    'electric_stove' => Icons.electric_bolt_outlined,
    'induction_stove' => Icons.radio_button_checked,
    'oven' => Icons.kitchen_outlined,
    'microwave' => Icons.microwave_outlined,
    'multicooker' => Icons.soup_kitchen_outlined,
    'air_fryer' => Icons.air,
    'blender' => Icons.blender_outlined,
    'toaster' => Icons.breakfast_dining_outlined,
    'electric_grill' => Icons.outdoor_grill_outlined,
    'steamer' => Icons.water_drop_outlined,
    'pressure_cooker' => Icons.speed,
    'food_processor' => Icons.settings_input_component_outlined,
    'fridge' => Icons.kitchen,
    'freezer' => Icons.ac_unit,
    _ => Icons.countertops_outlined,
  };

  static IconData mealIcon(String code) => switch (code) {
    'breakfast' => Icons.free_breakfast_outlined,
    'second_breakfast' => Icons.bakery_dining_outlined,
    'lunch' => Icons.lunch_dining_outlined,
    'afternoon_snack' => Icons.icecream_outlined,
    'dinner' => Icons.dinner_dining_outlined,
    _ => Icons.cookie_outlined,
  };
}

Color hexColor(String? hex, {Color fallback = const Color(0xFF43835C)}) {
  if (hex == null || hex.length < 7) return fallback;
  return Color(int.parse('FF${hex.substring(1, 7)}', radix: 16));
}
