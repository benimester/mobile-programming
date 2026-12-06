import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../models/meal_plan.dart';
import 'day_card.dart';

/// The generated plan: one DayCard per day.
/// A Column, because it sits inside the screen's ListView.
class MealPlanView extends StatelessWidget {
  const MealPlanView({super.key, required this.plan});

  final MealPlan plan;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final day in plan.days)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            // The key lets tests find and count the days.
            child: DayCard(key: Key('day-card-${day.day}'), day: day),
          ),
      ],
    );
  }
}
