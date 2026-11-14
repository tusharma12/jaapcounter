import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:japmala/core/constants/built_in_mantras.dart';
import 'package:japmala/features/share/presentation/share_card.dart';

import '../../support/test_harness.dart';

void main() {
  for (final style in ShareCardStyle.values) {
    for (final locale in const [Locale('en'), Locale('hi')]) {
      testWidgets('the ${style.name} card carries the brand ($locale)', (
        tester,
      ) async {
        await usePhoneSurface(tester);
        final container = await createTestContainer();
        await pumpScreen(
          tester,
          container,
          Center(
            child: ShareCard(
              style: style,
              data: ShareCardData(
                streak: 108,
                lifetimeJaap: 1250000,
                lifetimeMalas: 11574,
                today: DateTime(2026, 9, 3),
                mantra: BuiltInMantras.fallback,
              ),
            ),
          ),
          locale: locale,
        );
        await tester.pumpAndSettle();

        final en = locale.languageCode == 'en';
        expect(find.text(en ? 'JaapMitra' : 'जापमित्र'), findsOneWidget);
        expect(
          find.text(en ? 'Bhakti Ka Sathi' : 'भक्ति का साथी'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: 'nothing overflows');
      });
    }
  }
}
