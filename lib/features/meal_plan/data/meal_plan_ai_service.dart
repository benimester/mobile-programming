import '../models/meal_plan_request.dart';

/// Generates a meal plan and returns the raw JSON (the contract in
/// docs/sprint-3-plan.md). The repository parses and validates it, so every
/// implementation (mock or real AI) is treated the same way.
abstract interface class MealPlanAiService {
  Future<Map<String, dynamic>> generate(MealPlanRequest request);
}
