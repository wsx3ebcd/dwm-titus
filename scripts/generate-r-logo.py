#!/usr/bin/env python3
"""Split the colour R SVG into body and leg layers and rebuild the LightDM PNG/JPG.

Rule: body follows the surface text colour, leg is always #B6482B.
Needs ImageMagick (magick) and Pillow. Run from the repo root.
"""
import re, subprocess, tempfile, os
from PIL import Image
import numpy as np

BRAND = "assets/branding"
QS = "config/quickshell/assets/branding"
LEG = "#B6482B"
INK_ON_DARK = (255, 235, 208)  # #FFEBD0, body on the dark login screen

src = open(f"{BRAND}/rahuljangir-soft-notch-r-color.svg").read()
head = src[: src.index("<path")]
paths = re.findall(r"<path [^>]*/>", src)
assert len(paths) == 16
body = head + "".join(p.replace("#1A2E2E", "#FFFFFF") for p in paths[:8]) + "</svg>"
leg = head + "".join(paths[8:]) + "</svg>"
for d in (BRAND, QS):
    open(f"{d}/rahuljangir-soft-notch-r-body.svg", "w").write(body)
    open(f"{d}/rahuljangir-soft-notch-r-leg.svg", "w").write(leg)

def render(svg):
    with tempfile.TemporaryDirectory() as t:
        s, p = f"{t}/a.svg", f"{t}/a.png"
        open(s, "w").write(svg)
        subprocess.run(["magick", "-background", "none", "-density", "384", s,
                        "-resize", "2048x2048", p], check=True)
        return Image.open(p).convert("RGBA")

b, l = render(body), render(leg)
box = Image.fromarray(np.maximum(np.asarray(b)[..., 3], np.asarray(l)[..., 3])).point(lambda v: 255 if v > 8 else 0).getbbox()

def logo(h):
    """Two-tone R, light body + terracotta leg, cropped, h px tall."""
    ba = np.asarray(b).copy()
    ba[..., :3] = INK_ON_DARK
    img = Image.alpha_composite(Image.fromarray(ba), l).crop(box)
    return img.resize((round(img.width * h / img.height), h), Image.LANCZOS)

# default avatar, 2x (384x384), glyph 268 px tall like the old 192 px one
g = logo(268)
av = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
av.alpha_composite(g, (76, 58))
av.save("lightdm/dwm-default-user.png", optimize=True)

# top-left logo baked into the login background: clean wallpaper + logo at 1x
bg = Image.open("lightdm/wallpaper.jpg").convert("RGBA")
g = logo(32)
bg.alpha_composite(g, (30, 24))
bg.convert("RGB").save("lightdm/dwm-titus-bare.jpg", quality=95, subsampling=0)
