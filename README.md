# Meal Planner

Flutter mobile programming lab, built sprint by sprint from the Meal Planner
Figma design, for Android and iOS (minimum iOS 27.0).

- **Sprint 1** ("From Figma to Flutter"): Home and Recipe Details screens.
- **Sprint 2** ("API Integration & Persistent Favorites"): recipes from a REST
  API, loading / error / empty states, favorites saved on the device.
- **Sprint 3** ("AI Meal Plan Generator"): a Meal Plan tab that generates a
  plan from preferences, with a mock AI by default and Groq through our own
  backend.

## Run

```sh
flutter pub get
flutter run
flutter test
```

## Structure (feature-based)

```text
lib/
├── main.dart                       entry: loads SharedPreferences, ProviderScope, MaterialApp
├── core/
│   ├── app_shell.dart              bottom navigation + tabs (Today, Meal Plan, Favorites)
│   ├── theme/                      design system: colors, spacing, text styles, theme
│   ├── network/dio_provider.dart   Dio for TheMealDB (base URL, timeouts)
│   ├── network/ai_dio_provider.dart  Dio for our AI backend + AI_BACKEND_URL
│   ├── storage/                    SharedPreferences provider
│   └── widgets/state_views.dart    LoadingView, ErrorView (with Retry), EmptyView
└── features/
    ├── home/presentation/          HomeScreen, ProgressCard, MacroRing
    ├── recipes/
    │   ├── models/                 Recipe, Ingredient (domain models)
    │   ├── data/                   MealDto, RecipeApiService, RecipeRepository
    │   ├── providers/              Riverpod providers wiring the layers together
    │   └── presentation/           RecipeDetailsScreen, RecipeCard
    ├── favorites/
    │   ├── data/                   FavoritesRepository (SharedPreferences)
    │   ├── providers/              FavoritesNotifier, favoriteRecipesProvider
    │   └── presentation/           FavoritesScreen, FavoriteButton
    └── meal_plan/
        ├── models/                 MealPlan, MealPlanDay, PlannedMeal, MealPlanRequest
        ├── data/                   DTO, validator, diet rules, AI services, repository
        ├── providers/              service switch, repository, MealPlanController
        └── presentation/           MealPlanScreen, MealPlanForm, MealPlanView, DayCard
backend/                            Node server that holds the Groq key (see backend/README.md)
integration_test/                   whole-app test on a simulator
```

## Sprint 1

- **Reusable widgets:** `RecipeCard`, `MacroRing` and `ProgressCard` get all
  their data through constructor parameters.
- **Navigation:** `Navigator.push` with a `MaterialPageRoute` passes the tapped
  `Recipe` to `RecipeDetailsScreen`; the back button calls `Navigator.pop`.

## Sprint 2

### Layers

```text
TheMealDB REST API
      │  JSON
      ▼
RecipeApiService   (Dio)       HTTP only: sends the request, JSON → MealDto
      │  MealDto
      ▼
RecipeRepository               MealDto → Recipe, errors → RecipeException
      │  Recipe / RecipeException
      ▼
recipesProvider    (Riverpod)  holds the result as AsyncValue: loading / data / error
      │
      ▼
HomeScreen, FavoritesScreen    show one view per state, Retry = ref.invalidate(...)
```

Each layer only knows the one directly below it, so each can be changed or
replaced on its own:

- **API service** – the only place that talks HTTP. It uses one shared `Dio`
  instance (`dioProvider`) with the base URL and timeouts.
- **Repository** – the single source of truth for recipes. It maps DTOs to
  domain models and turns every failure into a `RecipeException` with a
  readable message: specific ones for Dio errors (timeout, no internet, server
  error), a generic one for anything else (e.g. unexpected JSON). Screens
  never see Dio, JSON or DTOs.
- **Providers** – Riverpod connects the layers (`recipeApiServiceProvider` →
  `recipeRepositoryProvider` → `recipesProvider`) and holds the state.
- **UI** – widgets only watch providers and render. `AsyncValue.when` gives a
  separate branch for loading, error (with a Retry button) and data, and an
  empty list shows the empty state.

### Why Riverpod

- **Async state built in.** `FutureProvider` exposes the request as an
  `AsyncValue`, so loading / error / data are explicit and none can be
  forgotten. Retry is just `ref.invalidate(recipesProvider)`.
