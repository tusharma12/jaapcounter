import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:japmala/app/theme/app_theme.dart';
import 'package:japmala/features/sadhana/presentation/daily_goal_picker.dart';
import 'package:japmala/l10n/app_localizations.dart';
import 'package:japmala/l10n/app_localizations_en.dart';

void main() {
  final l10n = AppL10nEn();

  test('a goal of whole malas reads in malas and Jaap', () {
    expect(goalLabel(l10n, 1188, 108, 'en'), '11 malas a day · 1,188 Jaap');
    expect(goalLabel(l10n, 108, 108, 'en'), '1 mala a day · 108 Jaap');
    expect(goalLabel(l10n, 500, 108, 'en'), '500 Jaap per day');
    // A 27-bead mala makes 108 four malas.
    expect(goalLabel(l10n, 108, 27, 'en'), '4 malas a day · 108 Jaap');
  });

  Future<List<int>> pump(WidgetTester tester, int initial, int size) async {
    final changes = <int>[];
    var value = initial;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppL10n.localizationsDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DailyGoalPicker(
              value: value,
              malaSize: size,
              onChanged: (v) => setState(() {
                value = v;
                changes.add(v);
              }),
            ),
          ),
        ),
      ),
    );
    return changes;
  }

  testWidgets('choosing malas stores Jaap for that mala size', (tester) async {
    final changes = await pump(tester, 108, 108);

    expect(find.text('11 malas'), findsOneWidget, reason: 'opens in malas');
    await tester.tap(find.text('11 malas'));
    await tester.pump();
    expect(changes.last, 1188);
    expect(find.text('11 malas a day · 1,188 Jaap'), findsOneWidget);
  });

  testWidgets('a goal that is not a preset shows as a custom goal', (
    tester,
  ) async {
    await pump(tester, 500, 108);

    expect(find.text('Custom goal'), findsOneWidget);
    expect(find.text('500 Jaap per day'), findsOneWidget);
    expect(find.text('Beginner'), findsOneWidget);
    expect(find.text('Devoted'), findsOneWidget);
  });

  testWidgets('Jaap shows its own cards, and Malas rounds an odd goal up', (
    tester,
  ) async {
    final changes = await pump(tester, 500, 108);

    // 500 is not whole malas, so the picker opens in Jaap.
    expect(find.text('324 Jaap'), findsOneWidget);
    await tester.tap(find.text('324 Jaap'));
    await tester.pump();
    expect(changes.last, 324);

    await tester.tap(find.text('Malas'));
    await tester.pump();
    expect(changes.last, 324, reason: '324 is 3 whole malas');
    expect(find.text('3 malas'), findsOneWidget);
  });

  testWidgets('malas are the default unit', (tester) async {
    await pump(tester, 108, 108);

    expect(find.text('11 malas'), findsOneWidget);
    expect(find.text('324 Jaap'), findsNothing);
  });
}
