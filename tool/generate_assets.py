#!/usr/bin/env python3
"""
Deterministic, zero-dependency PNG generator for BDBoom branding assets.
Generates:
  - assets/images/logo.png (512x512, transparent background)
  - assets/images/app_icon.png (1024x1024, dark rounded OTT icon)
  - assets/images/splash_logo.png (512x512, transparent background)
  - android/app/src/main/res/drawable/splash_logo.png (512x512)
  - android/app/src/main/res/mipmap-*/ic_launcher.png
  - android/app/src/main/res/mipmap-*/ic_launcher_foreground.png
"""

import math
import os
import struct
import zlib

BG_DARK = (8, 8, 8, 255)
BG_CARD = (21, 21, 21, 255)
RED_ACCENT = (229, 9, 20, 255)
RED_GLOW = (180, 12, 22, 255)
WHITE = (255, 255, 255, 255)


def write_png(path: str, width: int, height: int, rgba_bytes: bytearray) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        start = y * stride
        raw.extend(rgba_bytes[start : start + stride])

    def chunk(tag: bytes, data: bytes) -> bytes:
        return (
            struct.pack("!I", len(data))
            + tag
            + data
            + struct.pack("!I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    ihdr = struct.pack("!IIBBBBB", width, height, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), level=9)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def blend_pixel(buf: bytearray, w: int, x: int, y: int, color: tuple[int, int, int, int]) -> None:
    if x < 0 or y < 0 or x >= w:
        return
    idx = (y * w + x) * 4
    if idx < 0 or idx + 3 >= len(buf):
        return
    sa = color[3] / 255.0
    if sa <= 0.0:
        return
    da = buf[idx + 3] / 255.0
    out_a = sa + da * (1.0 - sa)
    if out_a <= 0.0:
        return
    for c in range(3):
        buf[idx + c] = int(
            min(255, max(0, (color[c] * sa + buf[idx + c] * da * (1.0 - sa)) / out_a))
        )
    buf[idx + 3] = int(min(255, max(0, out_a * 255.0)))


def point_in_triangle(px: float, py: float, ax: float, ay: float, bx: float, by: float, cx: float, cy: float) -> bool:
    def sign(p1x: float, p1y: float, p2x: float, p2y: float, p3x: float, p3y: float) -> float:
        return (p1x - p3x) * (p2y - p3y) - (p2x - p3x) * (p1y - p3y)

    d1 = sign(px, py, ax, ay, bx, by)
    d2 = sign(px, py, bx, by, cx, cy)
    d3 = sign(px, py, cx, cy, ax, ay)
    has_neg = (d1 < 0) or (d2 < 0) or (d3 < 0)
    has_pos = (d1 > 0) or (d2 > 0) or (d3 > 0)
    return not (has_neg and has_pos)


def render_bdboom_mark(size: int, with_background: bool, padding_ratio: float = 0.14) -> bytearray:
    buf = bytearray(size * size * 4)
    cx = size / 2.0
    cy = size / 2.0
    radius = size * (0.5 - padding_ratio)

    for y in range(size):
        for x in range(size):
            if with_background:
                dist_center = math.hypot(x - cx, y - cy)
                t = min(1.0, dist_center / (size * 0.72))
                r = int(BG_CARD[0] * (1 - t) + BG_DARK[0] * t)
                g = int(BG_CARD[1] * (1 - t) + BG_DARK[1] * t)
                b = int(BG_CARD[2] * (1 - t) + BG_DARK[2] * t)
                blend_pixel(buf, size, x, y, (r, g, b, 255))

            dist = math.hypot(x - cx, y - cy)

            if radius * 0.86 <= dist <= radius:
                angle = math.degrees(math.atan2(y - cy, x - cx))
                if not (-28 <= angle <= 28):
                    blend_pixel(buf, size, x, y, RED_ACCENT)

            if dist < radius * 0.78:
                blend_pixel(buf, size, x, y, (20, 20, 20, 235 if not with_background else 255))

            if radius * 0.92 <= dist <= radius * 1.05:
                angle = math.degrees(math.atan2(y - cy, x - cx))
                if -22 <= angle <= 22:
                    blend_pixel(buf, size, x, y, WHITE)

            tri_left = cx - radius * 0.24
            tri_right = cx + radius * 0.42
            tri_top = cy - radius * 0.38
            tri_bot = cy + radius * 0.38
            if point_in_triangle(x, y, tri_left, tri_top, tri_left, tri_bot, tri_right, cy):
                blend_pixel(buf, size, x, y, RED_ACCENT)

            bar_x0 = cx - radius * 0.42
            bar_x1 = cx - radius * 0.30
            if bar_x0 <= x <= bar_x1 and (cy - radius * 0.38) <= y <= (cy + radius * 0.38):
                blend_pixel(buf, size, x, y, WHITE)

            inner_left = cx - radius * 0.14
            inner_right = cx + radius * 0.22
            inner_top = cy - radius * 0.20
            inner_bot = cy + radius * 0.20
            if point_in_triangle(x, y, inner_left, inner_top, inner_left, inner_bot, inner_right, cy):
                blend_pixel(buf, size, x, y, RED_GLOW)

    return buf


def main() -> None:
    print("Generating BDBoom assets...")
    logo_512 = render_bdboom_mark(512, with_background=False, padding_ratio=0.10)
    write_png("assets/images/logo.png", 512, 512, logo_512)
    write_png("assets/images/splash_logo.png", 512, 512, logo_512)
    write_png("android/app/src/main/res/drawable/splash_logo.png", 512, 512, logo_512)

    app_icon_1024 = render_bdboom_mark(1024, with_background=True, padding_ratio=0.15)
    write_png("assets/images/app_icon.png", 1024, 1024, app_icon_1024)

    densities = {
        "mipmap-mdpi": (48, 108),
        "mipmap-hdpi": (72, 162),
        "mipmap-xhdpi": (96, 216),
        "mipmap-xxhdpi": (144, 324),
        "mipmap-xxxhdpi": (192, 432),
    }
    for folder, (legacy_sz, fg_sz) in densities.items():
        legacy_buf = render_bdboom_mark(legacy_sz, with_background=True, padding_ratio=0.14)
        fg_buf = render_bdboom_mark(fg_sz, with_background=False, padding_ratio=0.24)
        write_png(f"android/app/src/main/res/{folder}/ic_launcher.png", legacy_sz, legacy_sz, legacy_buf)
        write_png(f"android/app/src/main/res/{folder}/ic_launcher_foreground.png", fg_sz, fg_sz, fg_buf)

    print("All BDBoom PNG assets generated successfully.")


if __name__ == "__main__":
    main()