- **Shared state without passing it down.** The favorites live in one
  `NotifierProvider`. Home cards, Details and the Favorites tab all watch it,
  so a change on one screen shows on the others at once, with no callbacks
  through constructors and no `setState` in parents.
- **Dependency injection.** Providers build their dependencies through `ref`,
  so a test can override one (`recipeRepositoryProvider` with a fake,
  `sharedPreferencesProvider` with mock storage) and the widget tests never
  touch the network.
- **Efficient rebuilds.** `FavoriteButton` uses `select` and only rebuilds
  when its own recipe's favorite flag changes.
- It is also the state management solution chosen by the course.

`setState` is still used where state is local to one widget (the selected tab
in `AppShell`). Riverpod is only for state that is shared or comes from outside.

Riverpod 3 retries failed providers automatically by default. This is turned
off in `ProviderScope` (`retry: (_, _) => null`) so a failed request shows the
error state right away and the user decides when to retry.

### DTO vs domain model

- **`MealDto`** (`recipes/data/meal_dto.dart`) mirrors TheMealDB's JSON
  exactly: field names like `strMeal`, every field nullable, the 20 numbered
  `strIngredientN` / `strMeasureN` fields collected into raw lists.
- **`Recipe`** (`recipes/models/recipe.dart`) is what the app works with:
  clean names, non-null where the UI needs a value, a real `List<Ingredient>`.
- **`MealDto.toRecipe()`** is the only place where the two meet. It trims
  text, drops empty ingredient slots, fills named defaults (`Untitled recipe`,
  `Other`, `Unknown`, `To taste`) and returns `null` for meals without an id,
  which the repository skips.

Why the split: the API's shape is not under our control. If it renames a
field or we switch to another API, only the DTO and its mapping change; the
screens, the favorites and the tests built on `Recipe` stay the same. All
null checks are in one place instead of spread over the widgets.

Gaps in the API are decided in the domain model, not hidden: TheMealDB has no
nutrition data, so the nutrition fields are nullable and Details shows `N/A`
instead of made-up numbers. It has no cooking time either, so the subtitle is
"category / area" (e.g. "Dessert / Uruguayan"). Ingredient measures are free
text ("1 1/2 L", "To taste"), so they are shown as-is and the servings +/-
control from sprint 1 was removed.

### Why SharedPreferences for favorites

- **The data is tiny and simple.** Only the favorite recipe IDs are stored, as
  one string list (`favorite_recipe_ids`). The recipe data itself always comes
  from the repository, so there is nothing to keep in sync.
- **Key-value is enough.** There are no relations, queries or large records,
  which is what SQLite would be for (the course slides suggest
  SharedPreferences or SQLite for favorites).
- **Synchronous reads after one load.** `main()` awaits
  `SharedPreferences.getInstance()` once and injects it through
  `sharedPreferencesProvider`. After that `FavoritesNotifier.build()` reads the
  IDs synchronously, so favorites never need their own loading state.
- **Persistence is behind a repository.** `FavoritesRepository` has just
  `load()` and `save()`, so moving to SQLite later would not touch the
  notifier or the UI.

`toggle()` updates the state first and saves in the background, so the heart
reacts instantly. A restart creates a new notifier, which loads the saved IDs
again (covered by `test/favorites_test.dart`).

### Tests

- `widget_test.dart` – navigation, error → Retry, empty state, a favorite
  added on Home appearing on the Favorites tab (uses a fake repository).
- `meal_dto_test.dart` – JSON → `Recipe` mapping, defaults, skipped meals.
- `recipe_repository_test.dart` – Dio and non-Dio errors become `RecipeException`.
- `favorites_test.dart` – toggling, and favorites surviving a restart.

## Sprint 3

### Layers

```text
MealPlanScreen (form, local state)          ── UI
      │ generate(request)
      ▼
mealPlanControllerProvider (AsyncNotifier)  ── state: AsyncValue<MealPlan?>
      │
      ▼
MealPlanRepository                          ── parse (DTO) → validate (business) → MealPlan,
      │                                        every failure → MealPlanException
      ▼
MealPlanAiService (interface)               ── returns raw JSON map
   ├── MockMealPlanService                     default: builds a plan from a local catalog
   └── BackendMealPlanService (Dio)            with AI_BACKEND_URL: POST /meal-plan
                                                     │
                                                     ▼
                                     backend/server.js (Node)  ── input check, rate limit,
                                                     │            prompt, output check
                                                     ▼
                                     Groq chat completions (strict JSON schema)
```

