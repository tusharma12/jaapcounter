"""Builds every app-icon asset from appstore_assets/appicon.png.

That master is the Sadhu icon: square, full-bleed (no backdrop) and already
framed on the face, so it is used as-is. From it this makes:
  - appicon-fullbleed.png / appicon-zoomed.png: copies of the master, kept
    under the names the other tools read
  - the iOS, Android, Play and in-app icons, and the iOS launch image

The grandfather icon and its 1.3x face crop are in git history (2026-11).
"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, glob, os

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
full = Image.open(f'{R}/appstore_assets/appicon.png').convert('RGB')
full.save(f'{R}/appstore_assets/appicon-fullbleed.png')
F = full.size[0]
# No zoom: the art is already framed on the face.
side, x0, y0 = F, 0, 0
zoomed = full
zoomed.save(f'{R}/appstore_assets/appicon-zoomed.png')

def rounded(img, size):
    img = img.resize((size, size), Image.LANCZOS).convert('RGBA')
    m = Image.new('L', (size * 4, size * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, size * 4 - 1, size * 4 - 1), radius=size * 4 * 225 // 1000, fill=255)
    img.putalpha(m.resize((size, size), Image.LANCZOS))
    return img

# Adaptive foreground: launchers show only the middle 72 of 108 dp. The art
# fills that middle; the outer ring is the same art scaled up and heavily
# blurred, a soft glow with no streaks for masks that show a little more.
grow = F * 108 // 72
glow = full.resize((grow, grow), Image.LANCZOS).filter(ImageFilter.GaussianBlur(F // 12))
inner = Image.new('L', (grow, grow), 0)
off = (grow - F) // 2
ImageDraw.Draw(inner).rectangle((off, off, off + F - 1, off + F - 1), fill=255)
glow.paste(full, (off, off), inner.crop((off, off, off + F, off + F)).filter(ImageFilter.GaussianBlur(F // 40)))
adaptive = glow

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
