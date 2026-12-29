#!/usr/bin/env python3
"""生成应用图标。

用法（需要 Pillow 与 numpy）：
    python tools/make_assets.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
APPICON = ROOT / "ImgDecipher" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"

FONT_CN = "C:/Windows/Fonts/msyhbd.ttc"


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size)


def make_icon() -> None:
    size = 1024
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    t = (x + y) / (2 * (size - 1))
    top = np.array([15, 23, 42], dtype=np.float32)      # #0F172A
    bottom = np.array([76, 29, 149], dtype=np.float32)  # #4C1D95
    rgb = top[None, None, :] * (1 - t[..., None]) + bottom[None, None, :] * t[..., None]
    base = Image.fromarray(rgb.clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")

    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([-200, 420, 700, 1320], fill=(139, 92, 246, 90))
    gd.ellipse([420, -260, 1240, 560], fill=(56, 189, 248, 55))
    glow = glow.filter(ImageFilter.GaussianBlur(120))
    base = Image.alpha_composite(base, glow)

    draw = ImageDraw.Draw(base)
    margin, radius = 96, 190
    draw.rounded_rectangle(
        [margin, margin, size - margin, size - margin],
        radius=radius,
        outline=(255, 255, 255, 70),
        width=10,
    )

    glyph = "解"
    f = font(FONT_CN, 560)
    bbox = draw.textbbox((0, 0), glyph, font=f)
    gw, gh = bbox[2] - bbox[0], bbox[3] - bbox[1]
    gx = (size - gw) / 2 - bbox[0]
    gy = (size - gh) / 2 - bbox[1]

    shadow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).text((gx + 10, gy + 16), glyph, font=f, fill=(0, 0, 0, 140))
    shadow = shadow.filter(ImageFilter.GaussianBlur(18))
    base = Image.alpha_composite(base, shadow)
    draw = ImageDraw.Draw(base)
    draw.text((gx, gy), glyph, font=f, fill=(255, 255, 255, 255))

    APPICON.parent.mkdir(parents=True, exist_ok=True)
    base.convert("RGB").save(APPICON)
    print("icon ->", APPICON.relative_to(ROOT))


def main() -> None:
    make_icon()
    print("done")


if __name__ == "__main__":
    main()
