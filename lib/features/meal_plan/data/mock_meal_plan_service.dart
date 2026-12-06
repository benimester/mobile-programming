import 'dart:math';

import '../models/meal_plan.dart';
import '../models/meal_plan_request.dart';
import 'diet_rules.dart';
import 'meal_plan_ai_service.dart';

/// Simulates the AI without network or cost: builds a plan from a local
/// catalog, following the preferences (slide 117: a mock must react to the
/// input, not return a fixed answer). It returns JSON, not domain objects,
/// so the repository's parsing and validation run on mock output too.
class MockMealPlanService implements MealPlanAiService {
  MockMealPlanService({
    this.delay = const Duration(milliseconds: 1500),
    Random? random,
  }) : _random = random ?? Random();

  /// Simulated AI latency, so the loading state is visible (slides 51–52).
  /// Tests pass Duration.zero.
  final Duration delay;

  /// Injected so tests can pass a seeded Random and get repeatable plans.
  final Random _random;

  @override
  Future<Map<String, dynamic>> generate(MealPlanRequest request) async {
    await Future<void>.delayed(delay);

    final days = <Map<String, dynamic>>[];
    // The previous day's pick per meal type, to avoid repeating it.
    final previous = <MealType, _CatalogMeal>{};

    for (var day = 1; day <= request.days; day++) {
      final meals = <Map<String, dynamic>>[];
      for (final type in request.expectedMealTypes) {
        final meal = _pick(_candidates(type, request), previous[type]);
        previous[type] = meal;
        meals.add(meal.toJson());
      }
      days.add({'day': day, 'meals': meals});
    }
    return {'days': days};
  }

  /// Catalog meals of [type] that fit the diet and avoid every exclusion.
  List<_CatalogMeal> _candidates(MealType type, MealPlanRequest request) {
    final result = _catalog.where((meal) {
      if (meal.type != type || !meal.diets.contains(request.diet)) {
        return false;
      }
      final text = [meal.name, ...meal.ingredients].join(' | ').toLowerCase();
      return !request.excludedIngredients.any((e) => containsWord(text, e));
    }).toList();

    if (result.isEmpty) throw NoMatchingMealsException(type);
    return result;
  }

  _CatalogMeal _pick(List<_CatalogMeal> candidates, _CatalogMeal? previous) {
    final options = candidates.length > 1
        ? candidates.where((meal) => meal != previous).toList()
        : candidates;
    return options[_random.nextInt(options.length)];
  }
}

/// No catalog meal fits the preferences (usually: too many exclusions).
class NoMatchingMealsException implements Exception {
  const NoMatchingMealsException(this.type);

  final MealType type;

  @override
  String toString() => 'NoMatchingMealsException: no ${type.name} fits';
}

class _CatalogMeal {
  const _CatalogMeal(
    this.type,
    this.diets,
    this.name,
    this.calories,
    this.ingredients,
  );

  final MealType type;
  final Set<Diet> diets;
  final String name;
  final int calories;
  final List<String> ingredients;

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'name': name,
    'calories': calories,
    'ingredients': ingredients,
  };
}

// Which diets a meal fits: a vegan meal fits all three diets,
// a vegetarian meal fits vegetarian and regular.
const _vegan = {Diet.regular, Diet.vegetarian, Diet.vegan};
const _vegetarian = {Diet.regular, Diet.vegetarian};
const _regular = {Diet.regular};

const _b = MealType.breakfast;
const _l = MealType.lunch;
const _d = MealType.dinner;

// One meal per line, so the catalog reads like a table.
// dart format off
const _catalog = [
  // Breakfast
  _CatalogMeal(_b, _vegan, 'Overnight oats with berries', 350, ['oats', 'almond milk', 'blueberries', 'chia seeds']),
  _CatalogMeal(_b, _vegan, 'Tofu scramble on toast', 420, ['tofu', 'bread', 'spinach', 'turmeric']),
  _CatalogMeal(_b, _vegan, 'Peanut butter banana toast', 400, ['bread', 'peanut butter', 'banana']),
  _CatalogMeal(_b, _vegetarian, 'Greek yogurt with granola', 330, ['yogurt', 'granola', 'honey', 'strawberries']),
  _CatalogMeal(_b, _vegetarian, 'Cheese omelette', 380, ['eggs', 'cheese', 'butter', 'chives']),
  _CatalogMeal(_b, _vegetarian, 'Pancakes with maple syrup', 450, ['flour', 'milk', 'eggs', 'maple syrup']),
  _CatalogMeal(_b, _regular, 'Bacon and eggs', 520, ['bacon', 'eggs', 'bread']),
  _CatalogMeal(_b, _regular, 'Smoked salmon bagel', 480, ['bagel', 'salmon', 'cream cheese', 'capers']),
  // Lunch
  _CatalogMeal(_l, _vegan, 'Chickpea salad', 520, ['chickpeas', 'cucumber', 'tomato', 'olive oil']),
  _CatalogMeal(_l, _vegan, 'Lentil soup', 450, ['lentils', 'carrot', 'onion', 'celery']),
  _CatalogMeal(_l, _vegan, 'Falafel wrap', 600, ['falafel', 'tortilla', 'hummus', 'lettuce']),
  _CatalogMeal(_l, _vegetarian, 'Caprese sandwich', 550, ['bread', 'mozzarella', 'tomato', 'basil']),
  _CatalogMeal(_l, _vegetarian, 'Spinach and feta quiche', 580, ['eggs', 'feta', 'spinach', 'pastry']),
  _CatalogMeal(_l, _vegetarian, 'Mushroom risotto', 620, ['rice', 'mushrooms', 'parmesan', 'butter']),
  _CatalogMeal(_l, _regular, 'Chicken Caesar salad', 560, ['chicken', 'lettuce', 'parmesan', 'croutons']),
  _CatalogMeal(_l, _regular, 'Tuna sandwich', 500, ['tuna', 'bread', 'mayonnaise', 'lettuce']),
  // Dinner
  _CatalogMeal(_d, _vegan, 'Vegetable curry with rice', 640, ['rice', 'coconut milk', 'potato', 'spinach', 'curry paste']),
  _CatalogMeal(_d, _vegan, 'Spaghetti with tomato sauce', 600, ['spaghetti', 'tomato', 'garlic', 'basil', 'olive oil']),
  _CatalogMeal(_d, _vegan, 'Tofu stir-fry with noodles', 580, ['tofu', 'noodles', 'broccoli', 'soy sauce']),
  _CatalogMeal(_d, _vegetarian, 'Vegetable lasagne', 700, ['lasagne sheets', 'ricotta', 'zucchini', 'tomato']),
  _CatalogMeal(_d, _vegetarian, 'Cheese and bean quesadilla', 650, ['tortilla', 'cheese', 'black beans', 'peppers']),
  _CatalogMeal(_d, _vegetarian, 'Eggplant parmigiana', 620, ['eggplant', 'mozzarella', 'parmesan', 'tomato']),
  _CatalogMeal(_d, _regular, 'Grilled salmon with potatoes', 680, ['salmon', 'potatoes', 'lemon', 'dill']),
  _CatalogMeal(_d, _regular, 'Beef chili', 720, ['beef', 'kidney beans', 'tomato', 'onion']),
];
// dart format on
