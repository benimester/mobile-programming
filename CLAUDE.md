# Meal Planner – Flutter course project

University "Flutter mobilfejlesztés" course (master's). The lab is a Meal Planner
app built sprint by sprint from the Figma "Meal Planner App UI Kit (Community)".
Course slides are in Hungarian; code, comments and docs are in English.

## How to work in this repo

- **Style: minimal and educative.** The owner must understand every line and defend
  the architecture in class ("meg kell tudni indokolni a választott architekturális
  megoldásokat"). Prefer plain, readable code over clever abstractions, keep
  `build()` methods short, add a short comment where a design choice needs a reason.
- **Feature-based structure** (as recommended on the slides):
  `lib/core/` for the theme and shared widgets, `lib/features/<feature>/{models,data,presentation}`.
- **No hardcoded colors, spacing or text styles in widgets**: use `AppColors`,
  `AppSpacing`, `AppTextStyles` from `lib/core/theme/`.
- Widgets get their data through constructor parameters, so they stay reusable.
- Run `flutter analyze` and `flutter test` after changes. Keep `test/widget_test.dart` passing.
- Don't commit or push unless asked.

## Platforms

- Android and iOS, same Dart code, no platform branches in `lib/`.
- **iOS minimum is 27.0.** iOS 27 requires the UIScene lifecycle, so the runner is
  migrated: `ios/Runner/Info.plist` has a `UIApplicationSceneManifest` using
  `FlutterSceneDelegate`, and `AppDelegate.swift` conforms to
  `FlutterImplicitEngineDelegate` (plugins register in `didInitializeImplicitFlutterEngine`).
  This needs Flutter ≥ 3.38 (installed via Homebrew, `/opt/homebrew/share/flutter`).
  If an Xcode build complains about a precompiled header being modified, run
  `rm -rf ~/Library/Developer/Xcode/DerivedData/Runner-*` and `flutter clean`.
- Android has the `INTERNET` permission (needed for network images and the API).
- Simulator used: iPhone 18 Pro, iOS 27.2.

## Sprint 1 – done (From Figma to Flutter)

MP-01 project setup, MP-02 design system, MP-03 Home screen (progress card with
macro rings, recipe cards, bottom nav), MP-04 Recipe Details (photo, nutrition strip,
ingredients with servings +/-), MP-05 navigation with `Navigator.push`/`pop`,
MP-06 `Recipe`/`Ingredient` model with a hardcoded `RecipeRepository`, MP-07 Git.

Known weak spots, fine to fix while touching the code:
- "Today's Progress" numbers are hardcoded in `HomeScreen`.
- Flutter 3.50 deprecates `package:flutter/material.dart` (info-level lint); not migrated yet.

Figma inconsistencies already decided: energy shown in kcal (design says "100 k"),
"servings" instead of "serves", sensible ingredients for each recipe, recipe title
and category overlaid on Home cards.

## Sprint 2 – done (API Integration & Persistent Favorites)

`REST API → API Service (Dio) → Repository → Riverpod → UI`. Recipes from TheMealDB
`search.php?s=` (Dio config in `lib/core/network/dio_provider.dart`), `MealDto` →
`Recipe` mapping (trims, drops blank ingredient slots, named defaults, skips meals
without id), `FutureProvider` with loading / error (Retry) / empty states.
No nutrition or cooking time in the API: nullable nutrition ("N/A"), subtitle is
"category / area". Favorites: `FavoritesNotifier` (Set of IDs) + `FavoritesRepository`
(SharedPreferences, loaded in `main()`, injected via `sharedPreferencesProvider`),
`FavoriteButton` on Home cards and Details, Favorites tab. Riverpod 3 auto-retry is
disabled in `ProviderScope`. Tests override `recipeRepositoryProvider` with a fake.

## Sprint 3 – done (AI Meal Plan Generator)

Full plan and reasoning: `docs/sprint-3-plan.md`. Decisions:

- `MealPlanScreen` (Meal Plan tab) → `MealPlanController` (`AsyncNotifier<MealPlan?>`,
  null = nothing generated) → `MealPlanRepository` → `MealPlanAiService` (interface).
  Form values are local `setState` state; the result is Riverpod state.
- `MockMealPlanService` is the default (preference-aware, catalog-based, returns the
  contract JSON so it goes through real parsing/validation). `BackendMealPlanService`
  is used only with `--dart-define=AI_BACKEND_URL=...` (`lib/core/network/ai_dio_provider.dart`).
- Validation twice: structural in `MealPlanDto` (`MealPlanFormatException`; only repair:
  numeric-string calories), business in `MealPlanValidator` (day/meal counts and types,
  diet, exclusions; `MealPlanValidationException`). Every failure → `MealPlanException`
  with a user message; technical reasons only via `debugPrint`.
- Diet word lists in `diet_rules.dart`, whole-word matching; **keep in sync** with
  `backend/mealPlan.js`.
- Retry is manual only; a second `generate` while loading is ignored.
- `backend/`: Node + `groq-sdk` only. Key only in `backend/.env` (git-ignored, never in the
  app). Input check, per-IP daily limit, strict JSON schema, output check, one retry on
  invalid output, 502 `invalid_ai_response` / `ai_unavailable`, 400, 429.
- Local HTTP: iOS `NSAllowsLocalNetworking`, Android `usesCleartextTraffic` in the
  debug manifest only.
- Bottom nav: Today · Meal Plan · Favorites · Grocery List (placeholder; "Chat" removed).
- Tests: shared fakes in `test/helpers/fakes.dart`; integration test in
  `integration_test/` needs a simulator (`flutter test integration_test -d <id>`).

### Next (final project, not built yet)

Saving generated plans, shopping list from `ingredients`, persisted preferences, recipe
search with filters, own complex feature, 3–5 page technical doc, note on AI tool usage.
