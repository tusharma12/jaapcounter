import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:japmala/features/festivals/presentation/festivals_screen.dart';

import '../../support/test_harness.dart';

void main() {
  testWidgets('the Dates tab lists the coming year month by month', (
    tester,
  ) async {
    await usePhoneSurface(tester);
    final container = await createTestContainer(
      clock: TestClock(DateTime(2026, 10, 1, 9)),
    );
    await pumpScreen(tester, container, const FestivalsScreen());
    await tester.pumpAndSettle();

    // The two reminder switches come first.
    expect(find.text('Panchang reminders'), findsOneWidget);
    expect(find.text('Festival reminder'), findsOneWidget);
    // Then a heading per month, starting with this one.
    expect(find.text('OCTOBER 2026'), findsOneWidget);
    expect(find.text('Indira Ekadashi'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('DECEMBER 2026'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('DECEMBER 2026'), findsOneWidget);
  });

  testWidgets('a filter narrows the list to one kind of day', (tester) async {
    await usePhoneSurface(tester);
    final container = await createTestContainer(
      clock: TestClock(DateTime(2026, 10, 1, 9)),
    );
    await pumpScreen(tester, container, const FestivalsScreen());
    await tester.pumpAndSettle();
    expect(find.text('Indira Ekadashi'), findsOneWidget);

    // The filter is one button that opens a sheet of the kinds of day.
    Finder filterShows(String label) => find.descendant(
      of: find.byKey(const ValueKey('date-filter')),
      matching: find.text(label),
    );
    expect(filterShows('Show'), findsOneWidget);
    expect(filterShows('All'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('date-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('date-filter-amavasya')));
    await tester.pumpAndSettle();
    expect(filterShows('Amavasya'), findsOneWidget);

    expect(find.text('Indira Ekadashi'), findsNothing);
    expect(find.text('Amavasya'), findsWidgets);
  });

  testWidgets('festivals of every faith and national days are listed', (
    tester,
  ) async {
    await usePhoneSurface(tester);
    final container = await createTestContainer(
      clock: TestClock(DateTime(2026, 12, 1, 9)),
    );
    await pumpScreen(tester, container, const FestivalsScreen());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('date-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('date-filter-festivals')));
    await tester.pumpAndSettle();

    for (final name in ['Christmas', 'Lohri', 'Republic Day']) {
      await tester.scrollUntilVisible(
        find.text(name),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(name), findsOneWidget, reason: name);
    }

    // No Sankalp with a mantra is offered for Christmas.
    await tester.scrollUntilVisible(
      find.text('Christmas'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Christmas'));
    await tester.pumpAndSettle();
    expect(find.text('Take a Sankalp'), findsNothing);
  });
}
