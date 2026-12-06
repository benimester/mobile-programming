import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/ai_dio_provider.dart';
import '../data/backend_meal_plan_service.dart';
import '../data/meal_plan_ai_service.dart';
import '../data/meal_plan_repository.dart';
import '../data/meal_plan_validator.dart';
import '../data/mock_meal_plan_service.dart';
import '../models/meal_plan.dart';
import '../models/meal_plan_request.dart';

// The layers are wired together here:
// AI service (mock or backend) -> MealPlanRepository -> controller -> UI.
// Tests override mealPlanAiServiceProvider with a fake.

/// The mock is the default; the real backend only with the dart-define.
final mealPlanAiServiceProvider = Provider<MealPlanAiService>((ref) {
  return aiBackendUrl.isEmpty
      ? MockMealPlanService()
      : BackendMealPlanService(ref.watch(aiDioProvider));
});

final mealPlanValidatorProvider = Provider<MealPlanValidator>((ref) {
  return const MealPlanValidator();
});

final mealPlanRepositoryProvider = Provider<MealPlanRepository>((ref) {
  return MealPlanRepository(
    ref.watch(mealPlanAiServiceProvider),
    ref.watch(mealPlanValidatorProvider),
  );
});

/// The generated plan as an AsyncValue: null data = nothing generated yet.
/// An AsyncNotifier (not a FutureProvider), because generation starts on a
/// button tap with the user's request, not when the screen is built.
class MealPlanController extends AsyncNotifier<MealPlan?> {
  MealPlanRequest? _lastRequest;

  @override
  FutureOr<MealPlan?> build() => null;

  Future<void> generate(MealPlanRequest request) async {
    // A second tap while generating must not send a second (paid) request.
    if (state.isLoading) return;
    _lastRequest = request;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(mealPlanRepositoryProvider).generate(request),
    );
  }

  /// Manual retry with the same request: every AI call may cost money,
  /// so the app never retries by itself.
  Future<void> retry() async {
    final last = _lastRequest;
    if (last != null) await generate(last);
  }
}

final mealPlanControllerProvider =
    AsyncNotifierProvider<MealPlanController, MealPlan?>(
      MealPlanController.new,
    );
