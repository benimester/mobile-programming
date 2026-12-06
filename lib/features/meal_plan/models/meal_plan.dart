/// Domain models of a generated meal plan. No JSON here: parsing lives in
/// `data/meal_plan_dto.dart`, so the rest of the app never sees the AI's format.
library;

enum MealType {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner');

  const MealType(this.label);

  final String label;

  /// Returns null for an unknown name, so the caller decides what to do.
  static MealType? fromName(String name) {
    for (final type in values) {
      if (type.name == name) return type;
    }
    return null;
  }
}

class PlannedMeal {
  const PlannedMeal({
    required this.type,
    required this.name,
    required this.calories,
    this.ingredients = const [],
  });

  final MealType type;
  final String name;
  final int calories;

  /// Needed to check excluded ingredients, and later for the shopping list.
  final List<String> ingredients;
}

class MealPlanDay {
  const MealPlanDay({required this.day, required this.meals});

  /// 1-based day number ("Day 1").
  final int day;
  final List<PlannedMeal> meals;

  int get totalCalories => meals.fold(0, (sum, meal) => sum + meal.calories);
}

class MealPlan {
  const MealPlan({required this.days});

  final List<MealPlanDay> days;
}
