import '../models/meal_plan.dart';

/// Structural validation: turns the AI's raw JSON into a [MealPlan], or throws
/// [MealPlanFormatException] if a field is missing or has the wrong type.
/// Whether the plan fits the request (day count, diet, …) is checked later,
/// by `MealPlanValidator`. If the JSON format changes, only this file changes.
abstract final class MealPlanDto {
  static MealPlan fromJson(Map<String, dynamic> json) {
    final days = json['days'];
    if (days is! List || days.isEmpty) {
      throw const MealPlanFormatException('"days" must be a non-empty list');
    }
    return MealPlan(days: [for (final day in days) _day(day)]);
  }

  static MealPlanDay _day(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const MealPlanFormatException('a day is not an object');
    }
    final number = json['day'];
    final meals = json['meals'];
    if (number is! int) {
      throw const MealPlanFormatException('"day" must be an integer');
    }
    if (meals is! List || meals.isEmpty) {
      throw MealPlanFormatException('day $number has no meals');
    }
    return MealPlanDay(day: number, meals: [for (final m in meals) _meal(m)]);
  }

  static PlannedMeal _meal(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const MealPlanFormatException('a meal is not an object');
    }

    final typeName = json['type'];
    final type = typeName is String ? MealType.fromName(typeName) : null;
    if (type == null) {
      throw MealPlanFormatException('unknown meal type: $typeName');
    }

    final name = json['name'];
    if (name is! String || name.trim().isEmpty) {
      throw const MealPlanFormatException('a meal has no name');
    }

    final calories = _calories(json['calories']);
    if (calories == null || calories <= 0) {
      throw MealPlanFormatException('invalid calories: ${json['calories']}');
    }

    final ingredients = json['ingredients'];
    if (ingredients is! List || ingredients.any((i) => i is! String)) {
      throw const MealPlanFormatException('"ingredients" must be strings');
    }

    return PlannedMeal(
      type: type,
      name: name.trim(),
      calories: calories,
      ingredients: [for (final i in ingredients) (i as String).trim()],
    );
  }

  /// The one repair we allow (slide 71): a number sent as a string ("350")
  /// is unambiguous, so it is safe to accept. Anything vaguer, like
  /// "kb. 350", is rejected: guessing would hide a bad AI answer.
  static int? _calories(Object? value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value.trim());
    return null;
  }
}

/// The JSON doesn't have the expected shape. [reason] is for logs only.
class MealPlanFormatException implements Exception {
  const MealPlanFormatException(this.reason);

  final String reason;

  @override
  String toString() => 'MealPlanFormatException: $reason';
}
