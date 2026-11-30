import 'pricing.dart';

typedef J = Map<String, dynamic>;

String pickLang(Map? m, String lang) {
  if (m == null) return '';
  return (m[lang] ?? m['pl'] ?? (m.values.isEmpty ? '' : m.values.first) ?? '') as String;
}

class Ingredient {
  Ingredient(this.j)
    : id = j['id'] as int,
      code = j['code'] as String,
      unit = j['unit'] as String,
      flags = (j['flags'] as List).cast<String>().toSet(),
      allergens = (j['allergens'] as Map).cast<String, String>(),
      normalized = (j['normalized'] as List).cast<String>();
  final J j;
  final int id;
  final String code;
  final String unit;
  final Set<String> flags;
  final Map<String, String> allergens;
  final List<String> normalized;

  String name(String lang) => pickLang(j['names'] as Map?, lang);
  String get category => j['category'] as String;
  bool get allergenInfoComplete => j['allergen_info_complete'] as bool;
  int? get gPerUnitMilli => j['g_per_unit_milli'] as int?;
  int? get shelfLifeDays => j['shelf_life_days'] as int?;
  String get storage => j['storage'] as String;
  double? nut(String k) => (j[k] as num?)?.toDouble();
}

class RecipeIngredient {
  const RecipeIngredient(this.ingredientId, this.qtyMilli, this.optional);
  final int ingredientId;
  final int qtyMilli; // for recipe.servings
  final bool optional;
}

class EquipmentNeed {
  const EquipmentNeed(this.code, this.alternative, this.note);
  final String code;
  final String? alternative;
  final Map? note;
}

class Recipe {
  Recipe(this.j)
    : id = j['id'] as int,
      code = j['code'] as String,
      servings = j['servings'] as int,
      mealTypes = (j['meal_types'] as List).cast<String>(),
      tags = (j['tags'] as List).cast<String>(),
      ingredients = [
        for (final r in j['ingredients'] as List) RecipeIngredient(r[0] as int, r[1] as int, r[2] as bool),
      ],
      equipment = [
        for (final e in j['equipment'] as List)
          EquipmentNeed(e['code'] as String, e['alternative'] as String?, e['note'] as Map?),
      ];
  final J j;
  final int id;
  final String code;
  final int servings;
  final List<String> mealTypes;
  final List<String> tags;
  final List<RecipeIngredient> ingredients;
  final List<EquipmentNeed> equipment;

  int get prep => j['prep'] as int;
  int get cook => j['cook'] as int;
  int get totalMinutes => prep + cook;
  int get difficulty => j['difficulty'] as int;
  int? get fridgeDays => j['fridge_days'] as int?;
  bool get freezable => j['freezable'] as bool? ?? false;
  List<String> get categories => (j['categories'] as List).cast<String>();
  String title(String lang) => pickLang(j['title'] as Map?, lang);
  String description(String lang) => pickLang(j['description'] as Map?, lang);
  String storageNotes(String lang) => pickLang(j['storage'] as Map?, lang);
  List<Map> get steps => (j['steps'] as List).cast<Map>();
}

class Store {
  Store(this.j) : id = j['id'] as int, code = j['code'] as String;
  final J j;
  final int id;
  final String code;
  String get name => j['name'] as String;
  String? get brandColor => j['brand_color'] as String?;
}

/// Offline catalog (bundled asset or downloaded) + price snapshot.
class Catalog {
  Catalog(this.catalogJson, this.pricesJson)
    : ingredients = {for (final i in catalogJson['ingredients'] as List) (i['id'] as int): Ingredient(i as J)},
      recipes = {for (final r in catalogJson['recipes'] as List) (r['id'] as int): Recipe(r as J)},
      stores = {for (final s in catalogJson['stores'] as List) (s['id'] as int): Store(s as J)},
      offers = [for (final o in pricesJson['offers'] as List) Offer.fromJson(o as J)];

  final J catalogJson;
  final J pricesJson;
  final Map<int, Ingredient> ingredients;
  final Map<int, Recipe> recipes;
  final Map<int, Store> stores;
  final List<Offer> offers;

  late final Map<String, Ingredient> ingredientsByCode = {for (final i in ingredients.values) i.code: i};
  late final Map<String, Store> storesByCode = {for (final s in stores.values) s.code: s};
  late final Map<String, int> loyaltyIds = {
    for (final p in catalogJson['loyalty_programs'] as List) p['code'] as String: p['id'] as int,
  };
  late final Map<String, List<String>> equipmentProvides = {
    for (final e in catalogJson['equipment'] as List) e['code'] as String: (e['provides'] as List).cast<String>(),
  };

  String storeStatus(String code) => ((pricesJson['store_status'] as Map?)?[code] as String?) ?? 'none';
  String? get pricesAsOf => pricesJson['as_of'] as String?;
}
