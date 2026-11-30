# Localization guide

- Languages: **pl** (primary, template), en, ru. Unsupported device languages fall back to Polish.
- Source of truth: `scripts/l10n_source.py` (one table with all three languages, 320 keys) →
  `apps/mobile/lib/l10n/app_{pl,en,ru}.arb` → `flutter gen-l10n` → `lib/l10n/generated/`.
- No user-facing strings in widgets. Backend codes (meal types, diets, styles, modes, stages, promo reasons)
  are mapped to labels in `lib/core/labels.dart`. Allergen/equipment/category names come localised from
  `/reference?lang=`. Recipe texts are stored per language (`recipe_translations`, step JSON).
- Ingredient synonyms in all languages live in `ingredient_aliases` (e.g. Kurczak / Курица / Chicken) and are
  searched diacritic-insensitively (`app/core/text.py::normalize`, ł→l, ą→a, ё→е).
- Money: `formatPln` (integer grosze → `1 234,56 zł`, non-breaking spaces; dot decimal for en).
- Adding Ukrainian: add a 4th column in `l10n_source.py`, update `build()` languages, add `uk` to backend
  `Literal`s and seed translations (`LANGS` in `app/seeds/loader.py`).