### Why a backend holds the Groq key

Anything shipped inside an app can be extracted, and a bundled `.env` is no
better. So the app only knows the backend's URL (not a secret); the key lives
in `backend/.env` on the server. The backend also checks the input, limits
requests per day (every AI call costs money) and checks the AI's output before
returning it. See [backend/README.md](backend/README.md).

### Mock by default, same JSON as the real AI

`MockMealPlanService` is the default: it works offline, costs nothing and the
tests use it. It follows the preferences (diet, days, meals per day, excluded
ingredients) by picking from a small catalog, and returns **the same JSON** as
the backend, not domain objects. So the mock goes through the same parsing and
validation as a real AI answer; swapping the service changes nothing else.

### Two kinds of validation

1. **Structural** (`MealPlanDto`): is it the JSON we expect? Fields present,
   right types, known meal types, calories > 0. One safe repair: calories sent
   as a numeric string (`"350"`) become `350`; anything vaguer (`"kb. 350"`) is
   rejected rather than guessed.
2. **Business** (`MealPlanValidator`): does the plan match the request? Right
   number of days numbered 1..n, right meals per day in order
   (3 = breakfast/lunch/dinner, 2 = lunch/dinner), diet respected, no excluded
   ingredient. The diet check is a word-list heuristic (`diet_rules.dart`) with
   whole-word matching, so "eggplant" doesn't count as "egg".

The backend runs the same business rules too, but the app never trusts a
response blindly. Invalid output is an error with Retry, never "fixed".

### Errors

| Cause | Message |
| --- | --- |
| timeout | Generating took too long. Please try again. |
| no connection | Can't reach the meal plan server. |
| HTTP 429 | Daily generation limit reached. Try again tomorrow. |
| HTTP 400 | The meal plan request was not accepted. |
| other HTTP error, invalid JSON, plan breaks the rules | Couldn't create a valid meal plan. Please try again. |
| mock finds no meal for a slot | No meals match your preferences. Try removing some excluded ingredients. |
| anything else | Something went wrong while generating the meal plan. |

Retry is always manual (each call may cost money). The Generate button is
disabled while generating, and the controller ignores a second call, so a
double tap never sends two requests.

### State

- The **form values** are local `setState` state in `MealPlanScreen`:
  ephemeral, used by one screen only.
- The **generated plan** is Riverpod state (`MealPlanController`, an
  `AsyncNotifier<MealPlan?>`): `null` = nothing generated yet (empty state),
  then loading / error / data. It's an `AsyncNotifier` rather than a
  `FutureProvider` because generation starts on a button tap, with arguments.

### Run

```sh
flutter run -d <simulator>                                                      # mock AI
cd backend && npm install && npm start                                          # backend (needs backend/.env)
flutter run -d <simulator> --dart-define=AI_BACKEND_URL=http://localhost:8787   # Groq via backend (iOS)
flutter run -d <emulator> --dart-define=AI_BACKEND_URL=http://10.0.2.2:8787     # Groq via backend (Android)
```

Plain HTTP to the local backend is allowed only for local addresses on iOS
(`NSAllowsLocalNetworking`) and only in debug builds on Android
(`usesCleartextTraffic` in the debug manifest).

### Tests

| Type | File | Checks |
| --- | --- | --- |
| unit | `meal_plan_repository_test.dart` | valid JSON → plan structure and daily totals; the `"350"` repair; wrong day count and chicken in a vegetarian plan rejected; timeout → readable error |
| unit | `mock_meal_plan_service_test.dart` | the mock follows every diet × days × meals combination and exclusions; impossible exclusions → error |
| widget | `meal_plan_screen_test.dart` | loading state disables the button (no second request), then the right number of day cards |
| widget | `meal_plan_screen_test.dart` | an error shows Retry, Retry generates again |
| integration | `integration_test/meal_plan_flow_test.dart` | whole app: favorite a recipe, see it on Favorites, generate a vegan 7-day plan without tofu |

Tests never check the AI's exact text, only structure and behaviour. Shared
fakes are in `test/helpers/fakes.dart`.

```sh
flutter test                                    # unit + widget
flutter test integration_test -d <simulator>    # integration (needs a simulator)
```
