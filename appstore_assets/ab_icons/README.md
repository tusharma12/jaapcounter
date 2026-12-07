# Icon A/B test (App Store Product Page Optimization)

| Arm | Icon | Asset name in the build |
|---|---|---|
| Control (A) | Grandfather (current) | `AppIcon` |
| Treatment B | Laughing sadhu, yellow | `AppIcon-Sadhu` |
| Treatment C | Radha with mala | `AppIcon-Radha` |

The masters are `sadhu.png` and `radha.png` in this folder. To rebuild the
app-icon sets, run `python3 tool/make_ab_icons.py`. It fills the black
corners and writes `ios/Runner/Assets.xcassets/AppIcon-*.appiconset`.

The Runner target sets `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES`,
so both icons are compiled into every build as `CFBundleAlternateIcons`. App
Store Connect only offers icon treatments that are in a live build.

## Steps

1. Ship a release that contains the alternate icons.
2. Once that version is live, open App Store Connect → JaapMitra →
   Product Page Optimization → Create Test.
   - Treatments: 2 (B = `AppIcon-Sadhu`, C = `AppIcon-Radha`).
   - Traffic: 50% to the test, split equally across A, B and C.
   - Localizations: all of them. An icon test changes only the icon, so
     keep each treatment's screenshots the same as the control.
3. Submit the treatments for review, then start the test.
4. Read the results only after Apple reports 90% confidence, or after
   about 4 weeks.
5. If a treatment wins, make it the primary icon in a release:
   `AppIcon.appiconset` for iOS, and the Android launcher and Play icon
   separately. Play runs its own icon test under Store listing
   experiments, set up in the Play Console.

Traffic is low (8–11 ranks, small volume), so each arm gets few
impressions. Three arms split those impressions three ways. If the test
hasn't reached significance after about 6 weeks, stop it and run Radha
alone against the control.
