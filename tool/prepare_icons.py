#!/usr/bin/env python3
"""
Converts user-provided assets/images/app_icon.png and splash_logo.png
into all required Android mipmap & splash drawable densities without
overwriting user branding files.
"""

import os
import shutil
from PIL import Image

DENSITIES = {
    "mipmap-mdpi": (48, 108),
    "mipmap-hdpi": (72, 162),
    "mipmap-xhdpi": (96, 216),
    "mipmap-xxhdpi": (144, 324),
    "mipmap-xxxhdpi": (192, 432),
}


def ensure_assets_exist() -> None:
    os.makedirs("assets/images", exist_ok=True)
    logo = "assets/images/logo.png"
    icon = "assets/images/app_icon.png"
    splash = "assets/images/splash_logo.png"

    existing = next((p for p in (icon, logo, splash) if os.path.exists(p)), None)
    if existing is None:
        raise FileNotFoundError(
            "Please upload assets/images/logo.png, app_icon.png, and splash_logo.png."
        )

    for target in (logo, icon, splash):
        if not os.path.exists(target):
            shutil.copyfile(existing, target)


def generate_android_icons() -> None:
    icon_src = Image.open("assets/images/app_icon.png").convert("RGBA")
    splash_src = Image.open("assets/images/splash_logo.png").convert("RGBA")

    # Splash drawable
    splash_dir = "android/app/src/main/res/drawable"
    os.makedirs(splash_dir, exist_ok=True)
    splash_target = os.path.join(splash_dir, "splash_logo.png")
    if not os.path.exists(splash_target):
        splash_copy = splash_src.copy()
        splash_copy.thumbnail((512, 512), Image.Resampling.LANCZOS)
        splash_copy.save(splash_target, "PNG")

    # Launcher & Adaptive foreground mipmaps
    for folder, (legacy_px, fg_px) in DENSITIES.items():
        out_dir = f"android/app/src/main/res/{folder}"
        os.makedirs(out_dir, exist_ok=True)

        legacy_path = os.path.join(out_dir, "ic_launcher.png")
        if not os.path.exists(legacy_path):
            legacy = icon_src.resize((legacy_px, legacy_px), Image.Resampling.LANCZOS)
            legacy.save(legacy_path, "PNG")

        fg_path = os.path.join(out_dir, "ic_launcher_foreground.png")
        if not os.path.exists(fg_path):
            # Fit user icon inside 66% safe zone for Android adaptive icons
            safe_size = int(fg_px * 0.66)
            resized = icon_src.resize((safe_size, safe_size), Image.Resampling.LANCZOS)
            canvas = Image.new("RGBA", (fg_px, fg_px), (0, 0, 0, 0))
            offset = (fg_px - safe_size) // 2
            canvas.paste(resized, (offset, offset), resized)
            canvas.save(fg_path, "PNG")


if __name__ == "__main__":
    ensure_assets_exist()
    generate_android_icons()
    print("User logo and Android icons prepared successfully.")
