#!/usr/bin/env python3
"""Generate the AppIcon asset catalog for YouTubeLite.

Usage:  python scripts/make_icon.py
Requires: Pillow + numpy (only needed once; the generated PNGs are committed).
"""

import json
import os

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ICONSET = os.path.join(ROOT, "Resources", "Assets.xcassets", "AppIcon.appiconset")

SS = 2          # supersampling factor
BASE = 1024     # icon size in points/pixels
S = BASE * SS

# iPhone + iPad icon slots: (idiom, base size, scale)
SLOTS = [
    ("iphone", 20, 2), ("iphone", 20, 3),
    ("iphone", 29, 2), ("iphone", 29, 3),
    ("iphone", 40, 2), ("iphone", 40, 3),
    ("iphone", 60, 2), ("iphone", 60, 3),
    ("ipad", 20, 1), ("ipad", 20, 2),
    ("ipad", 29, 1), ("ipad", 29, 2),
    ("ipad", 40, 1), ("ipad", 40, 2),
    ("ipad", 76, 1), ("ipad", 76, 2),
    ("ipad", 83.5, 2),
    ("ios-marketing", 1024, 1),
]


def build_master() -> Image.Image:
    # Background: dark gradient + soft red glow behind the "player" card.
    top = np.array([26, 26, 30], dtype=np.float64)
    bottom = np.array([0, 0, 0], dtype=np.float64)
    t = np.linspace(0.0, 1.0, S)[:, None]
    rgb = top[None, :] + (bottom - top)[None, :] * t            # (S, 3)
    rgb = np.repeat(rgb[:, None, :], S, axis=1)                 # (S, S, 3)

    yy, xx = np.mgrid[0:S, 0:S]
    cx, cy = S * 0.5, S * 0.55
    dist = np.sqrt(((xx - cx) / (S * 0.62)) ** 2 + ((yy - cy) / (S * 0.50)) ** 2)
    glow = np.clip(1.0 - dist, 0.0, 1.0) ** 2.2
    red = np.array([255.0, 0.0, 40.0])
    rgb = rgb + glow[:, :, None] * red[None, None, :] * 0.34

    image = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")

    # Red rounded "video player" card.
    card = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(card)
    margin = S * 0.168
    card_box = (margin, S * 0.272, S - margin, S - S * 0.272)
    radius = S * 0.115
    draw.rounded_rectangle(card_box, radius=radius, fill=(255, 0, 48, 255))

    # Vertical red gradient inside the card.
    card_rgb = np.zeros((S, S, 3), dtype=np.float64)
    ys = np.linspace(0.0, 1.0, S)
    for channel, (a, b) in enumerate(((255, 214), (0, 0), (48, 26))):
        card_rgb[:, :, channel] = (a + (b - a) * ys[:, None])
    card_img = Image.fromarray(np.clip(card_rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    card_img.putalpha(card.getchannel("A"))
    image = Image.alpha_composite(image.convert("RGBA"), card_img)

    # White play triangle with a soft drop shadow.
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    tri = [
        (S * 0.383, S * 0.372),
        (S * 0.383, S * 0.628),
        (S * 0.672, S * 0.5),
    ]
    offset = S * 0.012
    sd.polygon([(x + offset, y + offset) for x, y in tri], fill=(0, 0, 0, 90))
    from PIL import ImageFilter
    shadow = shadow.filter(ImageFilter.GaussianBlur(S * 0.018))
    image = Image.alpha_composite(image, shadow)

    tri_img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    td = ImageDraw.Draw(tri_img)
    td.polygon(tri, fill=(255, 255, 255, 255))
    image = Image.alpha_composite(image, tri_img)

    return image.convert("RGB").resize((BASE, BASE), Image.LANCZOS)


def main() -> None:
    os.makedirs(ICONSET, exist_ok=True)
    master = build_master()
    master.save(os.path.join(ICONSET, "icon-1024.png"), "PNG")

    entries = []
    for idiom, size, scale in SLOTS:
        px = int(round(size * scale))
        filename = f"icon-{idiom}-{str(size).replace('.', '_')}x{str(size).replace('.', '_')}@{scale}x.png"
        if scale == 1 and size == 1024:
            filename = "icon-1024.png"
        resized = master.resize((px, px), Image.LANCZOS)
        resized.save(os.path.join(ICONSET, filename), "PNG")
        entry = {
            "filename": filename,
            "idiom": idiom,
            "scale": f"{scale}x",
            "size": f"{size}x{size}",
        }
        entries.append(entry)

    contents = {"images": entries, "info": {"author": "xcode", "version": 1}}
    with open(os.path.join(ICONSET, "Contents.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(contents, fh, indent=2, ensure_ascii=False)
        fh.write("\n")

    with open(os.path.join(os.path.dirname(ICONSET), "Contents.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump({"info": {"author": "xcode", "version": 1}}, fh, indent=2)
        fh.write("\n")

    print(f"Wrote {len(entries)} icon files to {ICONSET}")


if __name__ == "__main__":
    main()
