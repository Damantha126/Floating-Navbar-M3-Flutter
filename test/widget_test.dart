import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:floating_navbar/main.dart';
import 'package:floating_navbar/navigation/navbar.dart';

Offset navOffset(WidgetTester tester) {
  final slide = tester.widget<AnimatedSlide>(
    find.ancestor(
      of: find.byType(SpringFloatingNavBar),
      matching: find.byType(AnimatedSlide),
    ),
  );
  return slide.offset;
}

Finder navItem(String label) => find.descendant(
  of: find.byType(SpringFloatingNavBar),
  matching: find.text(label),
);

void main() {
  testWidgets('tapping a tab switches the page and title', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.widgetWithText(AppBar, 'Home'), findsOneWidget);

    await tester.tap(navItem('Tasks'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Tasks'), findsOneWidget);
    // The create button grows into a labelled pill on the Tasks tab.
    expect(find.text('Create'), findsOneWidget);

    await tester.tap(navItem('Cards'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Cards'), findsOneWidget);
  });

  testWidgets('scrolling while pages cross-fade does not throw', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(navItem('Team'));
    await tester.pump(const Duration(milliseconds: 100)); // mid-transition
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('navbar hides on scroll down and comes back on back press', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(navItem('Docs'));
    await tester.pumpAndSettle();
    expect(navOffset(tester), Offset.zero);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(navOffset(tester), isNot(Offset.zero));

    // System back goes to Home; the navbar must not stay hidden there.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Home'), findsOneWidget);
    expect(navOffset(tester), Offset.zero);
  });
}
