import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/meal_plan/data/meal_plan_repository.dart';
import 'package:mobile/features/meal_plan/data/meal_plan_validator.dart';
import 'package:mobile/features/meal_plan/models/meal_plan.dart';
import 'package:mobile/features/meal_plan/models/meal_plan_request.dart';

import 'helpers/fakes.dart';

/// Unit test 1: the repository's parsing, validation and error handling.
void main() {
  MealPlanRepository repositoryReturning(Map<String, dynamic> json) =>
      MealPlanRepository(
        FakeAiService((_) async => json),
        const MealPlanValidator(),
      );

  final threeDays = MealPlanRequest(
    diet: Diet.regular,
    days: 3,
    mealsPerDay: 3,
  );

  const invalidPlan = "Couldn't create a valid meal plan. Please try again.";

  test('valid JSON becomes a MealPlan with the requested structure', () async {
    // Arrange
    final repository = repositoryReturning(planJson(days: 3));

    // Act
    final plan = await repository.generate(threeDays);

    // Assert
    expect(plan.days, hasLength(3));
    for (final day in plan.days) {
      expect(day.meals.map((m) => m.type), [
        MealType.breakfast,
        MealType.lunch,
        MealType.dinner,
      ]);
    }
    expect(plan.days.first.totalCalories, 350 + 520 + 640);
  });

  test(
    'a numeric string calorie value is repaired, "kb. 350" is not',
    () async {
      final json = planJson(days: 3);
      final firstMeal = (json['days'] as List).first['meals'][0] as Map;

      firstMeal['calories'] = '350';
      final plan = await repositoryReturning(json).generate(threeDays);
      expect(plan.days.first.meals.first.calories, 350);

      firstMeal['calories'] = 'kb. 350';
      expect(
        repositoryReturning(json).generate(threeDays),
        throwsA(isA<MealPlanException>()),
      );
    },
  );

  test('a wrong number of days is rejected', () async {
    final repository = repositoryReturning(planJson(days: 2));

    expect(
      repository.generate(threeDays),
      throwsA(
        isA<MealPlanException>().having(
          (e) => e.message,
          'message',
          invalidPlan,
        ),
      ),
    );
  });

  test('chicken in a vegetarian plan is rejected', () async {
    final json = planJson(days: 1);
    final lunch = (json['days'] as List).first['meals'][1] as Map;
    lunch['ingredients'] = ['chicken', 'lettuce'];
    final vegetarian = MealPlanRequest(
      diet: Diet.vegetarian,
      days: 1,
      mealsPerDay: 3,
    );

    expect(
      repositoryReturning(json).generate(vegetarian),
      throwsA(
        isA<MealPlanException>().having(
          (e) => e.message,
          'message',
          invalidPlan,
        ),
      ),
    );
  });

  test('a timeout becomes a readable MealPlanException', () async {
    final repository = MealPlanRepository(
      FakeAiService(
        (_) => throw DioException(
          requestOptions: RequestOptions(path: '/meal-plan'),
          type: DioExceptionType.receiveTimeout,
        ),
      ),
      const MealPlanValidator(),
    );

    expect(
      repository.generate(threeDays),
      throwsA(
        isA<MealPlanException>().having(
          (e) => e.message,
          'message',
          'Generating took too long. Please try again.',
        ),
      ),
    );
  });
}
