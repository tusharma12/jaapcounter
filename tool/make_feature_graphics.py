"""Play Store feature graphics (1024x500), one per listing language.

Uses the English graphic's background and the face-focused icon, then writes
the slogan and tagline in each language. Run from the repo root:
  python3 tool/make_feature_graphics.py
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
META = f'{ROOT}/android/fastlane/metadata/android'
BASE = f'{ROOT}/appstore_assets/play/feature_base.png'   # background + icon, no text
F = f'{ROOT}/assets/fonts'
S = f'{ROOT}/screenshots/fonts'

LATIN = (f'{F}/Inter-Bold.ttf', f'{F}/Inter-Medium.ttf')
DEVA = (f'{F}/NotoSansDevanagari-Bold.ttf', f'{F}/NotoSansDevanagari-Medium.ttf')
FONTS = {
    'latin': LATIN, 'deva': DEVA,
    'gu': (f'{S}/NotoSansGujarati-Bold.ttf', f'{S}/NotoSansGujarati-Regular.ttf'),
    'pa': (f'{S}/NotoSansGurmukhi-Bold.ttf', f'{S}/NotoSansGurmukhi-Regular.ttf'),
    'ta': (f'{S}/NotoSansTamil-Bold.ttf', f'{S}/NotoSansTamil-Regular.ttf'),
    'te': (f'{S}/NotoSansTelugu-Bold.ttf', f'{S}/NotoSansTelugu-Regular.ttf'),
    'th': (f'{S}/NotoSansThai-Bold.ttf', f'{S}/NotoSansThai-Regular.ttf'),
}

# locale -> (font set, slogan lines, tagline). The Gujarati font has no ','.
COPY = {
    'en': ('latin', ['Bhakti Ka Sathi,', 'Har Din'], 'Your digital jap mala, always with you'),
    'hi-IN': ('deva', ['भक्ति का साथी,', 'हर दिन'], 'आपकी डिजिटल जप माला, हमेशा साथ'),
    'mr-IN': ('deva', ['भक्तीचा सोबती,', 'दररोज'], 'तुमची डिजिटल जप माळ, नेहमी सोबत'),
    'gu': ('gu', ['ભક્તિનો સાથી', 'દરરોજ'], 'તમારી ડિજિટલ જપ માળા હંમેશા સાથે'),
    'pa': ('pa', ['ਭਗਤੀ ਦਾ ਸਾਥੀ,', 'ਹਰ ਦਿਨ'], 'ਤੁਹਾਡੀ ਡਿਜੀਟਲ ਜਪ ਮਾਲਾ, ਹਮੇਸ਼ਾ ਨਾਲ'),
    'ta-IN': ('ta', ['பக்தியின் துணை,', 'ஒவ்வொரு நாளும்'], 'உங்கள் டிஜிட்டல் ஜப மாலை, எப்போதும் உடன்'),
    'te-IN': ('te', ['భక్తికి తోడు,', 'ప్రతిరోజూ'], 'మీ డిజిటల్ జపమాల, ఎల్లప్పుడూ మీతో'),
    'id': ('latin', ['Teman Bhakti,', 'Setiap Hari'], 'Genitri japa digital, selalu bersama Anda'),
    'ms': ('latin', ['Teman Bhakti,', 'Setiap Hari'], 'Mala japa digital, sentiasa bersama anda'),
    'ru-RU': ('latin', ['Спутник бхакти,', 'каждый день'], 'Цифровые четки для джапы, всегда с вами'),
    'th': ('th', ['เพื่อนแห่งภักติ', 'ทุกวัน'], 'ลูกประคำดิจิทัล อยู่กับคุณเสมอ'),
}
LOCALES = {'en-US': 'en', 'en-GB': 'en', 'en-AU': 'en'}

WHITE = (255, 248, 236)
SAFFRON = (255, 178, 63)
CREAM = (236, 214, 196)
X, RIGHT, TOP, BOTTOM = 410, 1000, 118, 392


def fit(text, path, max_w, start):
    size = start
    while size > 12:
        f = ImageFont.truetype(path, size, layout_engine=ImageFont.Layout.RAQM)
        if f.getlength(text) <= max_w:
            return f
        size -= 2
    return f


def render(key):
    script, slogan, tagline = COPY[key]
    bold, medium = FONTS[script]
    im = Image.open(BASE).convert('RGB')
    d = ImageDraw.Draw(im)
    max_w = RIGHT - X
    f_name = ImageFont.truetype(LATIN[0], 60)
    f_slogan = min((fit(s, bold, max_w, 60) for s in slogan), key=lambda f: f.size)
    f_tag = fit(tagline, medium, max_w, 26)

    rows = [('JaapMitra', f_name, WHITE, 8)] + [(s, f_slogan, SAFFRON, 4) for s in slogan] + [(tagline, f_tag, CREAM, 0)]
    gap_before_tag = 34
    heights = []
    for text, f, _, _ in rows:
        a, b = f.getbbox('Hg' + text)[1], f.getbbox('Hg' + text)[3]
        heights.append((a, b))
    total = sum(b - a for a, b in heights) + sum(r[3] for r in rows) + gap_before_tag
    y = TOP + (BOTTOM - TOP - total) / 2
    for i, ((text, f, colour, after), (a, b)) in enumerate(zip(rows, heights)):
        if i == len(rows) - 1:
            y += gap_before_tag
        d.text((X, y - a), text, font=f, fill=colour)
        y += (b - a) + after
    return im


if __name__ == '__main__':
    for locale in sorted(os.listdir(META)):
        if not os.path.isdir(f'{META}/{locale}'):
            continue
        key = LOCALES.get(locale, locale)
        out = f'{META}/{locale}/images/featureGraphic.png'
        os.makedirs(os.path.dirname(out), exist_ok=True)
        render(key).save(out)
        print(locale, '->', key)
