import 'meal_plan.dart';

enum Diet {
  regular('Regular'),
  vegetarian('Vegetarian'),
  vegan('Vegan');

  const Diet(this.label);

  /// Text shown in the UI.
  final String label;

  /// Value sent to the backend (`'regular'`, …).
  String get apiName => name;
}

/// The user's preferences for one generation.
class MealPlanRequest {
  /// Excluded ingredients are normalised here, so every layer below gets
  /// clean data: trimmed, lowercase, no blanks, no duplicates.
  MealPlanRequest({
    required this.diet,
    required this.days,
    required this.mealsPerDay,
    List<String> excludedIngredients = const [],
  }) : excludedIngredients = List.unmodifiable({
         for (final item in excludedIngredients)
           if (item.trim().isNotEmpty) item.trim().toLowerCase(),
       });

  static const allowedDays = [1, 3, 7];
  static const allowedMealsPerDay = [2, 3];

  final Diet diet;
  final int days;
  final int mealsPerDay;
  final List<String> excludedIngredients;

  /// The meal types every day must have, in this order.
  List<MealType> get expectedMealTypes => mealsPerDay == 3
      ? const [MealType.breakfast, MealType.lunch, MealType.dinner]
      : const [MealType.lunch, MealType.dinner];

  /// The request body of `POST /meal-plan` (snake_case, like the backend).
  Map<String, dynamic> toJson() => {
    'diet': diet.apiName,
    'days': days,
    'meals_per_day': mealsPerDay,
    'excluded_ingredients': excludedIngredients,
  };
}
