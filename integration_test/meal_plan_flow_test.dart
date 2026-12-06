import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/core/storage/shared_preferences_provider.dart';
import 'package:mobile/features/meal_plan/data/mock_meal_plan_service.dart';
import 'package:mobile/features/meal_plan/presentation/widgets/day_card.dart';
import 'package:mobile/features/meal_plan/providers/meal_plan_providers.dart';
import 'package:mobile/features/recipes/providers/recipe_providers.dart';
import 'package:mobile/main.dart';

import '../test/helpers/fakes.dart';

/// Integration test (slide 79): the whole app on a device, several screens
/// working together. Only the external dependencies are replaced (network,
/// device storage, the AI's latency and randomness); everything else is real.
///
/// Run: `flutter test integration_test -d <simulator id>`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('favorite a recipe, then generate a vegan plan without tofu', (
    tester,
  ) async {
    // Arrange: start the real app.
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          recipeRepositoryProvider.overrideWithValue(
            FakeRecipeRepository([
              [salad],
            ]),
          ),
          mealPlanAiServiceProvider.overrideWithValue(
            MockMealPlanService(delay: Duration.zero, random: Random(1)),
          ),
        ],
        retry: (retryCount, error) => null,
        child: const MealPlannerApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Home → favorite the recipe → it shows up on the Favorites tab.
    expect(find.text(salad.title), findsOneWidget);
    await tester.tap(find.byTooltip('Add to favorites'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();
    expect(find.text(salad.title), findsOneWidget);

    // Meal Plan tab → vegan, 7 days, 2 meals, no tofu → generate.
    await tester.tap(find.text('Meal Plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vegan'));
    await tester.tap(find.text('7 days'));
    await tester.tap(find.text('2 meals'));
    await tester.enterText(find.byType(TextField), 'tofu');
    await tester.tap(find.byTooltip('Add excluded ingredient'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'tofu'), findsOneWidget);

    await tester.ensureVisible(find.text('Generate Meal Plan'));
    await tester.tap(find.text('Generate Meal Plan'));
    await tester.pumpAndSettle();

    // Assert: 7 day cards, no 8th, and no meal mentions tofu.
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('day-card-1')),
      300,
      scrollable: list,
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('day-card-7')),
      300,
      scrollable: list,
    );
    expect(find.byKey(const Key('day-card-8')), findsNothing);

    final tofuInPlan = find.descendant(
      of: find.byType(DayCard, skipOffstage: false),
      matching: find.textContaining(
        RegExp('tofu', caseSensitive: false),
        skipOffstage: false,
      ),
    );
    expect(tofuInPlan, findsNothing);
  });
}
