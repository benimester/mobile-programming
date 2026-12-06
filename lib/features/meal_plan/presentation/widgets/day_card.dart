import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../models/meal_plan.dart';

/// One day of the plan: "Day 1 · 1,750 kcal" and a row per meal.
/// Same border style as ProgressCard on Home.
class DayCard extends StatelessWidget {
  const DayCard({super.key, required this.day});

  final MealPlanDay day;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.textPrimary),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Day ${day.day}', style: AppTextStyles.heading),
              Text(
                '${formatThousands(day.totalCalories)} kcal',
                style: AppTextStyles.heading.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          for (final meal in day.meals) _MealRow(meal: meal),
        ],
      ),
    );
  }
}

class _MealRow extends StatelessWidget {
  const _MealRow({required this.meal});

  final PlannedMeal meal;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meal.type.label, style: AppTextStyles.caption),
                Text(meal.name, style: AppTextStyles.body),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text('${meal.calories} kcal', style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

/// 1750 → "1,750". A tiny helper instead of adding the intl package.
String formatThousands(int value) =>
    value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
