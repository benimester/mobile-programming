import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/meal_plan/data/meal_plan_dto.dart';
import 'package:mobile/features/meal_plan/data/meal_plan_validator.dart';
import 'package:mobile/features/meal_plan/data/mock_meal_plan_service.dart';
import 'package:mobile/features/meal_plan/models/meal_plan.dart';
import 'package:mobile/features/meal_plan/models/meal_plan_request.dart';

/// Unit test 2: the mock follows the preferences instead of returning a
/// fixed answer (slide 117), and its output passes the real validation.
void main() {
  MockMealPlanService mock() =>
      MockMealPlanService(delay: Duration.zero, random: Random(1));

  Future<MealPlan> generateAndValidate(MealPlanRequest request) async {
    final json = await mock().generate(request);
    final plan = MealPlanDto.fromJson(json);
    const MealPlanValidator().validate(plan, request);
    return plan;
  }

  test('vegan, 7 days, 2 meals, no tofu', () async {
    // Arrange
    final request = MealPlanRequest(
      diet: Diet.vegan,
      days: 7,
      mealsPerDay: 2,
      excludedIngredients: ['tofu'],
    );

    // Act
    final plan = await generateAndValidate(request);

    // Assert
    expect(plan.days, hasLength(7));
    for (final day in plan.days) {
      expect(day.meals.map((m) => m.type), [MealType.lunch, MealType.dinner]);
      for (final meal in day.meals) {
        expect(meal.name.toLowerCase(), isNot(contains('tofu')));
        expect(meal.ingredients, everyElement(isNot(contains('tofu'))));
      }
    }
  });

  test('every diet × days × meals combination passes the validator', () async {
    for (final diet in Diet.values) {
      for (final days in MealPlanRequest.allowedDays) {
        for (final mealsPerDay in MealPlanRequest.allowedMealsPerDay) {
          final request = MealPlanRequest(
            diet: diet,
            days: days,
            mealsPerDay: mealsPerDay,
          );

          final plan = await generateAndValidate(request);

          expect(plan.days, hasLength(days), reason: '$diet $days days');
          expect(plan.days.first.meals, hasLength(mealsPerDay));
        }
      }
    }
  });

  test('too many exclusions throw NoMatchingMealsException', () async {
    // Every vegan breakfast in the catalog uses one of these.
    final request = MealPlanRequest(
      diet: Diet.vegan,
      days: 1,
      mealsPerDay: 3,
      excludedIngredients: ['oats', 'tofu', 'bread'],
    );

    expect(mock().generate(request), throwsA(isA<NoMatchingMealsException>()));
  });
}
