# Icon A/B test (App Store Product Page Optimization)

| Arm | Icon | Asset name in the build |
|---|---|---|
| Control (A) | Sadhu, toned down (the main icon since 1.0.9) | `AppIcon` |
| Treatment B | Radha with mala | `AppIcon-Radha` |

## Files

- `sadhu_original.png`: the Sadhu as supplied, on a black backdrop.
- `sadhu_toned.png`: the full-bleed Sadhu with its yellows slightly calmed,
  as chosen on 2026-11-29. This is copied to `appstore_assets/appicon.png`,
  and `tool/make_app_icons.py` builds every main icon from that file.
- `radha.png`: the Radha master. `python3 tool/make_ab_icons.py` writes
  `ios/Runner/Assets.xcassets/AppIcon-Radha.appiconset` from it.

The Runner target sets `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES`,
so the alternate icon is in every build. App Store Connect only offers icon
treatments that are in a live build. 1.0.8 carried both the Sadhu and Radha
alternates, but its main icon was still the grandfather.

## Steps

1. Ship the release with the Sadhu as the main icon (1.0.9).
2. Once it is live, open App Store Connect → JaapMitra →
   Product Page Optimization → Create Test.
   - Treatment: 1 (`AppIcon-Radha`).
   - Traffic: 50%.
   - Localizations: all of them. Keep the screenshots the same as the control.
3. Submit the treatment for review, then start the test.
4. Judge it once Apple reports 90% confidence, or after about 4 weeks.
5. On Play, run the same test under Store listing experiments, which you set
   up in the Play Console.
