import 'package:mobile/features/meal_plan/data/meal_plan_ai_service.dart';
import 'package:mobile/features/meal_plan/models/meal_plan_request.dart';
import 'package:mobile/features/recipes/data/recipe_repository.dart';
import 'package:mobile/features/recipes/models/recipe.dart';

// Fakes and test data shared by the widget, unit and integration tests.

/// Stands in for the real repository, so widget tests never hit the network.
/// [results] is consumed one call at a time: a `List<Recipe>` or an exception.
class FakeRecipeRepository implements RecipeRepository {
  FakeRecipeRepository(this.results);

  final List<Object> results;

  @override
  Future<List<Recipe>> getRecipes() async {
    final next = results.length > 1 ? results.removeAt(0) : results.first;
    if (next is Exception) throw next;
    return next as List<Recipe>;
  }
}

const salad = Recipe(
  id: '1',
  title: 'Sesame Chicken Salad',
  category: 'Chicken',
  area: 'Japanese',
  imageUrl: '',
  ingredients: [Ingredient('Chicken breasts', '250g')],
);

/// An AI service that answers with a function, so each test decides what
/// happens (return JSON, throw, wait on a Completer, …).
class FakeAiService implements MealPlanAiService {
  FakeAiService(this.onGenerate);

  final Future<Map<String, dynamic>> Function(MealPlanRequest) onGenerate;
  int calls = 0;

  @override
  Future<Map<String, dynamic>> generate(MealPlanRequest request) {
    calls++;
    return onGenerate(request);
  }
}

/// A valid plan JSON in the contract shape, [days] days with 3 meals each.
Map<String, dynamic> planJson({int days = 3}) => {
  'days': [
    for (var d = 1; d <= days; d++)
      {
        'day': d,
        'meals': [
          {
            'type': 'breakfast',
            'name': 'Overnight oats',
            'calories': 350,
            'ingredients': ['oats', 'almond milk'],
          },
          {
            'type': 'lunch',
            'name': 'Chickpea salad',
            'calories': 520,
            'ingredients': ['chickpeas', 'tomato'],
          },
          {
            'type': 'dinner',
            'name': 'Vegetable curry',
            'calories': 640,
            'ingredients': ['rice', 'coconut milk'],
          },
        ],
      },
  ],
};
