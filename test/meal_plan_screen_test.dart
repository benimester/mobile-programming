import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/meal_plan/presentation/meal_plan_screen.dart';
import 'package:mobile/features/meal_plan/providers/meal_plan_providers.dart';

import 'helpers/fakes.dart';

/// Pumps only the Meal Plan screen, with [service] instead of the real AI.
Future<void> _pumpScreen(WidgetTester tester, FakeAiService service) async {
  // Phone-sized screen instead of the default 800x600 test surface.
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [mealPlanAiServiceProvider.overrideWithValue(service)],
      retry: (retryCount, error) => null,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: MealPlanScreen()),
      ),
    ),
  );
}

FilledButton _generateButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

/// Taps the Generate button, scrolling to it first if needed.
Future<void> _tapGenerate(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Generate Meal Plan'));
  await tester.tap(find.text('Generate Meal Plan'));
}

/// Scrolls the screen's ListView until [finder] is visible. The first
/// Scrollable is the ListView; the TextField inside it has its own one.
Future<void> _scrollTo(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);

void main() {
  testWidgets('generating shows loading, disables the button, then the plan', (
    tester,
  ) async {
    // Arrange: the "AI" answers only when we complete the Completer.
    final completer = Completer<Map<String, dynamic>>();
    final service = FakeAiService((_) => completer.future);
    await _pumpScreen(tester, service);
    expect(find.textContaining('Choose your preferences'), findsOneWidget);

    // Act
    await tester.tap(find.text('Vegetarian'));
    await tester.tap(find.text('3 days'));
    await _tapGenerate(tester);
    await tester.pump();

    // Assert: loading state, button disabled, a second tap sends nothing.
    expect(_generateButton(tester).onPressed, isNull);
    expect(find.text('Generating your meal plan…'), findsOneWidget);
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    expect(service.calls, 1);

    // Act: the AI answers.
    completer.complete(planJson(days: 3));
    await tester.pumpAndSettle();

    // Assert: three days, no fourth, button enabled again.
    for (var day = 1; day <= 3; day++) {
      await _scrollTo(tester, find.byKey(Key('day-card-$day')));
      expect(find.byKey(Key('day-card-$day')), findsOneWidget);
    }
    expect(find.byKey(const Key('day-card-4')), findsNothing);
    expect(_generateButton(tester).onPressed, isNotNull);
  });

  testWidgets('an error shows Retry, and Retry generates again', (
    tester,
  ) async {
    // Arrange: the first call fails, the second succeeds.
    var firstCall = true;
    final service = FakeAiService((_) async {
      if (firstCall) {
        firstCall = false;
        throw DioException.connectionError(
          requestOptions: RequestOptions(path: '/meal-plan'),
          reason: 'test',
        );
      }
      return planJson(days: 3);
    });
    await _pumpScreen(tester, service);

    // Act
    await _tapGenerate(tester);
    await tester.pumpAndSettle();

    // Assert: the error state.
    const error = "Can't reach the meal plan server.";
    await _scrollTo(tester, find.text('Retry'));
    expect(find.text(error), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    // Act: the server is back, tap Retry.
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    // Assert
    await _scrollTo(tester, find.byKey(const Key('day-card-1')));
    expect(find.byKey(const Key('day-card-1')), findsOneWidget);
    expect(find.text(error), findsNothing);
    expect(service.calls, 2);
  });
}
