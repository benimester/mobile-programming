import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/state_views.dart';
import '../models/meal_plan.dart';
import '../models/meal_plan_request.dart';
import '../providers/meal_plan_providers.dart';
import 'widgets/meal_plan_form.dart';
import 'widgets/meal_plan_view.dart';

/// "Meal Plan" tab: the generator form and the generated plan.
///
/// Two kinds of state: the form values are local, ephemeral UI state of this
/// one screen, so they live in this State with setState. The generated plan
/// is async state (loading / error / data), so it lives in Riverpod.
class MealPlanScreen extends ConsumerStatefulWidget {
  const MealPlanScreen({super.key});

  @override
  ConsumerState<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends ConsumerState<MealPlanScreen> {
  static const _maxExcluded = 10;

  Diet _diet = Diet.regular;
  int _days = 3;
  int _mealsPerDay = 3;
  final List<String> _excluded = [];
  final _excludedController = TextEditingController();

  @override
  void dispose() {
    _excludedController.dispose();
    super.dispose();
  }

  void _addExcluded() {
    final item = _excludedController.text.trim().toLowerCase();
    _excludedController.clear();
    if (item.isEmpty || _excluded.contains(item)) return;
    if (_excluded.length >= _maxExcluded) return;
    setState(() => _excluded.add(item));
  }

  void _generate() {
    final request = MealPlanRequest(
      diet: _diet,
      days: _days,
      mealsPerDay: _mealsPerDay,
      excludedIngredients: _excluded,
    );
    ref.read(mealPlanControllerProvider.notifier).generate(request);
  }

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(mealPlanControllerProvider);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          const Text('Meal Plan', style: AppTextStyles.title),
          MealPlanForm(
            diet: _diet,
            days: _days,
            mealsPerDay: _mealsPerDay,
            excluded: _excluded,
            excludedController: _excludedController,
            isLoading: plan.isLoading,
            onDietChanged: (value) => setState(() => _diet = value),
            onDaysChanged: (value) => setState(() => _days = value),
            onMealsPerDayChanged: (value) =>
                setState(() => _mealsPerDay = value),
            onAddExcluded: _addExcluded,
            onRemoveExcluded: (item) => setState(() => _excluded.remove(item)),
            onGenerate: _generate,
          ),
          _result(plan),
        ],
      ),
    );
  }

  /// One branch per state of the AsyncValue.
  Widget _result(AsyncValue<MealPlan?> plan) {
    return plan.when(
      // Show the spinner on retry too, not the previous error.
      skipLoadingOnRefresh: false,
      loading: () => const Column(
        children: [
          LoadingView(),
          Text('Generating your meal plan…', style: AppTextStyles.caption),
        ],
      ),
      error: (error, _) => ErrorView(
        message: error.toString(),
        onRetry: ref.read(mealPlanControllerProvider.notifier).retry,
      ),
      data: (plan) => plan == null
          ? const EmptyView(
              icon: Icons.restaurant_menu,
              message: 'Choose your preferences and tap Generate Meal Plan.',
            )
          : MealPlanView(plan: plan),
    );
  }
}
