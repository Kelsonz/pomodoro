#!/usr/bin/env python3
"""Generate the tomato app icon (1024px) for 番茄钟."""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

S = 2048  # supersampled canvas
OUT = 1024


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(4))


def radial(canvas, center, radius, inner, outer):
    """Paint a radial gradient circle onto canvas (RGBA)."""
    px = canvas.load()
    cx, cy = center
    for y in range(max(0, int(cy - radius)), min(S, int(cy + radius))):
        for x in range(max(0, int(cx - radius)), min(S, int(cx + radius))):
            d = math.hypot(x - cx, y - cy) / radius
            if d <= 1:
                px[x, y] = lerp(inner, outer, d ** 0.75)


def main():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Squircle background
    pad = 180
    d.rounded_rectangle([pad, pad, S - pad, S - pad], radius=420,
                        fill=(30, 27, 32, 255))
    # subtle warm glow behind the tomato
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([S // 2 - 700, S // 2 - 560, S // 2 + 700, S // 2 + 840],
               fill=(255, 120, 90, 40))
    glow = glow.filter(ImageFilter.GaussianBlur(160))
    img = Image.alpha_composite(img, glow)

    # Tomato body
    body_center = (S // 2, int(S * 0.575))
    body_r = int(S * 0.255)
    body = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    radial(body, body_center, body_r,
           (255, 122, 96, 255), (204, 40, 44, 255))
    # clip to circle
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse(
        [body_center[0] - body_r, body_center[1] - body_r,
         body_center[0] + body_r, body_center[1] + body_r], fill=255)
    img.paste(body, (0, 0), mask)
    d = ImageDraw.Draw(img)

    # Soft highlight
    hl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(hl).ellipse(
        [body_center[0] - body_r * 0.62, body_center[1] - body_r * 0.72,
         body_center[0] - body_r * 0.02, body_center[1] - body_r * 0.10],
        fill=(255, 255, 255, 46))
    hl = hl.filter(ImageFilter.GaussianBlur(48))
    img = Image.alpha_composite(img, hl)
    d = ImageDraw.Draw(img)

    # Calyx: five rounded leaves fanning out from the top
    top = (S // 2, int(S * 0.335))
    leaf_len = int(S * 0.275)
    leaf_w = int(S * 0.048)
    green = (63, 164, 91, 255)
    tile_size = int(leaf_len * 2.4)
    for angle in (-62, -31, 0, 31, 62):
        tile = Image.new("RGBA", (tile_size, tile_size), (0, 0, 0, 0))
        td = ImageDraw.Draw(tile)
        c = tile_size / 2
        td.ellipse([c - leaf_w, c - leaf_len / 2, c + leaf_w, c + leaf_len / 2], fill=green)
        tile = tile.rotate(-angle, resample=Image.BICUBIC)
        a = math.radians(angle - 90)
        px = top[0] + math.cos(a) * leaf_len * 0.46
        py = top[1] + math.sin(a) * leaf_len * 0.46
        img.alpha_composite(tile, (int(px - c), int(py - c)))

    d = ImageDraw.Draw(img)
    # Stem
    d.rounded_rectangle([top[0] - 26, top[1] - 118, top[0] + 26, top[1] + 30],
                        radius=26, fill=(47, 122, 66, 255))
    # Leaf centre
    d.ellipse([top[0] - 40, top[1] - 40, top[0] + 40, top[1] + 40],
              fill=(52, 143, 78, 255))

    # Trim to the squircle area and downscale
    img = img.resize((OUT, OUT), Image.LANCZOS)
    img.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "AppIcon-1024.png"))
    print("wrote AppIcon-1024.png")


if __name__ == "__main__":
    main()
