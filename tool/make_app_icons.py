"""Builds every app-icon asset from appstore_assets/appicon.png.

That master is the rounded icon on a white backdrop. From it this makes:
  - appicon-transparent.png / appicon-fullbleed.png: the whole artwork
  - appicon-zoomed.png: a 1.3x crop on the face and mala, so the face reads
    at home-screen and search-result sizes. Every shipped icon uses this.
"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, glob, os

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = Image.open(f'{R}/appstore_assets/appicon.png').convert('RGB')
N = src.size[0]

# Backdrop = near-white pixels connected to a corner.
bg = src.copy()
for c in [(0, 0), (N - 1, 0), (0, N - 1), (N - 1, N - 1)]:
    ImageDraw.floodfill(bg, c, (255, 0, 255), thresh=40)
a = np.asarray(bg).astype(int)
back = (a[..., 0] == 255) & (a[..., 1] == 0) & (a[..., 2] == 255)
back_img = Image.fromarray((back * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))
back = np.asarray(back_img) > 0

alpha = Image.fromarray(((~back) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
rgba = src.convert('RGBA')
rgba.putalpha(alpha)
rgba.save(f'{R}/appstore_assets/appicon-transparent.png')

# Full bleed: fill the backdrop from the nearest icon pixels.
arr = np.asarray(src).astype(float)
known = (~back).astype(float)
num = arr * known[..., None]
out = arr.copy(); done = ~back
for radius in (4, 10, 24, 56, 120, 250):
    n = np.stack([np.asarray(Image.fromarray(num[..., c].clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius))).astype(float) for c in range(3)], -1)
    k = np.asarray(Image.fromarray((known * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius))).astype(float) / 255
    take = (~done) & (k > 0.04)
    out[take] = (n / np.maximum(k[..., None], 1e-3))[take]
    done |= take
full = Image.fromarray(out.clip(0, 255).astype(np.uint8))
full.save(f'{R}/appstore_assets/appicon-fullbleed.png')

# Zoomed framing: 1.3x, centred a little above the middle so the face gets
# bigger while both hands and the mala stay in frame.
ZOOM, CX, CY = 1.3, 0.5, 0.445          # centre as a fraction of the art
F = full.size[0]
side = round(F / ZOOM)
x0, y0 = round(F * CX - side / 2), round(F * CY - side / 2)
zoomed = full.crop((x0, y0, x0 + side, y0 + side))
zoomed.save(f'{R}/appstore_assets/appicon-zoomed.png')

def rounded(img, size):
    img = img.resize((size, size), Image.LANCZOS).convert('RGBA')
    m = Image.new('L', (size * 4, size * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, size * 4 - 1, size * 4 - 1), radius=size * 4 * 225 // 1000, fill=255)
    img.putalpha(m.resize((size, size), Image.LANCZOS))
    return img

# Adaptive foreground: launchers show only the middle 72 of 108 dp, so the
# zoomed crop fills that middle and the outer ring continues the artwork
# (edge-padded and blurred where it runs past the source).
pad = F // 2
pa = np.pad(np.asarray(full), ((pad, pad), (pad, pad), (0, 0)), mode='edge')
padded = Image.fromarray(pa)
soft = padded.filter(ImageFilter.GaussianBlur(40))
pm = Image.new('L', padded.size, 0)
ImageDraw.Draw(pm).rectangle((pad, pad, pad + F - 1, pad + F - 1), fill=255)
padded = Image.composite(padded, soft, pm.filter(ImageFilter.GaussianBlur(20)))
grow = side * 108 // 72
gx, gy = pad + x0 - (grow - side) // 2, pad + y0 - (grow - side) // 2
adaptive = padded.crop((gx, gy, gx + grow, gy + grow))

def put(img, path, size):
    Image.fromarray(np.asarray(img)).resize((size, size), Image.LANCZOS).save(path) if False else img.resize((size, size), Image.LANCZOS).save(path)

# iOS app icon set: same names/sizes as already there.
for p in glob.glob(f'{R}/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-*.png'):
    s = Image.open(p).size[0]
    put(zoomed, p, s)
# Store icons (512, opaque).
for p in glob.glob(f'{R}/android/fastlane/metadata/android/*/images/icon.png'):
    put(zoomed, p, 512)
# In-app logo + iOS widget icons (transparent, rounded).
rounded(zoomed, 384).save(f'{R}/assets/branding/app_icon.png')
for p in glob.glob(f'{R}/ios/JapMalaWidget/Assets.xcassets/AppIcon.imageset/icon_widget_*.png'):
    rounded(zoomed, Image.open(p).size[0]).save(p)
# Android legacy launcher + adaptive foreground.
dens = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
for d, s in dens.items():
    base = f'{R}/android/app/src/main/res/mipmap-{d}'
    rounded(zoomed, s).save(f'{base}/ic_launcher.png')
    fg = s * 108 // 48
    adaptive.resize((fg, fg), Image.LANCZOS).save(f'{base}/ic_launcher_foreground.png')
# iOS launch image: the icon, 120pt.
for name, s in {'LaunchImage.png': 120, 'LaunchImage@2x.png': 240, 'LaunchImage@3x.png': 360}.items():
    rounded(zoomed, s).save(f'{R}/ios/Runner/Assets.xcassets/LaunchImage.imageset/{name}')
print('ok')
