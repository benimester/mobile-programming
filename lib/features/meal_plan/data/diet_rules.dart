import '../models/meal_plan.dart';
import '../models/meal_plan_request.dart';

// A deliberately simple heuristic: word lists instead of real food knowledge.
// It catches the obvious mistakes ("chicken" in a vegetarian plan), but it can
// never be complete, which is why the slides call content validation hard
// (slide 88).
//
// KEEP IN SYNC with backend/mealPlan.js, which checks the same lists.

// dart format off
/// Forbidden for vegetarians (and vegans).
const meatAndFish = {
  'chicken', 'beef', 'pork', 'bacon', 'ham', 'sausage', 'turkey', 'lamb',
  'fish', 'salmon', 'tuna', 'shrimp', 'prawn', 'anchovy', 'gelatin',
};

/// Forbidden for vegans.
const animalProducts = {
  'egg', 'milk', 'cheese', 'butter', 'cream', 'yogurt', 'honey',
  ...meatAndFish,
};

/// Plant-based phrases that contain a forbidden word ("milk", "butter"),
/// removed from the text before checking.
const plantBasedExceptions = {
  'almond milk', 'oat milk', 'soy milk', 'coconut milk', 'coconut cream',
  'peanut butter', 'vegan cheese',
};
// dart format on

/// True if [meal] contains something the [diet] doesn't allow.
bool violatesDiet(Diet diet, PlannedMeal meal) {
  final forbidden = switch (diet) {
    Diet.regular => const <String>{},
    Diet.vegetarian => meatAndFish,
    Diet.vegan => animalProducts,
  };
  if (forbidden.isEmpty) return false;

  var text = mealText(meal);
  for (final phrase in plantBasedExceptions) {
    text = text.replaceAll(phrase, ' ');
  }
  return forbidden.any((word) => containsWord(text, word));
}

/// The meal's name and ingredients as one lowercase text.
String mealText(PlannedMeal meal) =>
    [meal.name, ...meal.ingredients].join(' | ').toLowerCase();

/// Whole-word match with an optional plural ("egg", "eggs"). Plain substrings
/// would wrongly flag "eggplant" (egg), "champignon" (ham), "butternut" (butter).
bool containsWord(String text, String word) {
  final pattern = RegExp(r'\b' + RegExp.escape(word) + r'(s|es)?\b');
  return pattern.hasMatch(text);
}
