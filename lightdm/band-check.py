#!/usr/bin/env python3
"""Compare a greeter screenshot to the wallpaper and report differing rows.

usage: band-check.py screenshot.png wallpaper.jpg [y0=900]
Exit 1 when a full-width row band differs from the wallpaper by more than 1.5.
"""
import sys

import numpy as np
from PIL import Image

shot, wall = sys.argv[1], sys.argv[2]
y0 = int(sys.argv[3]) if len(sys.argv) > 3 else 900
a = np.asarray(Image.open(shot).convert("RGB")).astype(float)
b = np.asarray(Image.open(wall).convert("RGB").resize(a.shape[1::-1])).astype(float)
# Centre columns avoid the host name, clock and icons at the bar edges.
d = (a - b).mean(2)[:, 300:1500].mean(1)
bad = [y for y in range(y0, a.shape[0]) if abs(d[y]) > 1.5]
note = f" ({bad[0]}-{bad[-1]})" if bad else ""
print(f"rows differing from wallpaper: {len(bad)}{note}")
sys.exit(1 if bad else 0)
