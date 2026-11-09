"""Android launcher icons from a face-focused crop of appstore_assets/appicon-fullbleed.png.

Adaptive icons show only the middle 72 of 108 dp, so the crop fills that
middle area and the outer ring is padded with the blurred background.
Run after tool/make_app_icons.py, which writes the full-figure versions.
"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, os

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = Image.open(f'{R}/appstore_assets/appicon-fullbleed.png').convert('RGB')

# Crop C: head, hands and mala (same framing as the Play Store icon).
CX, TOP, SIZE = 512, -50, 860
box = (CX - SIZE // 2, TOP, CX + SIZE // 2, TOP + SIZE)

# Pad the source so the crop can be widened to 108/72 of its size.
pad = SIZE // 4 + 50
a = np.pad(np.asarray(src), ((pad, pad), (pad, pad), (0, 0)), mode='edge')
padded = Image.fromarray(a)
soft = padded.filter(ImageFilter.GaussianBlur(40))
mask = Image.new('L', padded.size, 0)
ImageDraw.Draw(mask).rectangle((pad, pad, pad + src.size[0] - 1, pad + src.size[1] - 1), fill=255)
padded = Image.composite(padded, soft, mask.filter(ImageFilter.GaussianBlur(20)))

grow = SIZE * 108 // 72
gx0 = pad + box[0] - (grow - SIZE) // 2
gy0 = pad + box[1] - (grow - SIZE) // 2
adaptive = padded.crop((gx0, gy0, gx0 + grow, gy0 + grow))
face = padded.crop((pad + box[0], pad + box[1], pad + box[2], pad + box[3]))

# Legacy (pre-Android 8) icon: rounded square of the crop.
def rounded(img, size):
    img = img.resize((size, size), Image.LANCZOS).convert('RGBA')
    m = Image.new('L', (size * 4, size * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, size * 4 - 1, size * 4 - 1), radius=size * 4 * 22 // 100, fill=255)
    img.putalpha(m.resize((size, size), Image.LANCZOS))
    return img

dens = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
for d, s in dens.items():
    base = f'{R}/android/app/src/main/res/mipmap-{d}'
    rounded(face, s).save(f'{base}/ic_launcher.png')
    fg = s * 108 // 48
    adaptive.resize((fg, fg), Image.LANCZOS).save(f'{base}/ic_launcher_foreground.png')
print('ok')
