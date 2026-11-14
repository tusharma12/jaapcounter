"""Android drawables that show the grandfather everywhere outside the launcher.

The launcher icon (@mipmap/ic_launcher) is an adaptive icon on Android 8+,
which a <bitmap> splash cannot load and which a notification turns into a
plain white disc. This writes plain PNG drawables instead:

  drawable-*/jaapmitra_icon.png      rounded grandfather (pre-12 splash,
                                     widget, notification large icon)
  drawable-*/splash_icon.png         Android 12+ splash icon (288 dp canvas,
                                     grandfather inside the 192 dp circle)
  drawable-*/ic_stat_jaapmitra.png   white grandfather silhouette for the
                                     status bar (Android requires one colour)

Run after tool/make_app_icons.py.
"""
from PIL import Image, ImageDraw
import numpy as np
import os

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = f'{R}/android/app/src/main/res'
art = Image.open(f'{R}/appstore_assets/appicon-zoomed.png').convert('RGBA')
figure = Image.open(f'{R}/assets/branding/companion.png').convert('RGBA')

SCALE = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}


def mask(size, shape):
    big = size * 4
    m = Image.new('L', (big, big), 0)
    d = ImageDraw.Draw(m)
    if shape == 'circle':
        d.ellipse((0, 0, big - 1, big - 1), fill=255)
    else:
        d.rounded_rectangle((0, 0, big - 1, big - 1), radius=big * 22 // 100, fill=255)
    return m.resize((size, size), Image.LANCZOS)


def rounded(size):
    img = art.resize((size, size), Image.LANCZOS)
    img.putalpha(mask(size, 'rounded'))
    return img


def splash(canvas):
    # The system masks the icon to a circle 2/3 of the canvas; fill it.
    circle = canvas * 2 // 3
    img = art.resize((circle, circle), Image.LANCZOS)
    img.putalpha(mask(circle, 'circle'))
    out = Image.new('RGBA', (canvas, canvas), (0, 0, 0, 0))
    off = (canvas - circle) // 2
    out.alpha_composite(img, (off, off))
    return out


def status_icon(size):
    # Silhouette of the figure, fitted in the 22 dp live area of a 24 dp icon.
    # The eyes and smile are cut out of the head so it reads as a face.
    solid = np.asarray(figure.split()[3]) > 128
    rgb = np.asarray(figure.convert('RGB'), dtype=np.float32)
    dark = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32) < 95
    rows = np.where(solid.any(axis=1))[0]
    head = np.zeros_like(solid)
    head[: rows[0] + int((rows[-1] - rows[0]) * 0.45)] = True
    alpha = Image.fromarray(((solid & ~(dark & head)) * 255).astype('uint8'))
    alpha = alpha.crop(Image.fromarray((solid * 255).astype('uint8')).getbbox())
    live = round(size * 22 / 24)
    w, h = alpha.size
    k = live / max(w, h)
    alpha = alpha.resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
    out = Image.new('RGBA', (size, size), (255, 255, 255, 0))
    white = Image.new('RGBA', alpha.size, (255, 255, 255, 255))
    white.putalpha(alpha)
    out.alpha_composite(white, ((size - alpha.size[0]) // 2, (size - alpha.size[1]) // 2))
    return out


for d, s in SCALE.items():
    out = f'{RES}/drawable-{d}'
    os.makedirs(out, exist_ok=True)
    rounded(round(120 * s)).save(f'{out}/jaapmitra_icon.png', optimize=True)
    splash(round(288 * s)).save(f'{out}/splash_icon.png', optimize=True)
    status_icon(round(24 * s)).save(f'{out}/ic_stat_jaapmitra.png', optimize=True)
print('ok')
