#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Draws the application icon: a lit tuning dial and its needle.

Writes the PNG files of assets/icons, the Windows .ico and the Android launcher images.
Needs: pip install cairocffi pillow
"""
import io
import math
from pathlib import Path

import cairocffi as cairo
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DARK, GLASS, AMBER, NEEDLE = (0.055, 0.094, 0.09), (0.09, 0.17, 0.155), (0.949, 0.722, 0.294), (1, 0.478, 0.361)


def dial(c, size, scale):
    """The dial, centred, on a square of the given size."""
    c.save()
    c.translate(size / 2, size / 2 + size * 0.17 * scale)
    r = size * 0.40 * scale
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    for i in range(13):
        a = math.radians(180 + 12 + i * 13)
        major = i % 3 == 0
        c.set_source_rgb(*AMBER)
        c.set_line_width(size * (0.034 if major else 0.018) * scale)
        inner = r * (0.74 if major else 0.85)
        c.move_to(inner * math.cos(a), inner * math.sin(a))
        c.line_to(r * math.cos(a), r * math.sin(a))
        c.stroke()
    a = math.radians(180 + 12 + 8.2 * 13)
    c.set_source_rgb(*NEEDLE)
    c.set_line_width(size * 0.04 * scale)
    c.move_to(0, 0)
    c.line_to(r * 0.93 * math.cos(a), r * 0.93 * math.sin(a))
    c.stroke()
    c.arc(0, 0, size * 0.062 * scale, 0, 2 * math.pi)
    c.fill()
    c.restore()


def render(size, shape="rounded", scale=1.0, background=True, draw=True):
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    c = cairo.Context(surface)
    if background:
        if shape == "rounded":
            r, m = size * 0.21, size * 0.03
            c.new_sub_path()
            for x, y, start in ((size - m - r, m + r, -90), (size - m - r, size - m - r, 0), (m + r, size - m - r, 90), (m + r, m + r, 180)):
                c.arc(x, y, r, math.radians(start), math.radians(start + 90))
            c.close_path()
        else:
            c.rectangle(0, 0, size, size)
        gradient = cairo.LinearGradient(0, 0, 0, size)
        gradient.add_color_stop_rgb(0, *GLASS)
        gradient.add_color_stop_rgb(1, *DARK)
        c.set_source(gradient)
        c.fill()
    if draw:
        dial(c, size, scale)
    buffer = io.BytesIO()
    surface.write_to_png(buffer)
    buffer.seek(0)
    return Image.open(buffer).convert("RGBA")


icons = ROOT / "assets/icons"
icons.mkdir(parents=True, exist_ok=True)
for s in (48, 128, 256, 512):
    render(s).save(icons / f"hammemo-{s}.png")
render(256).save(icons / "hammemo.png")
render(256).save(ROOT / "packaging/windows/hammemo.ico", append_images=[render(s) for s in (16, 24, 32, 48, 64, 128)],
                 sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
res = ROOT / "packaging/android/res"
for name, px in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
    folder = res / f"mipmap-{name}"
    folder.mkdir(parents=True, exist_ok=True)
    render(px).save(folder / "ic_launcher.png")
    # Adaptive icon: 108 dp canvas of which the middle 66 dp are always visible.
    render(px * 108 // 48, background=False, scale=0.62).save(folder / "ic_launcher_foreground.png")
anydpi = res / "mipmap-anydpi-v26"
anydpi.mkdir(parents=True, exist_ok=True)
(anydpi / "ic_launcher.xml").write_text("""<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
""")
(res / "values").mkdir(exist_ok=True)
(res / "values/colors.xml").write_text("""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="launcher_background">#12211E</color>
</resources>
""")
