"""Turns the green-screen character images in assets/opening/source/ into
transparent PNG cut-outs in assets/opening/cutouts/ (chroma key + despill +
tight crop). Usage: python3 tools/opening_cutouts.py"""
import os
import numpy as np
from PIL import Image

SRC = "assets/opening/source"
DST = "assets/opening/cutouts"
os.makedirs(DST, exist_ok=True)

for name in sorted(os.listdir(SRC)):
    if not (name.startswith("ch_")):
        continue
    img = np.asarray(Image.open(os.path.join(SRC, name)).convert("RGB")).astype(np.float32) / 255.0
    r, g, b = img[..., 0], img[..., 1], img[..., 2]
    # Key colour from the image border (Gemini's greens vary a little).
    border = np.concatenate([img[0], img[-1], img[:, 0], img[:, -1]])
    key = np.median(border, axis=0)
    # Greenness relative to the key's own greenness.
    gness = g - np.maximum(r, b)
    key_g = key[1] - max(key[0], key[2])
    t = np.clip(gness / max(key_g, 1e-3), 0.0, 1.0)
    alpha = 1.0 - np.clip((t - 0.25) / (0.75 - 0.25), 0.0, 1.0)
    # Despill: pull green down to the other channels near the edges.
    limit = np.maximum(r, b) * 1.02
    g2 = np.where(g > limit, limit + (g - limit) * 0.1, g)
    if name == "ch_drone.jpg":
        # The red searchlight mixed with the green screen into yellow-green:
        # remove it (the game draws its own beam).
        beam = (g > 0.3) & (g > b * 1.6) & (r < g * 1.6)
        alpha = np.where(beam, 0.0, alpha)
    out = np.dstack([r, g2, b, alpha])
    # Tight crop with a small margin.
    ys, xs = np.where(alpha > 0.05)
    y0, y1 = max(ys.min() - 8, 0), min(ys.max() + 8, img.shape[0])
    x0, x1 = max(xs.min() - 8, 0), min(xs.max() + 8, img.shape[1])
    out = out[y0:y1, x0:x1]
    Image.fromarray((out * 255).astype(np.uint8), "RGBA").save(os.path.join(DST, name.replace(".jpg", ".png")), optimize=True)
    print(name, "->", out.shape[1], "x", out.shape[0], "key", np.round(key * 255).astype(int))
