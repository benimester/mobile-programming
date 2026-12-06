import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../models/meal_plan_request.dart';

/// The generator's preferences. Stateless: the values live in
/// MealPlanScreen's State, this widget only shows them and reports changes.
class MealPlanForm extends StatelessWidget {
  const MealPlanForm({
    super.key,
    required this.diet,
    required this.days,
    required this.mealsPerDay,
    required this.excluded,
    required this.excludedController,
    required this.isLoading,
    required this.onDietChanged,
    required this.onDaysChanged,
    required this.onMealsPerDayChanged,
    required this.onAddExcluded,
    required this.onRemoveExcluded,
    required this.onGenerate,
  });

  final Diet diet;
  final int days;
  final int mealsPerDay;
  final List<String> excluded;
  final TextEditingController excludedController;
  final bool isLoading;
  final ValueChanged<Diet> onDietChanged;
  final ValueChanged<int> onDaysChanged;
  final ValueChanged<int> onMealsPerDayChanged;
  final VoidCallback onAddExcluded;
  final ValueChanged<String> onRemoveExcluded;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Label('Diet'),
        _choice<Diet>(
          selected: diet,
          options: {for (final d in Diet.values) d: d.label},
          onChanged: onDietChanged,
        ),
        const _Label('Days'),
        _choice<int>(
          selected: days,
          // Unique labels ("3 days" vs "3 meals"), so tests can tap them.
          options: {
            for (final d in MealPlanRequest.allowedDays)
              d: d == 1 ? '1 day' : '$d days',
          },
          onChanged: onDaysChanged,
        ),
        const _Label('Meals per day'),
        _choice<int>(
          selected: mealsPerDay,
          options: {
            for (final m in MealPlanRequest.allowedMealsPerDay) m: '$m meals',
          },
          onChanged: onMealsPerDayChanged,
        ),
        const _Label('Excluded ingredients'),
        _excludedField(),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          // null disables the button: no second request while generating.
          onPressed: isLoading ? null : onGenerate,
          child: isLoading
              ? const _GeneratingLabel()
              : const Text('Generate Meal Plan'),
        ),
      ],
    );
  }

  /// One SegmentedButton for a single choice; [options] maps value → label.
  Widget _choice<T>({
    required T selected,
    required Map<T, String> options,
    required ValueChanged<T> onChanged,
  }) {
    return SegmentedButton<T>(
      showSelectedIcon: false,
      selected: {selected},
      onSelectionChanged: (values) => onChanged(values.first),
      segments: [
        for (final entry in options.entries)
          ButtonSegment(value: entry.key, label: Text(entry.value)),
      ],
    );
  }

  Widget _excludedField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: excludedController,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onAddExcluded(),
          decoration: InputDecoration(
            hintText: 'e.g. mushroom',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            suffixIcon: IconButton(
              tooltip: 'Add excluded ingredient',
              icon: const Icon(Icons.add),
              onPressed: onAddExcluded,
            ),
          ),
        ),
        if (excluded.isNotEmpty) const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final item in excluded)
              InputChip(
                label: Text(item),
                onDeleted: () => onRemoveExcluded(item),
              ),
          ],
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
      child: Text(text, style: AppTextStyles.heading),
    );
  }
}

/// Spinner + "Generating…" inside the disabled button.
class _GeneratingLabel extends StatelessWidget {
  const _GeneratingLabel();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: AppSpacing.md,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.textSecondary,
          ),
        ),
        SizedBox(width: AppSpacing.sm),
        Text('Generating…'),
      ],
    );
  }
}
