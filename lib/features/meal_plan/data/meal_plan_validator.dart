import '../models/meal_plan.dart';
import '../models/meal_plan_request.dart';
import 'diet_rules.dart';

/// Business validation (slide 68): the JSON is well-formed (the DTO checked
/// that), but does the plan actually match what the user asked for?
/// Plain Dart, no Flutter, so it is easy to unit test.
class MealPlanValidator {
  const MealPlanValidator();

  /// Throws [MealPlanValidationException] on the first problem found.
  void validate(MealPlan plan, MealPlanRequest request) {
    if (plan.days.length != request.days) {
      _fail('expected ${request.days} days, got ${plan.days.length}');
    }

    for (var i = 0; i < plan.days.length; i++) {
      final day = plan.days[i];
      if (day.day != i + 1) _fail('day ${i + 1} is numbered ${day.day}');
      _validateDay(day, request);
    }
  }

  void _validateDay(MealPlanDay day, MealPlanRequest request) {
    final expected = request.expectedMealTypes;
    if (day.meals.length != expected.length) {
      _fail('day ${day.day}: expected ${expected.length} meals');
    }

    for (var i = 0; i < day.meals.length; i++) {
      final meal = day.meals[i];
      if (meal.type != expected[i]) {
        _fail('day ${day.day}: meal ${i + 1} should be ${expected[i].name}');
      }
      if (violatesDiet(request.diet, meal)) {
        _fail('day ${day.day}: "${meal.name}" is not ${request.diet.apiName}');
      }
      final text = mealText(meal);
      for (final excluded in request.excludedIngredients) {
        if (containsWord(text, excluded)) {
          _fail('day ${day.day}: "${meal.name}" contains $excluded');
        }
      }
    }
  }

  Never _fail(String reason) => throw MealPlanValidationException(reason);
}

/// The plan doesn't match the request. [reason] is for logs only.
class MealPlanValidationException implements Exception {
  const MealPlanValidationException(this.reason);

  final String reason;

  @override
  String toString() => 'MealPlanValidationException: $reason';
}
