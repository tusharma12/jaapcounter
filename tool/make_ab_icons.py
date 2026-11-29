"""Builds the alternate iOS app icons used for App Store icon A/B tests.

Each master in ALTERNATES (appstore_assets/ab_icons/<name>.png) is a rounded
icon on a black backdrop. The backdrop is filled from the nearest artwork pixels so the
icon is full-bleed (iOS applies its own mask), then written as a single-size
1024 asset: ios/Runner/Assets.xcassets/AppIcon-<Name>.appiconset.

The Runner target compiles every appiconset into the build
(ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS), which is what App Store
Connect needs to offer them as Product Page Optimization icon treatments.

  python3 tool/make_ab_icons.py
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = f'{R}/ios/Runner/Assets.xcassets'


def full_bleed(src):
    n = src.size[0]
    marked = src.copy()
    for c in [(0, 0), (n - 1, 0), (0, n - 1), (n - 1, n - 1)]:
        ImageDraw.floodfill(marked, c, (255, 0, 255), thresh=60)
    a = np.asarray(marked).astype(int)
    back = (a[..., 0] == 255) & (a[..., 1] == 0) & (a[..., 2] == 255)
    # Grow the backdrop a little so the dark anti-aliased rim goes too.
    back = np.asarray(Image.fromarray((back * 255).astype(np.uint8))
                      .filter(ImageFilter.MaxFilter(9))) > 0

    arr = np.asarray(src).astype(float)
    known = (~back).astype(float)
    num = arr * known[..., None]
    out = arr.copy()
    done = ~back
    for radius in (4, 10, 24, 56, 120, 250):
        blur = np.stack([
            np.asarray(Image.fromarray(num[..., c].clip(0, 255).astype(np.uint8))
                       .filter(ImageFilter.GaussianBlur(radius))).astype(float)
            for c in range(3)], -1)
        k = np.asarray(Image.fromarray((known * 255).astype(np.uint8))
                       .filter(ImageFilter.GaussianBlur(radius))).astype(float) / 255
        take = (~done) & (k > 0.04)
        out[take] = (blur / np.maximum(k[..., None], 1e-3))[take]
        done |= take
    return Image.fromarray(out.clip(0, 255).astype(np.uint8))


# The Sadhu is the main icon now (appstore_assets/appicon.png), so only Radha
# is an alternate.
ALTERNATES = ['radha']

for name in ALTERNATES:
    path = f'{R}/appstore_assets/ab_icons/{name}.png'
    icon = full_bleed(Image.open(path).convert('RGB'))
    icon = icon.resize((1024, 1024), Image.LANCZOS)
    folder = f'{ASSETS}/AppIcon-{name.capitalize()}.appiconset'
    os.makedirs(folder, exist_ok=True)
    icon.save(f'{folder}/icon-1024.png')
    with open(f'{folder}/Contents.json', 'w') as f:
        json.dump({
            'images': [{
                'filename': 'icon-1024.png',
                'idiom': 'universal',
                'platform': 'ios',
                'size': '1024x1024',
            }],
            'info': {'author': 'xcode', 'version': 1},
        }, f, indent=2)
    print(folder)
