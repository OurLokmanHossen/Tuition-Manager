import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tuition_manager/screens/onboarding/onboarding_screen.dart';

import 'app_font.dart';

void main() {
  setUpAll(loadAppFont);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<bool Function()> showOnboarding(WidgetTester tester) async {
    var done = false;
    await tester.pumpWidget(
      MaterialApp(home: OnboardingScreen(onDone: () => done = true)),
    );
    return () => done;
  }

  testWidgets('Next walks all pages, Get started finishes and is remembered', (
    tester,
  ) async {
    final isDone = await showOnboarding(tester);
    expect(await onboardingSeen(), isFalse);
    expect(find.text('Your Tuition, Simplified.'), findsOneWidget);

    for (final title in [
      'Never Lose Count Again.',
      'Plans Change. Stay Organized.',
      "Know What You've Earned.",
    ]) {
      await tester.tap(find.byTooltip('Next'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
    }

    // Last page: no Skip, button says Get started.
    expect(find.text('Skip'), findsNothing);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(isDone(), isTrue);
    expect(await onboardingSeen(), isTrue);
  });

  testWidgets('reduced motion: Next shows the next page at once', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await showOnboarding(tester);

    await tester.tap(find.byTooltip('Next'));
    await tester.pump(); // one frame, no animation time

    expect(find.text('Never Lose Count Again.'), findsOneWidget);
    expect(find.text('Your Tuition, Simplified.'), findsNothing);
  });

  testWidgets('Back goes to the previous page', (tester) async {
    await showOnboarding(tester);
    await tester.tap(find.byTooltip('Next'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Your Tuition, Simplified.'), findsOneWidget);
  });

  testWidgets('keyboard: Tab to Next, Enter turns the page', (tester) async {
    await showOnboarding(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab); // Skip
    await tester.sendKeyEvent(LogicalKeyboardKey.tab); // Next
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(find.text('Never Lose Count Again.'), findsOneWidget);
  });

  testWidgets('dots tell screen readers the page', (tester) async {
    await showOnboarding(tester);
    expect(find.bySemanticsLabel('Page 1 of 4'), findsOneWidget);

    await tester.tap(find.byTooltip('Next'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Page 2 of 4'), findsOneWidget);
  });

  testWidgets('text fades while the page is dragged', (tester) async {
    await showOnboarding(tester);
    final gesture = await tester.startGesture(const Offset(400, 300));
    await gesture.moveBy(const Offset(-20, 0)); // passes the touch slop
    await gesture.moveBy(const Offset(-200, 0)); // part way, not released
    await tester.pump();

    final fade = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.text('Your Tuition, Simplified.'),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(fade.opacity, lessThan(1));

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('Skip finishes from the first page', (tester) async {
    final isDone = await showOnboarding(tester);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(isDone(), isTrue);
    expect(await onboardingSeen(), isTrue);
  });

  // Normal phone, small phone, wide tablet; normal and 2x text.
  for (final screen in const [
    Size(390, 844),
    Size(320, 568),
    Size(1024, 768),
  ]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('every page fits on $screen with ${textScale}x text', (
        tester,
      ) async {
        tester.view.physicalSize = screen;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await showOnboarding(tester); // a layout overflow fails the test
        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byTooltip('Next'));
          await tester.pumpAndSettle();
        }

        expect(find.text('Get started').hitTestable(), findsOneWidget);
      });
    }
  }
}
