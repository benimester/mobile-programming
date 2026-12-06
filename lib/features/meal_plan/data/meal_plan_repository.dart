import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/meal_plan.dart';
import '../models/meal_plan_request.dart';
import 'meal_plan_ai_service.dart';
import 'meal_plan_dto.dart';
import 'meal_plan_validator.dart';
import 'mock_meal_plan_service.dart';

/// Single source of truth for meal plans: service → parse (DTO) → validate.
/// The UI only ever sees a valid [MealPlan] or a [MealPlanException].
class MealPlanRepository {
  const MealPlanRepository(this._service, this._validator);

  final MealPlanAiService _service;
  final MealPlanValidator _validator;

  static const _invalidPlanMessage =
      "Couldn't create a valid meal plan. Please try again.";

  Future<MealPlan> generate(MealPlanRequest request) async {
    try {
      final json = await _service.generate(request);
      final plan = MealPlanDto.fromJson(json); // structural validation
      _validator.validate(plan, request); // business validation
      return plan;
    } on DioException catch (e) {
      throw MealPlanException(_messageFor(e));
    } on MealPlanFormatException catch (e) {
      // The technical reason goes to the log (DevTools), never to the UI.
      debugPrint('Invalid meal plan JSON: ${e.reason}');
      throw const MealPlanException(_invalidPlanMessage);
    } on MealPlanValidationException catch (e) {
      debugPrint('Meal plan does not match the request: ${e.reason}');
      throw const MealPlanException(_invalidPlanMessage);
    } on NoMatchingMealsException {
      throw const MealPlanException(
        'No meals match your preferences. '
        'Try removing some excluded ingredients.',
      );
    } catch (e) {
      debugPrint('Unexpected meal plan error: $e');
      throw const MealPlanException(
        'Something went wrong while generating the meal plan.',
      );
    }
  }

  /// Turns a technical Dio error into a message the user can read.
  String _messageFor(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Generating took too long. Please try again.';
      case DioExceptionType.connectionError:
        return "Can't reach the meal plan server.";
      case DioExceptionType.badResponse:
        return switch (e.response?.statusCode) {
          429 => 'Daily generation limit reached. Try again tomorrow.',
          400 => 'The meal plan request was not accepted.',
          _ => _invalidPlanMessage, // e.g. 502 invalid_ai_response
        };
      default:
        return 'Something went wrong while generating the meal plan.';
    }
  }
}

/// Error the UI can show directly, through [message].
class MealPlanException implements Exception {
  const MealPlanException(this.message);

  final String message;

  @override
  String toString() => message;
}
