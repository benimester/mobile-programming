import 'package:dio/dio.dart';

import '../models/meal_plan_request.dart';
import 'meal_plan_ai_service.dart';
import 'meal_plan_dto.dart';

/// The real AI: calls our own backend (backend/server.js), which holds the
/// Groq key and talks to Groq. The app never sees the key (slide 42).
class BackendMealPlanService implements MealPlanAiService {
  const BackendMealPlanService(this._dio);

  final Dio _dio;

  @override
  Future<Map<String, dynamic>> generate(MealPlanRequest request) async {
    // Dio errors (timeout, 429, 502, …) are mapped by the repository.
    final response = await _dio.post<Map<String, dynamic>>(
      '/meal-plan',
      data: request.toJson(),
    );
    final data = response.data;
    if (data == null) throw const MealPlanFormatException('empty response');
    return data;
  }
}
