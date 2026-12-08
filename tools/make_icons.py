"""Generates every launcher icon, native splash image and web icon from ONE drawing
(a milk drop), so the three apps share a brand. Run from the repo root:

    python3 tools/make_icons.py

The drop's geometry is mirrored in packages/shared/lib/branding/milk_drop.dart
(used for the animated splash). Change both together.
"""
import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# ---- the drop, in a unit square (same numbers as milk_drop.dart) ----
TIP = (0.5, 0.12)
CENTER = (0.5, 0.64)   # centre of the round bottom
R = 0.29
CY_MID = 0.525         # vertical middle of the drop, used to centre it
HIGHLIGHT = (0xBB, 0xDE, 0xFB)


def bezier(p0, p1, p2, p3, n=60):
    pts = []
    for i in range(n + 1):
        t = i / n
        a = (1 - t) ** 3
        b = 3 * (1 - t) ** 2 * t
        c = 3 * (1 - t) * t ** 2
        d = t ** 3
        pts.append((a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]))
    return pts


def drop_outline():
    right = bezier(TIP, (0.56, 0.30), (0.79, 0.44), (0.79, 0.64))
    arc = [(CENTER[0] + R * math.cos(a), CENTER[1] + R * math.sin(a)) for a in [i * math.pi / 60 for i in range(61)]]
    left = bezier((0.21, 0.64), (0.21, 0.44), (0.44, 0.30), TIP)
    return right + arc + left


def draw_drop(img, scale, color=(255, 255, 255), highlight=HIGHLIGHT):
    """Draw the drop centred in img, `scale` = fraction of the canvas the drop's unit square fills."""
    size = img.width
    ss = 4
    layer = Image.new('RGBA', (size * ss, size * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    def tx(p):
        return ((0.5 + (p[0] - 0.5) * scale) * size * ss, (0.5 + (p[1] - CY_MID) * scale) * size * ss)

    d.polygon([tx(p) for p in drop_outline()], fill=color + (255,))
    # highlight: a short arc inside the lower-left of the drop
    hr = 0.19
    pts = [(CENTER[0] + hr * math.cos(math.radians(a)), CENTER[1] + hr * math.sin(math.radians(a))) for a in range(108, 166, 2)]
    w = 0.035 * scale * size * ss
    d.line([tx(p) for p in pts], fill=highlight + (255,), width=int(w))
    for p in (pts[0], pts[-1]):
        x, y = tx(p)
        d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=highlight + (255,))
    layer = layer.resize((size, size), Image.LANCZOS)
    img.alpha_composite(layer)


def hexrgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def legacy_icon(size, bg, scale=0.78, rounded=True):
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    ss = 4
    base = Image.new('RGBA', (size * ss, size * ss), (0, 0, 0, 0))
    ImageDraw.Draw(base).rounded_rectangle([0, 0, size * ss - 1, size * ss - 1], radius=int(size * ss * (0.22 if rounded else 0)), fill=bg + (255,))
    img.alpha_composite(base.resize((size, size), Image.LANCZOS))
    draw_drop(img, scale)
    return img


def foreground(size):
    """Adaptive-icon foreground: transparent, drop kept inside the central 66/108 safe zone."""
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw_drop(img, 0.78 * 66 / 108 / 0.81 * 0.81)
    return img


APPS = {
    'customer_app': ('#1565C0', 'ic_launcher_background_blue'),
    'rider_app': ('#263238', 'ic_launcher_background_dark'),
}

DENSITY = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}


def android(app, bg_hex):
    res = os.path.join(ROOT, 'apps', app, 'android', 'app', 'src', 'main', 'res')
    bg = hexrgb(bg_hex)
    for name, k in DENSITY.items():
        d = os.path.join(res, f'mipmap-{name}')
        os.makedirs(d, exist_ok=True)
        legacy_icon(int(48 * k), bg).save(os.path.join(d, 'ic_launcher.png'))
        foreground(int(108 * k)).save(os.path.join(d, 'ic_launcher_foreground.png'))
    # adaptive icon (Android 8+): background colour + foreground drop
    any26 = os.path.join(res, 'mipmap-anydpi-v26')
    os.makedirs(any26, exist_ok=True)
    open(os.path.join(any26, 'ic_launcher.xml'), 'w').write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background"/>\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
        '</adaptive-icon>\n')
    open(os.path.join(res, 'values', 'colors.xml'), 'w').write(
        '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
        f'    <color name="ic_launcher_background">{bg_hex}</color>\n</resources>\n')
    # native splash (shown before Flutter draws): solid colour + the drop
    big = Image.new('RGBA', (288, 288), (0, 0, 0, 0))
    draw_drop(big, 0.6)  # Android 12 crops the splash icon to a circle (2/3 of the image), so keep the drop small
    d = os.path.join(res, 'drawable-nodpi')
    os.makedirs(d, exist_ok=True)
    big.save(os.path.join(d, 'splash_drop.png'))
    launch = ('<?xml version="1.0" encoding="utf-8"?>\n'
              '<layer-list xmlns:android="http://schemas.android.com/apk/res/android">\n'
              '    <item android:drawable="@color/ic_launcher_background"/>\n'
              '    <item>\n        <bitmap android:gravity="center" android:src="@drawable/splash_drop"/>\n    </item>\n'
              '</layer-list>\n')
    for sub in ('drawable', 'drawable-v21'):
        os.makedirs(os.path.join(res, sub), exist_ok=True)
        open(os.path.join(res, sub, 'launch_background.xml'), 'w').write(launch)
    # Android 12+ draws its own splash from these two values
    v31 = os.path.join(res, 'values-v31')
    os.makedirs(v31, exist_ok=True)
    open(os.path.join(v31, 'styles.xml'), 'w').write(
        '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
        '    <style name="LaunchTheme" parent="@android:style/Theme.Light.NoTitleBar">\n'
        '        <item name="android:windowBackground">@drawable/launch_background</item>\n'
        '        <item name="android:windowSplashScreenBackground">@color/ic_launcher_background</item>\n'
        '        <item name="android:windowSplashScreenAnimatedIcon">@drawable/splash_drop</item>\n'
        '    </style>\n'
        '    <style name="NormalTheme" parent="@android:style/Theme.Light.NoTitleBar">\n'
        '        <item name="android:windowBackground">?android:colorBackground</item>\n'
        '    </style>\n</resources>\n')


def web(bg_hex):
    w = os.path.join(ROOT, 'apps', 'admin_panel', 'web')
    bg = hexrgb(bg_hex)
    for s in (192, 512):
        legacy_icon(s, bg).save(os.path.join(w, 'icons', f'Icon-{s}.png'))
        legacy_icon(s, bg, scale=0.62, rounded=False).save(os.path.join(w, 'icons', f'Icon-maskable-{s}.png'))
    legacy_icon(64, bg).save(os.path.join(w, 'favicon.png'))


if __name__ == '__main__':
    for app, (hexc, _) in APPS.items():
        android(app, hexc)
    web('#1565C0')
    print('icons written')
