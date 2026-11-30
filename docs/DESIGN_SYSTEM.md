# Design system

Code: `apps/mobile/lib/theme/` (tokens, `DkTheme.light/dark`) and `apps/mobile/lib/design/` (components).

## Tokens
| Token | Light | Use |
|---|---|---|
| green | #43835C | primary, actions, positive money |
| darkGreen | #28563C | on-primary-container text |
| cream | #F7F5EF | app background |
| orange | #EF946C | promotions, accents, kcal |
| text | #242424 | body text |
| white | #FFFFFF | cards |
| greenSoft / orangeSoft | #E3EFE6 / #FCE9DF | containers, banners |
| line / muted / danger | #E6E2D8 / #6B6B66 / #C8553D | borders, secondary text, errors |
Dark theme: bg #151815, surface #1F2420, text #ECEDE8, primary #7DBE95.
Radii: cards 20, controls 14, sheets 28. Spacing: 4-pt grid (8/12/16/20/24).

## Components
| Component | File | Notes |
|---|---|---|
| PrimaryButton / SecondaryButton | buttons.dart | 56/52 px, loading state |
| RecipeCard | cards.dart | image, meal type, title, time, kcal, portions, cost/portion, DEMO, replace/cooked/portions actions |
| RecipeImage | cards.dart | generated placeholder until own photos exist |
| StoreCard, ProductCard | cards.dart | list tiles |
| PromotionBadge, DemoBadge, InfoBanner | badges.dart | promo/muted variants |
| BudgetProgress, NutritionBar, StatTile | cards.dart | over-budget turns red |
| DaySelector, QuantityStepper, SelectTile | inputs.dart | onboarding controls |
| ShoppingListItemTile | cards.dart | checkbox, packages, promo, regular price struck through |
| EmptyState, ErrorState, LoadingState | states.dart | network vs server errors |
| DkSearchBar, DkFilterChip | inputs.dart | |
IngredientSelector is implemented as the search + chip pattern in onboarding steps 11–12 (`steps.dart`).
