#!/usr/bin/env python3
"""Generate Session AppIcon (Dock) + MenuBarIcon (template silhouette)."""
import json
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APPICON_DIR = os.path.join(
    ROOT, "Session/Resources/Assets.xcassets/AppIcon.appiconset"
)
MENUBAR_DIR = os.path.join(
    ROOT, "Session/Resources/Assets.xcassets/MenuBarIcon.imageset"
)

PAD_RATIO = 0.09
SUPERELLIPSE_N = 5.0

# Two-tone same-family background (amber → bright gold), kept a bit brighter
BG_FROM = (168, 108, 36)   # warm amber
BG_TO = (245, 196, 96)     # bright golden

# Solid bubbles on top of the gradient bg
BUBBLE = (255, 252, 245, 235)      # warm white
BUBBLE_BACK = (255, 255, 255, 200) # slightly softer


def lerp(a, b, t):
    return int(a + (b - a) * t)


def gradient_color(t: float):
    t = max(0.0, min(1.0, t))
    return (
        lerp(BG_FROM[0], BG_TO[0], t),
        lerp(BG_FROM[1], BG_TO[1], t),
        lerp(BG_FROM[2], BG_TO[2], t),
    )


def superellipse_mask(size: int, n: float) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    px = mask.load()
    half = size / 2.0
    for y in range(size):
        for x in range(size):
            if abs((x - half) / half) ** n + abs((y - half) / half) ** n <= 1.0:
                px[x, y] = 255
    return mask


def draw_solid_bubbles(d: ImageDraw.ImageDraw, sz: int):
    """Opaque / semi-opaque white chat bubbles (no gradient)."""
    # Back bubble
    bx0, by0 = sz * 0.15, sz * 0.17
    bx1, by1 = sz * 0.65, sz * 0.55
    r = max(2, int(min(bx1 - bx0, by1 - by0) * 0.28))
    d.rounded_rectangle([bx0, by0, bx1, by1], radius=r, fill=BUBBLE_BACK)
    d.polygon(
        [
            (sz * 0.27, by1 - 1),
            (sz * 0.18, by1 + sz * 0.11),
            (sz * 0.40, by1 - 1),
        ],
        fill=BUBBLE_BACK,
    )

    # Front bubble
    fx0, fy0 = sz * 0.35, sz * 0.40
    fx1, fy1 = sz * 0.85, sz * 0.78
    r2 = max(2, int(min(fx1 - fx0, fy1 - fy0) * 0.28))
    d.rounded_rectangle([fx0, fy0, fx1, fy1], radius=r2, fill=BUBBLE)
    d.polygon(
        [
            (sz * 0.75, fy1 - 1),
            (sz * 0.84, fy1 + sz * 0.11),
            (sz * 0.60, fy1 - 1),
        ],
        fill=BUBBLE,
    )

    if sz >= 64:
        # Center the three dots in the front bubble body (exclude tail)
        rdot = max(2, int(sz * 0.016))
        cx_mid = (fx0 + fx1) / 2
        cy_mid = (fy0 + fy1) / 2
        gap = (fx1 - fx0) * 0.14
        for i, offset in enumerate((-1, 0, 1)):
            cx = cx_mid + offset * gap
            alpha = 180 if i == 1 else 120
            d.ellipse(
                [cx - rdot, cy_mid - rdot, cx + rdot, cy_mid + rdot],
                fill=(232, 166, 66, alpha),
            )


def draw_bubbles_template(d: ImageDraw.ImageDraw, sz: int):
    fill = (0, 0, 0, 255)
    d.rounded_rectangle(
        [sz * 0.12, sz * 0.12, sz * 0.68, sz * 0.58],
        radius=max(2, int(sz * 0.18)),
        fill=fill,
    )
    d.polygon(
        [
            (sz * 0.24, sz * 0.55),
            (sz * 0.12, sz * 0.78),
            (sz * 0.40, sz * 0.55),
        ],
        fill=fill,
    )
    d.rounded_rectangle(
        [sz * 0.32, sz * 0.38, sz * 0.88, sz * 0.86],
        radius=max(2, int(sz * 0.18)),
        fill=fill,
    )
    d.polygon(
        [
            (sz * 0.76, sz * 0.84),
            (sz * 0.90, sz * 0.98),
            (sz * 0.60, sz * 0.84),
        ],
        fill=fill,
    )


def draw_app_icon(canvas: int) -> Image.Image:
    pad = int(canvas * PAD_RATIO)
    sz = canvas - 2 * pad

    # Background = TokenUsage-style gradient (this is what the user asked for)
    bg = Image.new("RGBA", (sz, sz), (0, 0, 0, 255))
    px = bg.load()
    for y in range(sz):
        for x in range(sz):
            t = (x * 0.55 + y * 0.45) / max(sz - 1, 1)
            r, g, b = gradient_color(t)
            px[x, y] = (r, g, b, 255)

    draw_solid_bubbles(ImageDraw.Draw(bg), sz)

    if sz >= 32:
        bg.putalpha(superellipse_mask(sz, SUPERELLIPSE_N))
    else:
        m = Image.new("L", (sz, sz), 0)
        ImageDraw.Draw(m).rounded_rectangle(
            [0, 0, sz - 1, sz - 1], radius=int(sz * 0.32), fill=255
        )
        bg.putalpha(m)

    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    out.paste(bg, (pad, pad), bg)
    return out


def draw_menubar_icon(canvas: int) -> Image.Image:
    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    margin = max(1, int(canvas * 0.06))
    inner = canvas - 2 * margin
    layer = Image.new("RGBA", (inner, inner), (0, 0, 0, 0))
    draw_bubbles_template(ImageDraw.Draw(layer), inner)
    out.paste(layer, (margin, margin), layer)
    return out


def write_appicons():
    with open(os.path.join(APPICON_DIR, "Contents.json")) as f:
        images = json.load(f)["images"]
    seen = {}
    for img in images:
        fn = img.get("filename")
        if not fn:
            continue
        base = int(img["size"].split("x")[0])
        scale = int(img["scale"].rstrip("x"))
        canvas = base * scale
        if canvas not in seen:
            seen[canvas] = draw_app_icon(canvas)
        seen[canvas].save(os.path.join(APPICON_DIR, fn))
        print(f"AppIcon {fn} ({canvas}px)")


def write_menubar():
    contents = {
        "images": [
            {"filename": "menubar_icon.png", "idiom": "universal", "scale": "1x"},
            {"filename": "menubar_icon@2x.png", "idiom": "universal", "scale": "2x"},
            {"idiom": "universal", "scale": "3x"},
        ],
        "info": {"author": "xcode", "version": 1},
        "properties": {"template-rendering-intent": "template"},
    }
    with open(os.path.join(MENUBAR_DIR, "Contents.json"), "w") as f:
        json.dump(contents, f, indent=2)
        f.write("\n")

    for name, size in [("menubar_icon.png", 18), ("menubar_icon@2x.png", 36)]:
        draw_menubar_icon(size).save(os.path.join(MENUBAR_DIR, name))
        print(f"MenuBar {name} ({size}px) template")


if __name__ == "__main__":
    write_appicons()
    write_menubar()
    print("Done")
